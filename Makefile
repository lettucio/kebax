# ===============================================================
# kebax
# integration repo / metarepo
#
# combines the independent components (git submodules) into one bootable image.
# needed components:
#  - nukleo/ (kernel)
#  - kapa (userspace runtime)
# rest are optional (picked in config.mk):
#  - arranke/ (UEFI boot loader)
#  - komienzo/ (init)
#  - koncha/ (shell)
#  - kristalera/ ("WM")
# ===============================================================

include config.mk

# ===== LAYOUT =====

NUKLEO := $(CURDIR)/nukleo
KAPA   := $(CURDIR)/kapa

ifeq ($(INIT_DIR),)
  $(error INIT_DIR is empty, but the system needs an init. see config.mk)
endif

# the boot loader is not in COMPONENTS: it needs no kapa and is not in the initrd
COMPONENTS := $(strip $(INIT_DIR) $(SHELL_DIR) $(GUI_DIR) $(UTILS_DIR))

BUILD_DIR  := build
ISO_DIR    := $(BUILD_DIR)/iso
LIMINE_DIR := $(CURDIR)/limine

# the UEFI boot image on the ISO
ifeq ($(BOOT_DIR),)
  EFI_IMG := boot/limine/limine-uefi-cd.bin
  EFI_APP := $(LIMINE_DIR)/BOOTX64.EFI
else
  EFI_IMG := boot/efi.img
  EFI_APP := $(BOOT_DIR)/build/$(BOOT_BIN)
endif

# artifacts produced by the component repos
KERNEL    := $(NUKLEO)/build/kebax.elf
INIT_ELF  := $(INIT_DIR)/build/$(INIT_BIN)
SHELL_ELF := $(SHELL_DIR)/build/$(SHELL_BIN)
GUI_ELF   := $(GUI_DIR)/build/$(GUI_BIN)

# where the shell and the GUI end up in the image
SHELL_PATH := /bin/sys/$(basename $(SHELL_BIN))
GUI_PATH   := /bin/sys/$(basename $(GUI_BIN))

# ===== VERSION =====

VERSION := $(strip $(shell cat $(CURDIR)/VERSION.txt 2>/dev/null))

ifeq ($(VERSION),)
  ISO_NAME := kebax.iso
else
  ISO_NAME := kebax-$(VERSION).iso
endif
RELEASE_NAME := release-$(VERSION)
RELEASE_DIR  := $(CURDIR)/$(RELEASE_NAME)

ISO := $(CURDIR)/$(ISO_NAME)
SIG_NAME := $(ISO_NAME).sig

# ===== PLATFORM =====

ifeq ($(OS),Windows_NT)
  PLATFORM ?= windows
else
  PLATFORM ?= linux
endif

ifeq ($(wildcard Makefile.$(PLATFORM)),)
  $(error unknown PLATFORM '$(PLATFORM)': there is no Makefile.$(PLATFORM))
endif

include Makefile.$(PLATFORM)

# ===== RUN =====

QEMU      ?= qemu-system-x86_64
SERIAL    ?= stdio
GDB_PORT  ?= 10601
QEMUFLAGS ?= -m 256M -serial $(SERIAL) -boot order=d

# DISK=path/to/image attaches a raw disk image as the first IDE drive (hd0)
DISK      ?=

# CMDLINE=serial makes the kernel mirror the console to COM1 and read it as a keyboard
CMDLINE   ?=
comma     := ,
DISKFLAGS := $(if $(DISK),-drive file=$(DISK)$(comma)format=raw$(comma)if=ide$(comma)index=1,)

# `make disk` makes a 64 MiB ext2 image (see disk.img) as a scratch drive
DISK_IMG  ?= $(BUILD_DIR)/disk.img


# ===== RELEASE =====

GPG_KEY ?= retucio <erik@retucio.me>
SIGN    ?= 1

CHECK_ABI := $(CURDIR)/scripts/check-abi.sh

.DEFAULT_GOAL := all

.PHONY: all abi iso run run-uefi debug release verifyrelease cleanreleases \
        submodules check-submodules \
        kernel kapa $(BOOT_DIR) $(COMPONENTS) check-abi clean distclean

# ===== SUBMODULES =====

submodules:
	git submodule update --init --recursive

check-submodules:
	@for dir in $(NUKLEO) $(KAPA) $(BOOT_DIR) $(COMPONENTS); do \
		test -f $$dir/Makefile || \
		{ echo "error: no $$dir/Makefile; run 'make submodules' or check config.mk"; exit 1; }; \
	done

# ===== COMPONENTS =====

all: release

kernel: | check-submodules
	$(MAKE) -C $(NUKLEO) PLATFORM=$(PLATFORM) VERSION=$(VERSION)

kapa: | check-submodules
	$(MAKE) -C $(KAPA) PLATFORM=$(PLATFORM)

$(BOOT_DIR): | check-submodules
	$(MAKE) -C $@ PLATFORM=$(PLATFORM)

$(COMPONENTS): kapa | check-submodules
	$(MAKE) -C $@ KAPA=$(KAPA) PLATFORM=$(PLATFORM)

define GEN_ABI
	./scripts/gen-abi.sh $(1) > $(2).tmp || { rm -f $(2).tmp; exit 1; }
	@cmp -s $(2).tmp $(2) || mv $(2).tmp $(2)
	@rm -f $(2).tmp
endef

abi:
	$(call GEN_ABI,kernel,nukleo/src/lib/abi.h)
	$(call GEN_ABI,user,kapa/include/kebax/abi.h)
	$(call GEN_ABI,asm,kapa/include/kebax/abi.inc)

check-abi: abi | check-submodules
	$(CHECK_ABI)

# ===== IMAGE =====

.PHONY: disk
disk:
	@mkdir -p $(BUILD_DIR)
	rm -f $(DISK_IMG)
	truncate -s 64M $(DISK_IMG)
	mkfs.ext2 -q -F -b 1024 -L kebax-data $(DISK_IMG)
	@echo "made $(DISK_IMG): run with  make run DISK=$(DISK_IMG)"


iso: $(ISO)

# put together from scratch every time because of config.mk
STAGE := $(BUILD_DIR)/initrd
UTIL_PROGS = $(if $(UTILS_DIR),$(shell $(MAKE) -s -C $(UTILS_DIR) PLATFORM=$(PLATFORM) list-progs))

$(BUILD_DIR)/initrd.tar: $(COMPONENTS)
	@rm -rf $(STAGE)
	@mkdir -p $(STAGE)/bin/sys $(STAGE)/bin/usr $(STAGE)/conf $(STAGE)/etc \
		$(STAGE)/svc $(STAGE)/sys

	# utils
	@for prog in $(UTIL_PROGS); do \
		cp "$(UTILS_DIR)/build/$$prog.elf" "$(STAGE)/bin/sys/$$prog"; \
	done

	# motd (hello message)
	@printf 'welcome to kebax!! :D\n\nsee available commands with `help`\n' \
		> $(STAGE)/etc/motd

	# fstab (mounting instructions)
	@printf '# <source> <target> [ro]\n# init mounts these at boot; a missing disk is skipped\n/dev/hd0 /mnt\n' \
		> $(STAGE)/sys/fstab

ifneq ($(SHELL_DIR),)
	# shell, its service and the sessions
	cp $(SHELL_ELF) $(STAGE)$(SHELL_PATH)
	@mkdir -p $(STAGE)/svc/shell $(STAGE)/etc/session/demo $(STAGE)/etc/session/sys
	@printf '$(SHELL_PATH)\n' > $(STAGE)/etc/shell
	@printf '$(SHELL_PATH)\n' > $(STAGE)/svc/shell/exec
	@printf 'yes\n' > $(STAGE)/svc/shell/boot
	@printf 'always\n' > $(STAGE)/svc/shell/restart
	@printf 'mount,dev,proc,svc\n' > $(STAGE)/svc/shell/caps
	@printf 'sys\n' > $(STAGE)/svc/shell/session
	@printf '$(SHELL_PATH)\n' > $(STAGE)/etc/session/demo/exec
	@printf 'mount,dev,proc\n' > $(STAGE)/etc/session/demo/caps
	@printf '$(SHELL_PATH)\n' > $(STAGE)/etc/session/sys/exec
	@printf 'mount,dev,proc,svc\n' > $(STAGE)/etc/session/sys/caps
endif

ifneq ($(GUI_DIR),)
	# GUI and its service
	cp $(GUI_ELF) $(STAGE)$(GUI_PATH)
	@mkdir -p $(STAGE)/svc/gui
	@printf '$(GUI_PATH)\n' > $(STAGE)/svc/gui/exec
	@printf 'yes\n' > $(STAGE)/svc/gui/boot
	@printf 'on-fail\n' > $(STAGE)/svc/gui/restart
	@printf 'dev\n' > $(STAGE)/svc/gui/caps
endif

	# your own files
	@if [ -d "$(OVERLAY)" ]; then cp -R $(OVERLAY)/. $(STAGE)/; fi

	# create initrd
	tar --format=ustar -C $(STAGE) -cf $@ $$(ls $(STAGE))

$(ISO): check-abi kernel $(BOOT_DIR) $(COMPONENTS) $(BUILD_DIR)/initrd.tar limine.conf | $(LIMINE_TOOL)
	@test -f "$(INIT_ELF)" || { echo "error: $(INIT_ELF) not found"; exit 1; }
	rm -rf $(ISO_DIR)
	mkdir -p $(ISO_DIR)/boot/limine $(ISO_DIR)/EFI/BOOT
	cp $(KERNEL) $(ISO_DIR)/boot/kebax.elf
	cp $(INIT_ELF) $(ISO_DIR)/boot/init.elf
	cp $(BUILD_DIR)/initrd.tar $(ISO_DIR)/boot/initrd.tar
	cp limine.conf $(ISO_DIR)/boot/limine/
	@if [ -n "$(CMDLINE)" ]; then printf '    cmdline: %s\n' '$(CMDLINE)' >> $(ISO_DIR)/boot/limine/limine.conf; fi
	cp $(LIMINE_DIR)/limine-bios.sys $(LIMINE_DIR)/limine-bios-cd.bin \
		$(LIMINE_DIR)/limine-uefi-cd.bin $(ISO_DIR)/boot/limine/
	cp $(EFI_APP) $(ISO_DIR)/EFI/BOOT/BOOTX64.EFI
ifneq ($(BOOT_DIR),)
	# the loader can only read its own FAT image, so the boot files go in there too
	rm -rf $(BUILD_DIR)/esp
	mkdir -p $(BUILD_DIR)/esp/boot/limine
	cp $(ISO_DIR)/boot/kebax.elf $(ISO_DIR)/boot/init.elf $(ISO_DIR)/boot/initrd.tar \
		$(BUILD_DIR)/esp/boot/
	cp $(ISO_DIR)/boot/limine/limine.conf $(BUILD_DIR)/esp/boot/limine/
	$(MAKE) -C $(BOOT_DIR) PLATFORM=$(PLATFORM) esp \
		ROOT=$(CURDIR)/$(BUILD_DIR)/esp IMG=$(CURDIR)/$(ISO_DIR)/$(EFI_IMG)
endif
	xorriso -as mkisofs -R -r -J \
		-b boot/limine/limine-bios-cd.bin -no-emul-boot -boot-load-size 4 -boot-info-table \
		-hfsplus -apm-block-size 2048 \
		--efi-boot $(EFI_IMG) -efi-boot-part --efi-boot-image \
		--protective-msdos-label $(ISO_DIR) -o $@
	$(LIMINE_TOOL) bios-install $@
	@echo ">> ISO ready: $@"

# limine binaries and such
$(LIMINE_TOOL):
	git clone --depth=1 --branch=v11.x-binary https://github.com/limine-bootloader/limine.git $(LIMINE_DIR)
	$(LIMINE_BUILD)

# ===== RUN =====

run: $(ISO)
	$(QEMU) $(QEMUFLAGS) $(DISKFLAGS) -cdrom $(ISO)

run-uefi: $(ISO)
	@test -f "$(OVMF)" || { echo "UEFI firmware not found at '$(OVMF)'. Set OVMF=path/to/OVMF_CODE.fd"; exit 1; }
	$(QEMU) $(QEMUFLAGS) $(DISKFLAGS) -cdrom $(ISO) -drive if=pflash,format=raw,readonly=on,file="$(OVMF)"

# wait for GDB on :$(GDB_PORT)
debug: $(ISO)
	$(QEMU) $(QEMUFLAGS) -cdrom $(ISO) -gdb tcp::$(GDB_PORT) -S &
	gdb $(KERNEL) -ex 'target remote localhost:$(GDB_PORT)' -ex 'break kmain' -ex 'continue'

# ===== RELEASES =====

release: $(ISO)
	@test -n "$(VERSION)" || { echo "error: VERSION.txt is empty"; exit 1; }
	@rm -rf "$(RELEASE_DIR)"
	@mkdir -p "$(RELEASE_DIR)"
	@echo ">> copying $(ISO_NAME) -> $(RELEASE_DIR)/"
	@cp "$(ISO)" "$(RELEASE_DIR)/$(ISO_NAME)"
	@echo ">> generating checksums"
	@cd "$(RELEASE_DIR)" && \
		sha256sum "$(ISO_NAME)" > sha256sums.txt && \
		b2sum "$(ISO_NAME)" > b2sums.txt
ifeq ($(SIGN),1)
	@echo ">> signing $(ISO_NAME) with $(GPG_KEY)"
	@cd "$(RELEASE_DIR)" && \
		gpg --detach-sign --output "$(SIG_NAME)" "$(ISO_NAME)"
	@echo ">> exporting public key"
	@cd "$(RELEASE_DIR)" && \
		gpg --armor --export "$(GPG_KEY)" > release-key.asc
	@echo ">> verifying signature"
	@cd "$(RELEASE_DIR)" && \
		gpg --verify "$(SIG_NAME)" "$(ISO_NAME)" >/dev/null 2>&1 || \
		{ echo "error: signature verification failed"; exit 1; }
else
	@echo ">> SIGN=0, skipping signature"
endif
	@echo
	@echo ">> release ready in $(RELEASE_DIR)/"
	@ls -lh "$(RELEASE_DIR)"

verifyrelease:
	@test -d "$(RELEASE_DIR)" || { echo "error: no $(RELEASE_NAME)/"; exit 1; }
	@cd "$(RELEASE_DIR)" && \
		gpg --verify "$(SIG_NAME)" "$(ISO_NAME)" && \
		sha256sum -c sha256sums.txt && \
		b2sum -c b2sums.txt
	@echo ">> release $(RELEASE_NAME) verified OK"

cleanreleases:
	rm -rf release-*/
	rm -f kebax-*.iso

# ===== CLEAN =====

clean:
	$(MAKE) -C $(KAPA) PLATFORM=$(PLATFORM) clean
	@for dir in $(BOOT_DIR) $(COMPONENTS); do $(MAKE) -C $$dir PLATFORM=$(PLATFORM) clean || exit 1; done
	$(MAKE) -C $(NUKLEO) PLATFORM=$(PLATFORM) clean
	rm -rf $(BUILD_DIR) $(CURDIR)/kebax*.iso

distclean: clean
	rm -rf $(LIMINE_DIR)
