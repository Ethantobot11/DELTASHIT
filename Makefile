# -----------------------------------------------------------------------------
# DELTASHIT - Wii U build
#
#   make rpx    -> export/Main.rpx
#   make wuhb   -> export/Main.wuhb (installable bundle, default)
#   make        -> wuhb
#   make clean
#
# Needs haxe, hxcpp (hxcpp-wiiu), devkitPro and wuhbtool on the PATH
# (wuhbtool lives in $(DEVKITPRO)/tools/bin).
#
# Customization (like haxe3ds did on 3DS):
#   resources/icon.png   128x128 icon              (fallback: icon.png)
#   resources/banner.png TV/GamePad boot images    (fallback: tv.png, drc.png)
#   resources/audio.wav  copied into the bundle    (the Wii U menu has no
#                        banner sound, so it is packed as banner.wav instead)
#   resources/meta.mk    APP_NAME=... APP_SHORT=... APP_AUTHOR=...
# -----------------------------------------------------------------------------

HAXE       ?= haxe
HXML       ?= build.hxml
BUILD      ?= export
TARGET     ?= Main

RESOURCES  ?= resources
-include $(RESOURCES)/meta.mk

APP_NAME   ?= DELTASHIT
APP_SHORT  ?= $(APP_NAME)
APP_AUTHOR ?= Ethantobot

ICON       ?= $(RESOURCES)/icon.png
BANNER     ?= $(RESOURCES)/banner.png
AUDIO      ?= $(RESOURCES)/audio.wav

RPX        := $(BUILD)/$(TARGET).rpx
WUHB       := $(BUILD)/$(TARGET).wuhb
ROMFS      ?= assets/romfs
CONTENT    := $(BUILD)/content

WUHB_FLAGS := --name="$(APP_NAME)" --short-name="$(APP_SHORT)" --author="$(APP_AUTHOR)"

ifneq (,$(wildcard $(ICON)))
WUHB_FLAGS += --icon=$(ICON)
else ifneq (,$(wildcard icon.png))
WUHB_FLAGS += --icon=icon.png
endif

ifneq (,$(wildcard $(BANNER)))
WUHB_FLAGS += --tv-image=$(BANNER) --drc-image=$(BANNER)
else
ifneq (,$(wildcard tv.png))
WUHB_FLAGS += --tv-image=tv.png
endif
ifneq (,$(wildcard drc.png))
WUHB_FLAGS += --drc-image=drc.png
endif
endif

.PHONY: all rpx wuhb content clean

all: wuhb

rpx:
	$(HAXE) $(HXML)

# Stage the romfs content (and the banner audio, if present) for the WUHB
content:
	rm -rf $(CONTENT)
	mkdir -p $(CONTENT)
	[ ! -d "$(ROMFS)" ] || cp -r $(ROMFS)/* $(CONTENT)/
	[ ! -f "$(AUDIO)" ] || cp $(AUDIO) $(CONTENT)/banner.wav

wuhb: rpx content
	wuhbtool $(RPX) $(WUHB) --content=$(CONTENT) $(WUHB_FLAGS)
	@echo built ... $(WUHB)

clean:
	rm -rf $(BUILD)
