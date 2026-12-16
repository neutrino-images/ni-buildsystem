################################################################################
#
# libwpe
#
################################################################################

LIBWPE_VERSION = 1.16.3
LIBWPE_DIR = libwpe-$(LIBWPE_VERSION)
LIBWPE_SOURCE = libwpe-$(LIBWPE_VERSION).tar.xz
LIBWPE_SITE = https://wpewebkit.org/releases

LIBWPE_DEPENDENCIES = libxkbcommon libgles

LIBWPE_CONF_OPTS = \
	-Dbuild-docs=false

libwpe: | $(TARGET_DIR)
	$(call meson-package)
