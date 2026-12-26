# configure components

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
