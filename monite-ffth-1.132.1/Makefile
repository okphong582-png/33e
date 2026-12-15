THEOS ?= /opt/theos
TARGET := iphone:clang:latest:15.0
INSTALL_TARGET_PROCESSES = SpringBoard freefireth
THEOS_PACKAGE_SCHEME = rootless
ARCHS = arm64

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = Monite

crypto_src = $(wildcard crypto/*.c)
menu_src = $(wildcard Menu/*.mm)

Monite_USE_MODULES = 0
Monite_FILES = Cheat/Offsets.cpp Cheat/Globals.mm teste.mm WSClient.mm Cheat/patch.mm MoniteNetwork.mm Icons.m WSLightCrypto.m $(crypto_src) $(menu_src)
Monite_CFLAGS += -fobjc-arc \
                 -I$(THEOS_PROJECT_DIR) \
                 -I$(THEOS_PROJECT_DIR)/curl/Headers \
                 -Wno-deprecated-declarations -Wno-unused-variable -Wno-unused-value -Wno-unused-function -Wno-unused-label -Wno-unused-parameter -Wno-unknown-warning-option -fno-modules
Monite_CXXFLAGS += -fexceptions -DJSON_NOEXCEPTION -DMONO_FORCE_NO_EXCEPTIONS \
                   -I$(THEOS_PROJECT_DIR) \
                   -I$(THEOS_PROJECT_DIR)/curl/Headers
Monite_FRAMEWORKS = Foundation UIKit CoreFoundation CoreGraphics QuartzCore Security CoreLocation SystemConfiguration CoreText ImageIO AudioToolbox CFNetwork

Monite_LDFLAGS += $(THEOS_PROJECT_DIR)/curl/curl -lz -lc++ -lobjc -lSystem -lresolv -Wl,-install_name,@rpath/Monite.dylib

Monite_CCFLAGS = -std=gnu++17 -fno-rtti -DNDEBUG -Wno-unused-label -Wno-unused-function -Wno-unused-parameter -Wno-unused-variable -Wno-deprecated-declarations
Monite_OBJCCFLAGS = -std=gnu++17 -fobjc-arc -fno-rtti -DNDEBUG -Wno-unused-label -Wno-unused-function -Wno-unused-parameter -Wno-unused-variable -Wno-deprecated-declarations -Wno-unknown-warning-option

ADDITIONAL_CFLAGS    += -Os -ffunction-sections -fdata-sections -fvisibility=hidden -fvisibility-inlines-hidden
ADDITIONAL_OBJCFLAGS += -fobjc-arc
ADDITIONAL_LDFLAGS   += -Wl,-dead_strip -Wl,-x -Wl,-S

include $(THEOS_MAKE_PATH)/tweak.mk

after-package::
	@mkdir -p packages
	@if [ -f "$(THEOS_STAGING_DIR)$(THEOS_PACKAGE_INSTALL_PREFIX)/Library/MobileSubstrate/DynamicLibraries/Monite.dylib" ]; then \
		cp "$(THEOS_STAGING_DIR)$(THEOS_PACKAGE_INSTALL_PREFIX)/Library/MobileSubstrate/DynamicLibraries/Monite.dylib" packages/Monite.dylib; \
	else \
		find .theos/obj -name "Monite.dylib" -exec cp {} packages/Monite.dylib \; -quit; \
	fi
	@if command -v ldid >/dev/null 2>&1 && [ -f packages/Monite.dylib ]; then ldid -S packages/Monite.dylib; fi
