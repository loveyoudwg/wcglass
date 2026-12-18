TARGET := iphone:clang:latest:14.0
ARCHS = arm64 arm64e

include $(THEOS)/makefiles/common.mk

LIBRARY_NAME = WCLiquidGlass

WCLiquidGlass_FILES = Tweak.m
WCLiquidGlass_FRAMEWORKS = UIKit QuartzCore CoreGraphics Foundation
WCLiquidGlass_CFLAGS = -fobjc-arc -Wno-deprecated-declarations

include $(THEOS_MAKE_PATH)/library.mk
