#
# targets to finish TARGET_DIR and create rootfs
#
# -----------------------------------------------------------------------------

target-finish: .version update.urls symbolic-links
ifeq ($(BOXTYPE),armbox)
	$(MAKE) e2-multiboot
endif

# -----------------------------------------------------------------------------

# strip bins and libs directly in TARGET_DIR
target-strip: | $(TARGET_DIR)
	$(MAKE) strip STRIP_DIR=$(TARGET_DIR)

# -----------------------------------------------------------------------------

.version: $(TARGET_DIR)/.version
$(TARGET_DIR)/.version: | $(TARGET_DIR)
	test -n "$(IPK_ABI)" || \
		{ echo "cannot tell the gcc and C library version of $(TARGET_CC)"; exit 1; }
	echo "distro=NI"							 > $(@)
	echo "imagename=NI \o/ Neutrino-Image$(if $(NEUTRINO_FLAVOUR_DESC), $(NEUTRINO_FLAVOUR_DESC))" >> $(@)
	echo "imagedescription=$(IMAGE_DESC)"					>> $(@)
	echo "imageversion=$(IMAGE_VERSION)"					>> $(@)
	echo "version=$(IMAGE_VERSION_STRING)"			 		>> $(@)
	echo "describe=$$(git describe --always --long --tags | sed 's/-/./2')"	>> $(@)
	echo "builddate=$$(date)"						>> $(@)
	echo "box_model=$(BOXMODEL)"						>> $(@)
	echo "creator=$(TARGET_VENDOR), $(MAINTAINER)"				>> $(@)
	echo "homepage=www.neutrino-images.de"					>> $(@)
ifeq ($(BOXTYPE),$(filter $(BOXTYPE),armbox mipsbox))
	echo "imagedir=$(IMAGE_SUBDIR)"						>> $(@)
endif
# the ABI level of the .ipk the image takes (package/pkg-ipk.mk)
	echo "ipk-abi=$(IPK_ABI)"						>> $(@)
# Image info shows gui as GUI;
# neutrino and libstb-hal tell which of their states the image holds
ifneq ($(BS_PACKAGE_NEUTRINO_FLAVOUR),ni)
	echo "gui=$(NEUTRINO_FLAVOUR) $$(git -C $(SOURCE_DIR)/$(NEUTRINO_FLAVOUR) describe --always --tags)"	>> $(@)
	echo "neutrino=$(NEUTRINO_FLAVOUR) $$(git -C $(SOURCE_DIR)/$(NEUTRINO_FLAVOUR) describe --always --long --tags)"	>> $(@)
	echo "libstb-hal=$(LIBSTB_HAL_FLAVOUR) $$(git -C $(SOURCE_DIR)/$(LIBSTB_HAL_FLAVOUR) describe --always --long --tags)"	>> $(@)
endif

# -----------------------------------------------------------------------------

update.urls: $(TARGET_localstatedir)/etc/update.urls
# update.php offers ni images and updates only, and cannot tell a flavour
# from what the box sends; an online update would bring back an image with
# ni-neutrino. So an image of another flavour gets an empty update.urls,
# and is updated by a local update alone.
$(TARGET_localstatedir)/etc/update.urls: | $(TARGET_DIR)
ifeq ($(BS_PACKAGE_NEUTRINO_FLAVOUR),ni)
	echo "$(NI_SERVER)/update.php"				 > $(@)
	echo "$(CHANNELLISTS_SITE)/$(CHANNELLISTS_MD5FILE)"	>> $(@)
else
	: > $(@)
endif

# -----------------------------------------------------------------------------

# create symbolic links in TARGET_DIR; those of directories relative, so
# that opkg, installing the .ipk into the root filesystem (rootfs-ipk),
# stays in it when a path goes through one, and does not write to /usr/share
# of the build host, say
symbolic-links: | $(TARGET_DIR)
	$(CD) $(TARGET_DIR); \
		rm -rf root; ln -sf var/root root; \
		rm -rf run; ln -sf var/run run; \
		rm -rf share; ln -sf usr/share share
	$(INSTALL) -d $(TARGET_localstatedir)
	$(CD) $(TARGET_localstatedir); \
		rm -rf tmp; ln -sf ../tmp tmp
	$(INSTALL) -d $(TARGET_sysconfdir)
	$(CD) $(TARGET_sysconfdir); \
		rm -rf mtab; ln -sf /proc/mounts mtab
ifeq ($(PERSISTENT_VAR_PARTITION),yes)
	$(CD) $(TARGET_sysconfdir); \
		ln -sf /var/etc/hostname hostname
endif
	$(INSTALL) -d $(TARGET_localstatedir)/tuxbox/config
	$(CD) $(TARGET_localstatedir)/tuxbox/config; \
		ln -sf /var/keys/SoftCam.Key SoftCam.Key

# -----------------------------------------------------------------------------

e2-multiboot: .version | $(TARGET_DIR)
	$(INSTALL) -d $(TARGET_bindir)
	echo -e "#!/bin/sh\necho Nope!" > $(TARGET_bindir)/enigma2
	chmod 0755 $(TARGET_bindir)/enigma2
	#
	echo -e "NI $(IMAGE_VERSION)$(if $(NEUTRINO_FLAVOUR_DESC), $(NEUTRINO_FLAVOUR_DESC)) \\\n \\\l\n" > $(TARGET_sysconfdir)/issue
	#
	$(INSTALL) -d $(TARGET_datadir)
	touch $(TARGET_datadir)/bootlogo.mvi
	#
	$(INSTALL) -d $(TARGET_localstatedir)/lib/opkg
	touch $(TARGET_localstatedir)/lib/opkg/status
	#
	$(INSTALL_DATA) $(TARGET_DIR)/.version $(TARGET_sysconfdir)/image-version

# -----------------------------------------------------------------------------

ROOTFS_BASE = $(BUILD_DIR)/rootfs
ifeq ($(IMAGE_LAYOUT),subdirboot)
  ROOTFS_DIR = $(ROOTFS_BASE)/linuxrootfs1
else
  ROOTFS_DIR = $(ROOTFS_BASE)
endif

# -----------------------------------------------------------------------------

rootfs: target-finish $(ROOTFS_DIR) $(if $(filter $(PERSONALIZE),yes),personalize) rootfs-cleanup rootfs-strip rootfs-opkg-status rootfs-opkg-feed
ifeq ($(BOXTYPE),coolstream)
	$(MAKE) rootfs-tarball
endif

# -----------------------------------------------------------------------------

# create filesystem for our images, of the .ipk
$(ROOTFS_DIR): | $(TARGET_DIR)
	rm -rf $(ROOTFS_DIR)
	$(INSTALL) -d $(dir $(ROOTFS_DIR))
	$(MAKE) rootfs-ipk

# -----------------------------------------------------------------------------

# The root filesystem is made of the .ipk (each package is packed when it is
# built, package/pkg-cache.mk): opkg installs them into ROOTFS_DIR, as on
# the box, so the image has opkg's status of each, and each can be updated
# or removed with opkg.
#
# These are the packages built for the box, as TARGET_DIR has them: all
# with a file list (since 'make clean': IMAGE_PACKAGES of make/ni.mk and
# what they need), but those with nothing for the box (headers only, say),
# and libc and base-files (what no package installs, packed here). What
# TARGET_DIR has but the root filesystem not is listed in
# $(ROOTFS_IPK_MISSING).
#
# The packages with kernel modules are put on hold: 'opkg upgrade' leaves
# them alone, as the kernel itself is in a partition of its own and comes
# only with an image; its modules and the drivers go with it.

# the feeds of the box, its group and its BOXTYPE, as on the box
# (package/opkg/opkg.mk)
ROOTFS_IPK_ARCHS = $(BOXMODEL) $(NI_OPKG_GROUP) $(NI_OPKG_GROUP_BOXTYPE)
# what changes with each image, which base-files leaves out
# (package/base-files/base-files.mk): copied from TARGET_DIR
ROOTFS_IPK_COPY = /.version $(sysconfdir)/image-version $(sysconfdir)/issue

ROOTFS_IPK_CONF = $(BUILD_DIR)/rootfs-opkg.conf

# where opkg keeps its state on the box (the defaults of the opkg of the
# image); host-opkg has those of HOST_DIR, below the root it installs into
ROOTFS_IPK_STATE_DIR = $(localstatedir)/lib/opkg
ROOTFS_OPKG_STATUS_IPK = $(ROOTFS_DIR)$(ROOTFS_IPK_STATE_DIR)/status
ROOTFS_IPK_MISSING = $(BUILD_DIR)/rootfs-ipk-missing.txt
# under fakeroot, as opkg sets the owner (root) of each file, which a user
# cannot; the image gets its owners when it is made (make/flash-images.mk)
ROOTFS_IPK_OPKG = IPKG_INSTROOT=$(ROOTFS_DIR) $(HOST_FAKEROOT_BINARY) -- \
	$(HOST_OPKG_BINARY) -f $(ROOTFS_IPK_CONF) -o $(ROOTFS_DIR) --force-postinstall

# host-kmod: depmod for the modules, run by the scripts of the .ipk
rootfs-ipk: target-finish host-opkg host-kmod host-fakeroot
	$(MAKE) base-files
	for p in libc base-files; do \
		grep -vsE '$(subst $(space),|,$(strip $(IPK_FILES_EXCLUDE)))' $(FILES_LIST_DIR)/$$p.target-list | grep -q . || continue; \
		$(MAKE) $$p-ipk-pack IPK_MODE=package IPK_FEED=n IPK_RECURSE=n IPK_GROUP=n || exit 1; \
	done
	$(MAKE) ipk-feed IPK_MODE=package IPK_GROUP=n
	$(if $(NI_OPKG_GROUP),$(MAKE) ipk-feed IPK_MODE=package IPK_GROUP=y)
	$(if $(NI_OPKG_GROUP_BOXTYPE),$(MAKE) ipk-feed IPK_MODE=package IPK_GROUP=boxtype)
	{ \
		echo "dest root /"; \
		echo "arch all 1"; \
		echo "arch noarch 1"; \
		$(if $(NI_OPKG_GROUP_BOXTYPE),echo "arch $(NI_OPKG_GROUP_BOXTYPE) 3";) \
		$(if $(NI_OPKG_GROUP),echo "arch $(NI_OPKG_GROUP) 5";) \
		echo "arch $(BOXMODEL) 10"; \
		echo "option status_file $(ROOTFS_IPK_STATE_DIR)/status"; \
		echo "option info_dir $(ROOTFS_IPK_STATE_DIR)/info"; \
		echo "option lists_dir $(ROOTFS_IPK_STATE_DIR)/lists"; \
		echo "option cache_dir $(localstatedir)/cache/opkg"; \
		echo "option lock_file $(localstatedir)/lock/opkg.lock"; \
		for a in $(ROOTFS_IPK_ARCHS); do \
			echo "src/gz ni-$$a file://$(PACKAGES_DIR)/$(IPK_ABI)/$$a"; \
		done; \
	} > $(ROOTFS_IPK_CONF)
	$(ROOTFS_IPK_OPKG) update
	built=$$(cd $(FILES_LIST_DIR) && ls *.target-list | sed 's/\.target-list$$//' | sort -u); \
	avail=$$(for a in $(ROOTFS_IPK_ARCHS); do \
		sed -n 's/^Package: //p' $(PACKAGES_DIR)/$(IPK_ABI)/$$a/Packages; done | sort -u); \
	pkgs=$$(printf '%s\n' $$built $$avail | sort | uniq -d); \
	$(call MESSAGE,"Installing $$(echo $$pkgs | wc -w) packages into the root filesystem"); \
	$(ROOTFS_IPK_OPKG) install $$pkgs
	hold=$$(grep -lE '/lib/modules/.*\.ko' $(ROOTFS_DIR)$(ROOTFS_IPK_STATE_DIR)/info/*.list \
		| sed 's,.*/,,; s/\.list$$//'); \
	if [ -n "$$hold" ]; then \
		$(ROOTFS_IPK_OPKG) flag hold $$hold || exit 1; \
		for p in $$hold; do \
			awk -v RS= -v p="$$p" '$$0 ~ "^Package: " p "\n" && /\nStatus: [a-z]+ hold installed/ { found = 1 } \
				END { exit !found }' $(ROOTFS_OPKG_STATUS_IPK) || { echo "opkg did not put $$p on hold"; exit 1; }; \
		done; \
	fi
	rm -rf $(ROOTFS_DIR)$(ROOTFS_IPK_STATE_DIR)/lists $(ROOTFS_DIR)$(localstatedir)/cache/opkg \
		$(ROOTFS_DIR)$(localstatedir)/lock/opkg.lock
	@test -s $(ROOTFS_OPKG_STATUS_IPK) || \
		{ echo "opkg wrote no status to $(ROOTFS_OPKG_STATUS_IPK)"; false; }
	@test ! -e $(ROOTFS_DIR)$(HOST_DIR) || \
		{ echo "opkg wrote to $(ROOTFS_DIR)$(HOST_DIR)"; false; }
	for f in $(ROOTFS_IPK_COPY); do \
		if [ -e $(TARGET_DIR)$$f ]; then $(INSTALL) -d $(ROOTFS_DIR)$$(dirname $$f) && cp -a $(TARGET_DIR)$$f $(ROOTFS_DIR)$$f || exit 1; fi; \
	done
	cd $(TARGET_DIR) && find . ! -type d | sed 's,^\.,,' | \
		grep -vE '$(subst $(space),|,$(strip $(IPK_FILES_EXCLUDE)))' | \
		while IFS= read -r f; do \
			[ -e "$(ROOTFS_DIR)$$f" ] || [ -L "$(ROOTFS_DIR)$$f" ] || echo "$$f"; \
		done > $(ROOTFS_IPK_MISSING)
	@$(call MESSAGE,"Root filesystem: $$(grep -c '^Package: ' $(ROOTFS_OPKG_STATUS_IPK)) packages$(comma) \
		$$(grep -c . $(ROOTFS_IPK_MISSING)) files of TARGET_DIR not in it$(comma) see $(ROOTFS_IPK_MISSING)")

# -----------------------------------------------------------------------------

# PERSONALIZE=yes: local/root and the script local/scripts/personalize change
# the root filesystem, after opkg installed the packages: so a file of
# local/root can also replace one of a package. TARGET_DIR, the .ipk and the
# feeds are left as they are.
personalize: | $(ROOTFS_DIR)
	$(call local-script,$(@F),start)
	@LOCAL_ROOT=$(LOCAL_DIR)/root; \
	if [ -n "$$(ls -A $$LOCAL_ROOT)" ]; then \
		$(INSTALL_COPY) -v $$LOCAL_ROOT/* $(ROOTFS_DIR)/; \
	fi
	$(call local-script,$(@F),stop)

# -----------------------------------------------------------------------------

# cleanup root filesystem from useless stuff
rootfs-cleanup: $(ROOTFS_DIR)
	rm -rf $(ROOTFS_DIR)$(REMOVE_DIR)
	rm -rf $(ROOTFS_DIR)$(base_includedir)
	rm -rf $(ROOTFS_DIR)$(base_libdir)/pkgconfig
	rm -rf $(ROOTFS_DIR)$(includedir)
	rm -rf $(ROOTFS_DIR)$(libdir)/pkgconfig
	rm -rf $(ROOTFS_DIR)$(libdir)/cmake
	rm -rf $(ROOTFS_DIR)$(libdir)/glib-2.0
	rm -rf $(ROOTFS_DIR)/.git
ifeq ($(BOXMODEL),$(filter $(BOXMODEL),nevis kronos_v2))
	rm -rf $(ROOTFS_DIR)$(datadir)/bash-completion
endif
	find $(ROOTFS_DIR) -name .gitignore -type f -print0 | xargs --no-run-if-empty -0 rm -f
	find $(ROOTFS_DIR) -name Makefile.am -type f -print0 | xargs --no-run-if-empty -0 rm -f
	find $(ROOTFS_DIR)$(base_libdir) \( -name '*.a' -o -name '*.la' -o -name '*.prl' \) -print0 | xargs --no-run-if-empty -0 rm -f
	find $(ROOTFS_DIR)$(libdir) \( -name '*.a' -o -name '*.la' -o -name '*.prl' \) -print0 | xargs --no-run-if-empty -0 rm -f
	@$(call MESSAGE,"After cleanup: $$(du -sh $(ROOTFS_DIR))")

# -----------------------------------------------------------------------------

# strip bins and libs in root filesystem
rootfs-strip: $(ROOTFS_DIR)
	$(MAKE) strip STRIP_DIR=$(ROOTFS_DIR)

# -----------------------------------------------------------------------------

# the image as package ni-image in opkg's status file: it provides the
# sonames and symbol versions of its libraries, which .ipk add-ons depend on
# (package/pkg-ipk.mk); building an add-on reads them from here
ROOTFS_OPKG_STATUS = $(ROOTFS_DIR)$(localstatedir)/lib/opkg/status

rootfs-opkg-status: $(ROOTFS_DIR)
	$(INSTALL) -d $(dir $(ROOTFS_OPKG_STATUS))
	touch $(ROOTFS_OPKG_STATUS)
	awk -v RS= -v ORS='\n\n' '!/^Package: ni-image\n/' $(ROOTFS_OPKG_STATUS) > $(ROOTFS_OPKG_STATUS).tmp
	{ \
		echo "Package: ni-image"; \
		echo "Version: $(IMAGE_VERSION)"; \
		echo "Architecture: $(BOXMODEL)"; \
		echo "Essential: yes"; \
		echo "Status: install ok installed"; \
		echo "Installed-Size: $$(du -sk $(ROOTFS_DIR) | cut -f1)"; \
		echo "Installed-Time: $$(date +%s)"; \
		echo "Provides: $$(support/scripts/elf-deps.sh provides $(TARGET_READELF) \
			$(ROOTFS_DIR)$(base_libdir) $(ROOTFS_DIR)$(libdir) | paste -sd, - | sed 's/,/, /g')"; \
		echo "Description: NI image $(IMAGE_VERSION) for $(BOXMODEL)"; \
		echo; \
	} >> $(ROOTFS_OPKG_STATUS).tmp
	mv $(ROOTFS_OPKG_STATUS).tmp $(ROOTFS_OPKG_STATUS)
# no files of its own, but opkg looks for its list as for any package
	$(INSTALL) -d $(dir $(ROOTFS_OPKG_STATUS))info
	touch $(dir $(ROOTFS_OPKG_STATUS))info/ni-image.list
	@$(call MESSAGE,"ni-image provides $$(awk -v RS= '/^Package: ni-image\n/' $(ROOTFS_OPKG_STATUS) \
		| sed -n 's/^Provides: //p' | tr ',' '\n' | grep -c .) entries")

# -----------------------------------------------------------------------------

# the feeds of the .ipk for the ABI level of this image: the packages of the
# image (ni-image.conf), so a box gets what the nightlies have, also one
# with an image built by oneself, and the add-ons (ni-addons.conf); written
# here and not with opkg, which is not built again when the toolchain
# changes
rootfs-opkg-feed: $(ROOTFS_DIR)
ifneq ($(BS_PACKAGE_OPKG_FEED_URL),)
	if [ -d $(ROOTFS_DIR)$(sysconfdir)/opkg ]; then \
		test -n "$(IPK_ABI)" || \
			{ echo "cannot tell the gcc and C library version of $(TARGET_CC)"; exit 1; }; \
		{ \
			echo "src/gz ni-addons $(BS_PACKAGE_OPKG_FEED_URL)/$(notdir $(ADDONS_DIR))/$(IPK_ABI)/$(BOXMODEL)"; \
			$(if $(NI_OPKG_GROUP),echo "src/gz ni-addons-$(NI_OPKG_GROUP) $(BS_PACKAGE_OPKG_FEED_URL)/$(notdir $(ADDONS_DIR))/$(IPK_ABI)/$(NI_OPKG_GROUP)";) \
			$(if $(NI_OPKG_GROUP_BOXTYPE),echo "src/gz ni-addons-$(NI_OPKG_GROUP_BOXTYPE) $(BS_PACKAGE_OPKG_FEED_URL)/$(notdir $(ADDONS_DIR))/$(IPK_ABI)/$(NI_OPKG_GROUP_BOXTYPE)";) \
		} > $(ROOTFS_DIR)$(sysconfdir)/opkg/ni-addons.conf; \
		{ \
			echo "src/gz ni-image $(BS_PACKAGE_OPKG_FEED_URL)/$(notdir $(PACKAGES_DIR))/$(IPK_ABI)/$(BOXMODEL)"; \
			$(if $(NI_OPKG_GROUP),echo "src/gz ni-image-$(NI_OPKG_GROUP) $(BS_PACKAGE_OPKG_FEED_URL)/$(notdir $(PACKAGES_DIR))/$(IPK_ABI)/$(NI_OPKG_GROUP)";) \
			$(if $(NI_OPKG_GROUP_BOXTYPE),echo "src/gz ni-image-$(NI_OPKG_GROUP_BOXTYPE) $(BS_PACKAGE_OPKG_FEED_URL)/$(notdir $(PACKAGES_DIR))/$(IPK_ABI)/$(NI_OPKG_GROUP_BOXTYPE)";) \
		} > $(ROOTFS_DIR)$(sysconfdir)/opkg/ni-image.conf; \
	fi
endif

# -----------------------------------------------------------------------------

PHONY += rootfs-ipk

# -----------------------------------------------------------------------------

ROOTFS_TARBALL = $(IMAGE_DIR)/$(IMAGE_NAME)-rootfs.tgz

ROOTFS_TARBALL_EXCLUDE = \
	./var/update

rootfs-tarball: $(ROOTFS_TARBALL)
$(ROOTFS_TARBALL):
	tar czf $(@) $(TAR_ROOT_OWNER) -C $(ROOTFS_DIR) $(foreach exclude,$(ROOTFS_TARBALL_EXCLUDE),--exclude='$(exclude)' ) .
ifeq ($(BOXMODEL),$(filter $(BOXMODEL),apollo shiner))
  ifeq ($(BOXMODEL),apollo)
	# create rootfs tarball for shiner too when building apollo
	$(INSTALL_COPY) $(@) $(dir $(@))$(subst apollo,shiner,$(notdir $(@)))
  else ifeq ($(BOXMODEL),shiner)
	# create rootfs tarball for apollo too when building shiner
	$(INSTALL_COPY) $(@) $(dir $(@))$(subst shiner,apollo,$(notdir $(@)))
  endif
endif

# -----------------------------------------------------------------------------

# strip is internal; it is called by rootfs-strip and target-strip only
ifeq ($(MAKELEVEL),0)
  ifneq ($(filter $(MAKECMDGOALS),strip),)
    $(error Do not call 'make strip' directly; use 'make rootfs-strip' or 'make target-strip')
  endif
endif

STRIP_BINS  = $(base_bindir)
STRIP_BINS += $(base_sbindir)
STRIP_BINS += $(bindir)
STRIP_BINS += $(sbindir)
STRIP_BINS += $(libexecdir)
STRIP_BINS += /usr/share/tuxbox/neutrino/plugins

STRIP_LIBS  = $(base_libdir)
STRIP_LIBS += $(libdir)

# directory to strip; ROOTFS_DIR by default
STRIP_DIR ?= $(ROOTFS_DIR)

# only ELF files go to strip; it only complains about the others (scripts,
# Python sources, translations, firmware, ...)
ELF_FILTER = support/scripts/elf-filter.sh

# strip bins and libs in STRIP_DIR
strip:
	@test -d $(STRIP_DIR) || \
		{ echo "STRIP_DIR $(STRIP_DIR) does not exist"; false; }
ifneq ($(DEBUG),yes)
	for dir in $(STRIP_BINS); do \
		$(INSTALL) -d $(STRIP_DIR)$${dir}; \
		find $(STRIP_DIR)$${dir} \
			-type f -print0 | $(ELF_FILTER) | xargs -n 128 -0 -r $(TARGET_STRIP) || true; \
	done
	for dir in $(STRIP_LIBS); do \
		$(INSTALL) -d $(STRIP_DIR)$${dir}; \
		find $(STRIP_DIR)$${dir} \( \
				-path $(STRIP_DIR)/lib/libnexus.so -o \
				-path $(STRIP_DIR)/lib/libnxpl.so -o \
				-path $(STRIP_DIR)/lib/libv3ddriver.so -o \
				\
				-path $(STRIP_DIR)/lib/modules \) -prune -o \
			-type f -print0 | $(ELF_FILTER) | xargs -n 128 -0 -r $(TARGET_STRIP) || true; \
	done
  ifeq ($(BOXSERIES),hd2)
	if [ -d $(STRIP_DIR)/lib/modules/$(KERNEL_VERSION)/kernel ]; then \
		find $(STRIP_DIR)/lib/modules/$(KERNEL_VERSION)/kernel -type f -name '*.ko' -print0 | \
			xargs -0 -r -n 1 $(TARGET_OBJCOPY) --strip-unneeded; \
	fi
  endif
	@$(call MESSAGE,"After strip: $$(du -sh $(STRIP_DIR))")
endif

# -----------------------------------------------------------------------------

PHONY += target-finish
PHONY += target-strip
PHONY += .version $(TARGET_DIR)/.version
PHONY += update.urls $(TARGET_localstatedir)/etc/update.urls
PHONY += symbolic-links
PHONY += e2-multiboot
PHONY += personalize

PHONY += rootfs
PHONY += $(ROOTFS_DIR)
PHONY += rootfs-cleanup
PHONY += rootfs-strip
PHONY += rootfs-opkg-status
PHONY += rootfs-opkg-feed

PHONY += strip
