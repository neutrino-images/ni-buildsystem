################################################################################
#
# wpebackend-stb
#
################################################################################

# libwpe backend for the boxes: WPE WebKit renders with EGL straight into
# a native window of the box's driver. Broadcom (hd51 and the like, Vu+
# 4K): an NXPL window on the graphics plane, scaled to the display, as
# WPEBackend-rdk's bcm-nexus backend; HiSilicon (hd6x, Mali-450): a Mali
# fbdev window on fb0, as Qt's eglfs_mali. Sources: backend/ of wpe-browser
# (source/wpe-browser, see package/wpe-browser).
WPEBACKEND_STB_VERSION = local
WPEBACKEND_STB_DIR = wpebackend-stb
WPEBACKEND_STB_SOURCE =
WPEBACKEND_STB_SITE =

WPEBACKEND_STB_DEPENDENCIES = libwpe glib2 libgles

ifeq ($(BOXMODEL),$(filter $(BOXMODEL),hd60 hd61 multibox multiboxse))
WPEBACKEND_STB_PLATFORM = mali
else
WPEBACKEND_STB_PLATFORM = nxpl
endif

WPEBACKEND_STB_SRC_DIR = $(SOURCE_DIR)/wpe-browser/backend
WPEBACKEND_STB_OBJ_DIR = $(BUILD_DIR)/wpebackend-stb-obj

WPEBACKEND_STB_MAKE_OPTS = \
	CC="$(TARGET_CC)" \
	CFLAGS="$(TARGET_CFLAGS)" \
	LDFLAGS="$(TARGET_LDFLAGS)" \
	PKG_CONFIG="$(PKG_CONFIG)" \
	PLATFORM=$(WPEBACKEND_STB_PLATFORM) \
	B=$(WPEBACKEND_STB_OBJ_DIR)

define WPEBACKEND_STB_BUILD_CMDS
	$(INSTALL) -d $(WPEBACKEND_STB_OBJ_DIR)
	$(TARGET_MAKE_ENV) $(MAKE) -C $(WPEBACKEND_STB_SRC_DIR) $(WPEBACKEND_STB_MAKE_OPTS) all
endef

define WPEBACKEND_STB_INSTALL_CMDS
	$(INSTALL_EXEC) -D $(WPEBACKEND_STB_OBJ_DIR)/libWPEBackend-stb.so $(TARGET_libdir)/libWPEBackend-stb.so
	$(INSTALL_DATA) -D $(WPEBACKEND_STB_SRC_DIR)/wpe-stb.h $(TARGET_includedir)/wpe-stb/wpe-stb.h
endef

wpebackend-stb: | $(TARGET_DIR)
	$(call generic-package,$(PKG_NO_DOWNLOAD) $(PKG_NO_EXTRACT) $(PKG_NO_PATCHES))
