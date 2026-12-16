################################################################################
#
# nghttp2
#
################################################################################

NGHTTP2_VERSION = 1.64.0
NGHTTP2_DIR = nghttp2-$(NGHTTP2_VERSION)
NGHTTP2_SOURCE = nghttp2-$(NGHTTP2_VERSION).tar.xz
NGHTTP2_SITE = https://github.com/nghttp2/nghttp2/releases/download/v$(NGHTTP2_VERSION)

# the library only (libsoup3)
NGHTTP2_CONF_OPTS = \
	--datarootdir=$(REMOVE_datarootdir) \
	--enable-lib-only \
	--disable-static

nghttp2: | $(TARGET_DIR)
	$(call autotools-package)
