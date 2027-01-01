#
# makefile to setup and initialize the final buildsystem
#
# -----------------------------------------------------------------------------

# The build directories, stamps, file lists and TARGET_DIR are the box's
# own (make/environment-build.mk). Before that, they were shared, and a
# file in BUILD_BASE (.<boxtype>-<box>) told the box they were for; such a
# tree is moved over once with 'make old-layout-clean'.
OLD_LAYOUT_GOALS = old-layout-clean help printenv print-targets .print-phony \
	toolcheck bashcheck crosscheck varcheck

OLD_LAYOUT_FOUND = $(strip \
	$(wildcard $(addprefix $(BUILD_BASE)/.,$(addsuffix -*,coolstream armbox mipsbox))) \
	$(shell find $(DEPS_BASE) $(FILES_LIST_BASE) -mindepth 1 -maxdepth 1 -type f -print -quit 2>/dev/null) \
	$(wildcard $(TARGET_BASE)/usr $(TARGET_BASE)/.version))

ifeq ($(MAKELEVEL),0)
  ifeq ($(filter $(MAKECMDGOALS),$(OLD_LAYOUT_GOALS)),)
    ifneq ($(OLD_LAYOUT_FOUND),)
      $(info )
      $(info The build directories are laid out as before each box had its own)
      $(info ($(firstword $(OLD_LAYOUT_FOUND))). Run 'make old-layout-clean')
      $(info once: it removes $(notdir $(BUILD_BASE)), $(notdir $(DEPS_BASE)), $(notdir $(FILES_LIST_BASE)) and $(notdir $(TARGET_BASE)), and the config)
      $(info scripts in $(HOST_DIR)/bin; the toolchains, host tools, sources,)
      $(info downloads and $(notdir $(STAGING_DIR)) stay. Then 'make bootstrap'.)
      $(info )
      $(error old layout of the build directories)
    endif
  endif
endif

# pkg-config for the box in HOST_BOXMODEL_DIR, and the link TARGET_BASE/<box>
# to TARGET_DIR (host-boxmodel.sh); as make reads the makefiles, at every
# level (make images builds box after box)
HOST_BOXMODEL_SETUP = $(SUPPORT_DIR)/scripts/host-boxmodel.sh setup \
	$(HOST_DIR) $(FILES_LIST_BASE) $(DEPS_BASE) $(BOXMODEL) $(TARGET_DIR) \
	$(GNU_TARGET_NAME) $(PACKAGE_DIR)/pkgconf/files/pkg-config.in \
	"$(TARGET_LINK)" $(patsubst $(BASE_DIR)/%,../%,$(TARGET_DIR))

ifneq ($(MAKECMDGOALS),old-layout-clean)
  HOST_BOXMODEL_SETUP_DONE := $(shell $(HOST_BOXMODEL_SETUP))
endif

old-layout-clean:
	@if [ -z "$(OLD_LAYOUT_FOUND)" ]; then \
		echo "The build directories are not laid out as before; nothing to do."; \
	elif [ -n "$$(find $(DEPS_BASE) -mindepth 1 -maxdepth 1 -type d -print -quit 2>/dev/null)" ]; then \
		echo "$(DEPS_BASE) has directories of boxes already; remove the old files by hand."; \
		false; \
	else \
		rm -rf $(BUILD_BASE) $(DEPS_BASE) $(FILES_LIST_BASE) $(TARGET_BASE); \
		find $(HOST_DIR)/bin -name '*-config' ! -name '*pkg-config' -delete 2>/dev/null; \
		rm -f $(HOST_DIR)/.boxmodel $(HOST_DIR)/.target-dir; \
		echo "Removed. Now 'make bootstrap'."; \
	fi

PHONY += old-layout-clean

# The boxes with libxcrypt need a toolchain with glibc 2.39 or later. An older
# one has a libcrypt.so.1 of its own: libs-cross copies it to /lib, where it
# hides the one of libxcrypt, and vsftpd, sshd or posix.unistd don't start for
# want of XCRYPT_2.0. The version of crosstool-ng doesn't tell them apart, it
# stayed the same with the change to glibc 2.44.
CROSS_LIBCRYPT = $(CROSS_DIR)/$(GNU_TARGET_NAME)/sys-root/lib/libcrypt.so.1
ifeq ($(BS_PACKAGE_LIBXCRYPT),y)
  CROSS_OUTDATED := $(wildcard $(CROSS_LIBCRYPT))
endif

# Not checked for the goals that don't build with the toolchain or renew it.
CROSS_CHECK_SKIP_GOALS = \
	crosstool crosstools \
	crosstool.% crosstools.% \
	crosstool-% crosstools-% \
	local local-%

ifeq ($(MAKELEVEL),0)
  ifneq ($(MAKECMDGOALS),)
    ifeq ($(findstring clean,$(MAKECMDGOALS))$(filter $(CROSS_CHECK_SKIP_GOALS),$(MAKECMDGOALS)),)
      ifneq ($(CROSS_OUTDATED),)
        $(info )
        $(info The toolchain in $(CROSS_DIR))
        $(info has a glibc older than 2.39. Run 'make crosstool' to build it anew;)
        $(info this cleans the build directories too.)
        $(info )
        $(error outdated toolchain)
      endif
    endif
  endif
endif

# 'make crosstool' builds such a toolchain anew: without the stamp of its
# crosstool-ng version (package/crosstool-ng/crosstool-ng.mk) it doesn't keep
# it. crosstool-ng.mk itself stays as it is: it is in the fingerprint of every
# package (package/pkg-cache.mk), and a change there builds them all anew.
ifneq ($(CROSS_OUTDATED),)
  ifneq ($(filter $(MAKECMDGOALS),crosstool crosstool-ng),)
    CROSS_STAMP_REMOVED := $(shell rm -f $(CROSS_DIR)/.crosstool-ng-*)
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
	@rm -f $(BUILD_BASE)/.bootstrap-*
	@touch $(BUILD_BASE)/.bootstrap-$(TOOLCHAIN_NAME).$(BOXMODEL)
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
ifeq ($(BOXSERIES),$(filter $(BOXSERIES),hd5x hd6x edision4k vusolo4k vuduo4k vuduo4kse vuultimo4k vuzero4k vuuno4k vuuno4kse))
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

# the feeds of the add-ons of the box, of its group and of its BOXTYPE, for
# the ABI level of the toolchain: in the recipe, not as a prerequisite, so
# the ABI level is worked out when the toolchain is there ('make crosstool'
# builds it in the same run, before its 'clean'); each with an index, also
# when there is no add-on: the box looks in all of them, and 'opkg update'
# ends with an error for one without (the nightlies upload them as they are)
addons-dirs: | $(ADDONS_DIR)
	$(if $(IPK_ABI),\
		for a in $(BOXMODEL) $(NI_OPKG_GROUP) $(NI_OPKG_GROUP_BOXTYPE); do \
			test -f $(ADDONS_DIR)/$(IPK_ABI)/$$a/Packages.gz || \
				$(SUPPORT_DIR)/scripts/ipk-feed.sh $(ADDONS_DIR)/$(IPK_ABI)/$$a $$a || exit 1; \
		done,\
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
ifeq ($(BS_PACKAGE_LIBXCRYPT),y)
	@if test -e $(CROSS_LIBCRYPT); then \
		$(call WARNING,"The toolchain has a glibc older than 2.39",": run 'make crosstool' to build it anew"); \
		false; \
	fi
endif
	$(INSTALL_COPY) $(CROSS_DIR)/$(GNU_TARGET_NAME)/sys-root/lib/*so* $(TARGET_base_libdir)
ifeq ($(BOXSERIES),hd2)
	$(CD) $(TARGET_base_libdir); \
		ln -sf libuClibc-$(UCLIBC_NG_VERSION).so libcrypt.so.0; \
		ln -sf libuClibc-$(UCLIBC_NG_VERSION).so libdl.so.0; \
		ln -sf libuClibc-$(UCLIBC_NG_VERSION).so libm.so.0; \
		ln -sf libuClibc-$(UCLIBC_NG_VERSION).so libpthread.so.0; \
		ln -sf libuClibc-$(UCLIBC_NG_VERSION).so librt.so.0
endif
ifeq ($(BOXSERIES),$(filter $(BOXSERIES),hd5x hd6x edision4k vusolo4k vuduo4k vuduo4kse vuultimo4k vuzero4k vuuno4k vuuno4kse))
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
