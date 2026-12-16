################################################################################
#
# libsoup3
#
################################################################################

LIBSOUP3_VERSION_MAJOR = 3.6
LIBSOUP3_VERSION = $(LIBSOUP3_VERSION_MAJOR).5
LIBSOUP3_DIR = libsoup-$(LIBSOUP3_VERSION)
LIBSOUP3_SOURCE = libsoup-$(LIBSOUP3_VERSION).tar.xz
LIBSOUP3_SITE = https://download.gnome.org/sources/libsoup/$(LIBSOUP3_VERSION_MAJOR)

LIBSOUP3_DEPENDENCIES = glib2 libpsl nghttp2 sqlite brotli

# TLS comes at run time from a GIO module (glib-networking)
LIBSOUP3_CONF_OPTS = \
	-Dbrotli=enabled \
	-Dgssapi=disabled \
	-Dntlm=disabled \
	-Dtls_check=false \
	-Dintrospection=disabled \
	-Dvapi=disabled \
	-Ddocs=disabled \
	-Dtests=false \
	-Dautobahn=disabled \
	-Dsysprof=disabled \
	-Dpkcs11_tests=disabled

libsoup3: | $(TARGET_DIR)
	$(call meson-package)
