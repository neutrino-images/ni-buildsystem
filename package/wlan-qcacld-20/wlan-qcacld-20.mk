################################################################################
#
# wlan-qcacld-20
#
################################################################################

# the driver of the internal QCA6174 (PCIe) Wi-Fi of the osmio4k and
# osmio4kplus; taken from oe-alliance
# (meta-oe/recipes-connectivity/qcom/wlan-qcacld-20.bb), pinned instead
# of AUTOREV
WLAN_QCACLD_20_VERSION = 71dbe91
WLAN_QCACLD_20_DIR = qcacld-2.0.git
WLAN_QCACLD_20_SOURCE = qcacld-2.0.git
WLAN_QCACLD_20_SITE = https://github.com/oe-alliance-drivers
WLAN_QCACLD_20_SITE_METHOD = git

WLAN_QCACLD_20_DEPENDENCIES = kernel

WLAN_QCACLD_20_MAKE_OPTS = \
	KERNEL_SRC=$(BUILD_DIR)/$(KERNEL_DIR)

define WLAN_QCACLD_20_INSTALL_CMDS
	$(INSTALL_DATA) -D $(PKG_BUILD_DIR)/wlan.ko $(TARGET_modulesdir)/extra/wlan.ko
endef

wlan-qcacld-20: | $(TARGET_DIR)
	$(call kernel-module)
