# configure components

# UEFI boot loader. leave BOOT_DIR empty to use limine for UEFI too.
# BIOS always boots with limine.
# must build build/$(BOOT_BIN) and have an `esp` target (see docs/spec.md)
BOOT_DIR  ?= arranke
BOOT_BIN  ?= BOOTX64.EFI

# pid 1 (required)
INIT_DIR  ?= komienzo
INIT_BIN  ?= kinit.elf

SHELL_DIR ?= koncha
SHELL_BIN ?= ksh.elf

GUI_DIR   ?= kristalera
GUI_BIN   ?= kwm.elf

# must also have a `list-progs` target
UTILS_DIR ?= utils

# files copied over the generated image
OVERLAY   ?= overlay
