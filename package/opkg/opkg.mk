################################################################################
#
# opkg
#
################################################################################

OPKG_VERSION = 0.10.0
OPKG_DIR = opkg-$(OPKG_VERSION)
OPKG_SOURCE = opkg-$(OPKG_VERSION).tar.gz
OPKG_SITE = https://downloads.yoctoproject.org/releases/opkg

OPKG_DEPENDENCIES = libarchive

# without libsolv, opkg resolves the dependencies itself; the .ipk are packed
# with gzip only (package/pkg-ipk.mk)
OPKG_CONF_OPTS = \
	-DCMAKE_SKIP_INSTALL_RPATH=ON \
	-DSYSCONFDIR="$(sysconfdir)" \
	-DVARDIR="$(localstatedir)" \
	-DUSE_SOLVER_LIBSOLV=OFF \
	-DWITH_CURL=OFF \
	-DWITH_GPGME=OFF \
	-DWITH_XZ=OFF

# opkg puts the scripts in there before depmod and ldconfig in PATH
define OPKG_TARGET_CLEANUP
	$(TARGET_RM) $(TARGET_datadir)/opkg
endef
OPKG_TARGET_FINALIZE_HOOKS += OPKG_TARGET_CLEANUP

define OPKG_INSTALL_DIRECTORIES
	$(INSTALL) -d $(TARGET_libdir)/opkg
	$(INSTALL) -d $(TARGET_sysconfdir)/opkg
endef
OPKG_TARGET_FINALIZE_HOOKS += OPKG_INSTALL_DIRECTORIES

# the image is the package ni-image of the box's architecture (see
# rootfs-opkg-status in make/target-rootfs.mk), and so are the .ipk add-ons
# (package/pkg-ipk.mk); opkg ignores packages of an architecture not listed
define OPKG_INSTALL_CONF
	{ \
		echo "dest root /"; \
		echo "arch all 1"; \
		echo "arch noarch 1"; \
		$(if $(NI_OPKG_GROUP_BOXTYPE),echo "arch $(NI_OPKG_GROUP_BOXTYPE) 3";) \
		$(if $(NI_OPKG_GROUP),echo "arch $(NI_OPKG_GROUP) 5";) \
		echo "arch $(BOXMODEL) 10"; \
	} > $(TARGET_sysconfdir)/opkg/opkg.conf
endef
OPKG_TARGET_FINALIZE_HOOKS += OPKG_INSTALL_CONF

# 'opkg remove --autoremove' goes one step deep only; opkg-autoremove removes
# what is left unneeded until nothing is (used by neutrino's Paketverwaltung)
define OPKG_INSTALL_AUTOREMOVE
	$(INSTALL_EXEC) -D $(PKG_FILES_DIR)/opkg-autoremove $(TARGET_bindir)/opkg-autoremove
endef
OPKG_TARGET_FINALIZE_HOOKS += OPKG_INSTALL_AUTOREMOVE

opkg: | $(TARGET_DIR)
	$(call cmake-package)

# -----------------------------------------------------------------------------

# installs the .ipk into the root filesystem of the image (rootfs-ipk in
# make/target-rootfs.mk)
HOST_OPKG_DEPENDENCIES = host-libarchive

# HOST_CFLAGS and the rpath are for the libarchive of HOST_DIR: libopkg links
# it, but does not ask for its headers
HOST_OPKG_CONF_OPTS = \
	-DCMAKE_C_FLAGS="$(HOST_CFLAGS)" \
	-DCMAKE_INSTALL_LIBDIR="lib" \
	-DCMAKE_INSTALL_RPATH="$(HOST_DIR)/lib" \
	-DSYSCONFDIR="$(HOST_DIR)/etc" \
	-DVARDIR="$(HOST_DIR)/var" \
	-DUSE_SOLVER_LIBSOLV=OFF \
	-DWITH_CURL=OFF \
	-DWITH_GPGME=OFF \
	-DWITH_XZ=OFF

HOST_OPKG_BINARY = $(HOST_DIR)/bin/opkg

host-opkg: | $(HOST_DIR)
	$(call host-cmake-package)
