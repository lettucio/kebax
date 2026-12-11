# ===============================================================
# KEBAX
# integration repo
#
# expects the sibling checkouts:
#   ../nukleo  ../kapa  ../komienzo  ../koncha
# ===============================================================

ROOT := $(abspath $(CURDIR)/..)

KAPA     := $(ROOT)/kapa
KOMIENZO := $(ROOT)/komienzo
KONCHA   := $(ROOT)/koncha
NUKLEO   := $(ROOT)/nukleo

INIT_ELF  := $(KOMIENZO)/build/komienzo.elf
SHELL_ELF := $(KONCHA)/build/koncha.elf

VERSION   := $(shell cat $(NUKLEO)/VERSION.txt 2>/dev/null)
ifeq ($(VERSION),)
	ISO_NAME := kebax.iso
else
	ISO_NAME := kebax-$(VERSION).iso
endif

NUKLEO_ISO := $(NUKLEO)/build/$(ISO_NAME)

RELEASE_NAME  := release-$(VERSION)
NUKLEO_RELEASE := $(NUKLEO)/$(RELEASE_NAME)
RELEASE_DIR   := $(CURDIR)/$(RELEASE_NAME)

CHECK_ABI := $(CURDIR)/scripts/check-abi.sh

.PHONY: all iso release kernel kapa komienzo koncha check-abi run clean

all: release

kapa:
	$(MAKE) -C $(KAPA)

komienzo: kapa
	$(MAKE) -C $(KOMIENZO) KAPA=$(KAPA)

koncha: kapa
	$(MAKE) -C $(KONCHA) KAPA=$(KAPA)

kernel:
	$(MAKE) -C $(NUKLEO)

check-abi:
	$(CHECK_ABI)

iso: check-abi komienzo koncha
	$(MAKE) -C $(NUKLEO) iso INIT_ELF=$(INIT_ELF) SHELL_ELF=$(SHELL_ELF)
	cp $(NUKLEO_ISO) $(CURDIR)/$(ISO_NAME)
	@echo ">> ISO copied to $(CURDIR)/$(ISO_NAME)"

release:
	@if [ ! -d "$(NUKLEO_RELEASE)" ]; then \
		echo ">> $(RELEASE_NAME) not found, building it"; \
		$(MAKE) check-abi komienzo koncha && \
		$(MAKE) -C $(NUKLEO) release INIT_ELF=$(INIT_ELF) SHELL_ELF=$(SHELL_ELF); \
	fi
	@echo ">> copying $(NUKLEO_RELEASE) -> $(RELEASE_DIR)"
	@rm -rf "$(RELEASE_DIR)"
	@cp -r "$(NUKLEO_RELEASE)" "$(RELEASE_DIR)"

run: iso
	$(MAKE) -C $(NUKLEO) run INIT_ELF=$(INIT_ELF) SHELL_ELF=$(SHELL_ELF)

clean:
	$(MAKE) -C $(KAPA) clean
	$(MAKE) -C $(KOMIENZO) clean
	$(MAKE) -C $(KONCHA) clean
	$(MAKE) -C $(NUKLEO) clean
	rm -rf $(CURDIR)/release-*
	rm -f $(CURDIR)/kebax*.iso
