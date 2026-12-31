# changelog

> brief history of changes.

## a4.3 [31/XII/2026]

### arranke

- `make esp` builds the FAT boot image, which `mkiso.sh` now uses too

### metarepo

- arranke (`arranke/`) boots UEFI, picked with `BOOT_DIR` in `config.mk`
- BIOS still boots with limine

## a4.2 [26/XII/2026] (retucio (w/ help of AI))

### nukleo

- arch abstraction layer: x86_64 code lives in `src/arch/x86_64/`
- Limine support is shared and opt-in (`BOOT_PROTO`), PCI config access is per arch
- device tree parser, for archs that need one
- license header and a short description in source and build files
- fixed an off-by-one in `boot_get_memmap_entry()`
- fixed `CC`/`LD` defaults being ignored, which broke the Windows build
- stronger DMA barriers in the AHCI and xHCI drivers
- added license header to all files

### metarepo

- `gen-abi.sh` adds the license header to the kernel's `abi.h`

## a4.1 [25/XII/2026] (retucio)

- components are picked in `config.mk`

### utils

- `lsusb`: lists USB devices

### nukleo

- USB layer (`bus/usb`), with the xHCI, mass storage and keyboard drivers split apart
- `/info/stats/usb`
- `/info/specs/console_columns`
- made lack of serial (`COM1`) not panic anymore
- fixed scrolling lag, caused by the framebuffer calling `memmove` on video mem, one byte at a time

### kristalera

- virtual canvas

## a4.0 [25/XII/2026] (retucio)

### nukleo

- e1000 driver, ARP, IPv4 and ICMP echo
- `/net/icmp`, see `docs/network.md`
- fixed a boot panic on machines with an xHCI controller
- USB keyboards (boot protocol, plugged straight into a root port)

### ABI

- `KIcmp`, `ICMP_ECHO`, `ICMP_ECHO_REPLY`, `NET_ICMP_PATH`

### utils

- `ping`: pings

## a3.7 [24/XII/2026] (retucio)

### nukleo

- `*at` syscalls: `mkdirat`, `unlinkat`, `rmdirat`, `renameat`, `fstatat`, reusing the
  VFS permission checks of their global counterparts

### ABI

- `SYS_MKDIRAT`, `SYS_UNLINKAT`, `SYS_RMDIRAT`, `SYS_RENAMEAT`, `SYS_FSTATAT`

### kapa

- wrappers for the `*at` syscalls

### komienzo

- `/svc/<name>/confine`: start a service confined with `SPAWNX_CONFINED` and handed-down
  directory handles

### koncha

- commands and pipeline stages get only stdio via `spawnx`

### utils

- `tree` walks with `kopenat` instead of `chdir`, and has a `.kinfo` description
- renamed `iinfo` -> `inoinfo`, `info` -> `sysinfo`, `prox` -> `lsproc`

### metarepo

- synced docs

## a3.6 [23/XII/2026] (retucio)

### nukleo

- pipe, TTY, keyboard and mouse reads now sleep on wait queues instead of polling
- vfs protection

### koncha

- `.kinfo` section handling by `help`

### ABI

- `SYS_SPAWNX` syscall
- `SYS_OPENAT` syscall
- `CAP_SVC` capability

### utils

- `tree`: recursively list a directory's contents
- made every util have `.kinfo` section with a description, and `help` just lists them
  along with their description

## a3.5 [22/XII/2026] (retucio)

- first glance at capabilities! unlike Unix permissions, these work by having direct restrictions on
things they can/can't do. for example, a process with CAP_PROC will be able to handle other processes
- sessions too, with no auth for now, see [security.md](docs/security.md)

### nukleo

- new `SYS_CAPS` (nr 35) and `SYS_SESSION` (nr 36); `CAP_DEV` gates every raw device open, reads included
- sessions: per-task session id, private `/usr/<name>` homes with `~` (absolute `cwd`)
- `spawn` takes a session id (0 inherits; only pid 1 may switch); `/proc/<pid>/{exec,cmd,session,user}`
- `/info/{specs,stats}` with `uptime`, `mem_free_bytes`, `mem_total_bytes`, `cpu`, `version`, `mounts`, ...
- cpuid

### koncha

- new two-line prompt: session user and working directory, followed by a status-coloured prompt arrow
- successful commands no longer print `exit code N`

### utils

- `wr -n <bytes>` limits the total number of bytes written, including its trailing newline
- `calc`: does exactly what you think it does (int-only math until SSE).
- `caps`: read or drop capabilities.
- `info`: fastfetch-like utility to display system information.
- `login`: switch session. no auth yet.
- `prox`: list processes.
- `restart`: murder and respawn a process.
- `tail`: show last n lines of a file.
- `inf` -> `iinfo` (inode info).

### kapa

- `kcaps()` and `ksession_*()` wrappers (`kspawn` takes a session id)

### komienzo

- services may declare caps in `/svc/<name>/caps` and a session in `/svc/<name>/session` (shipped services do)
- session profiles in `/etc/session/<name>/{caps,exec}`; boot shell runs in `sys`
- can only run as PID 1 now

## a3.4 [20/XII/2026] (retucio)

### nukleo

- `power` syscall (pid 1 only): sync, then poweroff (acpi s5, emulator ports) or reboot (acpi reset, 8042)

### komienzo

- clean shutdown: ends processes, unmounts disks, syncs, then powers off or reboots

### utils

- new utils: `off` and `rbt` (poweroff and reboot, through init)

### kapa

- shutdown syscall wrapper

## a3.3 [20/XII/2026] (retucio)

### nukleo

- `/data/rand` is seeded from the TSC and locked (splitmix64)
- cpu: nx setup moved out of syscall init
- `intr`: non-fatal interrupt via `SYS_INTR`; ctrl+esc interrupts the shell's current command

### ABI

- syscalls use `int 0x80` 
- `rsi` = number
- `rax rbx rcx rdx r8 r9` = args
- `rdi` = return

### koncha

- started using kapa's `kprintf`
- arrow and other escape sequences are parsed generically
- `/dev/console` moved to `/io/console`

### kapa

- removed `kprint`
- new printf-style formatting API (`kprintf`, ...)

### komienzo

- started using kapa's `kprintf`

### utils

- new utils: `svc`, `kill`, etc.
- renamed utils: `cat` -> `rd`, `echo` -> `say`, ...
- made utils report success too (see DESIGN.md)
- started using kapa's `kprintf`
- `spc` reads `/info/mounts`

### metarepo

- `make run` no longer passes `-no-shutdown` to qemu, so `off` closes the window
- moved nukleo `docs/` to the metarepo
- moved `CHANGELOG.md` to the metarepo
- `DESIGN.md`

## a3.2 [19/XII/2026] (retucio)

- split initrd binaries into `/bin/sys` and `/bin/usr`
- renamed binaries: `kinit`, `ksh`, `kwm`
- `kinit` supervises services from `/svc`, with state in `/run/svc`
- abi: `FAULT_MTH`, `FAULT_END`, `CTL_END`, input-event structs
- added `BUILDING.md`, root `docs/`, `.profile`
- moved kernel docs from `nukleo/` into the metarepo
- `cleanreleases` also removes root isos
- renamed `cat` to `rd`; added `wr <file> [--append / -a] [text...]`
- log file moved to `/io/log`

## a3.1 [18/XII/2026] (retucio)

- `pipe` syscall
- `procfs` (processes) and `infofs` (kernel live stats)
- split `fs` into `virt` (vfs), `pseudo` (pseudo-filesystems) and `disk` (fat32, ext2)

## a3.0 [16/XII/2026] (retucio (w/ help of AI))

- expanded the ABI:
  - new syscalls:
      - `seek`, `dup`, `mount`, `umount`, `readdir`, `mkdir`, `unlink`, `rmdir`,
      `rename`, `chdir`, `getcwd`, `truncate`, `sync`, `fsinfo`
  - new error codes:
    - `NOENT`, `EXIST`, `NOTDIR`, `NOTEMPTY`, `BUSY`, `NOSPC`, `XDEV`
- PS/2 mouse drivers.
- added filesystem/device backends under `src/fs/`: `memfs` (root/tmp/initrd
  backing), `devfs` (`/dev/console`, `/dev/log`, `/dev/null`, `/dev/zero`, and
  generated `/dev/pci`, `/dev/blocks`, `/dev/mounts`), `initrd` (ustar loader),
- NEW `ext2` & `fat32` DRIVERS!
- added block/storage stack: block device core with partition scan
  (MBR/GPT), buffer cache (`bcache`), PCI bus support, and storage drivers for
  ATA/IDE, AHCI, and xHCI/USB mass storage; block devices are published as
  `/dev/<name>` nodes.
- made include guards be prefixed with an underscore
- and prolly more lmao, i always forget to document what i do

## a2.0 [13/XII/2026] (retucio (w/ help of AI))

lots of stuff:

- replaced the Linux-derived syscall numbers and `errno` names with kebax's
  own ABI, defined once in the metarepo's `abi/abi.def`; `make abi` generates
  the kernel header, the user header and the NASM include
- errors are now positive `ERR_*` names (a handler returns `ERR_BADF`, never
  `-EBADF`); wait status is `>= 0` for an exit code and `< 0` for `-FAULT_*`
- dropped the Linux compatibility handlers (`writev`, `access`, `getcwd`,
  `readlink`, `brk`, `mprotect`, `munmap`, `ioctl`, `uname`, uid/gid stubs,
  `set_tid_address`, `arch_prctl`, `nanosleep`, `clock_gettime`, `fstat`,
  `mmap`, `open`, `exit_group`, `wait4`)
- added independent syscalls: `open(path,len,flags)`, `stat`, `map`, `spawn`,
  `wait`, `getpid`, `yield`, `sleep(ns)`, `time(clock)`, `tls(base)`
- `make check-abi` rejects stale generated headers, raw syscall numbers in C,
  and private `SYS_*`/`ERR_*` defines in assembly
- fixed `write_user_bytes` adding the page offset twice, so the initial
  `argc`/`argv` frame actually lands on the process stack
- made PMM allocation/free safe against preemption
- reorganized the source tree: `sched.*` moved to `task/`, `panic.*` to
  `panic/`, `time.*` to `time/`, so only `main.c` remains at the `src/` root
- `spawn(path,len,argv,argc)`: the kernel now copies an argv vector onto the
  new process stack (`SPAWN_MAX_ARGS` / `SPAWN_MAX_ARG_BYTES`); `crt0` passes
  `argc`/`argv` to `main`, so user programs can take arguments
- `map()` checks the whole request against the user address range before
  allocating and rolls back pages on a partial failure; a huge `len` can no
  longer exhaust the PMM
- syscall handlers validate the raw fd register against the fd table range
  before narrowing it, so a value like `0x1_0000_0001` no longer aliases fd 1
- pid allocation skips 0 and live pids and survives `next_pid` wrapping,
  instead of leaving a used table slot with pid 0
- fixed stale include guards after the source reorganization and removed
  profanity from comments
- `koncha` drops its builtins (except `exit`) and runs every command from
  `/bin`; `resolve()` reports an over-long path instead of silently truncating
- new utility programs: `echo`, `cat`, `help`, `clr`, plus the existing
  `true`/`false`/`hello`/`uptime`/`pid`/`sleep`

## a1.9 [12/XII/2026] (retucio (w/ help of AI))

- removed `src/core/` and moved all kernel subsystems to `src/`
- added console TTY line input buffering (`tty_init` / `tty_read`), with basic line editing + wakeup for user reads
- extended Linux x86_64 syscalls (minimal): `read`, `open`, `close`, `fstat`, `writev`, `access`, `getcwd`, `readlink` (stub), `brk` (basic), `mmap` (anonymous/private), `mprotect`/`munmap` (stubs), `ioctl` (-`ENOTTY` stub), `uname`, `arch_prctl` (`FS_BASE`), `getuid`/`getgid`/`geteuid`/`getegid`, `set_tid_address`
- wired per-task file descriptors (fd table) with stdio (0/1/2) on `/dev/console`; read/write now go through VFS fds
- added minimal in-memory VFS (/dev/console, /dev/null, /bin) and ustar initrd loading from boot modules
- set up a minimal ring 3 user stack (argc, argv[0], envp=NULL, empty auxv terminator) and added task fields for userspace bring-up (fs_base, brk/mmap state, fd table)
- switched scheduler to restore per-task FS_BASE on context switch
- process model: pids (init is pid 1), a process table that keeps zombies until the parent reaps them, orphans adopted by init; the kernel panics if init exits
- new syscalls: `wait4` (Linux 61, `WNOHANG` only) and the kebax-only `spawn` (1000, `SYS_KEBAX_BASE`); `getpid` now returns the pid
- boot-module ELFs are exposed as `/bin/<name>` so init can spawn them; user tasks killed by a CPU fault report a signal-style wait status
- made `pmm_alloc_page`/`pmm_free_page` safe to preempt (idle frees dead address spaces while others allocate)

## a1.8 [12/XII/2026] (retucio (w/ help of AI))

- switched syscalls to match x86_64 Linux
- (kebax metarepo) reworked repo to use git submodules

## a1.7 [11/XII/2026] (retucio)

- ring 3!! & syscall/sysret
- loading Limine modules
- ELF loading
- updated build system to build KERNEL ELF ONLY
- documentation (syscall ABI) (under `docs/`)
- added `.asm-lsp.toml` and `.editorconfig`
- syscalls: SYS_EXIT (0), SYS_WRITE (2), ...
- per-process address spaces

## a1.6 [10/XII/2026] (retucio)

- renamed `kernel/` to `core/`
- kernel threads!
- round-robin scheduler driven by the timer
- made `kmalloc()`/`kfree()` safe to preempt

## a1.5 [09/XII/2026] (retucio)

- kernel heap! `kmalloc()`, `kfree()`
- made `types.h` depend on compiler macros only, so it's fully freestanding
- made `main.c` not aware of key handling

## a1.4 [08/XII/2026] (retucio)

- memory mapping 
- PMM (physical memory manager)
- VMM (virtual memory manager)

## a1.3 [08/XII/2026] (retucio)

- PS/2 controller and keyboard drivers
- typing on the screen! + navigating with arrow keys
- write colored text with `Esc + [ + <code> + m` (see [colors.h](src/kernel/console/color.h))
- added proper build instructions

## a1.2 [07/XII/2026] (retucio)

- started shipping sha256sums and signed files
- PIT (programmable interval timer) drivers & `time` utils (for uptime)
- fixed Windows Makefile
- fixed kernel panic when booting with UEFI (caused by APIC)

## a1.1 [06/XII/2026] (retucio)

- early APIC MMIO mapping support (HHDM page-table mapping with uncached attributes)
- Limine memory-map request and a temporary early physical-page allocator for page tables

## a1.0 [06/XII/2026] (retucio)

> big release!

### phase 1 stuff
- FRAMEBUFFER DRIVERS!
  - rendering text and individual colored pixels
- hello world now on the screen!
- framebuffer console, with a cursor and all!
- Windows Makefile support (not tested (but made by Claude (mostly)))

### phase 2 stuff
- GDT (global descriptor table)
- TSS (task state segment)
- IDT (interrupt descriptor table)
- ISR (interrupt service routines)

### misc stuff
- colored text support via ANSI codes
- made the kernel panic have a blue banner
- organized the codebase a little

:D

## a0.2 [05/XII/2026] (retucio)

- added `console` as a layer to avoid calling serial directly in `kprintf`, so when
  a new output method is added, only one place has to change
- improved `kprintf` too
- kernel panicking

## a0.1 [05/XII/2026] (retucio)

- `types.h` with shortened type aliases
- x86_64 I/O drivers
- serial drivers
- "hello, world!" (in serial)
- `memmove` and `memcmp`
- `kprintf` and `ksprintf` for formatting

## initial commit [05/XII/2026] (retucio)

- layout skeleton
- booting with limine
- essential memory/string functions
