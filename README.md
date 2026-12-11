# kebax

> full bootable image

integration repo (metarepo) for the kebax OS: it builds the kernel and the
userspace, packages everything into a bootable ISO, and runs/releases it.

for releases see [releases](https://git.retucio.me/kebax/kebax/releases/latest)

```sh
make               # build everything + produce the release folder
make iso           # build everything + produce ./kebax-<version>.iso
make run           # build + boot on QEMU (BIOS)
make run-uefi      # build + boot on QEMU (UEFI)
make debug         # boot paused, waiting for GDB on port 10601
make check-abi     # only verify nukleo/kapa syscall agreement
make clean         # remove component build dirs and the local ISO
make distclean     # also remove the downloaded Limine
make cleanreleases # remove release-<version> folders
make verifyrelease # verify the checksum + signature of a release folder
```

## checkouts

expected next to this one:

```
kebax/       this repo (metarepo)
nukleo/      kernel
kapa/        userspace runtime
komienzo/    init
koncha/      shell
```

each component is built by its own Makefile; `make` here only orchestrates
them and owns everything that belongs to the whole image (ISO, run targets,
Limine, releases).
