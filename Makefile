# -----------------------------------------------------------------------------
# DELTASHIT - Wii U build
#
#   make rpx    -> export/Main.rpx
#   make wuhb   -> export/Main.wuhb (installable bundle, default)
#   make        -> both
#   make clean
#
# Needs haxe, hxcpp (hxcpp-wiiu), devkitPro and wuhbtool on the PATH
# (wuhbtool lives in $(DEVKITPRO)/tools/bin).
# -----------------------------------------------------------------------------

HAXE       ?= haxe
HXML       ?= build.hxml
BUILD      ?= export
TARGET     ?= Main

APP_NAME   ?= DELTASHIT
APP_SHORT  ?= DELTASHIT
APP_AUTHOR ?= Ethantobot

RPX        := $(BUILD)/$(TARGET).rpx
WUHB       := $(BUILD)/$(TARGET).wuhb
ROMFS      := assets/romfs

WUHB_FLAGS := --content=$(ROMFS) \
              --name="$(APP_NAME)" \
              --short-name="$(APP_SHORT)" \
              --author="$(APP_AUTHOR)"

ifneq (,$(wildcard icon.png))
WUHB_FLAGS += --icon=icon.png
endif
ifneq (,$(wildcard tv.png))
WUHB_FLAGS += --tv-image=tv.png
endif
ifneq (,$(wildcard drc.png))
WUHB_FLAGS += --drc-image=drc.png
endif

.PHONY: all rpx wuhb clean

all: wuhb

rpx:
	$(HAXE) $(HXML)

wuhb: rpx
	wuhbtool $(RPX) $(WUHB) $(WUHB_FLAGS)
	@echo built ... $(WUHB)

clean:
	rm -rf $(BUILD)
