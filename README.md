# kebax

> full bootable image

integration repo (metarepo) for KEBAX: it builds the kernel and the
userspace, packages everything into a bootable ISO, and runs it.

see [releases](https://git.retucio.me/kebax/kebax/releases/) for, well, releases

```sh
make               # build everything + produce the release folder
make submodules    # fetch the component submodules (after a plain clone)
make iso           # build everything + produce ./kebax-<version>.iso
make run           # build + boot on QEMU (BIOS)
make run-uefi      # build + boot on QEMU (UEFI)
make debug         # boot paused, waiting for GDB on port 10601
make abi           # regenerate the ABI headers from abi/abi.def
make check-abi     # verify the generated headers are fresh and no raw numbers are used
make clean         # remove component build dirs and the local ISO
make distclean     # also remove the downloaded Limine
make cleanreleases # remove release-<version> folders
make verifyrelease # verify the checksum + signature of a release folder
```

## the ABI

`abi/abi.def` is the single source of truth for syscall numbers, error codes,
shared constants and shared structs. `make abi` generates the kernel header,
the user header and the NASM include from it; `make check-abi` fails if they
are stale or if anything spells out a raw syscall number. see
[`nukleo/docs/syscalls.md`](nukleo/docs/syscalls.md) for the full ABI.

## disks and filesystems

nukleo has IDE, AHCI and USB mass storage drivers, MBR/GPT partitions, ext2 and
FAT32 (both read/write). try it:

```sh
make disk                        # a 64 MiB ext2 image in build/disk.img
make run DISK=build/disk.img     # shows up as /dev/hd0 and is mounted on /mnt
```

see [`nukleo/docs/storage.md`](nukleo/docs/storage.md).

## submodules

the components are git submodules pinned to a commit each:

```
nukleo/      kernel
kapa/        userspace runtime
komienzo/    init
koncha/      shell
utils/       binaries
```

clone with them:

```sh
git clone --recurse-submodules https://git.retucio.me/kebax/kebax.git
```

already cloned without them? you're a dumbass. initialize:

```sh
git submodule update --init --recursive   # or: make submodules
```

each component is built by its own Makefile; `make` here only orchestrates
them and owns everything that belongs to the whole image (ISO, run targets,
Limine, releases).
