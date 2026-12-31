# building kebax

## requirements

- gnu make, gcc, nasm, ar, tar, xorriso
- clang, lld and mtools for the UEFI boot loader (not needed with `BOOT_DIR=`)
- git submodules (limine is fetched by `make limine`)
- `qemu-system-x86_64` for `make run`

### for Arch Linux

`sudo pacman -S git make gcc nasm ar tar xorriso qemu-system-x86_64 clang lld mtools`

### for MSYS2 UCRT64 (Windows)

> no disk support, because fsck is not available for MSYS2 (at least not prebuilt).

```sh
pacman -S git make xorriso mingw-w64-ucrt-x86_64-diffutils \
        mingw-w64-ucrt-x86_64-llvm mingw-w64-ucrt-x86_64-clang \
        mingw-w64-ucrt-x86_64-lld mingw-w64-ucrt-x86_64-mtools \
        mingw-w64-ucrt-x86_64-nasm mingw-w64-ucrt-x86_64-qemu \
        mingw-w64-ucrt-x86_64-ncurses  # apparently a qemu dep
```
        
## quick start

```sh
make release       # build release folder with checksums
make submodules    # fetch component submodules after a plain clone
make iso           # build ./kebax-<version>.iso
make run           # build and boot in qemu (BIOS)
make run-uefi      # build and boot in qemu (UEFI)
make debug         # boot paused, waiting for gdb on port 10601
make abi           # regenerate abi headers from abi/abi.def
make check-abi     # fail on stale headers or raw syscall numbers
make clean         # remove component build dirs and the local ISO
make distclean     # also remove downloaded limine/
make cleanreleases # remove release folders and root ISOs
make verifyrelease # verify a release folder's checksum and signature
```

`make` alone builds the release folder.

## components

each component has its own makefile:

    make -C arranke                     # BOOTX64.EFI
    make -C nukleo                      # kernel elf
    make -C kapa                        # libkapa.a + crt0.o
    make -C komienzo                    # kinit.elf
    make -C koncha                      # ksh.elf
    make -C kristalera                  # kwm.elf
    make -C utils                       # /bin/sys utilities

use `PLATFORM=windows` with the matching makefiles on windows.

## initrd layout

`make iso` packages `initrd/` as a tarball:

    bin/sys/    utils + kwm + ksh
    bin/usr/    user-installed binaries
    etc/        misc files (motd + sessions)
    svc/        service declarations
    sys/        system files: fstab

the shell searches `/bin/sys`, `/bin/usr` and `/bin`.

## cleaning

    make clean          # component build dirs and the local iso
    make distclean      # also remove downloaded limine
    make cleanreleases  # remove release folders and root isos

## choosing components

`config.mk` picks the boot loader, init, shell, GUI and utils. leave a `_DIR` empty to drop
one, e.g. `make iso GUI_DIR=` boots straight into the shell. 

init is required.

`make iso BOOT_DIR=` drops arranke and lets limine boot UEFI as well as BIOS.

the kernel runs the init binary as pid 1 and assumes nothing else about it. 

the files in `/svc`, `/etc/session` and `/sys/fstab` are komienzo's formats, so a
different init has to read them or ignore them. 

`svc` and `restart` in utils talk to komienzo through `/run/svc`.

the initrd is generated in `build/initrd/`. put your own files in `overlay/`.
