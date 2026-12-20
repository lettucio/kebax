# spec

> how the pieces fit together

## components

| path | role | binary |
|------|------|--------|
| `nukleo/` | kernel | `kebax.elf` |
| `kapa/` | freestanding runtime + syscall wrappers | `libkapa.a` |
| `komienzo/` | pid 1, service supervisor | `kinit.elf` |
| `koncha/` | shell | `ksh.elf` |
| `kristalera/` | gui (wip) | `kwm.elf` |
| `utils/` | single-purpose programs | `/bin/sys/*` |

## boot

limine loads the kernel and an initrd tarball. the kernel mounts pseudo
filesystems, exposes boot modules through the vfs, starts pid 1 (`kinit`), and
kinit loads `/svc/<name>` declarations and starts services with `boot=yes`.

## rules

see [DESIGN.md](../DESIGN.md).

## services

    /svc/<name>/exec     command line to spawn
    /svc/<name>/boot     yes|no: start at boot
    /svc/<name>/restart  no|always|on-fail

state lives in `/run/svc/status`; commands go to `/run/svc/ctl` and replies to
`/run/svc/ack`.
