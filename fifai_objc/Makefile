TARGET := iphone:clang:latest:14.0
ARCHS := arm64

INSTALL_TARGET_PROCESSES = FreeFire
DEBUG = 0
FINALPACKAGE = 1

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = tanhdz1
tanhdz1_FILES = Tweak.m esp.m menu.m AntiBan.m

JR_FRAMEWORK_DIR = $(THEOS_PROJECT_DIR)
JR_FRAMEWORK     = $(JR_FRAMEWORK_DIR)/JRMemory.framework

tanhdz1_CFLAGS = \
    -fobjc-arc \
    -I. \
    -I$(THEOS_PROJECT_DIR) \
    -I$(JR_FRAMEWORK)/Headers \
    -Wno-unused-variable \
    -Wno-unused-function \
    -Wno-deprecated-declarations \
    -Wno-unused-parameter

tanhdz1_OBJCFLAGS = -fobjc-arc

tanhdz1_FRAMEWORKS = UIKit Foundation CoreGraphics QuartzCore

tanhdz1_LDFLAGS = \
    -F$(JR_FRAMEWORK_DIR) \
    -framework JRMemory \
    -undefined dynamic_lookup \
    -Wl,-rpath,/Library/Frameworks

include $(THEOS)/makefiles/tweak.mk
