################################################################################
#
# glib-networking
#
################################################################################

GLIB_NETWORKING_VERSION_MAJOR = 2.80
GLIB_NETWORKING_VERSION = $(GLIB_NETWORKING_VERSION_MAJOR).1
GLIB_NETWORKING_DIR = glib-networking-$(GLIB_NETWORKING_VERSION)
GLIB_NETWORKING_SOURCE = glib-networking-$(GLIB_NETWORKING_VERSION).tar.xz
GLIB_NETWORKING_SITE = https://download.gnome.org/sources/glib-networking/$(GLIB_NETWORKING_VERSION_MAJOR)

GLIB_NETWORKING_DEPENDENCIES = glib2 openssl

# giomoduledir of gio-2.0.pc as it is: pkgconf puts the sysroot in front of
# variables too (an install path below $(TARGET_DIR)$(TARGET_DIR)), with the
# fdo rules only in front of -I/-L
GLIB_NETWORKING_CONF_ENV = \
	PKG_CONFIG_FDO_SYSROOT_RULES=1

# TLS for GIO (libsoup3: https) with OpenSSL, which the images have anyway
GLIB_NETWORKING_CONF_OPTS = \
	-Dgnutls=disabled \
	-Dopenssl=enabled \
	-Dlibproxy=disabled \
	-Dgnome_proxy=disabled \
	-Dinstalled_tests=false

glib-networking: | $(TARGET_DIR)
	$(call meson-package)
