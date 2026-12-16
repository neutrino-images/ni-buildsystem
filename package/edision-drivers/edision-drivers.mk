################################################################################
#
# edision-drivers
#
################################################################################

# as edision-dvb-modules of oe-alliance (meta-edision); the osmini4k comes
# without brcmstb-decoder
OSMINI4K_DRIVERS_VERSION = 20211228
OSMINI4K_DRIVERS_DIR = osmini4k-drivers
OSMINI4K_DRIVERS_SOURCE = osmini4k-drivers-$(KERNEL_VERSION)-$(OSMINI4K_DRIVERS_VERSION).zip
OSMINI4K_DRIVERS_SITE = https://source.mynonpublic.com/edision

OSMIO4K_DRIVERS_VERSION = 20211228
OSMIO4K_DRIVERS_DIR = osmio4k-drivers
OSMIO4K_DRIVERS_SOURCE = osmio4k-drivers-$(KERNEL_VERSION)-$(OSMIO4K_DRIVERS_VERSION).zip
OSMIO4K_DRIVERS_SITE = https://source.mynonpublic.com/edision

OSMIO4KPLUS_DRIVERS_VERSION = 20211228
OSMIO4KPLUS_DRIVERS_DIR = osmio4kplus-drivers
OSMIO4KPLUS_DRIVERS_SOURCE = osmio4kplus-drivers-$(KERNEL_VERSION)-$(OSMIO4KPLUS_DRIVERS_VERSION).zip
OSMIO4KPLUS_DRIVERS_SITE = https://source.mynonpublic.com/edision

osmini4k-drivers \
osmio4k-drivers \
osmio4kplus-drivers: edision-drivers

# -----------------------------------------------------------------------------

EDISION_DRIVERS_VERSION = $($(call UPPERCASE,$(BOXMODEL))_DRIVERS_VERSION)
EDISION_DRIVERS_DIR = $($(call UPPERCASE,$(BOXMODEL))_DRIVERS_DIR)
EDISION_DRIVERS_SOURCE = $($(call UPPERCASE,$(BOXMODEL))_DRIVERS_SOURCE)
EDISION_DRIVERS_SITE = $($(call UPPERCASE,$(BOXMODEL))_DRIVERS_SITE)

# fix non-existing subdir in zip
EDISION_DRIVERS_EXTRACT_DIR = $($(PKG)_DIR)

define EDISION_DRIVERS_INSTALL_MODULES
	$(INSTALL) -d $(TARGET_modulesdir)/extra
	$(INSTALL_COPY) $(PKG_BUILD_DIR)/*.ko $(TARGET_modulesdir)/extra
endef
EDISION_DRIVERS_INDIVIDUAL_HOOKS += EDISION_DRIVERS_INSTALL_MODULES

define EDISION_DRIVERS_LINUX_RUN_DEPMOD
	$(LINUX_RUN_DEPMOD)
endef
EDISION_DRIVERS_TARGET_FINALIZE_HOOKS += EDISION_DRIVERS_LINUX_RUN_DEPMOD

edision-drivers: | $(TARGET_DIR)
	$(call individual-package)
