################################################################################
#
# edision-firmware
#
################################################################################

# the firmware of the Availink demodulators (avl6261, avl6862) of the
# Edision boxes; as linux-firmware-dvb-fe-avl62x1 and -avl68x2 of
# oe-alliance (meta-oe/recipes-kernel/linux-firmwares)
EDISION_FIRMWARE_VERSION = 824e8de
EDISION_FIRMWARE_DIR = linux-firmware.git
EDISION_FIRMWARE_SOURCE = linux-firmware.git
EDISION_FIRMWARE_SITE = https://github.com/edision-open
EDISION_FIRMWARE_SITE_METHOD = git

EDISION_FIRMWARE_FILES = \
	dvb-fe-avl62x1.fw \
	dvb-fe-avl68x2-dvbc.fw \
	dvb-fe-avl68x2-dvbsx.fw \
	dvb-fe-avl68x2-dvbtx.fw

define EDISION_FIRMWARE_INSTALL_FILES
	$(foreach f,$(EDISION_FIRMWARE_FILES),\
		$(INSTALL_DATA) -D $(PKG_BUILD_DIR)/availink/$(f) $(TARGET_base_libdir)/firmware/availink/$(f)$(sep))
endef
EDISION_FIRMWARE_INDIVIDUAL_HOOKS += EDISION_FIRMWARE_INSTALL_FILES

edision-firmware: | $(TARGET_DIR)
	$(call individual-package)
