################################################################################
#
# attr
#
################################################################################

ATTR_VERSION = 2.6.0
ATTR_DIR = attr-$(ATTR_VERSION)
ATTR_SOURCE = attr-$(ATTR_VERSION).tar.xz
ATTR_SITE = https://download.savannah.nongnu.org/releases/attr

# -----------------------------------------------------------------------------

HOST_ATTR_CONF_OPTS = \
	--disable-nls

host-attr: | $(HOST_DIR)
	$(call host-autotools-package)
