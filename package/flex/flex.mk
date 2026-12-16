################################################################################
#
# flex
#
################################################################################

FLEX_VERSION = 2.6.4
FLEX_DIR = flex-$(FLEX_VERSION)
FLEX_SOURCE = flex-$(FLEX_VERSION).tar.gz
FLEX_SITE = https://github.com/westes/flex/files/981163

# -----------------------------------------------------------------------------

HOST_FLEX_DEPENDENCIES = host-m4

# 0001-build-AC_USE_SYSTEM_EXTENSIONS-in-configure.ac.patch
# 0002-build-make-it-possible-to-disable-the-build-of-the-f.patch
# 0003-build-make-it-possible-to-disable-the-build-of-the-d.patch
HOST_FLEX_AUTORECONF = YES

# Don't enable the doc, it requires special tools (help2man) to build.
HOST_FLEX_CONF_OPTS = \
	--disable-doc

host-flex: | $(HOST_DIR)
	$(call host-autotools-package)
