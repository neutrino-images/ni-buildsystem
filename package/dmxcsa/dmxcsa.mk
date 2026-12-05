################################################################################
#
# dmxcsa
#
################################################################################

# The in-kernel CSA-ALT descrambler, prebuilt per box and kernel; there are no
# sources. Taken from oe-alliance-core meta-oe/recipes-kernel/dmxcsa.
DMXCSA_VERSION = 2.0-preview3
DMXCSA_DIR =
DMXCSA_SITE = https://github.com/oe-alliance-kernels/dmxcsa-modules/releases/download/$(DMXCSA_VERSION)

# the oe-alliance machine name of each box in DMXCSA_BOXMODELS
DMXCSA_MACHINE_hd51 = mutant51
DMXCSA_MACHINE_bre2ze4k = bre2ze4k
DMXCSA_MACHINE_h7 = zgemmah7
DMXCSA_MACHINE_e4hdultra = e4hdultra
DMXCSA_MACHINE_protek4k = protek4k
DMXCSA_MACHINE_hd60 = mutant60
DMXCSA_MACHINE_hd61 = ax61
DMXCSA_MACHINE_multibox = maxytecmulti
DMXCSA_MACHINE_multiboxse = maxytecmultise
DMXCSA_MACHINE_vusolo4k = vusolo4k
DMXCSA_MACHINE_vuduo4k = vuduo4k
DMXCSA_MACHINE_vuduo4kse = vuduo4kse
DMXCSA_MACHINE_vuultimo4k = vuultimo4k
DMXCSA_MACHINE_vuzero4k = vuzero4k
DMXCSA_MACHINE_vuuno4k = vuuno4k
DMXCSA_MACHINE_vuuno4kse = vuuno4kse
DMXCSA_MACHINE_vuduo = vuduo

DMXCSA_MODULE = dmxcsa-$(DMXCSA_MACHINE_$(BOXMODEL))-$(KERNEL_VERSION).ko

# the release names the module the same in every version, so the downloaded
# file carries the version (as oe-alliance does)
DMXCSA_SOURCE = dmxcsa-$(DMXCSA_VERSION)-$(DMXCSA_MACHINE_$(BOXMODEL))-$(KERNEL_VERSION).ko

define DMXCSA_DOWNLOAD
	if [ ! -f $(DL_DIR)/$(DMXCSA_SOURCE) ]; then \
	  curl -fsSL -o $(DL_DIR)/$(DMXCSA_SOURCE).tmp $(DMXCSA_SITE)/$(DMXCSA_MODULE) && \
	  mv $(DL_DIR)/$(DMXCSA_SOURCE).tmp $(DL_DIR)/$(DMXCSA_SOURCE); \
	fi
endef
DMXCSA_INDIVIDUAL_HOOKS += DMXCSA_DOWNLOAD

# The hd5x modules are built against oe-alliance's kernel and toolchain: their
# symbol CRCs (CONFIG_MODVERSIONS) do not match our kernel, which refuses them
# ("disagrees about version of symbol"). Without the __versions section the
# kernel loads them like 'modprobe --force-modversion' (CONFIG_MODULE_FORCE_LOAD);
# the vermagic still has to match. The other boxes have no MODVERSIONS, their
# modules no such section.
define DMXCSA_INSTALL_MODULE
	$(INSTALL) -d $(TARGET_modulesdir)/extra
	$(TARGET_OBJCOPY) --remove-section=__versions \
		$(DL_DIR)/$(DMXCSA_SOURCE) $(TARGET_modulesdir)/extra/dmxcsa.ko
	chmod 0644 $(TARGET_modulesdir)/extra/dmxcsa.ko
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
	$(call individual-package,$(PKG_NO_DOWNLOAD) $(PKG_NO_EXTRACT) $(PKG_NO_PATCHES))
