################################################################################
#
# libopenssl-compat
#
# The runtime libraries of OpenSSL 1.1 (libcrypto.so.1.1, libssl.so.1.1) next
# to a newer OpenSSL, for binaries built against 1.1 that can't be rebuilt.
# Only the two libraries are installed: no headers, no libcrypto.so/libssl.so
# links, no .pc files, so everything that is built links the newer OpenSSL.
# Binaries built against OpenSSL 0.9.7 to 1.0.2 get links to the 1.1
# libraries, as libopenssl had them up to 1.1.1w (1.0.2 is the soname that
# Debian and OpenEmbedded gave OpenSSL 1.0.2).
# Like the libssl1.1 packages of the distributions (Debian, Ubuntu).
#
################################################################################

LIBOPENSSL_COMPAT_VERSION = 1.1.1w
LIBOPENSSL_COMPAT_DIR = openssl-$(LIBOPENSSL_COMPAT_VERSION)
LIBOPENSSL_COMPAT_SOURCE = openssl-$(LIBOPENSSL_COMPAT_VERSION).tar.gz
LIBOPENSSL_COMPAT_SITE = $(GITHUB)/openssl/openssl/releases/download/OpenSSL_$(subst .,_,$(LIBOPENSSL_COMPAT_VERSION))

ifeq ($(TARGET_ARCH),arm)
  LIBOPENSSL_COMPAT_TARGET_ARCH = linux-armv4
else ifeq ($(TARGET_ARCH),mips)
  LIBOPENSSL_COMPAT_TARGET_ARCH = linux-generic32
endif

LIBOPENSSL_COMPAT_CONF_OPTS = \
	--cross-compile-prefix=$(TARGET_CROSS) \
	--prefix=$(prefix) \
	--openssldir=$(sysconfdir)/ssl

LIBOPENSSL_COMPAT_CONF_OPTS += \
	$(LIBOPENSSL_COMPAT_TARGET_ARCH) \
	shared \
	threads \
	no-hw \
	no-engine \
	no-async \
	no-sse2 \
	no-tests \
	no-fuzz-afl \
	no-fuzz-libfuzzer

LIBOPENSSL_COMPAT_CONF_OPTS += \
	-DTERMIOS -fomit-frame-pointer \
	-DOPENSSL_SMALL_FOOTPRINT \
	$(TARGET_CFLAGS) \
	$(TARGET_LDFLAGS) \

define LIBOPENSSL_COMPAT_CONFIGURE_CMDS
	$(CD) $(PKG_BUILD_DIR); \
		./Configure $($(PKG)_CONF_OPTS)
endef

define LIBOPENSSL_COMPAT_MAKE_DEPEND
	$(CD) $(PKG_BUILD_DIR); \
		$($(PKG)_MAKE) depend
endef
LIBOPENSSL_COMPAT_PRE_BUILD_HOOKS += LIBOPENSSL_COMPAT_MAKE_DEPEND

# the libraries only, no programs, tests or manpages
LIBOPENSSL_COMAPT_MAKE_ARGS = \
	build_libs

define LIBOPENSSL_COMPAT_INSTALL_CMDS
	$(INSTALL_EXEC) -D $(PKG_BUILD_DIR)/libcrypto.so.1.1 $(TARGET_libdir)/libcrypto.so.1.1
	$(INSTALL_EXEC) -D $(PKG_BUILD_DIR)/libssl.so.1.1 $(TARGET_libdir)/libssl.so.1.1
endef

LIBOPENSSL_COMPAT_SO_ENDING = 1.1
LIBOPENSSL_COMPAT_SO_VERSIONS = 0.9.7 0.9.8 1.0.0 1.0.2

define LIBOPENSSL_COMPAT_SO_LINKS
	$(foreach v,$(LIBOPENSSL_COMPAT_SO_VERSIONS),\
		ln -sf libcrypto.so.$(LIBOPENSSL_COMPAT_SO_ENDING) $(TARGET_libdir)/libcrypto.so.$(v)$(sep))
	$(foreach v,$(LIBOPENSSL_COMPAT_SO_VERSIONS),\
		ln -sf libssl.so.$(LIBOPENSSL_COMPAT_SO_ENDING) $(TARGET_libdir)/libssl.so.$(v)$(sep))
endef
LIBOPENSSL_COMPAT_TARGET_FINALIZE_HOOKS += LIBOPENSSL_COMPAT_SO_LINKS

libopenssl-compat: | $(TARGET_DIR)
	$(call autotools-package)
