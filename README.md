# kebax

> full bootable image

> this repo is originally hosted on [my own Forgejo instance](https://git.retucio.me/kebax/kebax).
> however, i also have a GitHub mirror under lettucio/kebax for public contributions (though apparently
> no one gives enough fucks to contribute)


integration repo (metarepo). it builds the kernel and userspace, packages them
into a bootable iso, and runs it.

see [releases](https://git.retucio.me/kebax/kebax/releases/) for, well, releases.

```sh
make release       # build release folder with checksums
make submodules    # fetch component submodules after a plain clone
make iso           # build ./kebax-<version>.iso
make run           # build and boot in qemu (bios, limine)
make run-uefi      # build and boot in qemu (uefi, arranke)
make debug         # boot paused, waiting for gdb on port 10601
make abi           # regenerate abi headers from abi/abi.def
make check-abi     # fail on stale headers or raw syscall numbers
make clean         # remove component build dirs and the local iso
make distclean     # also remove downloaded limine
make cleanreleases # remove release folders and root isos
make verifyrelease # verify a release folder's checksum and signature
```

## the abi

`abi/abi.def` is the single source of truth for syscall numbers, error codes,
constants and shared structs. `make abi` generates the kernel header, user
header and nasm include. see [`docs/syscalls.md`](docs/syscalls.md).

## disks and filesystems

nukleo has IDE, AHCI and USB mass storage drivers (plus USB keyboards), MBR/GPT partitions, ext2 and
FAT32 (read/write).

```sh
make disk                        # a 64 mib ext2 image in build/disk.img
make run DISK=build/disk.img     # /dev/hd0, mounted on /mnt
```

see [`docs/filesystem.md`](docs/filesystem.md).

## submodules

the components are git submodules pinned to a commit each:

```
arranke/     arranke, the UEFI boot loader (BOOTX64.EFI)
nukleo/      kernel (kebax.elf)
kapa/        userspace runtime (libkapa.a)
komienzo/    init / service supervisor (kinit.elf)
koncha/      shell (ksh.elf)
kristalera/  gui, wip (kwm.elf)
utils/       single-purpose programs (/bin/sys/...)
```

clone with them:

```sh
git clone --recurse-submodules https://git.retucio.me/kebax/kebax.git
```

already cloned without them? you're a dumbass. initialize:

```sh
git submodule update --init --recursive   # or: make submodules
```

each component has its own makefile. `make` here only orchestrates them and
owns the iso, run targets, limine and releases.

## documentation

- [BUILDING.md](BUILDING.md): toolchains and build targets
- [docs/spec.md](docs/spec.md): how the components fit together
- [docs/](docs/): specific documentation (ABI, network, capabilities, fs)
- [CHANGELOG.md](CHANGELOG.md): brief release notes
- [DESIGN.md](DESIGN.md): read before contributing

## contributions

PRs are welcome. read [the design choices](DESIGN.md) first.

## license

all kebax components have the MIT license. see their repos.
