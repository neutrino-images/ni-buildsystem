################################################################################
#
# heimdal
#
################################################################################

HEIMDAL_VERSION = 8c3c97bdf6c06200418f1a85aa22beaa441c6b23
HEIMDAL_DIR = heimdal-$(HEIMDAL_VERSION)
HEIMDAL_SOURCE = heimdal-$(HEIMDAL_VERSION).tar.gz
HEIMDAL_SITE = $(call github,heimdal,heimdal,$(HEIMDAL_VERSION))

# -----------------------------------------------------------------------------

# * Only the host tools asn1_compile and compile_et are needed;
#   samba4 uses them to build its embedded heimdal when cross-compiling.

HOST_HEIMDAL_DEPENDENCIES = host-ncurses host-pkgconf

HOST_HEIMDAL_AUTORECONF = YES

# Don't use compile_et from e2fsprogs as it raises a build failure with samba4
HOST_HEIMDAL_CONF_ENV = \
	ac_cv_prog_COMPILE_ET=no \
	MAKEINFO=true \
	LIBS=-lcrypt

HOST_HEIMDAL_CONF_OPTS = \
	--without-openldap \
	--without-capng \
	--with-db-type-preference= \
	--without-sqlite3 \
	--without-libintl \
	--without-openssl \
	--without-berkeley-db \
	--without-readline \
	--without-libedit \
	--without-hesiod \
	--without-x \
	--disable-mdb-db \
	--disable-ndbm-db \
	--disable-heimdal-documentation

# compile_et isn't installed by default. Use libtool to install the real
# binary instead of its wrapper script, which points into the build dir.
define HOST_HEIMDAL_INSTALL_BINARIES
	$(CD) $(PKG_BUILD_DIR); \
		./libtool --mode=install $(INSTALL_EXEC) lib/com_err/compile_et $(HOST_DIR)/bin/compile_et
	ln -sf ../libexec/heimdal/slc $(HOST_DIR)/bin/slc
endef
HOST_HEIMDAL_POST_INSTALL_HOOKS += HOST_HEIMDAL_INSTALL_BINARIES

host-heimdal: | $(HOST_DIR)
	$(call host-autotools-package)
