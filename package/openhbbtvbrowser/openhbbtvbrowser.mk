################################################################################
#
# openhbbtvbrowser
#
################################################################################

OPENHBBTVBROWSER_VERSION = 3a5ea3363ba90781fb9f53688ec7ce9f8823581a
OPENHBBTVBROWSER_DIR = openhbbtvbrowser.git
OPENHBBTVBROWSER_SOURCE = openhbbtvbrowser.git
OPENHBBTVBROWSER_SITE = https://github.com/oe-alliance
OPENHBBTVBROWSER_SITE_METHOD = git

OPENHBBTVBROWSER_DEPENDENCIES = qt5webengine

# cross_compile turns on EMBEDDED_BUILD (remote control input, no desktop)
OPENHBBTVBROWSER_CONF_OPTS = CONFIG+=cross_compile

# eglfs_mali (hd6x) does not stretch the window to the display as
# eglfs_nxpl does: open it at the display size there (patch 0004)
ifeq ($(BOXSERIES),$(filter $(BOXSERIES),hd6x))
OPENHBBTVBROWSER_CONF_OPTS += \
	DEFINES+=EGLFS_DEFAULT_WIDTH=1920 \
	DEFINES+=EGLFS_DEFAULT_HEIGHT=1080
endif

# chromium renders with GLES on the Broadcom boxes (eglfs_nxpl, patch 0006:
# works around the crash of their driver in glInvalidateFramebuffer); the
# Mali driver of the hd6x boxes is untested with it: software there.
# OPENHBBTVBROWSER_GPU=0/1 in the environment overrides on the box
ifeq ($(BOXMODEL),$(filter $(BOXMODEL),hd51 bre2ze4k h7 e4hdultra protek4k))
OPENHBBTVBROWSER_CONF_OPTS += DEFINES+=GPU_RENDERING=1
endif

# the browser, and the neutrino plugin that starts it with the application
# of the AIT of the current channel
define OPENHBBTVBROWSER_INSTALL_CMDS
	$(INSTALL_EXEC) -D $(PKG_BUILD_DIR)/openhbbtvbrowser $(TARGET_bindir)/openhbbtvbrowser
	$(INSTALL_DATA) -D $(PKG_FILES_DIR)/fonts.conf $(TARGET_sysconfdir)/openhbbtvbrowser/fonts.conf
	$(INSTALL_DATA) -D $(PKG_FILES_DIR)/hbbtv.lua $(SHARE_PLUGINS)/hbbtv.lua
	$(INSTALL_DATA) -D $(PKG_FILES_DIR)/hbbtv.cfg $(SHARE_PLUGINS)/hbbtv.cfg
endef

openhbbtvbrowser: | $(TARGET_DIR)
	$(call qmake-package)

# -----------------------------------------------------------------------------

# 'make openhbbtvbrowser-ipk': the browser as add-on for opkg
# (package/pkg-ipk.mk); Qt, NSS and what else the image lacks come as
# add-ons of their own, from the packages that installed them. They are
# packed for the group of boxes with the GL driver of this one (v3d or
# mali), as Qt is built against it: one build on a box of each group
# serves all boxes of it.
OPENHBBTVBROWSER_IPK_GROUP = YES

# chromium opens these with dlopen(): libudev for the input devices, the
# NSS modules for certificates
OPENHBBTVBROWSER_IPK_DLOPEN = \
	libudev.so.1 \
	libsoftokn3.so libfreebl3.so libfreeblpriv3.so libnssckbi.so libnssdbm3.so

# the version is a commit of oe-alliance's repository, which opkg cannot
# compare; the date of the build orders the add-ons
OPENHBBTVBROWSER_IPK_VERSION = 0
OPENHBBTVBROWSER_IPK_SECTION = neutrino-plugin
OPENHBBTVBROWSER_IPK_DESCRIPTION = HbbTV browser (Qt WebEngine, openhbbtvbrowser $(OPENHBBTVBROWSER_VERSION))
