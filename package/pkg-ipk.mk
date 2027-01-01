################################################################################
#
# .ipk infrastructure
#
# 'make <pkg>-ipk' builds <pkg> and packs it as .ipk for opkg. What goes in
# are the files <pkg> installed into TARGET_DIR, as recorded in its list
# (pkg-files.sh, FILES_LIST_DIR), but what the root filesystem leaves
# out too (headers, static and libtool libraries, pkgconfig, ...).
#
# There are two modes (IPK_MODE):
#
# addon (the default): an add-on for the image built before in this tree
# ('make image' or 'make rootfs'). The libraries its ELF files need come
# from the image (ni-image, see rootfs-opkg-status in
# make/target-rootfs.mk) or from the package that installed them; so do
# the interpreters of its scripts. The .ipk go to the feed of the add-ons,
# $(ADDONS_DIR).
#
# package: any package of the box, also one of the image, for an image made
# of packages; each package is packed so after it is built
# (package/pkg-cache.mk). There is no ni-image; what a package needs comes
# from other packages. The .ipk go to $(PACKAGES_DIR). What no package of
# the buildsystem installs is packed as libc (the libraries of the
# toolchain) and base-files (the rest; make 'base-files-ipk' last).
#
# In both, a package whose library or interpreter another one needs is
# packed too and becomes a dependency, as 'make <that package>-ipk'
# (ipk-libs.sh), in the version it was built with or a newer one
# (ipk-depends.sh), and a package provides the sonames and symbol versions
# of its own libraries.
#
# Optional:
#   <PKG>_IPK_GROUP        YES: pack it, and the packages it needs, for the
#                          group of boxes this one is in (NI_OPKG_GROUP in
#                          package/pkg-configuration.mk), not for this box;
#                          BOXTYPE: for all boxes of its BOXTYPE
#                          (NI_OPKG_GROUP_BOXTYPE), for what is tied to no
#                          GL driver
#   <PKG>_IPK_FILES        the files and directories of TARGET_DIR to pack,
#                          instead of those from the list
#   <PKG>_IPK_DLOPEN       sonames the files open with dlopen(): dealt with
#                          like those in NEEDED
#   <PKG>_IPK_DEPENDENCIES further Dependencies
#   <PKG>_IPK_DESCRIPTION  a line for the package manager, the package name
#                          by default; a git commit as version is added
#   <PKG>_IPK_CONFLICTS    packages it cannot be installed with, as one of
#                          several versions of the same (ffmpeg6, ffmpeg8)
#   <PKG>_IPK_CONFFILES    further files opkg keeps when the user changed
#                          them; those in /etc (but init.d and rc?.d),
#                          /var/etc and /var/tuxbox/config are anyway
#   <PKG>_IPK_ESSENTIAL    YES: opkg does not remove it
#   <PKG>_IPK_OVERWRITES   the packages whose files <pkg> may overwrite (see
#                          below)
#   <PKG>_IPK_PROVIDES     further Provides, the name of what it is one
#                          version of (ffmpeg)
#   <PKG>_IPK_SECTION      the Section, optional by default; neutrino's
#                          package manager offers to remove only packages
#                          of the sections optional and neutrino-plugin
#   <PKG>_IPK_VERSION      the version, $(<PKG>_VERSION) by default; where
#                          that is a git commit, the version the commit
#                          is of, 0 by default
#   files/<pkg>.preinst, files/<pkg>.postinst, files/<pkg>.prerm and
#   files/<pkg>.postrm     the scripts of the .ipk, after what the
#                          buildsystem puts in (ipk-scripts.sh)
#
# An add-on (IPK_MODE=addon) with files the image has already is refused,
# as opkg does not know them and removing the add-on would remove them.
#
# A file <pkg> took over from another package when it was built (see
# pkg-files.sh) is refused too, unless <PKG>_IPK_OVERWRITES names that
# package: the other one has not got it then, and needs to do without.
# Applets of busybox are the exception: busybox makes the links for them
# where there is no file, and a package with a file there makes way for
# it and gives it back (ipk-scripts.sh).
#
# The version gets a newer date only when something in the .ipk changed
# (ipk-content.sh); else the last .ipk of the package stays as it is. A new
# one replaces the older ones of the package in the directory.
#
# Afterwards the feed is brought up to date ('make ipk-feed'), once for the
# package and those it needed; IPK_FEED=n leaves it out.
#
# Packages for a group of boxes (<PKG>_IPK_GROUP, or IPK_GROUP=y on the
# command line; IPK_GROUP=boxtype for all boxes of the BOXTYPE) have the
# group as Architecture and go to its feed. As add-ons, their dependencies
# are those of the image of the box they are built on, so all boxes of the
# group need the same libraries in the image. Where a box has one of the libraries in
# its image that another add-on of the group brings, opkg takes the one of
# the image (ni-image provides it).
#
################################################################################

IPK_BUILD_DIR = $(BUILD_DIR)/.pkg-ipk

# addon: add-ons for the image of this tree; package: every package, for an
# image made of packages (see above)
IPK_MODE ?= addon
ifeq ($(filter $(IPK_MODE),addon package),)
  $(error IPK_MODE must be addon or package, not '$(IPK_MODE)')
endif
export IPK_MODE

# one 'make <pkg>-ipk' packs each package it needs only once, also when it is
# needed on several ways
ifndef IPK_RUN
  export IPK_RUN := $(shell date +%s%N)
endif

# 'make ipk-feed' after 'make <pkg>-ipk'; the packages it needs are packed
# with IPK_FEED=n, so the feed is written once, at the end
IPK_FEED ?= y

# IPK_RECURSE=n leaves the packing of the packages it needs out, as when each
# package is packed after it is built ('make <pkg>-ipk-pack', which packs
# without building first; package/pkg-cache.mk)
IPK_RECURSE ?= y

# the ABI level of the image and its packages, from the gcc and C library
# version of the toolchain, e.g. gcc16.2.0-glibc2.44 (ipk-abi.sh): all images
# built with one toolchain share the packages
# (with PATH, which has the toolchain: make before 4.4 runs $(shell) with
# the PATH it was started with, not the one of the makefiles)
IPK_ABI = $(call lazy-once,IPK_ABI,$$(shell PATH='$(PATH)' $(SUPPORT_DIR)/scripts/ipk-abi.sh $(TARGET_CC)))

# packing for the group of the box (y) or for all boxes of its BOXTYPE
# (boxtype): on the command line, or when one of the goals is the .ipk of a
# package for them; the packages it needs get it from the environment
ipk-goal-groups = $(strip $(foreach goal,$(filter %-ipk %-ipk-pack,$(MAKECMDGOALS)),\
	$($(call UPPERCASE,$(patsubst %-ipk,%,$(goal:%-ipk-pack=%)))_IPK_GROUP)))
IPK_GROUP ?= $(if $(filter BOXTYPE,$(ipk-goal-groups)),boxtype,$(if $(filter YES,$(ipk-goal-groups)),y,n))
export IPK_GROUP

# the Architecture of the .ipk: the box model, its group, or its BOXTYPE
IPK_ARCH = $(if $(filter boxtype,$(IPK_GROUP)),$(NI_OPKG_GROUP_BOXTYPE),$(if $(filter y,$(IPK_GROUP)),$(NI_OPKG_GROUP),$(BOXMODEL)))

# the .ipk go to the directory of the box or group for the ABI level, laid
# out as a feed on the server: $(ADDONS_DIR) is what goes there
IPK_SUBDIR = $(IPK_ABI)/$(IPK_ARCH)
IPK_DIR = $(if $(filter $(IPK_MODE),package),$(PACKAGES_DIR),$(ADDONS_DIR))/$(IPK_SUBDIR)

# the checksums of the contents of the last .ipk (ipk-content.sh), apart
# from the feed, next to the cache of the box (or group of boxes):
# content-image/ for the packages, content-addons/ for the add-ons (as
# pkg-image and pkg-addons in STAGING_DIR)
IPK_CONTENT_DIR = $(CACHE_DIR)/$(IPK_ABI)/$(IPK_ARCH)/content-$(if $(filter $(IPK_MODE),package),image,addons)

# where the versions of the packages it depends on are found: with those
# of the box or group packed for, else of the others the box looks in
IPK_CONTENT_DIRS = $(foreach arch,$(IPK_ARCH) $(filter-out $(IPK_ARCH),$(BOXMODEL) $(NI_OPKG_GROUP) $(NI_OPKG_GROUP_BOXTYPE)),\
	$(CACHE_DIR)/$(IPK_ABI)/$(arch)/$(notdir $(IPK_CONTENT_DIR)))

# what may be packed after the packages that depend on it: libc comes last
# (rootfs-ipk in make/target-rootfs.mk), for busybox see IPK_INTERPRETERS
IPK_DEPENDS_FIXED = $(foreach p,libc busybox,$(p)=$(call ipk-base-version,$(p)))

# what the root filesystem leaves out (rootfs-cleanup in make/target-rootfs.mk);
# the images of the kernel (KERNEL_BOOT_DIR); opkg's own state; the index
# of the kernel modules, made with depmod on the box (ipk-scripts.sh)
IPK_FILES_EXCLUDE = \
	^$(REMOVE_DIR)/ \
	^/\.kernel/ \
	^$(localstatedir)/lib/opkg/ \
	^$(base_libdir)/modules/[^/]+/modules\.((alias|dep|devname|softdep|weakdep|symbols|builtin\.alias)(\.bin)?|builtin\.bin)$$ \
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

# the version of the .ipk, with the date of the build as revision, so
# opkg upgrades to a newer build of the same version: 1.14.10-202612131316.
# A git commit as version opkg cannot order, nor anybody read: the version
# is <PKG>_IPK_VERSION or 0 then, 5.15.19-202612131316 or 0-202612131316,
# and the commit, shortened, goes to the description: (git fbed962). So for
# a shortened one (xupnpd: 25d6d44), if it has digits and letters: 20191101
# is a date, 3410200 the version of sqlite.
ipk-commit = $(shell printf '%s\n' '$(1)' | grep -xE '[0-9a-f]{7,40}' \
	| grep -E '^.{40}$$|[0-9].*[a-f]|[a-f].*[0-9]' | cut -c1-7)
#
# A version as a git tag or branch (udpxy: tags/1.0-25.1; neutrino: the
# branch) goes without tags/, and with a dot for /, _ and :, which opkg
# does not take in a version and which would break the name of the .ipk
# (<pkg>_<version>_<arch>.ipk): 1.0-25.1, 3.493 (iozone: 3_493).
ipk-version-untag = $(patsubst refs/tags/%,%,$(patsubst tags/%,%,$(1)))
ipk-version-dots = $(subst :,.,$(subst _,.,$(subst /,.,$(1))))
ipk-clean-version = $(call ipk-version-dots,$(call ipk-version-untag,$(1)))
ipk-base-version = $(call ipk-clean-version,$(or $(if $(call ipk-commit,$($(call UPPERCASE,$(1))_VERSION)),$($(call UPPERCASE,$(1))_IPK_VERSION),$(or $($(call UPPERCASE,$(1))_IPK_VERSION),$($(call UPPERCASE,$(1))_VERSION))),0))
ipk-version = $(call ipk-base-version,$(1))-$(IMAGE_DATE)
ipk-description = $(or $($(call UPPERCASE,$(1))_IPK_DESCRIPTION),$(1))$(call ipk-description-commit,$(call ipk-commit,$($(call UPPERCASE,$(1))_VERSION)))
ipk-description-commit = $(if $(1),$(space)(git $(1)))

# the .ipk of the version in $(IPK_BUILD_DIR)/<pkg>/version, in the shell
ipk-file-name = $(1)_$$(cat $(IPK_BUILD_DIR)/$(1)/version)_$(IPK_ARCH).ipk
ipk-file = $(IPK_DIR)/$(call ipk-file-name,$(1))

# the applets of busybox (ipk-scripts.sh)
IPK_BUSYBOX_LINKS = $(TARGET_datadir)/busybox/busybox.links

# interpreters of scripts that are applets of busybox: a dependency on it
# also for a package packed before busybox is built (ipk-libs.sh)
IPK_INTERPRETERS = \
	$(base_bindir)/sh=busybox \
	$(base_bindir)/ash=busybox \
	$(base_bindir)/false=busybox \
	$(base_bindir)/true=busybox

# conffiles: what the user sets in these directories, and what the
# package names
IPK_CONFFILES_DIRS = $(sysconfdir) $(localstatedir)/etc $(localstatedir)/tuxbox/config
IPK_CONFFILES_EXCLUDE = ^$(sysconfdir)/(init\.d|rc[0-6S]\.d)/

# A directory of the list is an empty one the package made: it goes in
# empty, as others may have filled it since, and stays when empty. The
# version is a new one only when something changed; else the last .ipk
# stays.
define ipk-package # (pkg)
	@$(call MESSAGE,"Packing $(1) as .ipk for $(IPK_ARCH)$(if $(filter $(IPK_MODE),package), (every package))")
	@case "$(1)" in host-*) echo "$(1) is built for the host, not for the box"; false;; esac
	@test -n "$(IPK_ARCH)" || \
		{ echo "$(BOXMODEL) is in no group of boxes for .ipk (NI_OPKG_GROUP, NI_OPKG_GROUP_BOXTYPE)"; false; }
	@test $(IPK_MODE) = package || grep -qx 'Package: ni-image' $(ROOTFS_OPKG_STATUS) 2>/dev/null || \
		{ echo "$(ROOTFS_OPKG_STATUS) has no ni-image; build the image first"; false; }
	@test -n "$(IPK_ABI)" || \
		{ echo "cannot tell the gcc and C library version of $(TARGET_CC)"; false; }
	rm -rf $(IPK_BUILD_DIR)/$(1)
	$(INSTALL) -d $(IPK_BUILD_DIR)/$(1)/CONTROL $(IPK_BUILD_DIR)/$(1)/data
	@$(if $($(call UPPERCASE,$(1))_IPK_FILES),,test -f $(FILES_LIST_DIR)/$(1).target-list || \
		{ echo "$(1) has no file list; build it again: make $(1)-clean $(1)"; false; })
	$(if $($(call UPPERCASE,$(1))_IPK_FILES),\
		for f in $($(call UPPERCASE,$(1))_IPK_FILES); do echo $$f; done,\
		{ grep -vE '$(subst $(space),|,$(strip $(IPK_FILES_EXCLUDE)))' $(FILES_LIST_DIR)/$(1).target-list || true; }) \
		> $(IPK_BUILD_DIR)/$(1)/files
	@test -s $(IPK_BUILD_DIR)/$(1)/files || { echo "$(1) has no files to pack"; false; }
	$(CD) $(TARGET_DIR); \
		while IFS= read -r f; do \
			if [ -z "$($(call UPPERCASE,$(1))_IPK_FILES)" ] && [ -d ".$$f" ] && [ ! -L ".$$f" ]; then \
				$(INSTALL) -d -m $$(stat -c %a ".$$f") "$(IPK_BUILD_DIR)/$(1)/data$$f"; \
			else \
				cp -a --parents ".$$f" $(IPK_BUILD_DIR)/$(1)/data; \
			fi; \
		done < $(IPK_BUILD_DIR)/$(1)/files
	@test $(IPK_MODE) = package || { \
	$(CD) $(IPK_BUILD_DIR)/$(1)/data; \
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
		fi; }
	@ov=$(FILES_LIST_DIR)/$(1).target-overwrites; \
		test -f $$ov || exit 0; \
		bad=; \
		while read -r f o; do \
			[ -e "$(IPK_BUILD_DIR)/$(1)/data$$f" ] || [ -L "$(IPK_BUILD_DIR)/$(1)/data$$f" ] || continue; \
			if [ "$$o" = busybox ] && grep -qxF "$$f" $(IPK_BUSYBOX_LINKS) 2>/dev/null; then continue; fi; \
			case " $($(call UPPERCASE,$(1))_IPK_OVERWRITES) " in \
				*" $$o "*) echo "$(1) has $$f of $$o ($(call UPPERCASE,$(1))_IPK_OVERWRITES)"; continue;; \
			esac; \
			bad="$$bad $$f($$o)"; \
		done < $$ov; \
		if [ -n "$$bad" ]; then \
			echo "$(1) overwrote files of other packages when it was built:$$bad"; \
			echo "they are not in those packages any more; if they can do without, name them in $(call UPPERCASE,$(1))_IPK_OVERWRITES"; \
			false; \
		fi
	$(if $(filter $(IPK_MODE),package),$(if $(filter $(1),libc),,test -f $(FILES_LIST_DIR)/libc.target-list || $(MAKE) libc))
	{ \
		if [ $(IPK_MODE) = addon ]; then \
			awk -v RS= '/^Package: ni-image\n/' $(ROOTFS_OPKG_STATUS) \
				| sed -n 's/^Provides: //p' | tr ',' '\n' | sed 's/^ *//' | grep . | sort -u; \
		fi; \
	} > $(IPK_BUILD_DIR)/$(1)/image-provides
	IPK_IMAGE_ROOT=$(if $(filter $(IPK_MODE),addon),$(ROOTFS_DIR)) \
	IPK_INTERPRETERS="$(strip $(IPK_INTERPRETERS))" \
	$(SUPPORT_DIR)/scripts/ipk-libs.sh $(TARGET_READELF) $(TARGET_DIR) \
		$(IPK_BUILD_DIR)/$(1)/data $(IPK_BUILD_DIR)/$(1)/image-provides \
		$(FILES_LIST_DIR) $(1) "$($(call UPPERCASE,$(1))_IPK_DLOPEN)" \
		> $(IPK_BUILD_DIR)/$(1)/libs
	sed -n 's/^depends //p' $(IPK_BUILD_DIR)/$(1)/libs > $(IPK_BUILD_DIR)/$(1)/depends
	$(if $(filter $(IPK_RECURSE),n),,for p in $$(sed -n 's/^ipk //p' $(IPK_BUILD_DIR)/$(1)/libs); do \
		if [ "$$(cat $(IPK_BUILD_DIR)/$$p.run 2>/dev/null)" = "$(IPK_RUN)-$(IPK_MODE)" ]; then continue; fi; \
		$(MAKE) $$p-ipk IPK_FEED=n || exit 1; \
	done)
	$(SUPPORT_DIR)/scripts/ipk-scripts.sh $(1) $(IPK_BUILD_DIR)/$(1)/data $(IPK_BUILD_DIR)/$(1)/CONTROL \
		$(IPK_BUSYBOX_LINKS) $(call ipk-package-dir,$(1))/files $(KERNEL_VERSION)
	$(MAKE) strip STRIP_DIR=$(IPK_BUILD_DIR)/$(1)/data
	$(CD) $(IPK_BUILD_DIR)/$(1)/data; \
		find . -depth -mindepth 1 -type d -empty -exec sh -c \
			'grep -qxF "$${1#.}" ../files || rmdir "$$1"' sh {} \;
	$(CD) $(IPK_BUILD_DIR)/$(1)/data; \
		{ \
			for d in $(IPK_CONFFILES_DIRS); do \
				if [ -d ".$$d" ]; then find ".$$d" -type f | sed 's/^\.//'; fi; \
			done | { grep -vE '$(IPK_CONFFILES_EXCLUDE)' || true; }; \
			for f in $($(call UPPERCASE,$(1))_IPK_CONFFILES); do echo $$f; done; \
		} | sort -u > ../CONTROL/conffiles
	test -s $(IPK_BUILD_DIR)/$(1)/CONTROL/conffiles || rm -f $(IPK_BUILD_DIR)/$(1)/CONTROL/conffiles
	{ \
		echo "Package: $(1)"; \
		echo "Architecture: $(IPK_ARCH)"; \
		echo "Section: $(or $($(call UPPERCASE,$(1))_IPK_SECTION),optional)"; \
		$(if $(filter $($(call UPPERCASE,$(1))_IPK_ESSENTIAL),YES),echo "Essential: yes";) \
		echo "Maintainer: $(MAINTAINER)"; \
		echo "Installed-Size: $$(du -sk $(IPK_BUILD_DIR)/$(1)/data | cut -f1)"; \
		depends=$$({ $(SUPPORT_DIR)/scripts/ipk-depends.sh "$(IPK_DEPENDS_FIXED)" $(IPK_CONTENT_DIRS) < $(IPK_BUILD_DIR)/$(1)/depends; \
			for d in $(subst $(comma),$(space),$($(call UPPERCASE,$(1))_IPK_DEPENDENCIES)); do echo $$d; done; } \
			| paste -sd, - | sed 's/,/, /g'); \
		if [ -n "$$depends" ]; then echo "Depends: $$depends"; fi; \
		provides=$$({ for p in $($(call UPPERCASE,$(1))_IPK_PROVIDES); do echo $$p; done; \
			$(SUPPORT_DIR)/scripts/elf-deps.sh provides $(TARGET_READELF) \
			$(IPK_BUILD_DIR)/$(1)/data$(base_libdir) $(IPK_BUILD_DIR)/$(1)/data$(libdir); } \
			| paste -sd, - | sed 's/,/, /g'); \
		if [ -n "$$provides" ]; then echo "Provides: $$provides"; fi; \
		$(if $($(call UPPERCASE,$(1))_IPK_CONFLICTS),echo "Conflicts: $(subst $(space),$(comma)$(space),$(strip $($(call UPPERCASE,$(1))_IPK_CONFLICTS)))";) \
		$(if $($(call UPPERCASE,$(1))_IPK_OVERWRITES),echo "Replaces: $(subst $(space),$(comma)$(space),$(strip $($(call UPPERCASE,$(1))_IPK_OVERWRITES)))";) \
		echo "Description: $(call ipk-description,$(1))"; \
	} > $(IPK_BUILD_DIR)/$(1)/CONTROL/control
	hash=$$($(SUPPORT_DIR)/scripts/ipk-content.sh $(IPK_BUILD_DIR)/$(1) '$(call ipk-base-version,$(1))') || exit 1; \
		last=$$(cat $(IPK_CONTENT_DIR)/$(1) 2>/dev/null); \
		if [ -n "$$last" ] && [ "$${last%% *}" = "$$hash" ] && \
		   [ -f "$(IPK_DIR)/$(1)_$${last#* }_$(IPK_ARCH).ipk" ]; then \
			echo "$${last#* }" > $(IPK_BUILD_DIR)/$(1)/version; \
			touch $(IPK_BUILD_DIR)/$(1)/unchanged; \
		else \
			echo '$(call ipk-version,$(1))' > $(IPK_BUILD_DIR)/$(1)/version; \
		fi; \
		echo "$$hash $$(cat $(IPK_BUILD_DIR)/$(1)/version)" > $(IPK_BUILD_DIR)/$(1)/content
	sed -i "1a Version: $$(cat $(IPK_BUILD_DIR)/$(1)/version)" $(IPK_BUILD_DIR)/$(1)/CONTROL/control
	$(CD) $(IPK_BUILD_DIR)/$(1); \
		if [ -f unchanged ]; then \
			echo "$(1): nothing changed, $(call ipk-file-name,$(1)) stays"; \
		else \
			echo "2.0" > debian-binary; \
			tar -C CONTROL --owner=0 --group=0 --numeric-owner -czf control.tar.gz .; \
			tar -C data --owner=0 --group=0 --numeric-owner -czf data.tar.gz .; \
			$(INSTALL) -d $(IPK_DIR) $(IPK_CONTENT_DIR); \
			rm -f $(call ipk-file,$(1)); \
			ar rc $(call ipk-file,$(1)) debian-binary control.tar.gz data.tar.gz && \
			cp content $(IPK_CONTENT_DIR)/$(1) || exit 1; \
			for f in $(IPK_DIR)/$(1)_*_$(IPK_ARCH).ipk; do \
				v=$${f##*/$(1)_}; v=$${v%_$(IPK_ARCH).ipk}; \
				case "$$v" in *_*) continue;; esac; \
				if [ -e "$$f" ] && [ "$$f" != "$(call ipk-file,$(1))" ]; then \
					echo "$(1): removing $${f##*/}"; rm -f "$$f"; \
				fi; \
			done; \
		fi
	echo $(IPK_RUN)-$(IPK_MODE) > $(IPK_BUILD_DIR)/$(1).run
	@$(call MESSAGE,"$(call ipk-file-name,$(1)): $$(du -h $(call ipk-file,$(1)) | cut -f1)$(comma) \
		$$(grep -c . $(IPK_BUILD_DIR)/$(1)/depends) dependencies$(comma) \
		needs: $$(sed -n 's/^ipk //p' $(IPK_BUILD_DIR)/$(1)/libs | paste -sd' ' - | grep . || echo nothing)")
endef

# -----------------------------------------------------------------------------

%-ipk:
	$(MAKE) $(*)
	$(call ipk-package,$(*))
ifeq ($(IPK_FEED),y)
	$(MAKE) ipk-feed
endif

# packs a package that is built, without make <pkg> first
%-ipk-pack:
	$(call ipk-package,$(*))

# -----------------------------------------------------------------------------

# 'make ipk-feed': the opkg feed of the box for the ABI level in
# $(IPK_DIR), where the packages are packed to: only the newest .ipk of each
# stays, and the index is written; 'make ipk-feed IPK_GROUP=y' the one of
# its group, IPK_GROUP=boxtype the one of all boxes of the BOXTYPE
ipk-feed:
	@test -n "$(IPK_ARCH)" || \
		{ echo "$(BOXMODEL) is in no group of boxes for .ipk (NI_OPKG_GROUP, NI_OPKG_GROUP_BOXTYPE)"; false; }
	$(SUPPORT_DIR)/scripts/ipk-feed.sh $(IPK_DIR) $(IPK_ARCH)
	@$(call MESSAGE,"Feed $(IPK_SUBDIR): $$(grep -c '^Package: ' $(IPK_DIR)/Packages) packages")

PHONY += ipk-feed
