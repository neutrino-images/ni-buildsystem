################################################################################
#
# libopenssl
#
################################################################################

LIBOPENSSL_VERSION = 3.5.9
LIBOPENSSL_DIR = openssl-$(LIBOPENSSL_VERSION)
LIBOPENSSL_SOURCE = openssl-$(LIBOPENSSL_VERSION).tar.gz
LIBOPENSSL_SITE = $(GITHUB)/openssl/openssl/releases/download/openssl-$(LIBOPENSSL_VERSION)

ifeq ($(TARGET_ARCH),arm)
  LIBOPENSSL_TARGET_ARCH = linux-armv4
else ifeq ($(TARGET_ARCH),mips)
  # linux-mips32: assembler for aes, sha and bn; links libatomic itself,
  # which OpenSSL 3 needs on mips32 for its 64-bit atomics
  LIBOPENSSL_TARGET_ARCH = linux-mips32
endif

LIBOPENSSL_CONF_OPTS = \
	--cross-compile-prefix=$(TARGET_CROSS) \
	--prefix=$(prefix) \
	--openssldir=$(sysconfdir)/ssl

# no-async: its jobs (only for engines) use getcontext/setcontext, which
# do not link statically with the toolchain's glibc 2.28 (_rtld_global_ro);
# ofgwrite links libcrypto statically
LIBOPENSSL_CONF_OPTS += \
	$(LIBOPENSSL_TARGET_ARCH) \
	shared \
	threads \
	no-engine \
	no-async \
	no-docs \
	no-tests \
	no-fuzz-afl \
	no-fuzz-libfuzzer

LIBOPENSSL_CONF_OPTS += \
	-fomit-frame-pointer \
	-DOPENSSL_SMALL_FOOTPRINT \
	$(TARGET_CFLAGS) \
	$(TARGET_LDFLAGS) \

define LIBOPENSSL_CONFIGURE_CMDS
	$(CD) $(PKG_BUILD_DIR); \
		./Configure $($(PKG)_CONF_OPTS)
endef

# install serially: install_sw runs build_libs, build_modules and
# build_programs, each of which calls "make depend" and rewrites the Makefile
LIBOPENSSL_MAKE_INSTALL = \
	$(MAKE1)

LIBOPENSSL_MAKE_INSTALL_ARGS = \
	install_sw \
	install_ssldirs

define LIBOPENSSL_TARGET_CLEANUP
	$(TARGET_RM) $(TARGET_bindir)/c_rehash
	$(TARGET_RM) $(TARGET_libdir)/engines-3
	$(TARGET_RM) $(TARGET_sysconfdir)/ssl/ct_log_list.cnf*
	$(TARGET_RM) $(TARGET_sysconfdir)/ssl/misc/{CA.pl,tsget*}
	$(TARGET_RM) $(TARGET_sysconfdir)/ssl/openssl.cnf.dist
endef
LIBOPENSSL_TARGET_FINALIZE_HOOKS += LIBOPENSSL_TARGET_CLEANUP

libopenssl: | $(TARGET_DIR)
	$(call autotools-package)

# -----------------------------------------------------------------------------

HOST_LIBOPENSSL_CONF_ENV = \
	$(HOST_CONFIGURE_ENV)

HOST_LIBOPENSSL_CONF_OPTS = \
	--prefix=$(HOST_DIR) \
	--libdir=lib \
	--openssldir=$(HOST_DIR)/etc/ssl \
	shared \
	no-docs \
	no-tests \
	no-fuzz-afl \
	no-fuzz-libfuzzer

define HOST_LIBOPENSSL_CONFIGURE_CMDS
	$(CD) $(PKG_BUILD_DIR); \
		$($(PKG)_CONF_ENV) ./config $($(PKG)_CONF_OPTS)
endef

HOST_LIBOPENSSL_MAKE_INSTALL = \
	$(MAKE1)

HOST_LIBOPENSSL_MAKE_INSTALL_ARGS = \
	install_sw

host-libopenssl: | $(HOST_DIR)
	$(call host-generic-package)
