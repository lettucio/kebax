# kebax

> full bootable image

build system (Makefile)

for releases see [releases](https://git.retucio.me/kebax/kebax/releases/latest)

```sh
make              # build + copy the whole release folder
make run          # build + boot on QEMU
make check-abi    # only verify nukleo/kapa syscall agreement
make clean
```

expected checkouts next to this one:

```
kebax/       this repo
nukleo/      kernel
kapa/        userspace runtime
komienzo/    init
koncha/      shell
```
