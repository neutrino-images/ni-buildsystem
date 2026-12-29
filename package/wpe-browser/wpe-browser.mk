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

# wpe-media, the media helper of the web mode (--web): Media Source
# Extensions on the box's decoders. A program of its own (player/, GPL),
# built from the libeplayer3 of TangoCash's libstb-hal, which has the CDM
# interface it needs; without it the pages find no MediaSource.
ifeq ($(BS_PACKAGE_NEUTRINO_FLAVOUR),tc)
WPE_BROWSER_DEPENDENCIES += ffmpeg libcurl openssl libstb-hal
WPE_BROWSER_LIBEPLAYER3 = $(LIBSTB_HAL_SRC_DIR)/libeplayer3
endif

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

WPE_BROWSER_PLAYER_MAKE_OPTS = \
	CC="$(TARGET_CC)" \
	CXX="$(TARGET_CXX)" \
	CFLAGS="$(TARGET_CFLAGS)" \
	CXXFLAGS="$(TARGET_CXXFLAGS)" \
	LDFLAGS="$(TARGET_LDFLAGS)" \
	PREFIX=$(prefix) \
	LIBEPLAYER3=$(WPE_BROWSER_LIBEPLAYER3) \
	B=$(WPE_BROWSER_OBJ_DIR)/player

ifneq ($(WPE_BROWSER_LIBEPLAYER3),)
define WPE_BROWSER_BUILD_PLAYER
	$(TARGET_MAKE_ENV) $(MAKE) -C $(WPE_BROWSER_SRC_DIR)/player $(WPE_BROWSER_PLAYER_MAKE_OPTS) all
endef
define WPE_BROWSER_INSTALL_PLAYER
	$(TARGET_MAKE_ENV) $(MAKE) -C $(WPE_BROWSER_SRC_DIR)/player $(WPE_BROWSER_PLAYER_MAKE_OPTS) install DESTDIR=$(TARGET_DIR)
endef
endif

define WPE_BROWSER_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(WPE_BROWSER_SRC_DIR) $(WPE_BROWSER_MAKE_OPTS) all
	$(WPE_BROWSER_BUILD_PLAYER)
endef

# with its neutrino plugins: hbbtv, named as openhbbtvbrowser's (an image has
# one of the two browsers), and webbrowser for ordinary web pages
define WPE_BROWSER_INSTALL_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(WPE_BROWSER_SRC_DIR) $(WPE_BROWSER_MAKE_OPTS) install DESTDIR=$(TARGET_DIR)
	$(TARGET_MAKE_ENV) $(MAKE) -C $(WPE_BROWSER_SRC_DIR) $(WPE_BROWSER_MAKE_OPTS) install-wpe-browser-plugin DESTDIR=$(TARGET_DIR) \
		NEUTRINO_PLUGINDIR=$(datadir)/tuxbox/neutrino/plugins
	$(WPE_BROWSER_INSTALL_PLAYER)
endef

wpe-browser: | $(TARGET_DIR)
	$(call generic-package,$(PKG_NO_EXTRACT) $(PKG_NO_PATCHES))

# -----------------------------------------------------------------------------

# 'make wpe-browser-ipk': the browser as add-on for opkg (package/pkg-ipk.mk),
# for images without it (BS_PACKAGES_SKIP); WPE WebKit and what else the
# image lacks come as add-ons of their own, from the packages that installed
# them. Packed once for all armboxes (NI_OPKG_GROUP_BOXTYPE): the backend chooses
# the GL driver at run time, nothing is built against one.
WPE_BROWSER_IPK_GROUP = BOXTYPE

# libwpe opens the backend with dlopen() (wpe_loader_init); not the sonames
# libepoxy opens (libEGL.so.1, libGLESv2.so.2): links to the box's driver,
# set up by the postinst where the image lacks them (files/gl-links.sh)
WPE_BROWSER_IPK_DLOPEN = \
	libWPEBackend-stb.so

# https: GIO loads its TLS module (a plugin, no soname to follow)
WPE_BROWSER_IPK_DEPENDENCIES = glib-networking
wpe-browser-ipk: glib-networking-ipk

WPE_BROWSER_IPK_VERSION = 0.1
WPE_BROWSER_IPK_SECTION = neutrino-plugin
WPE_BROWSER_IPK_DESCRIPTION = WPE-Browser (HbbTV und Internet, WPE WebKit)
