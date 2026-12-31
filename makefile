# Đường dẫn Theos (tự nhận diện)
THEOS ?= /opt/theos
ifeq ($(wildcard $(THEOS)/makefiles),)
    THEOS = /var/theos
endif

ARCHS = arm64
TARGET = iphone:clang:16.5:15.0
FINALPACKAGE = 1
FOR_RELEASE = 1

# Tắt lỗi biến thừa
GO_EASY_ON_ME = 1

include $(THEOS)/makefiles/common.mk

APPLICATION_NAME = FFVN-MON
FFVN-MON_USE_MODULES = 0

# Danh sách file nguồn
FFVN-MON_FILES = sources/KernelLauncher.mm sources/_0xHAPP827.mm sources/HUDHelper.mm sources/HUDMainApplication.mm sources/_0xHMWin927.mm sources/_0xHUMDE2872_.mm sources/_0xtsE28vent_.mm sources/_0xMO353DA.mm sources/_0xViSecureV28.m sources/PlatformVersion.mm
FFVN-MON_FILES += $(wildcard sources/KIF/*.m sources/KIF/*.mm)
FFVN-MON_FILES += $(filter-out esp/Core/_0xPDFFFF27.mm,$(wildcard esp/Core/*.mm esp/Core/*.cpp esp/drawing_view/*.mm esp/drawing_view/*.cpp))
FFVN-MON_FILES += esp/Core/AutoFireRemote.S esp/Core/GhostRemote.S esp/Core/PlayerModesRemote.S esp/Core/SilentAimRemote.S

# Cờ biên dịch
FFVN-MON_CFLAGS = -DMIZZE_GAME_VN=1 -DMIZZE_KERNEL_BACKEND=1 -DMIZZE_GAME_PROCESS_NAME=\"FreeFireVN\" -DOBFUSCATION_BUILD_SEED=0x4D495A5A4533ULL
FFVN-MON_CFLAGS += -DNOTIFY_DESTROY_HUD=\"com.lemonade.ffvn.kernel.hud.destroy\" -DPID_PATH=@\"/var/mobile/Library/Caches/com.lemonade.ffvn.kernel.pid\"
FFVN-MON_CFLAGS += -fobjc-arc -fblocks -fvisibility=hidden -fvisibility-inlines-hidden -fno-rtti -Os -Wno-deprecated-declarations -Wno-unused-function -Wno-unused-variable -Wno-unknown-warning-option -Wno-unused-but-set-variable
FFVN-MON_CFLAGS += -I. -Iheaders -Isources -Isources/KIF -Ioxorany -Iobfuscation
FFVN-MON_CCFLAGS = -std=c++17
FFVN-MON_LDFLAGS = -Wl,-x -Wl,-dead_strip

# Frameworks
FFVN-MON_FRAMEWORKS = UIKit Foundation CoreFoundation CoreGraphics QuartzCore Security CoreServices IOKit CoreText CFNetwork SystemConfiguration ImageIO
FFVN-MON_PRIVATE_FRAMEWORKS = BackBoardServices GraphicsServices SpringBoardServices

# Codesign và Tài nguyên
FFVN-MON_CODESIGN_FLAGS = -Sentitlements.plist
FFVN-MON_RESOURCE_DIRS = Resources

include $(THEOS_MAKE_PATH)/application.mk

# ==========================================
# TỰ ĐỘNG ĐÓNG GÓI TIPA (Không cần Python)
# ==========================================
after-package::
	@rm -rf Payload
	@mkdir -p Payload
	@cp -r .theos/_/Applications/$(APPLICATION_NAME).app Payload/
	@strip -x Payload/$(APPLICATION_NAME).app/$(APPLICATION_NAME) || true
	@chmod 755 Payload/$(APPLICATION_NAME).app/$(APPLICATION_NAME)
	@zip -rq $(APPLICATION_NAME).tipa Payload
	@rm -rf Payload
	@mkdir -p packages
	@mv $(APPLICATION_NAME).tipa packages/
	@echo "[*] Success: packages/$(APPLICATION_NAME).tipa"
