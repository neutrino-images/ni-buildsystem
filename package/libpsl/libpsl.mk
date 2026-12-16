################################################################################
#
# libpsl
#
################################################################################

LIBPSL_VERSION = 0.21.5
LIBPSL_DIR = libpsl-$(LIBPSL_VERSION)
LIBPSL_SOURCE = libpsl-$(LIBPSL_VERSION).tar.gz
LIBPSL_SITE = https://github.com/rockdaboot/libpsl/releases/download/$(LIBPSL_VERSION)

# The public suffix list built in (libsoup: cookies and the like are not
# set for whole suffixes such as co.uk); the release tarball comes without
# it, the list of a fixed commit of publicsuffix/list is fetched. No IDN
# library: the list is used as it is.
LIBPSL_LIST_VERSION = 52389f110536e0a394bb64e93ed532183506f2da
LIBPSL_LIST_SITE = https://raw.githubusercontent.com/publicsuffix/list/$(LIBPSL_LIST_VERSION)
LIBPSL_LIST_SOURCE = public_suffix_list.dat

define LIBPSL_GET_LIST
	$(call DOWNLOAD,$(LIBPSL_LIST_SITE),$(LIBPSL_LIST_SOURCE))
	$(INSTALL_DATA) -D $(DL_DIR)/$(LIBPSL_LIST_SOURCE) $(PKG_BUILD_DIR)/list/public_suffix_list.dat
endef
LIBPSL_PRE_CONFIGURE_HOOKS += LIBPSL_GET_LIST

LIBPSL_CONF_OPTS = \
	-Druntime=no \
	-Dbuiltin=true \
	-Dtests=false \
	-Ddocs=false

define LIBPSL_TARGET_CLEANUP
	$(TARGET_RM) $(TARGET_bindir)/psl $(TARGET_bindir)/psl-make-dafsa
endef
LIBPSL_TARGET_FINALIZE_HOOKS += LIBPSL_TARGET_CLEANUP

libpsl: | $(TARGET_DIR)
	$(call meson-package)
