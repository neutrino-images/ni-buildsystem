################################################################################
#
# fakeroot
#
################################################################################

FAKEROOT_VERSION = 1.37.2
FAKEROOT_DIR = fakeroot-$(FAKEROOT_VERSION)
FAKEROOT_SOURCE = fakeroot_$(FAKEROOT_VERSION).orig.tar.gz
FAKEROOT_SITE = https://snapshot.debian.org/archive/debian/20260401T000000Z/pool/main/f/fakeroot

# -----------------------------------------------------------------------------

HOST_FAKEROOT_BINARY = $(HOST_DIR)/bin/fakeroot

# libacl is optional to fakeroot's configure: built here, so that every
# host gets the same fakeroot, whether it has libacl installed or not
HOST_FAKEROOT_DEPENDENCIES = host-acl

# Force capabilities detection off
# For now these are process capabilities (faked) rather than file
# so they're of no real use
HOST_FAKEROOT_CONF_ENV = \
	ac_cv_header_sys_capability_h=no \
	ac_cv_func_capset=no

host-fakeroot: | $(HOST_DIR)
	$(call host-autotools-package)
