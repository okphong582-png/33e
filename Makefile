export THEOS := /opt/theos
TARGET := iphone:clang:16.5:15.0
ARCHS := arm64
THEOS_PACKAGE_SCHEME := rootless

include $(THEOS)/makefiles/common.mk

APPLICATION_NAME = HoangHa

KRW_INC = -Ikrw_src/krw -Ikrw_src/kaslr \
          -Ikrw_src/third_party/libgrabkernel2/include \
          -Ikrw_src/third_party/partial/include \
          -Iremotecall

HoangHa_FILES = main.m HHAppDelegate.m HHOverlay.m HHKernel.m HHCrash.m HHSceneDelegate.m HHRemoteCall.m HHProcessList.m HHKeepAlive.m HHProcMem.m HHGameOffsets.m HHIl2Cpp.m HHIOSurfaceOverlay.m HHVmRead.m \
    $(wildcard remotecall/*.m) \
    $(wildcard krw_src/krw/*.m) \
    $(wildcard krw_src/kaslr/*.c) \
    $(wildcard krw_src/third_party/libgrabkernel2/src/*.m) \
    $(wildcard krw_src/third_party/partial/src/*.m)
HoangHa_FRAMEWORKS = UIKit Foundation AVFoundation AVKit CoreMedia CoreVideo QuartzCore CoreGraphics AudioToolbox IOSurface CoreText
HoangHa_CFLAGS = -fobjc-arc -Wall -Wno-unused-function -Wno-unused-variable -Wno-unused-but-set-variable -Wno-deprecated-declarations \
    -DMPO_EXCEPTION_PORT=0x100u \
    $(KRW_INC)
HoangHa_LDFLAGS = -lcompression -lz
HoangHa_CODESIGN_FLAGS = -Sentitlements.plist
HoangHa_INSTALL_PATH = /Applications
HoangHa_RESOURCE_FILES = Resources/revealer_squircle.png \
    $(wildcard Resources/*.hwx)

include $(THEOS_MAKE_PATH)/application.mk

after-HoangHa-all::
	cp -f Resources/Info.plist $(THEOS_OBJ_DIR)/HoangHa.app/Info.plist
