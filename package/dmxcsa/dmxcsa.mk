################################################################################
#
# dmxcsa
#
################################################################################

# The in-kernel CSA-ALT descrambler, prebuilt per box and kernel; there are no
# sources. Taken from oe-alliance-core meta-oe/recipes-kernel/dmxcsa; from
# 2.0.0 on the release carries modules built against the neutrino-images
# kernels, named after our BOXMODEL (dmxcsa-ni_<boxmodel>-<kernel>.ko).
DMXCSA_VERSION = 2.0.0
DMXCSA_DIR =
DMXCSA_SOURCE = dmxcsa-ni_$(BOXMODEL)-$(KERNEL_VERSION).ko
# the Edision boxes run the kernel of oe-alliance as it is (linux-edision
# 5.15 with the same patches), so they take its module
ifeq ($(BOXSERIES),edision4k)
DMXCSA_SOURCE = dmxcsa-$(BOXMODEL)-$(KERNEL_VERSION).ko
endif
DMXCSA_SITE = https://github.com/oe-alliance-kernels/dmxcsa-modules/releases/download/$(DMXCSA_VERSION)

# built against our kernels, so their symbol CRCs match and the module is
# installed as it comes
define DMXCSA_INSTALL_MODULE
	$(INSTALL_DATA) -D $(DL_DIR)/$(DMXCSA_SOURCE) $(TARGET_modulesdir)/extra/dmxcsa.ko
endef
DMXCSA_INDIVIDUAL_HOOKS += DMXCSA_INSTALL_MODULE

# started in runlevel S like in oe-alliance, before the camd and neutrino
define DMXCSA_INSTALL_INIT_SCRIPT
	$(INSTALL_EXEC) -D $(PKG_FILES_DIR)/dmxcsa.init $(TARGET_sysconfdir)/init.d/dmxcsa
	$(UPDATE-RC.D) dmxcsa start 66 S .
endef
DMXCSA_INDIVIDUAL_HOOKS += DMXCSA_INSTALL_INIT_SCRIPT

define DMXCSA_LINUX_RUN_DEPMOD
	$(LINUX_RUN_DEPMOD)
endef
DMXCSA_TARGET_FINALIZE_HOOKS += DMXCSA_LINUX_RUN_DEPMOD

dmxcsa: | $(TARGET_DIR)
	$(call individual-package,$(PKG_NO_EXTRACT) $(PKG_NO_PATCHES))
