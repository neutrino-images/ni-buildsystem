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

# pkg-config for each box, which looks into its TARGET_DIR, is made of
# files/pkg-config.in in HOST_BOXMODEL_DIR (host-boxmodel.sh, PKG_CONFIG)

host-pkgconf: | $(HOST_DIR)
	$(call host-autotools-package)
