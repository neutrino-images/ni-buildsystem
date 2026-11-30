################################################################################
#
# perl
#
################################################################################

PERL_VERSION_MAJOR = 42
PERL_VERSION = 5.$(PERL_VERSION_MAJOR).3
PERL_DIR = perl-$(PERL_VERSION)
PERL_SOURCE = perl-$(PERL_VERSION).tar.xz
PERL_SITE = $(CPAN_MIRROR)/src/5.0

# -----------------------------------------------------------------------------

HOST_PERL_BINARY = $(HOST_DIR)/bin/perl

HOST_PERL_CONF_OPTS = \
	-des \
	-Dprefix="$(HOST_DIR)" \
	-Dcc="$(HOSTCC)" \
	-Dccflags="$(HOST_CFLAGS)" \
	-Dldflags="$(HOST_LDFLAGS)"

define HOST_PERL_CONFIGURE_CMDS
	$(CD) $(PKG_BUILD_DIR); \
		$(HOST_MAKE_ENV) HOSTCC='$(HOSTCC_NOCCACHE)' \
		./Configure $(HOST_PERL_CONF_OPTS)
endef

HOST_PERL_MAKE_INSTALL_ARGS = \
	INSTALL_DEPENDENCE='' install

host-perl: | $(HOST_DIR)
	$(call host-generic-package)
