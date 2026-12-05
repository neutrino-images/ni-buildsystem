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

# for the _DEPENDENCIES of packages using crypt(); the coolstream
# toolchains still have a libcrypt of their own
LIBXCRYPT_IF_NEEDED = $(if $(filter $(BOXTYPE),coolstream),,libxcrypt)

libxcrypt: | $(TARGET_DIR)
	$(call autotools-package)
