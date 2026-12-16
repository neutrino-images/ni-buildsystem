################################################################################
#
# wpe-browser
#
################################################################################

# HbbTV browser on WPE WebKit (github.com/TangoCash/wpe-browser): the
# polyfill of openhbbtvbrowser, <video> on the receiver's player (neutrino's
# /api/v1/hbbtv), GPU rendering through wpebackend-stb. Also libwpe-hbbtv
# (static, <wpe-hbbtv/hbbtv.h>): the HbbTV view for other WPE browsers.
# Built from source/wpe-browser, which the download clones or updates
# (git pull) before each build, as libstb-hal and neutrino; local changes
# there are built as they are.
WPE_BROWSER_VERSION = main
WPE_BROWSER_DIR = wpe-browser
WPE_BROWSER_SOURCE = wpe-browser
WPE_BROWSER_SITE = $(TC_GITHUB)
WPE_BROWSER_SITE_METHOD = ni-git

WPE_BROWSER_DEPENDENCIES = wpewebkit wpebackend-stb

WPE_BROWSER_SRC_DIR = $(SOURCE_DIR)/wpe-browser
WPE_BROWSER_OBJ_DIR = $(BUILD_DIR)/wpe-browser-obj

# the backend is a package of its own (other WPE browsers use it too)
WPE_BROWSER_MAKE_OPTS = \
	CC="$(TARGET_CC)" \
	AR="$(TARGET_AR)" \
	CFLAGS="$(TARGET_CFLAGS)" \
	LDFLAGS="$(TARGET_LDFLAGS)" \
	PKG_CONFIG="$(PKG_CONFIG)" \
	BACKEND=installed \
	PREFIX=$(prefix) \
	B=$(WPE_BROWSER_OBJ_DIR)

define WPE_BROWSER_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(WPE_BROWSER_SRC_DIR) $(WPE_BROWSER_MAKE_OPTS) all
endef

# with its neutrino plugin: hbbtv.lua and hbbtv.cfg, the same names as
# openhbbtvbrowser's; an image has one of the two browsers
define WPE_BROWSER_INSTALL_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(WPE_BROWSER_SRC_DIR) $(WPE_BROWSER_MAKE_OPTS) install DESTDIR=$(TARGET_DIR)
	$(TARGET_MAKE_ENV) $(MAKE) -C $(WPE_BROWSER_SRC_DIR) $(WPE_BROWSER_MAKE_OPTS) install-wpe-browser-plugin DESTDIR=$(TARGET_DIR) \
		NEUTRINO_PLUGINDIR=$(datadir)/tuxbox/neutrino/plugins
endef

wpe-browser: | $(TARGET_DIR)
	$(call generic-package,$(PKG_NO_EXTRACT) $(PKG_NO_PATCHES))
