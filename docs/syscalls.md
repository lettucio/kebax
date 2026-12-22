# syscalls

> kebax abi, not linux-compatible. source of truth: `abi/abi.def`.
> `make abi` regenerates the headers.

## x86_64 registers

syscalls enter through a ring 3 IDT gate on `int 0x80`.

| reg | use |
|-----|-----|
| `rsi` | syscall number (preserved) |
| `rax` `rbx` `rcx` `rdx` `r8` `r9` | args 1-6 (preserved) |
| `rdi` | return value |
| `rsp` | user stack; the CPU loads the kernel stack from the TSS |
| `rip`, `rflags` | in the interrupt frame, restored by `iretq` |
| `r10`, `r11` | scratch |

return `>= 0` on success, or a negative `ERR_*` on failure. unknown numbers
return `ERR_NOSYS`.

## table

| nr | name | args | returns |
|----|------|------|---------|
| 0 | `exit` | `(code)` | no return |
| 1 | `read` | `(fd, buf, count)` | bytes |
| 2 | `write` | `(fd, buf, count)` | bytes |
| 3 | `open` | `(path, len, flags)` | fd |
| 4 | `close` | `(fd)` | `0` |
| 5 | `stat` | `(fd, &KStat)` | `0` |
| 6 | `seek` | `(fd, offset, whence)` | new offset |
| 7 | `dup` | `(fd, newfd)` | fd |
| 8 | `pipe` | `(fds[2])` | `0` |
| 9 | `ctl` | reserved | `ERR_NOSYS` |
| 10 | `map` | `(len)` | address |
| 11 | `unmap` | reserved | `ERR_NOSYS` |
| 12 | `protect` | reserved | `ERR_NOSYS` |
| 13 | `spawn` | `(path, len, argv, argc, caps, session)` | child pid |
| 14 | `wait` | `(pid, &status, flags)` | pid / `0` |
| 15 | `getpid` | `()` | pid |
| 16 | `yield` | `()` | `0` |
| 17 | `sleep` | `(ns)` | `0` |
| 18 | `time` | `(clock)` | ns |
| 19 | `tls` | `(base)` | `0` |
| 20 | `mount` | `(src, len, dst, len, flags)` | `0` |
| 21 | `bind` | reserved | `ERR_NOSYS` |
| 22 | `umount` | `(target, len)` | `0` |
| 23 | `readdir` | `(fd, &KDirent, max)` | entries / `0` |
| 24 | `mkdir` | `(path, len)` | `0` |
| 25 | `unlink` | `(path, len)` | `0` |
| 26 | `rmdir` | `(path, len)` | `0` |
| 27 | `rename` | `(old, len, new, len)` | `0` |
| 28 | `chdir` | `(path, len)` | `0` |
| 29 | `getcwd` | `(buf, size)` | length |
| 30 | `truncate` | `(fd, size)` | `0` |
| 31 | `sync` | `()` | `0` |
| 32 | `fsinfo` | `(path, len, &KFsInfo)` | `0` |
| 33 | `intr` | `(pid, op)` | `0` |
| 34 | `power` | `(op)` | only returns on error |
| 35 | `caps` | `(op, arg)` | capability mask |
| 36 | `session` | `(op, name, len, caps)` | session id |

## notes

- paths are `(pointer, length)` with no embedded nul; relative paths use cwd
- `open` flags: `OPEN_WRITE CREATE TRUNC APPEND EXCL DIRECTORY`
- `open` of a raw device (block disk or `/io` hardware node) needs `CAP_DEV`, for reads too
- `spawn` caps: `0` inherits, `(u64)-1` means none, otherwise the parent's bits are intersected;
  `session` `0` inherits, another id is only accepted from pid 1 and capped by that session's profile
- `caps`: `CAPS_GET` returns the mask, `CAPS_DROP` keeps only the bits in `arg`; see [security.md](security.md)
- `session`: `SESSION_GET` returns the current id, `SESSION_FIND` looks one up by name,
  `SESSION_START` creates one and its home (pid 1 only); see [security.md](security.md)
- `/proc/<pid>/exec` (or `cmd`) is the spawn command; `session` and `user` are the ids
- `wait`: status `>= 0` is an exit code, `< 0` is `-FAULT_*`
- `WAIT_NOHANG` returns `0` when no child has exited
- `/proc/<pid>/ctl` accepts `CTL_END` (`"end"`); `stop` and `cont` are reserved
- `intr`: `INTR_SEND` makes a blocked syscall in `pid` return `ERR_INTR` without killing it;
  `INTR_ARM` sets the ctrl+esc targets (`pid 0` clears them). koncha arms its current child,
  including every pipeline stage
- `power`: `POWER_OFF` or `POWER_REBOOT`. syncs every filesystem, then switches the machine off (acpi s5,
  with the qemu, bochs and virtualbox ports as fallback) or resets it (acpi reset register, the keyboard
  controller, then a triple fault). only pid 1 may call it, anyone else gets `ERR_PERM`
- an empty write to `/io/fb/present` presents the whole framebuffer
- fds 0-2 are stdio, backed by `/io/console`; devices live under `/dev`, streams under `/data`, kernel
  info under `/info`, virtual i/o under `/io`

## adding a syscall

1. edit `abi/abi.def`
2. run `make abi`
3. add a handler in `nukleo/src/syscall/syscall.c`
4. add a wrapper in `kapa`
5. run `make check-abi`
