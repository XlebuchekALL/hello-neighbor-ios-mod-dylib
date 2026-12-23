TARGET := iphone:clang:latest:15.0
ARCHS = arm64
INSTALL_TARGET_PROCESSES = HelloNeighbor

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = HNModMenu

HNModMenu_FILES = Tweak.xm
HNModMenu_CFLAGS = -fobjc-arc
HNModMenu_FRAMEWORKS = UIKit Foundation UniformTypeIdentifiers

include $(THEOS_MAKE_PATH)/tweak.mk
