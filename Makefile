ARCHS = armv7
TARGET = iphone:clang:9.3:9.0
THEOS_PACKAGE_SCHEME =
include $(THEOS)/makefiles/common.mk
APPLICATION_NAME = WirelessDeck
LIK_ROOT = vendor/Legacy-iOS-Kit
LIK_MODULES = Core Network Secrets
include $(LIK_ROOT)/kit.mk
WirelessDeck_FILES = main.m DeckModel.m $(LIK_FILES)
WirelessDeck_FRAMEWORKS = UIKit QuartzCore $(LIK_FRAMEWORKS)
WirelessDeck_CFLAGS = $(LIK_CFLAGS) -marm -fno-optimize-sibling-calls
# Avoid the legacy ld64 identical-code folding crash on ARMv7.
WirelessDeck_LDFLAGS = -lc++ -Wl,-no_deduplicate
WirelessDeck_INSTALL_PATH = /Applications
include $(THEOS_MAKE_PATH)/application.mk
