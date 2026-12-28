#
# makefile to build linux-kernel
#
# -----------------------------------------------------------------------------

# arm hd51/bre2ze4k/h7/e4hdultra/protek4k
GFUTURES_4_10_PATCH = \
	gfutures/4_10_0001-export_pmpoweroffprepare.patch \
	gfutures/4_10_0002-TBS-fixes-for-4.10-kernel.patch \
	gfutures/4_10_0003-Support-TBS-USB-drivers-for-4.6-kernel.patch \
	gfutures/4_10_0004-TBS-fixes-for-4.6-kernel.patch \
	gfutures/4_10_0005-STV-Add-PLS-support.patch \
	gfutures/4_10_0006-STV-Add-SNR-Signal-report-parameters.patch \
	gfutures/4_10_0007-blindscan2.patch \
	gfutures/4_10_0007-stv090x-optimized-TS-sync-control.patch \
	gfutures/4_10_add-more-devices-rtl8xxxu.patch \
	gfutures/4_10_bitsperlong.patch \
	gfutures/4_10_blacklist_mmc0.patch \
	gfutures/4_10_dvbs2x.patch \
	gfutures/4_10_reserve_dvb_adapter_0.patch \
	gfutures/4_10_t230c2.patch \
	binutils/fix-binutils-2.41-v5-piggy-head-procv7.patch

GFUTURES_4_10_PATCH += \
	gfutures/linux-4.10.12-dvb-core-section-callback-uaf-guard.patch

# arm hd60/hd61/multibox/multiboxse
# the 4.4.176 sources of gfutures/maxytec (20210920, as in oe-alliance) already
# carry remote, log2, const register, dib7000, dvb-usb, the module.h and
# compiler_attributes.h fixes and half of the buffer size fix; the wifi
# backport of 4.4.183 is left out, like in oe-alliance
GFUTURES_4_4_PATCH = \
	gfutures/0004-linux-fix-buffer-size-warning-error.patch \
	gfutures/0005-xbox-one-tuner-4.4.patch \
	gfutures/0006-dvb-media-tda18250-support-for-new-silicon-tuner.patch \
	gfutures/0007-dvb-mn88472-staging.patch \
	gfutures/0008-HauppaugeWinTV-dualHD.patch \
	gfutures/0012-move-default-dialect-to-SMB3.patch \
	gfutures/0016-mn88472_reset_stream_ID_reg_if_no_PLP_given.patch \
	binutils/fix-binutils-2.41-v3-head-piggy-gzip-procv7.patch

GFUTURES_4_4_PATCH += \
	gfutures/linux-4.4.176-dvb-core-section-callback-uaf-guard.patch

# arm osmini4k/osmio4k/osmio4kplus; as linux-edision_5.15 of oe-alliance
EDISION_5_15_PATCH = \
	edision/5_15_0001-ata-ahci-fix-enum-constants-for-gcc-13.patch \
	edision/5_15_0002-kallsyms-re-export-kallsyms_lookup_name-for-out-of-tree-modules.patch \
	edision/5_15_openssl-engine-stubs.patch

# arm vuduo
VUPLUS_3_9_PATCH = \
	vuplus/3_9_0001-rt2800usb-add-support-for-rt55xx.patch \
	vuplus/3_9_0001-stv090x-optimized-TS-sync-control.patch \
	vuplus/3_9_0001-STV-Add-PLS-support.patch \
	vuplus/3_9_0001-STV-Add-SNR-Signal-report-parameters.patch \
	vuplus/3_9_0001-Support-TBS-USB-drivers-3.9.patch \
	vuplus/3_9_01-10-si2157-Silicon-Labs-Si2157-silicon-tuner-driver.patch \
	vuplus/3_9_02-10-si2168-Silicon-Labs-Si2168-DVB-T-T2-C-demod-driver.patch \
	vuplus/3_9_add-dmx-source-timecode.patch \
	vuplus/3_9_af9015-output-full-range-SNR.patch \
	vuplus/3_9_af9033-output-full-range-SNR.patch \
	vuplus/3_9_as102-adjust-signal-strength-report.patch \
	vuplus/3_9_as102-scale-MER-to-full-range.patch \
	vuplus/3_9_blindscan2.patch \
	vuplus/3_9_cinergy_s2_usb_r2.patch \
	vuplus/3_9_CONFIG_DVB_SP2.patch \
	vuplus/3_9_cxd2820r-output-full-range-SNR.patch \
	vuplus/3_9_dvbsky-t330.patch \
	vuplus/3_9_dvb-usb-dib0700-disable-sleep.patch \
	vuplus/3_9_dvb_usb_disable_rc_polling.patch \
	vuplus/3_9_fix-dvb-siano-sms-order.patch \
	vuplus/3_9_fix_fuse_for_linux_mips_3-9.patch \
	vuplus/3_9_genksyms_fix_typeof_handling.patch \
	vuplus/3_9_it913x-switch-off-PID-filter-by-default.patch \
	vuplus/3_9_linux-3.9-gcc-4.9.3-build-error-fixed.patch \
	vuplus/3_9_linux-sata_bcm.patch \
	vuplus/3_9_mxl5007t-add-no_probe-and-no_reset-parameters.patch \
	vuplus/3_9_nfs-max-rwsize-8k.patch \
	vuplus/3_9_rt2800usb_fix_warn_tx_status_timeout_to_dbg.patch \
	vuplus/3_9_rtl8187se-fix-warnings.patch \
	vuplus/3_9_rtl8712-fix-warnings.patch \
	vuplus/3_9_tda18271-advertise-supported-delsys.patch \
	vuplus/3_9_test.patch \
	binutils/fix-binutils-2.41-v1-piggy-gzip.patch \
	gcc/fix-gcc-header.patch

# arm vusolo4k/vuultimo4k/vuuno4k
VUPLUS_3_14_PATCH = \
	vuplus/3_14_bcm_genet_disable_warn.patch \
	vuplus/3_14_linux_dvb-core.patch \
	vuplus/3_14_dvbs2x.patch \
	vuplus/3_14_dmx_source_dvr.patch \
	vuplus/3_14_rt2800usb_fix_warn_tx_status_timeout_to_dbg.patch \
	vuplus/3_14_usb_core_hub_msleep.patch \
	vuplus/3_14_rtl8712_fix_build_error.patch \
	vuplus/3_14_fix-linker-issue-undefined-reference.patch \
	vuplus/3_14_0001-Support-TBS-USB-drivers.patch \
	vuplus/3_14_0001-STV-Add-PLS-support.patch \
	vuplus/3_14_0001-STV-Add-SNR-Signal-report-parameters.patch \
	vuplus/3_14_0001-stv090x-optimized-TS-sync-control.patch \
	vuplus/3_14_blindscan2.patch \
	vuplus/3_14_genksyms_fix_typeof_handling.patch \
	vuplus/3_14_0001-tuners-tda18273-silicon-tuner-driver.patch \
	vuplus/3_14_01-10-si2157-Silicon-Labs-Si2157-silicon-tuner-driver.patch \
	vuplus/3_14_02-10-si2168-Silicon-Labs-Si2168-DVB-T-T2-C-demod-driver.patch \
	vuplus/3_14_0003-cxusb-Geniatech-T230-support.patch \
	vuplus/3_14_CONFIG_DVB_SP2.patch \
	vuplus/3_14_dvbsky.patch \
	vuplus/3_14_rtl2832u-2.patch \
	vuplus/3_14_0004-log2-give-up-on-gcc-constant-optimizations.patch \
	vuplus/3_14_0005-uaccess-dont-mark-register-as-const.patch \
	vuplus/3_14_0006-makefile-disable-warnings.patch \
	vuplus/3_14_linux_dvb_adapter.patch \
	binutils/fix-binutils-2.41-v1-piggy-gzip.patch \
	gcc/fix-gcc-header.patch

# arm vuduo4k/vuduo4kse/vuzero4k/vuuno4kse
VUPLUS_4_1_PATCH = \
	vuplus/4_1_linux_dvb_adapter.patch \
	vuplus/4_1_linux_dvb-core.patch \
	vuplus/4_1_linux_4_1_45_dvbs2x.patch \
	vuplus/4_1_dmx_source_dvr.patch \
	vuplus/4_1_bcmsysport_4_1_45.patch \
	vuplus/4_1_linux_usb_hub.patch \
	vuplus/4_1_0001-regmap-add-regmap_write_bits.patch \
	vuplus/4_1_0002-af9035-fix-device-order-in-ID-list.patch \
	vuplus/4_1_0003-Add-support-for-dvb-usb-stick-Hauppauge-WinTV-soloHD.patch \
	vuplus/4_1_0004-af9035-add-USB-ID-07ca-0337-AVerMedia-HD-Volar-A867.patch \
	vuplus/4_1_0005-Add-support-for-EVOLVEO-XtraTV-stick.patch \
	vuplus/4_1_0006-dib8000-Add-support-for-Mygica-Geniatech-S2870.patch \
	vuplus/4_1_0007-dib0700-add-USB-ID-for-another-STK8096-PVR-ref-desig.patch \
	vuplus/4_1_0008-add-Hama-Hybrid-DVB-T-Stick-support.patch \
	vuplus/4_1_0009-Add-Terratec-H7-Revision-4-to-DVBSky-driver.patch \
	vuplus/4_1_0010-media-Added-support-for-the-TerraTec-T1-DVB-T-USB-tu.patch \
	vuplus/4_1_0011-media-tda18250-support-for-new-silicon-tuner.patch \
	vuplus/4_1_0012-media-dib0700-add-support-for-Xbox-One-Digital-TV-Tu.patch \
	vuplus/4_1_0013-mn88472-Fix-possible-leak-in-mn88472_init.patch \
	vuplus/4_1_0014-staging-media-Remove-unneeded-parentheses.patch \
	vuplus/4_1_0015-staging-media-mn88472-simplify-NULL-tests.patch \
	vuplus/4_1_0016-mn88472-fix-typo.patch \
	vuplus/4_1_0017-mn88472-finalize-driver.patch \
	vuplus/4_1_0001-dvb-usb-fix-a867.patch \
	vuplus/4_1_0001-Support-TBS-USB-drivers-for-4.1-kernel.patch \
	vuplus/4_1_0001-TBS-fixes-for-4.1-kernel.patch \
	vuplus/4_1_0001-STV-Add-PLS-support.patch \
	vuplus/4_1_0001-STV-Add-SNR-Signal-report-parameters.patch \
	vuplus/4_1_blindscan2.patch \
	vuplus/4_1_0001-stv090x-optimized-TS-sync-control.patch \
	vuplus/4_1_0002-log2-give-up-on-gcc-constant-optimizations.patch \
	vuplus/4_1_0003-uaccess-dont-mark-register-as-const.patch \
	gcc/fix-gcc-header.patch

# -----------------------------------------------------------------------------

HD51_PATCH = \
	$(GFUTURES_4_10_PATCH)

BRE2ZE4K_PATCH = \
	$(GFUTURES_4_10_PATCH)

H7_PATCH = \
	$(GFUTURES_4_10_PATCH)

E4HDULTRA_PATCH = \
	$(GFUTURES_4_10_PATCH)

PROTEK4K_PATCH = \
	$(GFUTURES_4_10_PATCH)

HD60_PATCH = \
	$(GFUTURES_4_4_PATCH)

HD61_PATCH = \
	$(GFUTURES_4_4_PATCH)

MULTIBOX_PATCH = \
	$(GFUTURES_4_4_PATCH)

MULTIBOXSE_PATCH = \
	$(GFUTURES_4_4_PATCH)

OSMINI4K_PATCH = \
	$(EDISION_5_15_PATCH)

OSMIO4K_PATCH = \
	$(EDISION_5_15_PATCH)

OSMIO4KPLUS_PATCH = \
	$(EDISION_5_15_PATCH)

VUSOLO4K_PATCH = \
	$(VUPLUS_3_14_PATCH) \
	vuplus/3_14_linux_rpmb_not_alloc.patch \
	vuplus/3_14_fix_mmc_3.14.28-1.10.patch

VUDUO4K_PATCH = \
	$(VUPLUS_4_1_PATCH) \
	binutils/fix-binutils-2.41-v1-piggy-gzip.patch

VUDUO4KSE_PATCH = \
	$(VUPLUS_4_1_PATCH) \
	binutils/fix-binutils-2.41-v1-piggy-gzip.patch

VUULTIMO4K_PATCH = \
	$(VUPLUS_3_14_PATCH) \
	vuplus/3_14_bcmsysport_3.14.28-1.12.patch \
	vuplus/3_14_linux_prevent_usb_dma_from_bmem.patch

VUZERO4K_PATCH = \
	$(VUPLUS_4_1_PATCH) \
	vuplus/4_1_bcmgenet-recovery-fix.patch \
	vuplus/4_1_linux_rpmb_not_alloc.patch \
	binutils/fix-binutils-2.41-v2-piggy-gzip-xzkern.patch

VUUNO4K_PATCH = \
	$(VUPLUS_3_14_PATCH) \
	vuplus/3_14_bcmsysport_3.14.28-1.12.patch \
	vuplus/3_14_linux_prevent_usb_dma_from_bmem.patch

VUUNO4KSE_PATCH = \
	$(VUPLUS_4_1_PATCH) \
	vuplus/4_1_bcmgenet-recovery-fix.patch \
	vuplus/4_1_linux_rpmb_not_alloc.patch \
	binutils/fix-binutils-2.41-v2-piggy-gzip-xzkern.patch

VUDUO_PATCH = \
	$(VUPLUS_3_9_PATCH)

# -----------------------------------------------------------------------------

# Older versions break on gcc 10+ because of redefined symbols; newer ones
# (5.x) generate the lexer at build time and have no _shipped file
define LINUX_FIX_YYLLOC
	$(Q)if [ -f $(BUILD_DIR)/$(KERNEL_DIR)/scripts/dtc/dtc-lexer.lex.c_shipped ]; then \
		$(SED) 's/^YYLTYPE yylloc;/extern YYLTYPE yylloc;/' $(BUILD_DIR)/$(KERNEL_DIR)/scripts/dtc/dtc-lexer.lex.c_shipped; \
	fi
endef

# fixes for new compilers and binutils, as kernel-fixups.bbclass of oe-alliance
define LINUX_FIXUPS
	$(SHELL) $(PKG_FILES_DIR)/kernel-fixups.sh $(BUILD_DIR)/$(KERNEL_DIR)
endef

# -----------------------------------------------------------------------------

LINUX_KERNEL_MAKE_VARS = \
	$(KERNEL_MAKE_VARS) \
	INSTALL_MOD_PATH=$(KERNEL_MODULES_DIR) \
	INSTALL_HDR_PATH=$(KERNEL_HEADERS_DIR)

# compiler flags as in the linux-* recipes of oe-alliance, for gcc 16; with
# -fgnu89-inline for 3.9 and 3.14 in addition, where 'extern inline' still
# means gnu89 inline (later kernels mark their inline as gnu_inline)
ifeq ($(KERNEL_VERSION),4.10.12)
LINUX_KERNEL_MAKE_VARS += \
	EXTRA_CFLAGS="-std=gnu17 -Wno-attribute-alias"
else ifeq ($(KERNEL_VERSION),$(filter $(KERNEL_VERSION),4.4.176 4.1.45-1.17 4.1.20-1.9))
LINUX_KERNEL_MAKE_VARS += \
	EXTRA_CFLAGS=-Wno-attribute-alias
else ifeq ($(KERNEL_VERSION),$(filter $(KERNEL_VERSION),3.14.28-1.8 3.14.28-1.12 3.9.6))
# the kernel modules of other sources include its headers, so they are
# built with these too (KERNEL_MODULE_MAKE_VARS)
LINUX_KERNEL_KCFLAGS = -std=gnu17 -fgnu89-inline \
		-Wno-error=incompatible-pointer-types \
		-Wno-error=address-of-packed-member \
		-Wno-error=unused-result \
		-Wno-error=format-overflow \
		-Wno-error=stringop-overflow \
		-Wno-error=unused-variable \
		-Wno-error=int-conversion \
		-Wno-error=array-parameter \
		-Wno-error=unused-function \
		-Wno-error=stringop-overread
LINUX_KERNEL_MAKE_VARS += \
	KCFLAGS="$(LINUX_KERNEL_KCFLAGS)"
endif

# silentoldconfig is gone since 4.19
ifeq ($(KERNEL_VERSION),$(filter $(KERNEL_VERSION),5.15.0))
LINUX_KERNEL_OLDCONFIG = olddefconfig
else
LINUX_KERNEL_OLDCONFIG = silentoldconfig
endif

# -----------------------------------------------------------------------------
#
# The kernel is a package (generic-package): its images go to
# $(KERNEL_BOOT_DIR) in TARGET_DIR, for the flash images (make/flash-images.mk)
# and the update of a coolstream box ($(TARGET_localstatedir)/update);
# these are not packed (IPK_FILES_EXCLUDE), the modules are: the .ipk of the
# kernel. Like any package it comes from the cache (package/pkg-cache.mk)
# when nothing changed; its build directory is kept for the kernel modules
# of other sources (kernel-module), which a kernel from the cache does not
# have: such a module builds the kernel's tree first (kernel.tree).

KERNEL_KEEP_BUILD_DIR = YES
KERNEL_CACHE = YES

KERNEL_IPK_DESCRIPTION = Linux kernel $(KERNEL_VERSION): its modules
KERNEL_IPK_SECTION = base
KERNEL_IPK_ESSENTIAL = YES

# a kernel from git (coolstream) is copied from its checkout in SOURCE_DIR
ifeq ($(KERNEL_SOURCE),git)
KERNEL_PKG_FLAGS = $(PKG_NO_DOWNLOAD) $(PKG_NO_EXTRACT)

define KERNEL_EXTRACT_GIT
	$(CD) $(SOURCE_DIR)/$(NI_LINUX_KERNEL); \
		git checkout $(KERNEL_BRANCH)
	tar -C $(SOURCE_DIR) --exclude-vcs -cp $(NI_LINUX_KERNEL) | tar -C $(BUILD_DIR) -x
	$(CD) $(BUILD_DIR); \
		mv $(NI_LINUX_KERNEL) $(KERNEL_DIR)
endef
KERNEL_PRE_PATCH_HOOKS += KERNEL_EXTRACT_GIT
else
KERNEL_POST_PATCH_HOOKS += LINUX_FIX_YYLLOC
ifneq ($(BOXTYPE),coolstream)
KERNEL_POST_PATCH_HOOKS += LINUX_FIXUPS
endif
endif

# make/environment-linux.mk (version, source, config, make variables of the
# kernel) goes into the fingerprint; for a kernel from git the commit of its
# branch, with what differs from it in the checkout; and the DTB from
# ni-drivers-bin it is put together with.
KERNEL_CACHE_INPUTS = \
	linux $(call pkg-cache-hash-files,make/environment-linux.mk) \
	$(if $(filter $(KERNEL_SOURCE),git),git $(shell \
		clone=$(SOURCE_DIR)/$(NI_LINUX_KERNEL); \
		git -C $$clone rev-parse -q --verify '$(KERNEL_BRANCH)^{commit}' 2>/dev/null || echo none; \
		cd $$clone 2>/dev/null && { git diff $(KERNEL_BRANCH); git ls-files -o --exclude-standard -z | xargs -0 -r sha256sum; } \
			2>/dev/null | sha256sum | cut -c1-64)) \
	$(if $(filter-out $(BUILD_DIR)/%,$(KERNEL_DTB)),dtb $(shell sha256sum < $(KERNEL_DTB) 2>/dev/null | cut -c1-64))

# the headers and the source of the kernel, for the packages that are built
# with them (dvb-apps, crosstool-ng): made of the kernel, its fingerprint is
# theirs
KERNEL_HEADERS_CACHE_INPUTS = kernel $(call pkg-cache-fp,kernel)
KERNEL_TARBALL_CACHE_INPUTS = kernel $(call pkg-cache-fp,kernel)

# a new object tree for each build
define KERNEL_CLEAN_TREE
	$(REMOVE)/$(KERNEL_OBJ)
	$(REMOVE)/$(KERNEL_MODULES)
endef
KERNEL_PRE_CONFIGURE_HOOKS += KERNEL_CLEAN_TREE

# Kconfig of 5.x asks the compiler and the linker; without the toolchain
# (crosstool-ng needs only the headers, which go without a config) the
# build does it. The linker tells: host-ccache puts a link for the cross gcc
# into host/bin before there is a toolchain behind it.
ifeq ($(LINUX_KERNEL_OLDCONFIG),olddefconfig)
define KERNEL_OLDCONFIG
	if type $(TARGET_LD) >/dev/null 2>&1; then \
		$(MAKE) -C $(BUILD_DIR)/$(KERNEL_DIR) $(LINUX_KERNEL_MAKE_VARS) olddefconfig; \
	fi
endef
define KERNEL_OLDCONFIG_BUILD
	$(MAKE) -C $(BUILD_DIR)/$(KERNEL_DIR) $(LINUX_KERNEL_MAKE_VARS) olddefconfig
endef
else
define KERNEL_OLDCONFIG
	$(MAKE) -C $(BUILD_DIR)/$(KERNEL_DIR) $(LINUX_KERNEL_MAKE_VARS) $(LINUX_KERNEL_OLDCONFIG)
endef
endif

define KERNEL_CONFIGURE_CMDS
	$(MKDIR)/$(KERNEL_OBJ)
	$(MKDIR)/$(KERNEL_MODULES)
	$(INSTALL_DATA) $(KERNEL_CONFIG) $(KERNEL_OBJ_DIR)/.config
	$(KERNEL_OLDCONFIG)
	$(if $(filter $(IMAGE_LAYOUT),subdirboot),
	$(INSTALL_DATA) $(PKG_FILES_DIR)/initramfs-subdirboot.cpio.gz $(KERNEL_OBJ_DIR))
endef

define KERNEL_BUILD_CMDS
	$(KERNEL_OLDCONFIG_BUILD)
	$(MAKE) -C $(BUILD_DIR)/$(KERNEL_DIR) $(LINUX_KERNEL_MAKE_VARS) modules $(KERNEL_MAKE_TARGETS)
	# without depmod: it is run for TARGET_DIR (KERNEL_INSTALL_MODULES_*)
	$(MAKE) -C $(BUILD_DIR)/$(KERNEL_DIR) $(LINUX_KERNEL_MAKE_VARS) DEPMOD=true modules_install
	$(if $(KERNEL_DTB),
	cat $(KERNEL_ZIMAGE) $(KERNEL_DTB) > $(KERNEL_ZIMAGE_DTB))
endef

# the images, as far as there are
KERNEL_BOOT_FILES = \
	$(KERNEL_ZIMAGE) $(KERNEL_ZIMAGE_DTB) $(KERNEL_UIMAGE) \
	$(filter $(BUILD_DIR)/%,$(KERNEL_DTB)) \
	$(if $(filter $(KERNEL_IMAGE),vmlinux),$(KERNEL_VMLINUX))

# not in /boot any more, where they were before
define KERNEL_INSTALL_IMAGES
	rm -f $(addprefix $(TARGET_DIR)/boot/,$(notdir $(KERNEL_BOOT_FILES)))
	$(INSTALL) -d $(KERNEL_BOOT_DIR)
	for f in $(KERNEL_BOOT_FILES); do \
		if [ -f $$f ]; then $(INSTALL_DATA) $$f $(KERNEL_BOOT_DIR)/; fi; \
	done
endef

# modules.builtin.modinfo, which kernels before 5.2 do not make, but depmod
# of kmod looks for (a warning for each run); empty then
define KERNEL_INSTALL_MODINFO
	if [ -f $(KERNEL_modulesdir)/modules.builtin.modinfo ]; then \
		$(INSTALL_DATA) $(KERNEL_modulesdir)/modules.builtin.modinfo $(TARGET_modulesdir); \
	else \
		touch $(TARGET_modulesdir)/modules.builtin.modinfo; \
	fi
endef

# the modules: those the coolstream hd1 has room for, stripped; else all
define KERNEL_INSTALL_MODULES_HD1
	for module in $(STRIP_MODULES_COOLSTREAM_HD1); do \
		$(INSTALL) -d $(TARGET_modulesdir)/$$(dirname $$module); \
		$(TARGET_OBJCOPY) --strip-unneeded $(KERNEL_modulesdir)/$$module $(TARGET_modulesdir)/$$module; \
	done
	rm -f $(TARGET_modulesdir)/usb-storage.ko # already builtin
	$(KERNEL_INSTALL_MODINFO)
	$(LINUX_RUN_DEPMOD)
	find $(TARGET_modulesdir) -type f -name 'modules.*' -not -name 'modules.dep' -not -name 'modules.builtin.modinfo' -print0 | xargs -0 -r rm --
endef

define KERNEL_INSTALL_MODULES_ALL
	$(INSTALL_COPY) $(KERNEL_modulesdir)/kernel $(TARGET_modulesdir)
	$(INSTALL_DATA) $(KERNEL_modulesdir)/modules.builtin $(TARGET_modulesdir)
	$(INSTALL_DATA) $(KERNEL_modulesdir)/modules.order $(TARGET_modulesdir)
	$(KERNEL_INSTALL_MODINFO)
	$(LINUX_RUN_DEPMOD)
endef

# the update of a coolstream box, in the root filesystem
define KERNEL_INSTALL_UPDATE_HD1
	$(INSTALL) -d $(TARGET_localstatedir)/update
	$(HOST_MKIMAGE_BINARY) -A $(TARGET_ARCH) -O linux -T kernel -C none -a 0x48000 -e 0x48000 -n "$(KERNEL_NAME)" \
		-d $(KERNEL_ZIMAGE) $(TARGET_localstatedir)/update/zImage
endef

define KERNEL_INSTALL_UPDATE_HD2
	$(INSTALL) -d $(TARGET_localstatedir)/update
	$(HOST_MKIMAGE_BINARY) -A $(TARGET_ARCH) -O linux -T kernel -C none -a 0x8000 -e 0x8000 -n "$(KERNEL_NAME)" \
		-d $(KERNEL_ZIMAGE_DTB) $(TARGET_localstatedir)/update/vmlinux.ub.gz
endef

define KERNEL_INSTALL_CMDS
	$(KERNEL_INSTALL_IMAGES)
	$(INSTALL) -d $(TARGET_modulesdir)
	$(if $(filter $(BOXSERIES),hd1),$(KERNEL_INSTALL_UPDATE_HD1),$(if $(filter $(BOXSERIES),hd2),$(KERNEL_INSTALL_UPDATE_HD2)))
	$(if $(filter $(BOXSERIES),hd1),$(KERNEL_INSTALL_MODULES_HD1),$(KERNEL_INSTALL_MODULES_ALL))
endef

STRIP_MODULES_COOLSTREAM_HD1  =
STRIP_MODULES_COOLSTREAM_HD1 += kernel/drivers/mtd/devices/mtdram.ko
STRIP_MODULES_COOLSTREAM_HD1 += kernel/drivers/mtd/devices/block2mtd.ko
STRIP_MODULES_COOLSTREAM_HD1 += kernel/drivers/net/tun.ko
STRIP_MODULES_COOLSTREAM_HD1 += kernel/drivers/staging/rt2870/rt2870sta.ko
STRIP_MODULES_COOLSTREAM_HD1 += kernel/drivers/usb/serial/ftdi_sio.ko
STRIP_MODULES_COOLSTREAM_HD1 += kernel/drivers/usb/serial/pl2303.ko
STRIP_MODULES_COOLSTREAM_HD1 += kernel/drivers/usb/serial/usbserial.ko
STRIP_MODULES_COOLSTREAM_HD1 += kernel/fs/autofs4/autofs4.ko
STRIP_MODULES_COOLSTREAM_HD1 += kernel/fs/cifs/cifs.ko
STRIP_MODULES_COOLSTREAM_HD1 += kernel/fs/fuse/fuse.ko

kernel: | $(TARGET_DIR)
	$(call generic-package,$(KERNEL_PKG_FLAGS))

# -----------------------------------------------------------------------------

# The source and the object tree of the kernel, without installing it: for
# crosstool-ng (configured, kernel.prepare), and for a kernel module when
# the kernel came from the cache (built, kernel.tree; kernel-module).
kernel.prepare: | $(DEPS_DIR) $(BUILD_DIR)
	$(call PREPARE,$(KERNEL_PKG_FLAGS) $(PKG_NO_FILES_LIST))
	$(call KERNEL_CONFIGURE_CMDS)
	$(call TOUCH)

kernel.tree: | $(BUILD_DIR)
	$(call PREPARE,$(KERNEL_PKG_FLAGS) $(PKG_NO_FILES_LIST))
	$(call KERNEL_CLEAN_TREE)
	$(call KERNEL_CONFIGURE_CMDS)
	$(call KERNEL_BUILD_CMDS)

# in kernel-module, before the build
define KERNEL_TREE_NEEDED
	$(Q)if [ ! -f $(KERNEL_OBJ_DIR)/Module.symvers ] || [ ! -d $(BUILD_DIR)/$(KERNEL_DIR) ]; then \
		$(call MESSAGE,"$(pkgname) needs the tree of the kernel: building it"); \
		$(MAKE) kernel.tree; \
	fi
endef

# -----------------------------------------------------------------------------

# the kernel in IMAGE_DIR, for an update by hand (make/flash-images.mk)
kernel-image: | $(IMAGE_DIR)
ifeq ($(BOXSERIES),hd1)
	$(INSTALL_DATA) $(TARGET_localstatedir)/update/zImage $(IMAGE_DIR)/$(IMAGE_NAME)-zImage.img
else ifeq ($(BOXSERIES),hd2)
	$(INSTALL_DATA) $(TARGET_localstatedir)/update/vmlinux.ub.gz $(IMAGE_DIR)/$(IMAGE_NAME)-vmlinux.ub.gz
  ifeq ($(BOXMODEL),apollo)
	# the kernel for shiner too when building apollo
	$(INSTALL_DATA) $(TARGET_localstatedir)/update/vmlinux.ub.gz $(IMAGE_DIR)/$(subst apollo,shiner,$(IMAGE_NAME))-vmlinux.ub.gz
  else ifeq ($(BOXMODEL),shiner)
	# the kernel for apollo too when building shiner
	$(INSTALL_DATA) $(TARGET_localstatedir)/update/vmlinux.ub.gz $(IMAGE_DIR)/$(subst shiner,apollo,$(IMAGE_NAME))-vmlinux.ub.gz
  endif
else ifeq ($(BOXTYPE),mipsbox)
	gzip -9c < $(KERNEL_BOOT_DIR)/vmlinux > $(IMAGE_DIR)/kernel-$(BOXTYPE_SC)-$(BOXMODEL).bin
endif

# -----------------------------------------------------------------------------

kernel-headers: $(KERNEL_HEADERS_DIR)
$(KERNEL_HEADERS_DIR): kernel.prepare
	$(MAKE) -C $(BUILD_DIR)/$(KERNEL_DIR) $(LINUX_KERNEL_MAKE_VARS) headers_install

kernel-tarball: $(KERNEL_TARBALL)
$(KERNEL_TARBALL): kernel.prepare
	tar cf $(@) -C $(BUILD_DIR)/$(KERNEL_DIR) .

# -----------------------------------------------------------------------------

PHONY += kernel.tree kernel-image
