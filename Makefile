# ===============================================================
# kebax
# integration repo / metarepo
#
# combines the independent components (git submodules) into one bootable image:
#   nukleo/      kernel
#   kapa/        userspace runtime
#   komienzo/    init (kinit)
#   koncha/      shell (ksh)
#   kristalera/  gui (kwm)
#   utils/       util binaries
#
# ===============================================================

# ===== LAYOUT =====

NUKLEO   := $(CURDIR)/nukleo
KAPA     := $(CURDIR)/kapa
KOMIENZO := $(CURDIR)/komienzo
KONCHA   := $(CURDIR)/koncha
UTILS    := $(CURDIR)/utils
KRISTALERA := $(CURDIR)/kristalera

BUILD_DIR  := build
ISO_DIR    := $(BUILD_DIR)/iso
LIMINE_DIR := $(CURDIR)/limine

# artifacts produced by the component repos
KERNEL    := $(NUKLEO)/build/kebax.elf
INIT_ELF  := $(KOMIENZO)/build/kinit.elf
SHELL_ELF := $(KONCHA)/build/ksh.elf
GUI_ELF   := $(KRISTALERA)/build/kwm.elf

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
        kernel kapa komienzo koncha utils kristalera check-abi clean distclean

# ===== SUBMODULES =====

submodules:
	git submodule update --init --recursive

check-submodules:
	@test -f $(NUKLEO)/Makefile && test -f $(KAPA)/Makefile && \
		test -f $(KOMIENZO)/Makefile && test -f $(KONCHA)/Makefile || \
		{ echo "error: submodules are not initialized; run 'make submodules'"; exit 1; }

# ===== COMPONENTS =====

all: release

kernel: | check-submodules
	$(MAKE) -C $(NUKLEO) PLATFORM=$(PLATFORM) VERSION=$(VERSION)

kapa: | check-submodules
	$(MAKE) -C $(KAPA) PLATFORM=$(PLATFORM)

komienzo: kapa | check-submodules
	$(MAKE) -C $(KOMIENZO) KAPA=$(KAPA) PLATFORM=$(PLATFORM)

koncha: kapa | check-submodules
	$(MAKE) -C $(KONCHA) KAPA=$(KAPA) PLATFORM=$(PLATFORM)

utils: kapa | check-submodules
	$(MAKE) -C $(UTILS) KAPA=$(KAPA) PLATFORM=$(PLATFORM)

kristalera: kapa | check-submodules
	$(MAKE) -C $(KRISTALERA) KAPA=$(KAPA) PLATFORM=$(PLATFORM)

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

INITRD_DIR := initrd
UTIL_PROGS := $(shell $(MAKE) -s -C $(UTILS) PLATFORM=$(PLATFORM) list-progs)
$(BUILD_DIR)/initrd.tar: koncha komienzo utils kristalera $(shell find $(INITRD_DIR) -type f 2>/dev/null)
	@mkdir -p $(BUILD_DIR) $(INITRD_DIR)/bin/sys $(INITRD_DIR)/bin/usr \
		$(INITRD_DIR)/conf $(INITRD_DIR)/etc/session/demo \
		$(INITRD_DIR)/etc/session/sys $(INITRD_DIR)/svc/koncha \
		$(INITRD_DIR)/svc/kristalera $(INITRD_DIR)/sys
	@find $(INITRD_DIR)/bin -type f -exec rm -f {} +

	# binaries
	cp $(SHELL_ELF) $(INITRD_DIR)/bin/sys/ksh  # koncha (shell)
	cp $(GUI_ELF) $(INITRD_DIR)/bin/sys/kwm    # kristalera ("WM")
	@for prog in $(UTIL_PROGS); do \
		cp "$(UTILS)/build/$$prog.elf" "$(INITRD_DIR)/bin/sys/$$prog"; \
	done

	# motd (hello message)
	@printf 'welcome to kebax!! :D\n\nsee available commands with `help`\n' \
		> $(INITRD_DIR)/etc/motd

	# fstab (mounting instructions)
	@printf '# <source> <target> [ro]\n# komienzo mounts these at boot; a missing disk is skipped\n/dev/hd0 /mnt\n' \
		> $(INITRD_DIR)/sys/fstab

	# services: koncha
	@printf '/bin/sys/ksh\n' > $(INITRD_DIR)/svc/koncha/exec
	@printf 'yes\n' > $(INITRD_DIR)/svc/koncha/boot
	@printf 'always\n' > $(INITRD_DIR)/svc/koncha/restart
	@printf 'mount,dev,proc,svc\n' > $(INITRD_DIR)/svc/koncha/caps
	@printf 'sys\n' > $(INITRD_DIR)/svc/koncha/session

	# services: kristalera
	@printf '/bin/sys/kwm\n' > $(INITRD_DIR)/svc/kristalera/exec
	@printf 'yes\n' > $(INITRD_DIR)/svc/kristalera/boot
	@printf 'on-fail\n' > $(INITRD_DIR)/svc/kristalera/restart
	@printf 'dev\n' > $(INITRD_DIR)/svc/kristalera/caps

	# sessions: demo
	@printf '/bin/sys/ksh\n' > $(INITRD_DIR)/etc/session/demo/exec
	@printf 'mount,dev,proc\n' > $(INITRD_DIR)/etc/session/demo/caps

	# sessions: sys
	@printf '/bin/sys/ksh\n' > $(INITRD_DIR)/etc/session/sys/exec
	@printf 'mount,dev,proc,svc\n' > $(INITRD_DIR)/etc/session/sys/caps

	# create initrd
	tar --format=ustar -C $(INITRD_DIR) -cf $@ bin conf etc svc sys

$(ISO): check-abi kernel komienzo koncha utils kristalera $(BUILD_DIR)/initrd.tar limine.conf | $(LIMINE_TOOL)
	@test -f "$(INIT_ELF)"  || { echo "error: $(INIT_ELF) not found"; exit 1; }
	@test -f "$(SHELL_ELF)" || { echo "error: $(SHELL_ELF) not found"; exit 1; }
	rm -rf $(ISO_DIR)
	mkdir -p $(ISO_DIR)/boot/limine $(ISO_DIR)/EFI/BOOT
	cp $(KERNEL) $(ISO_DIR)/boot/kebax.elf
	cp $(INIT_ELF) $(ISO_DIR)/boot/kinit.elf
	cp $(SHELL_ELF) $(ISO_DIR)/boot/ksh.elf
	cp $(BUILD_DIR)/initrd.tar $(ISO_DIR)/boot/initrd.tar
	cp limine.conf $(ISO_DIR)/boot/limine/
	@if [ -n "$(CMDLINE)" ]; then printf '    cmdline: %s\n' '$(CMDLINE)' >> $(ISO_DIR)/boot/limine/limine.conf; fi
	cp $(LIMINE_DIR)/limine-bios.sys $(LIMINE_DIR)/limine-bios-cd.bin \
		$(LIMINE_DIR)/limine-uefi-cd.bin $(ISO_DIR)/boot/limine/
	cp $(LIMINE_DIR)/BOOTX64.EFI $(ISO_DIR)/EFI/BOOT/
	xorriso -as mkisofs -R -r -J \
		-b boot/limine/limine-bios-cd.bin -no-emul-boot -boot-load-size 4 -boot-info-table \
		-hfsplus -apm-block-size 2048 \
		--efi-boot boot/limine/limine-uefi-cd.bin -efi-boot-part --efi-boot-image \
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
	$(MAKE) -C $(KOMIENZO) clean
	$(MAKE) -C $(KONCHA) clean
	$(MAKE) -C $(UTILS) clean
	$(MAKE) -C $(KRISTALERA) clean
	$(MAKE) -C $(NUKLEO) PLATFORM=$(PLATFORM) clean
	rm -rf $(BUILD_DIR) $(CURDIR)/kebax*.iso

distclean: clean
	rm -rf $(LIMINE_DIR)
