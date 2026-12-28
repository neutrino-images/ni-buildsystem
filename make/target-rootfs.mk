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
# the ABI level of the .ipk add-ons the image takes (package/pkg-ipk.mk)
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

# create symbolic links in TARGET_DIR
symbolic-links: | $(TARGET_DIR)
	$(CD) $(TARGET_DIR); \
		rm -rf root; ln -sf /var/root root; \
		rm -rf run; ln -sf /var/run run; \
		rm -rf share; ln -sf /usr/share share
	$(INSTALL) -d $(TARGET_localstatedir)
	$(CD) $(TARGET_localstatedir); \
		rm -rf tmp; ln -sf /tmp tmp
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

personalize: | $(TARGET_DIR)
	$(call local-script,$(@F),start)
	@LOCAL_ROOT=$(LOCAL_DIR)/root; \
	if [ -n "$$(ls -A $$LOCAL_ROOT)" ]; then \
		$(INSTALL_COPY) -v $$LOCAL_ROOT/* $(TARGET_DIR)/; \
	fi
	$(call local-script,$(@F),stop)

# -----------------------------------------------------------------------------

ROOTFS_BASE = $(BUILD_DIR)/rootfs
ifeq ($(IMAGE_LAYOUT),subdirboot)
  ROOTFS_DIR = $(ROOTFS_BASE)/linuxrootfs1
else
  ROOTFS_DIR = $(ROOTFS_BASE)
endif

# -----------------------------------------------------------------------------

rootfs: target-finish $(ROOTFS_DIR) rootfs-cleanup rootfs-strip rootfs-opkg-status rootfs-opkg-feed
ifeq ($(BOXTYPE),coolstream)
	$(MAKE) rootfs-tarball
endif

# -----------------------------------------------------------------------------

# create filesystem for our images
$(ROOTFS_DIR): | $(TARGET_DIR)
	rm -rf $(ROOTFS_DIR)
	$(INSTALL) -d $(dir $(ROOTFS_DIR))
	$(INSTALL_COPY) $(TARGET_DIR) $(ROOTFS_DIR)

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

# the feed of the .ipk add-ons for the ABI level of this image, in an image
# with opkg; written here and not with opkg, which is not built again when
# the toolchain changes
rootfs-opkg-feed: $(ROOTFS_DIR)
ifneq ($(BS_PACKAGE_OPKG_FEED_URL),)
	if [ -d $(ROOTFS_DIR)$(sysconfdir)/opkg ]; then \
		test -n "$(IPK_ABI)" || \
			{ echo "cannot tell the gcc and C library version of $(TARGET_CC)"; exit 1; }; \
		{ \
			echo "src/gz ni-addons $(BS_PACKAGE_OPKG_FEED_URL)/$(IPK_ABI)/$(BOXMODEL)"; \
			$(if $(NI_OPKG_GROUP),echo "src/gz ni-addons-$(NI_OPKG_GROUP) $(BS_PACKAGE_OPKG_FEED_URL)/$(IPK_ABI)/$(NI_OPKG_GROUP)";) \
			$(if $(NI_OPKG_COMMON),echo "src/gz ni-addons-$(NI_OPKG_COMMON) $(BS_PACKAGE_OPKG_FEED_URL)/$(IPK_ABI)/$(NI_OPKG_COMMON)";) \
		} > $(ROOTFS_DIR)$(sysconfdir)/opkg/ni-addons.conf; \
	fi
endif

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
	find $(STRIP_DIR)/lib/modules/$(KERNEL_VERSION)/kernel -type f -name '*.ko' | xargs -n 1 $(TARGET_OBJCOPY) --strip-unneeded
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
