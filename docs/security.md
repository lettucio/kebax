# security

> how capabilities and sessions work

## what it's not

- no unix users, groups, uid/gid, or root login
- no ambient authority, and no unix rwx permission enforcement (`KStat.mode` is stored metadata)
- not an object-capability system yet; most of the path namespace is still global
- no capability grants: bits are only ever dropped

## what it is

- a coarse per-process capability bitmask (`caps`)
- a session ID per process, with a private home under `/usr/<name>`
- privileged operations require a capability bit; other sessions' files are not reachable by path

## capabilities

from `abi/abi.def`:

| name | bit | gates |
|------|-----|-------|
| `CAP_MOUNT` | 1 | `mount`, `umount` |
| `CAP_DEV`   | 2 | any open of a raw device (block disks and `/io` hardware nodes) |
| `CAP_PROC`  | 4 | controlling or interrupting another process |
| `CAP_POWER` | 8 | `power` (pid 1 only) |

`CAP_ALL` = 15.

rules:
- `mount` / `umount` require `CAP_MOUNT`
- `power` requires pid 1 and `CAP_POWER`
- `intr` (`INTR_SEND`) and `/proc/<pid>/ctl` allow acting on self; acting on another process requires
  `CAP_PROC` **and** the same session (pid 0 and pid 1 remain protected)
- opening a raw device requires `CAP_DEV`, for reads as well as writes; benign streams (`/dev/null`,
  `/data/rand`, `/io/log`) are not gated
- missing capability returns `ERR_PERM`

interfaces:
- `caps(op, arg)` / `kcaps()`: `CAPS_GET` returns the current mask, `CAPS_DROP` keeps only `arg & current`
- `spawn(path, argv, argc, caps, session)`: `0` inherits both from the parent; `(u64)-1` spawns with no
  capabilities; any other mask is intersected with the parent's. only pid 1 may pick a session id
- `/proc/<pid>/caps`: readable mask/names; writing a numeric mask (decimal or `0x...`) drops bits
- `caps [pid]` shows a capability mask; `caps -d <caps> [pid]` drops the listed bits
- komienzo: `/svc/<name>/caps` may be `all`, `none`, or space/comma-separated names; missing means inherit
- shipped services: koncha uses `mount,dev,proc`, kristalera uses `dev`

## sessions

a session is a named authority bundle, not a unix account:

- `session(op, name, len, caps)` / `ksession_*()`: `SESSION_GET`, `SESSION_FIND`, `SESSION_START`
  (pid 1 only)
- pid 1 declares profiles in `/etc/session/<name>/{caps,exec}` and starts a session shell by writing
  `login <name>` to `/run/svc/ctl`; `login [name]` does that (no argument lists the profiles)
- `session_start` creates `/usr/<name>` with `Desktop`, `Pictures`, `Downloads`, `Documents`,
  `Videos`, `Music`, `Config` and `Projects`; new files inherit the owner of their directory
- `~` expands to the current session's home; `getcwd` always returns an absolute path
- every process in a session inherits its id on `spawn`; cross-session process control and file
  access are denied (pid 1 is the supervisor and can see all of them)
- `/svc/<name>/session` puts a service in a session; the boot shell is in `sys`
- `/proc/<pid>/exec` (also `cmd`) is the command used to spawn the process;
  `session` and `user` expose its identity. `restart <pid>` ends and respawns it

## progress so far

- capability constants, `SYS_CAPS`, session syscalls, and the `spawn` caps/session arguments in the ABI
- kernel stores `caps` and `session_id` per task, bootstraps pid 1 with `CAP_ALL`, and inherits on spawn
- enforcement for `mount`/`umount`, `power`, cross-process `intr`/proc ctl, and raw device opens
- session-owned home trees, `~` expansion, and `/proc/<pid>/{exec,cmd,session,user}`
- `caps`, `login` and `restart` utils; komienzo service and session declarations

## what's missing

- **`/run/svc/ctl` is not authenticated or protected.** Any process that can open it
  can ask pid 1 to power off or reboot, start/stop/enable/disable services, or start a
  named session. This bypasses the intended `CAP_POWER` boundary because pid 1 performs
  the request on the caller's behalf. This is not fixed in this change; the control
  protocol needs an authenticated caller/authorization design.
- **Session profile files are writable by any process.** File modes are metadata only,
  so a process can change `/etc/session/<name>/caps` to `all` before that session is
  created, then request `login <name>` and obtain a shell with init's full capability
  set. This is not fixed in this change; it depends on an enforced ownership/permission
  model or a protected profile store.
- no file permission enforcement and no uid/gid/chmod/chown
- no object capabilities / handle-based authority; most of the global path namespace is still ambient
- no authentication: `login` selects a profile, it does not verify a person
