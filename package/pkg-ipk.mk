################################################################################
#
# .ipk add-on infrastructure
#
# 'make <pkg>-ipk' builds <pkg> and packs it as an add-on for opkg, for the
# image built before in this tree ('make image' or 'make rootfs'). What goes
# in are the files <pkg> installed into TARGET_DIR, as recorded in its list
# (pkg-files.sh, TARGET_FILES_LIST_DIR), but what the root filesystem leaves
# out too (headers, static and libtool libraries, pkgconfig, ...).
#
# The libraries its ELF files need come from the image (ni-image, see
# rootfs-opkg-status in make/target-rootfs.mk) or from the package that
# installed them, which becomes an add-on of its own and a dependency, as
# 'make <that package>-ipk' (ipk-libs.sh). The add-on provides the sonames
# and symbol versions of its own libraries.
#
# Optional:
#   <PKG>_IPK_GROUP        YES: pack it, and the add-ons it needs, for the
#                          group of boxes this one is in (NI_OPKG_GROUP in
#                          package/pkg-configuration.mk), not for this box;
#                          COMMON: for all boxes of its type (NI_OPKG_COMMON,
#                          the armboxes), for what is tied to no GL driver
#   <PKG>_IPK_FILES        the files and directories of TARGET_DIR to pack,
#                          instead of those from the list
#   <PKG>_IPK_DLOPEN       sonames the files open with dlopen(): dealt with
#                          like those in NEEDED
#   <PKG>_IPK_DEPENDENCIES further Dependencies
#   <PKG>_IPK_DESCRIPTION  a line for the package manager, the package name
#                          by default; a git commit as version is added
#   <PKG>_IPK_SECTION      the Section, optional by default; neutrino's
#                          package manager offers to remove only packages
#                          of the sections optional and neutrino-plugin
#   <PKG>_IPK_VERSION      the version, $(<PKG>_VERSION) by default; where
#                          that is a git commit, the version the commit
#                          is of, 0 by default
#   files/<pkg>.preinst, files/<pkg>.postinst, files/<pkg>.prerm and
#   files/<pkg>.postrm     the scripts of the add-on
#
# Files the image has already are refused, as opkg does not know them and
# removing the add-on would remove them.
#
# Afterwards the feed is brought up to date ('make ipk-feed'), once for the
# add-on and those it needed; IPK_FEED=n leaves it out.
#
# Add-ons for a group of boxes (<PKG>_IPK_GROUP, or IPK_GROUP=y on the
# command line; IPK_GROUP=common for all armboxes) have the group as
# Architecture and go to its feed; their
# dependencies are those of the image of the box they are built on, so all
# boxes of the group need the same libraries in the image. Where a box has
# one of the libraries in its image that another add-on of the group brings,
# opkg takes the one of the image (ni-image provides it).
#
################################################################################

IPK_BUILD_DIR = $(BUILD_DIR)/ipk

# one 'make <pkg>-ipk' packs each add-on it needs only once, also when it is
# needed on several ways
ifndef IPK_RUN
  export IPK_RUN := $(shell date +%s%N)
endif

# 'make ipk-feed' after 'make <pkg>-ipk'; the add-ons it needs are packed
# with IPK_FEED=n, so the feed is written once, at the end
IPK_FEED ?= y

# the ABI level of the image and its add-ons, from the gcc and C library
# version of the toolchain, e.g. gcc16.2.0-glibc2.44 (ipk-abi.sh): all images
# built with one toolchain share the add-ons
# (with PATH, which has the toolchain: make before 4.4 runs $(shell) with
# the PATH it was started with, not the one of the makefiles)
IPK_ABI = $(call lazy-once,IPK_ABI,$$(shell PATH='$(PATH)' $(SUPPORT_DIR)/scripts/ipk-abi.sh $(TARGET_CC)))

# packing for the group of the box (y) or for all boxes of its type
# (common): on the command line, or when one of the goals is the add-on of
# a package for them; the add-ons it needs get it from the environment
ipk-goal-groups = $(strip $(foreach goal,$(filter %-ipk,$(MAKECMDGOALS)),\
	$($(call UPPERCASE,$(goal:%-ipk=%))_IPK_GROUP)))
IPK_GROUP ?= $(if $(filter COMMON,$(ipk-goal-groups)),common,$(if $(filter YES,$(ipk-goal-groups)),y,n))
export IPK_GROUP

# the Architecture of the add-ons: the box model, its group, or the one of
# all boxes of its type
IPK_ARCH = $(if $(filter common,$(IPK_GROUP)),$(NI_OPKG_COMMON),$(if $(filter y,$(IPK_GROUP)),$(NI_OPKG_GROUP),$(BOXMODEL)))

# the .ipk go to the directory of the box or group for the ABI level, laid
# out as a feed on the server: $(ADDONS_DIR) is what goes there
IPK_SUBDIR = $(IPK_ABI)/$(IPK_ARCH)
IPK_DIR = $(ADDONS_DIR)/$(IPK_SUBDIR)

# what the root filesystem leaves out (rootfs-cleanup in make/target-rootfs.mk)
IPK_FILES_EXCLUDE = \
	^$(REMOVE_DIR)/ \
	^$(base_includedir)/ \
	^$(includedir)/ \
	/pkgconfig/ \
	^$(libdir)/cmake/ \
	^$(libdir)/glib-2.0/ \
	/\.git/ \
	/\.gitignore$$ \
	/Makefile\.am$$ \
	^($(base_libdir)|$(libdir))/.*\.(a|la|prl)$$

# package/<pkg>, or package/<group>/<pkg>
ipk-package-dir = $(or $(wildcard $(PACKAGE_DIR)/$(1)),$(firstword $(wildcard $(PACKAGE_DIR)/*/$(1))),$(PACKAGE_DIR)/$(1))

# the version of the add-on, with the date of the build as revision, so
# opkg upgrades to a newer build of the same version: 1.14.10-202612131316.
# A git commit as version opkg cannot order, nor anybody read: the version
# is <PKG>_IPK_VERSION or 0 then, 5.15.19-202612131316 or 0-202612131316,
# and the commit, shortened, goes to the description: (git fbed962).
ipk-commit = $(shell printf '%s\n' '$(1)' | grep -xE '[0-9a-f]{40}' | cut -c1-7)
ipk-version = $(or $(if $(call ipk-commit,$($(call UPPERCASE,$(1))_VERSION)),$($(call UPPERCASE,$(1))_IPK_VERSION),$(or $($(call UPPERCASE,$(1))_IPK_VERSION),$($(call UPPERCASE,$(1))_VERSION))),0)-$(IMAGE_DATE)
ipk-description = $(or $($(call UPPERCASE,$(1))_IPK_DESCRIPTION),$(1))$(call ipk-description-commit,$(call ipk-commit,$($(call UPPERCASE,$(1))_VERSION)))
ipk-description-commit = $(if $(1),$(space)(git $(1)))

ipk-file = $(IPK_DIR)/$(1)_$(call ipk-version,$(1))_$(IPK_ARCH).ipk

define ipk-package # (pkg)
	@$(call MESSAGE,"Packing $(1) as .ipk for $(IPK_ARCH)")
	@test -n "$(IPK_ARCH)" || \
		{ echo "$(BOXMODEL) is in no group of boxes for add-ons (NI_OPKG_GROUP, NI_OPKG_COMMON)"; false; }
	@grep -qx 'Package: ni-image' $(ROOTFS_OPKG_STATUS) 2>/dev/null || \
		{ echo "$(ROOTFS_OPKG_STATUS) has no ni-image; build the image first"; false; }
	@test -n "$(IPK_ABI)" || \
		{ echo "cannot tell the gcc and C library version of $(TARGET_CC)"; false; }
	rm -rf $(IPK_BUILD_DIR)/$(1)
	$(INSTALL) -d $(IPK_BUILD_DIR)/$(1)/CONTROL $(IPK_BUILD_DIR)/$(1)/data
	@$(if $($(call UPPERCASE,$(1))_IPK_FILES),,test -f $(TARGET_FILES_LIST_DIR)/$(1).list || \
		{ echo "$(1) has no file list; build it again: make $(1)-clean $(1)"; false; })
	$(if $($(call UPPERCASE,$(1))_IPK_FILES),\
		for f in $($(call UPPERCASE,$(1))_IPK_FILES); do echo $$f; done,\
		{ grep -vE '$(subst $(space),|,$(strip $(IPK_FILES_EXCLUDE)))' $(TARGET_FILES_LIST_DIR)/$(1).list || true; }) \
		> $(IPK_BUILD_DIR)/$(1)/files
	@test -s $(IPK_BUILD_DIR)/$(1)/files || { echo "$(1) has no files to pack"; false; }
	$(CD) $(TARGET_DIR); \
		while IFS= read -r f; do \
			cp -a --parents ".$$f" $(IPK_BUILD_DIR)/$(1)/data; \
		done < $(IPK_BUILD_DIR)/$(1)/files
	@$(CD) $(IPK_BUILD_DIR)/$(1)/data; \
		all=0; have=; \
		for f in $$(find . ! -type d); do \
			all=$$((all + 1)); \
			if [ -e $(ROOTFS_DIR)/$$f -o -L $(ROOTFS_DIR)/$$f ]; then have="$$have $${f#.}"; fi; \
		done; \
		n=$$(echo $$have | wc -w); \
		if [ $$n -gt 0 -a $$n -eq $$all ]; then \
			echo "$(1) is part of the image (all its $$all files are in it), it needs no add-on"; false; \
		elif [ $$n -gt 0 ]; then \
			echo "$(1): $$n of its $$all files are in the image already:$$have"; false; \
		fi
	awk -v RS= '/^Package: ni-image\n/' $(ROOTFS_OPKG_STATUS) \
		| sed -n 's/^Provides: //p' | tr ',' '\n' | sed 's/^ *//' | grep . | sort -u \
		> $(IPK_BUILD_DIR)/$(1)/image-provides
	$(SUPPORT_DIR)/scripts/ipk-libs.sh $(TARGET_READELF) $(TARGET_DIR) \
		$(IPK_BUILD_DIR)/$(1)/data $(IPK_BUILD_DIR)/$(1)/image-provides \
		$(TARGET_FILES_LIST_DIR) $(1) "$($(call UPPERCASE,$(1))_IPK_DLOPEN)" \
		> $(IPK_BUILD_DIR)/$(1)/libs
	sed -n 's/^depends //p' $(IPK_BUILD_DIR)/$(1)/libs > $(IPK_BUILD_DIR)/$(1)/depends
	for p in $$(sed -n 's/^ipk //p' $(IPK_BUILD_DIR)/$(1)/libs); do \
		if [ "$$(cat $(IPK_BUILD_DIR)/$$p.run 2>/dev/null)" = "$(IPK_RUN)" ]; then continue; fi; \
		$(MAKE) $$p-ipk IPK_FEED=n || exit 1; \
	done
	$(MAKE) strip STRIP_DIR=$(IPK_BUILD_DIR)/$(1)/data
	find $(IPK_BUILD_DIR)/$(1)/data -depth -type d -empty -delete
	{ \
		echo "Package: $(1)"; \
		echo "Version: $(call ipk-version,$(1))"; \
		echo "Architecture: $(IPK_ARCH)"; \
		echo "Section: $(or $($(call UPPERCASE,$(1))_IPK_SECTION),optional)"; \
		echo "Maintainer: $(MAINTAINER)"; \
		echo "Installed-Size: $$(du -sk $(IPK_BUILD_DIR)/$(1)/data | cut -f1)"; \
		depends=$$({ cat $(IPK_BUILD_DIR)/$(1)/depends; \
			for d in $(subst $(comma),$(space),$($(call UPPERCASE,$(1))_IPK_DEPENDENCIES)); do echo $$d; done; } \
			| paste -sd, - | sed 's/,/, /g'); \
		if [ -n "$$depends" ]; then echo "Depends: $$depends"; fi; \
		provides=$$($(SUPPORT_DIR)/scripts/elf-deps.sh provides $(TARGET_READELF) \
			$(IPK_BUILD_DIR)/$(1)/data$(base_libdir) $(IPK_BUILD_DIR)/$(1)/data$(libdir) \
			| paste -sd, - | sed 's/,/, /g'); \
		if [ -n "$$provides" ]; then echo "Provides: $$provides"; fi; \
		echo "Description: $(call ipk-description,$(1))"; \
	} > $(IPK_BUILD_DIR)/$(1)/CONTROL/control
	for s in preinst postinst prerm postrm; do \
		if [ -f $(call ipk-package-dir,$(1))/files/$(1).$$s ]; then \
			$(INSTALL_EXEC) $(call ipk-package-dir,$(1))/files/$(1).$$s $(IPK_BUILD_DIR)/$(1)/CONTROL/$$s; \
		fi; \
	done
	$(CD) $(IPK_BUILD_DIR)/$(1); \
		echo "2.0" > debian-binary; \
		tar -C CONTROL --owner=0 --group=0 --numeric-owner -czf control.tar.gz .; \
		tar -C data --owner=0 --group=0 --numeric-owner -czf data.tar.gz .; \
		$(INSTALL) -d $(IPK_DIR); \
		rm -f $(call ipk-file,$(1)); \
		ar rc $(call ipk-file,$(1)) debian-binary control.tar.gz data.tar.gz
	echo $(IPK_RUN) > $(IPK_BUILD_DIR)/$(1).run
	@$(call MESSAGE,"$(notdir $(call ipk-file,$(1))): $$(du -h $(call ipk-file,$(1)) | cut -f1)$(comma) \
		$$(grep -c . $(IPK_BUILD_DIR)/$(1)/depends) dependencies$(comma) \
		add-ons: $$(sed -n 's/^ipk //p' $(IPK_BUILD_DIR)/$(1)/libs | paste -sd' ' - | grep . || echo none)")
endef

# -----------------------------------------------------------------------------

%-ipk:
	$(MAKE) $(*)
	$(call ipk-package,$(*))
ifeq ($(IPK_FEED),y)
	$(MAKE) ipk-feed
endif

# -----------------------------------------------------------------------------

# 'make ipk-feed': the opkg feed of the box for the ABI level in
# $(IPK_DIR), where the add-ons are packed to: only the newest .ipk of each
# stays, and the index is written; 'make ipk-feed IPK_GROUP=y' the one of
# its group, IPK_GROUP=common the one of all armboxes
ipk-feed:
	@test -n "$(IPK_ARCH)" || \
		{ echo "$(BOXMODEL) is in no group of boxes for add-ons (NI_OPKG_GROUP, NI_OPKG_COMMON)"; false; }
	$(SUPPORT_DIR)/scripts/ipk-feed.sh $(IPK_DIR) $(IPK_ARCH)
	@$(call MESSAGE,"Feed $(IPK_SUBDIR): $$(grep -c '^Package: ' $(IPK_DIR)/Packages) add-ons")

PHONY += ipk-feed
