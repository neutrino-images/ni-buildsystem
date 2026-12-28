#
# makefile to setup and initialize the final buildsystem
#
# -----------------------------------------------------------------------------

# marks the box the build directories were bootstrapped for
BOXMODEL_STAMP = $(BUILD_DIR)/.$(BOXTYPE)-$(BOXMODEL)

# Refuse to build for another box than the one $(BUILD_DIR) was
# bootstrapped for; $(DEPS_DIR) and $(TARGET_DIR) would mix both boxes.
# Only checked in the top level make and not for cleaning, information
# and source handling targets, nor for 'make images', which cleans per box.
BOXMODEL_CHECK_SKIP_GOALS = \
	help printenv print-targets .print-phony local-files \
	toolcheck bashcheck crosscheck varcheck \
	init preqs download ni-sources update update-% switch-url \
	crosstool crosstools crosstool.% crosstools.% \
	images ni-images

BS_IGNORE_BOXMODEL_CHECK ?= n

ifeq ($(MAKELEVEL)-$(BS_IGNORE_BOXMODEL_CHECK),0-n)
  ifneq ($(MAKECMDGOALS),)
    ifeq ($(findstring clean,$(MAKECMDGOALS))$(filter $(BOXMODEL_CHECK_SKIP_GOALS),$(MAKECMDGOALS)),)
      BOXMODEL_STAMPS_FOREIGN := $(filter-out $(BOXMODEL_STAMP),\
	$(wildcard $(addprefix $(BUILD_DIR)/.,$(addsuffix -*,coolstream armbox mipsbox))))
      ifneq ($(BOXMODEL_STAMPS_FOREIGN),)
        $(info )
        $(info The build directories were bootstrapped for '$(subst $(BUILD_DIR)/.,,$(BOXMODEL_STAMPS_FOREIGN))',)
        $(info but BOXMODEL is '$(BOXMODEL)'. Run 'make clean' first, or set)
        $(info BS_IGNORE_BOXMODEL_CHECK=y if you know what you are doing.)
        $(info )
        $(error BOXMODEL changed without 'make clean')
      endif
    endif
  endif
endif

# 'git clean -fdx' leaves nested git repositories alone (only '-ffdx'
# removes them); so make $(CROSS_BASE), $(HOST_DIR) and $(SOURCE_DIR) one
# to keep the toolchains, the host tools and the sources. Unlike CROSS_BASE
# and HOST_DIR, SOURCE_DIR may be set to a directory outside the buildsystem.
# 'git clean' doesn't reach it there, and a .git in there would put all of
# it into a repository.
CROSS_BASE_GIT = $(CROSS_BASE)/.git
HOST_DIR_GIT   = $(HOST_DIR)/.git
SOURCE_DIR_GIT = $(if $(filter $(BASE_DIR)/%,$(SOURCE_DIR)),$(SOURCE_DIR)/.git)

# buildsystem related
BOOTSTRAP  = $(CROSS_DIR)
BOOTSTRAP += $(CROSS_BASE_GIT)
BOOTSTRAP += $(SOURCE_DIR_GIT)
BOOTSTRAP += $(DEPS_DIR)
BOOTSTRAP += $(BUILD_DIR)
BOOTSTRAP += $(STAGING_DIR)
BOOTSTRAP += $(IMAGE_DIR)
BOOTSTRAP += $(UPDATE_DIR)
# the feeds of the .ipk add-ons (package/pkg-ipk.mk)
BOOTSTRAP += addons-dirs
BOOTSTRAP += host-tools

# target related
BOOTSTRAP += target-dir
BOOTSTRAP += libs-cross

# hd2 links every target package against cortex-strings (see
# CORTEX_STRINGS_LDFLAG), so it must exist before the first one is built.
ifeq ($(BOXSERIES),$(filter $(BOXSERIES),hd2))
  BOOTSTRAP += cortex-strings
endif

ifeq ($(BOXTYPE),$(filter $(BOXTYPE),coolstream))
  BOOTSTRAP += var-update
endif

# -----------------------------------------------------------------------------

bootstrap: $(BOOTSTRAP)
	@touch $(BOXMODEL_STAMP)
	@$(call draw_line);
	@$(call SUCCESS,"Bootstrapped for $(TARGET_BOX) with $(NEUTRINO_FLAVOUR)")
	@$(call draw_line);

# -----------------------------------------------------------------------------

target-dir:
	$(INSTALL) -d $(TARGET_DIR)
	$(INSTALL) -d $(TARGET_bindir)
	$(INSTALL) -d $(TARGET_includedir)
	$(INSTALL) -d $(TARGET_libdir)
	$(INSTALL) -d $(TARGET_sbindir)
	$(INSTALL) -d $(TARGET_datadir)
	#$(INSTALL) -d $(TARGET_prefix)/local/{bin,include,lib,sbin,share}
	$(INSTALL) -d $(TARGET_localstatedir)/bin
	$(INSTALL) -d $(TARGET_localstatedir)/etc/init.d
	$(INSTALL) -d $(TARGET_localstatedir)/keys
	$(INSTALL) -d $(TARGET_localstatedir)/root
	$(INSTALL) -d $(TARGET_localstatedir)/run
ifeq ($(BOXSERIES),$(filter $(BOXSERIES),hd5x hd6x vusolo4k vuduo4k vuduo4kse vuultimo4k vuzero4k vuuno4k vuuno4kse edision4k))
	$(INSTALL) -d $(TARGET_DIR)/boot
endif
	$(INSTALL) -d $(TARGET_DIR)/dev
	$(INSTALL) -d $(TARGET_DIR)/home
	$(INSTALL) -d $(TARGET_DIR)/media
	$(INSTALL) -d $(TARGET_DIR)/mnt
	$(INSTALL) -d $(TARGET_DIR)/proc
	$(INSTALL) -d $(TARGET_DIR)/srv
	$(INSTALL) -d $(TARGET_DIR)/sys
	$(INSTALL) -d $(TARGET_DIR)/tmp
	$(foreach dir,$(subst :, ,$(PKG_CONFIG_PATH)),$(shell $(INSTALL) -d $(dir)))
ifeq ($(PERSISTENT_VAR_PARTITION),yes)
  ifeq ($(IMAGE_NEW),yes)
	touch -f $(TARGET_localstatedir)/etc/.newimage
  endif
endif

# -----------------------------------------------------------------------------

$(TARGET_DIR):
	@$(call draw_line);
	@echo "TARGET_DIR does not exist. You probably need to run 'make bootstrap'"
	@$(call draw_line);
	@false

# -----------------------------------------------------------------------------

$(DEPS_DIR) \
$(BUILD_DIR) \
$(STAGING_DIR) \
$(IMAGE_DIR) \
$(UPDATE_DIR) \
$(ADDONS_DIR):
	$(INSTALL) -d $(@)

# the feeds of the add-ons of the box, of its group and of all armboxes, for
# the ABI level of the toolchain: in the recipe, not as a prerequisite, so
# the ABI level is worked out when the toolchain is there ('make crosstool'
# builds it in the same run, before its 'clean')
addons-dirs: | $(ADDONS_DIR)
	$(if $(IPK_ABI),\
		$(INSTALL) -d $(ADDONS_DIR)/$(IPK_ABI)/$(BOXMODEL) \
			$(if $(NI_OPKG_GROUP),$(ADDONS_DIR)/$(IPK_ABI)/$(NI_OPKG_GROUP)) \
			$(if $(NI_OPKG_COMMON),$(ADDONS_DIR)/$(IPK_ABI)/$(NI_OPKG_COMMON)),\
		@echo "addons-dirs: no ABI level without the toolchain, skipped")

PHONY += addons-dirs

$(CROSS_BASE_GIT) \
$(HOST_DIR_GIT) \
$(SOURCE_DIR_GIT):
	git init --quiet $(@D)
	git -C $(@D) \
		-c user.name=buildsystem -c user.email=buildsystem@localhost \
		-c commit.gpgsign=false \
		commit --quiet --allow-empty --no-verify \
		-m "buildsystem: keeps this directory on 'git clean -fdx'"

# -----------------------------------------------------------------------------

libs-cross: | $(TARGET_DIR)
	$(INSTALL_COPY) $(CROSS_DIR)/$(GNU_TARGET_NAME)/sys-root/lib/*so* $(TARGET_base_libdir)
ifeq ($(BOXSERIES),hd2)
	$(CD) $(TARGET_base_libdir); \
		ln -sf libuClibc-$(UCLIBC_NG_VERSION).so libcrypt.so.0; \
		ln -sf libuClibc-$(UCLIBC_NG_VERSION).so libdl.so.0; \
		ln -sf libuClibc-$(UCLIBC_NG_VERSION).so libm.so.0; \
		ln -sf libuClibc-$(UCLIBC_NG_VERSION).so libpthread.so.0; \
		ln -sf libuClibc-$(UCLIBC_NG_VERSION).so librt.so.0
endif
ifeq ($(BOXSERIES),$(filter $(BOXSERIES),hd5x hd6x vusolo4k vuduo4k vuduo4kse vuultimo4k vuzero4k vuuno4k vuuno4kse edision4k))
	$(CD) $(TARGET_base_libdir); \
		ln -sf ld-linux-armhf.so.3 ld-linux.so.3
endif
	$(CD) $(TARGET_libdir); \
		ln -sf ../../lib/libgcc_s.so.1 libgcc_s.so.1

# -----------------------------------------------------------------------------

ifeq ($(BOXTYPE),$(filter $(BOXTYPE),coolstream))

var-update: $(TARGET_localstatedir)/update

$(TARGET_localstatedir)/update: | $(TARGET_DIR)
	$(INSTALL) -d $(@)
ifeq ($(BOXSERIES),$(filter $(BOXSERIES),hd2))
	$(INSTALL_DATA) $(SOURCE_DIR)/$(NI_DRIVERS_BIN)/$(DRIVERS_BIN_DIR)/uldr.bin $(@)
  ifeq ($(BOXMODEL),kronos_v2)
	$(INSTALL_DATA) $(SOURCE_DIR)/$(NI_DRIVERS_BIN)/$(DRIVERS_BIN_DIR)/u-boot.bin.kronos_v2 $(@)/u-boot.bin
  else
	$(INSTALL_DATA) $(SOURCE_DIR)/$(NI_DRIVERS_BIN)/$(DRIVERS_BIN_DIR)/u-boot.bin $(@)
  endif
endif

endif

# -----------------------------------------------------------------------------

# hack to make sure they are always copied
PHONY += $(TARGET_localstatedir)/update

# -----------------------------------------------------------------------------

PHONY += bootstrap
PHONY += target-dir
PHONY += libs-cross
