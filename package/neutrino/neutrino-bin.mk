################################################################################
#
# neutrino-bin
#
################################################################################

NEUTRINO_BIN_DEPENDENCIES = libstb-hal-clean neutrino-clean

# always built: the sources of neutrino and libstb-hal are not in its
# fingerprint, the cache would hand out the binary of older ones
NEUTRINO_BIN_CACHE = NO

define NEUTRINO_BIN_BUILD
	$(MAKE) neutrino \
		LIBSTB_HAL_PKG_FLAGS="$(PKG_NO_DOWNLOAD)" \
		NEUTRINO_PKG_FLAGS="$(PKG_NO_DOWNLOAD) $(PKG_NO_INSTALL)"
endef
NEUTRINO_BIN_INDIVIDUAL_HOOKS += NEUTRINO_BIN_BUILD

define NEUTRINO_BIN_INSTALL
	$(INSTALL_EXEC) -D $(NEUTRINO_OBJ_DIR)/src/neutrino $(TARGET_bindir)/neutrino
endef
NEUTRINO_BIN_INDIVIDUAL_HOOKS += NEUTRINO_BIN_INSTALL

ifneq ($(DEBUG),yes)
define NEUTRINO_BIN_STRIP
	$(TARGET_STRIP) $(TARGET_bindir)/neutrino
endef
NEUTRINO_BIN_TARGET_FINALIZE_HOOKS += NEUTRINO_BIN_STRIP
endif

neutrino-bin: | $(TARGET_DIR)
	$(call virtual-package,$(PKG_NO_TOUCH))
