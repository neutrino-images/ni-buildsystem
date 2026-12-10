################################################################################
#
# acl
#
################################################################################

ACL_VERSION = 2.4.0
ACL_DIR = acl-$(ACL_VERSION)
ACL_SOURCE = acl-$(ACL_VERSION).tar.xz
ACL_SITE = https://download.savannah.nongnu.org/releases/acl

# -----------------------------------------------------------------------------

HOST_ACL_DEPENDENCIES = host-attr

HOST_ACL_CONF_OPTS = \
	--disable-nls

host-acl: | $(HOST_DIR)
	$(call host-autotools-package)
