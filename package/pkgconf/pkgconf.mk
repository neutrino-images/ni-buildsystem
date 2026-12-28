################################################################################
#
# pkgconf
#
################################################################################

PKGCONF_VERSION = 2.1.0
PKGCONF_DIR = pkgconf-$(PKGCONF_VERSION)
PKGCONF_SOURCE = pkgconf-$(PKGCONF_VERSION).tar.gz
PKGCONF_SITE = https://distfiles.ariadne.space/pkgconf

# -----------------------------------------------------------------------------

# pkg-config for the box: it looks into the TARGET_DIR of the box HOST_DIR
# is for (host-boxmodel.sh writes it to $(HOST_DIR)/.target-dir)
HOST_PKG_CONFIG_BINARY = $(HOST_DIR)/bin/pkg-config

define HOST_PKGCONF_INSTALL_PKG_CONFIG
	$(INSTALL_EXEC) $(PKG_FILES_DIR)/pkg-config.in $(HOST_PKG_CONFIG_BINARY)
endef
HOST_PKGCONF_HOST_FINALIZE_HOOKS += HOST_PKGCONF_INSTALL_PKG_CONFIG

host-pkgconf: | $(HOST_DIR)
	$(call host-autotools-package)
