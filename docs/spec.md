# spec

> how the pieces fit together

## components

| path | role | binary |
|------|------|--------|
| `arranke/` | arranke, UEFI boot loader | `BOOTX64.EFI` |
| `nukleo/` | kernel | `kebax.elf` |
| `kapa/` | freestanding runtime + syscall wrappers | `libkapa.a` |
| `komienzo/` | pid 1, service supervisor | `kinit.elf` |
| `koncha/` | shell | `ksh.elf` |
| `kristalera/` | gui (wip) | `kwm.elf` |
| `utils/` | single-purpose programs | `/bin/sys/*` |

## boot

a boot loader loads the kernel and an initrd tarball, using the limine boot
protocol and `limine.conf`. on UEFI that is arranke (`arranke/`), on BIOS it is
limine. the kernel mounts pseudo
filesystems, exposes boot modules through the vfs, starts pid 1 (`kinit`), and
kinit loads `/svc/<name>` declarations and starts services whose `/svc/<name>/boot`
is `yes`. services with a `/svc/<name>/session` file run in that named session,
with a private home under `/usr/<name>`. services with a `/svc/<name>/confine`
file run confined with handed-down directory handles. `login <name>` starts a
session shell from `/etc/session/<name>/{caps,exec}`.

## boot loader

`BOOT_DIR` in `config.mk` picks the UEFI loader. a replacement needs:

- `make PLATFORM=<platform>` to build `build/$(BOOT_BIN)`
- `make esp ROOT=<dir> IMG=<file>` to build a FAT EFI image holding itself and
  everything in `<dir>`
- `make clean`
- to boot the files described by `boot/limine/limine.conf` with the limine
  protocol (base revision 6)

## shutdown

`off` and `rbt` write `off` or `reboot` to `/run/svc/ctl`. komienzo then:

1. stops restarting services
2. asks every process to end (`/proc/<pid>/ctl`), waiting up to 3 seconds
3. unmounts every block device, the last mount first
4. calls `sync`, then `power` (only pid 1 may)

unmounting is what marks an ext2 disk as clean again. killing the emulator
leaves it dirty.

## rules

see [DESIGN.md](../DESIGN.md).

## services

    /svc/<name>/exec     command line to spawn
    /svc/<name>/boot     yes|no: start at boot
    /svc/<name>/restart  no|always|on-fail
    /svc/<name>/caps     all|none|cap names (optional; missing means inherit)
    /svc/<name>/session  session name (optional; missing means no session)
    /svc/<name>/confine  "path [ro|rw]" lines (optional; confined service handles)

state lives in `/run/svc/status`; commands go to `/run/svc/ctl` and replies to
`/run/svc/ack`. `login <name>` is also handled there.

## sessions

    /etc/session/<name>/caps   all|none|cap names for new sessions
    /etc/session/<name>/exec   program started by `login` (default: /bin/sys/ksh)
    /usr/<name>/               private home, with ~ shorthand

shipped profiles are `sys` (the boot shell) and `demo`. session homes contain
`Desktop`, `Pictures`, `Downloads`, `Documents`, `Videos`, `Music`, `Config`
and `Projects`. see [security.md](security.md).
