################################################################################
#
# libxcrypt
#
################################################################################

LIBXCRYPT_VERSION = 4.5.2
LIBXCRYPT_DIR = libxcrypt-$(LIBXCRYPT_VERSION)
LIBXCRYPT_SOURCE = libxcrypt-$(LIBXCRYPT_VERSION).tar.xz
LIBXCRYPT_SITE = https://github.com/besser82/libxcrypt/releases/download/v$(LIBXCRYPT_VERSION)

# glibc 2.39 and later have no libcrypt anymore; with the obsolete glibc
# API, libxcrypt installs a binary compatible libcrypt.so.1 for prebuilt
# programs (softcams) too
LIBXCRYPT_CONF_OPTS = \
	--disable-werror \
	--enable-obsolete-api=glibc \
	--enable-shared \
	--disable-static

libxcrypt: | $(TARGET_DIR)
	$(call autotools-package)
