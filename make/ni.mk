#
# makefile to build ni-images; just a collection of targets
#
# -----------------------------------------------------------------------------

# The packages of the image, in the order they are built. Each with what it
# needs: its dependencies are built before, and installed too. Change the
# list here; BS_PACKAGES_OWN in config.local adds packages of your own.
IMAGE_PACKAGES =
IMAGE_PACKAGES += kernel
# kernel modules of other sources
ifeq ($(BOXSERIES),$(filter $(BOXSERIES),hd2 hd5x hd6x vuduo))
IMAGE_PACKAGES += rtl8192eu
IMAGE_PACKAGES += rtl8812au
IMAGE_PACKAGES += rtl8822bu
endif
ifeq ($(BOXSERIES),hd6x)
IMAGE_PACKAGES += hd6x-mali-drivers
endif
IMAGE_PACKAGES += blobs
IMAGE_PACKAGES += neutrino
IMAGE_PACKAGES += neutrino-plugins
IMAGE_PACKAGES += doscam-webif-skin
IMAGE_PACKAGES += logo-addon
IMAGE_PACKAGES += fbshot
IMAGE_PACKAGES += chrony
IMAGE_PACKAGES += tzdata
IMAGE_PACKAGES += smartmontools
IMAGE_PACKAGES += sg3_utils
IMAGE_PACKAGES += nano
IMAGE_PACKAGES += hd-idle
IMAGE_PACKAGES += hdparm
IMAGE_PACKAGES += nfs-utils
IMAGE_PACKAGES += e2fsprogs
IMAGE_PACKAGES += ntfs-3g
IMAGE_PACKAGES += exfat-utils
IMAGE_PACKAGES += dosfstools
IMAGE_PACKAGES += mtd-utils
#IMAGE_PACKAGES += djmount
IMAGE_PACKAGES += ushare
IMAGE_PACKAGES += xupnpd
IMAGE_PACKAGES += inadyn
# no room for it on the nevis, but for opkg
ifneq ($(BOXMODEL),nevis)
IMAGE_PACKAGES += samba
endif
IMAGE_PACKAGES += vsftpd
IMAGE_PACKAGES += dropbear
IMAGE_PACKAGES += busybox
IMAGE_PACKAGES += sysvinit
IMAGE_PACKAGES += coreutils
IMAGE_PACKAGES += procps-ng
IMAGE_PACKAGES += wpa_supplicant
IMAGE_PACKAGES += wget
IMAGE_PACKAGES += streamripper
IMAGE_PACKAGES += lua-cjson
ifeq ($(BOXSERIES),$(filter $(BOXSERIES),hd2 hd5x hd6x edision4k vusolo4k vuduo4k vuduo4kse vuultimo4k vuzero4k vuuno4k vuuno4kse vuduo))
IMAGE_PACKAGES += channellogos
IMAGE_PACKAGES += fart
IMAGE_PACKAGES += sl
IMAGE_PACKAGES += jq
IMAGE_PACKAGES += less
IMAGE_PACKAGES += parted
IMAGE_PACKAGES += openvpn
IMAGE_PACKAGES += openssh
IMAGE_PACKAGES += ethtool
IMAGE_PACKAGES += f2fs-tools
  ifneq ($(BOXMODEL),kronos_v2)
IMAGE_PACKAGES += links
IMAGE_PACKAGES += bash
IMAGE_PACKAGES += iperf
IMAGE_PACKAGES += minicom
IMAGE_PACKAGES += minidlna
IMAGE_PACKAGES += mc
IMAGE_PACKAGES += dvbsnoop
IMAGE_PACKAGES += dvb-apps
  endif
  ifeq ($(BOXSERIES),$(filter $(BOXSERIES),hd5x hd6x edision4k vusolo4k vuduo4k vuduo4kse vuultimo4k vuzero4k vuuno4k vuuno4kse vuduo))
IMAGE_PACKAGES += irqbalance
IMAGE_PACKAGES += udpxy
IMAGE_PACKAGES += evtest
IMAGE_PACKAGES += gptfdisk
IMAGE_PACKAGES += rsync
IMAGE_PACKAGES += ofgwrite
IMAGE_PACKAGES += aio-grab
IMAGE_PACKAGES += minisatip
IMAGE_PACKAGES += xfsprogs
IMAGE_PACKAGES += libxslt
IMAGE_PACKAGES += xz
IMAGE_PACKAGES += sysstat
IMAGE_PACKAGES += davfs2
IMAGE_PACKAGES += python3
IMAGE_PACKAGES += python-pip
IMAGE_PACKAGES += python-streamlink
IMAGE_PACKAGES += python-yt-dlp
  endif
  ifeq ($(DEBUG),yes)
IMAGE_PACKAGES += strace
IMAGE_PACKAGES += valgrind
IMAGE_PACKAGES += gdb
  endif
endif
# fetches the Widevine CDM at boot
ifeq ($(BOXTYPE),armbox)
IMAGE_PACKAGES += widevine-cdm
endif
# see BS_PACKAGE_DMXCSA in package/pkg-configuration.mk
ifeq ($(NI_DMXCSA),y)
IMAGE_PACKAGES += dmxcsa
endif
IMAGE_PACKAGES += opkg
IMAGE_PACKAGES += autofs
IMAGE_PACKAGES += sysconfdir
IMAGE_PACKAGES += init-scripts
IMAGE_PACKAGES += $(BS_PACKAGES_OWN)

image \
ni-image:
	@echo "starting 'make $(@)' build with "$(PARALLEL_JOBS)" threads!"
	$(foreach p,$(IMAGE_PACKAGES),$(MAKE) $(p)$(sep))
ifeq ($(PERSONALIZE),yes)
	$(MAKE) personalize
endif
	$(MAKE) rootfs
	$(MAKE) flash-image
	@$(MAKE) done

# -----------------------------------------------------------------------------

# the boxes by their kernel, the oldest first
IMAGES_BOXMODELS =
ifneq ($(DEBUG),yes)
  IMAGES_BOXMODELS += nevis				# 2.6.34.13
endif
IMAGES_BOXMODELS += apollo kronos kronos_v2		# 3.10.93
#ifeq ($(BUILD_DAY),saturday)
  IMAGES_BOXMODELS += vusolo4k vuultimo4k vuuno4k	# 3.14.28
  IMAGES_BOXMODELS += vuzero4k vuuno4kse		# 4.1.20
  IMAGES_BOXMODELS += vuduo4k vuduo4kse			# 4.1.45
#endif
IMAGES_BOXMODELS += hd60 hd61 multibox multiboxse	# 4.4.176
IMAGES_BOXMODELS += hd51 bre2ze4k h7			# 4.10.12
IMAGES_BOXMODELS += e4hdultra protek4k			# 4.10.12
IMAGES_BOXMODELS += osmini4k osmio4k osmio4kplus	# 5.15.0

images \
ni-images:
	for boxmodel in $(IMAGES_BOXMODELS); do \
		$(MAKE) BOXMODEL=$${boxmodel} clean image || true; \
	done;
	$(MAKE) clean

personalized-image:
	$(MAKE) image PERSONALIZE=yes

# -----------------------------------------------------------------------------

# build the nightlies on our server
# as 'make images', but each image and its feeds go to the server
# (DIST_DIR, PKG_FEED_DIR) as soon as the box is done; a box that fails
# keeps what it has there, and the next one is built
# One at a time: one started while another runs (the cronjob of the next
# day, or one by hand) stops at once. The lock is on NIGHTLIES_LOCK while
# make runs and goes with it, also when it is stopped; the file itself
# stays.
NIGHTLIES_LOCK = $(BUILD_BASE)/.nightlies.lock

nightlies:
	@$(INSTALL) -d $(dir $(NIGHTLIES_LOCK))
	flock -n -E 75 $(NIGHTLIES_LOCK) $(MAKE) nightly-distribute IMAGE_TYPE=2; \
		rc=$$?; test $$rc != 75 || echo "nightlies: another one is running"; exit $$rc

nightly-distribute:
	@test "$(IMAGE_TYPE)" = 2 || { echo "use 'make nightlies'"; false; }
	$(MAKE) update-all
	$(MAKE) images-clean
	for boxmodel in $(IMAGES_BOXMODELS); do \
		$(MAKE) BOXMODEL=$${boxmodel} clean image && \
		$(MAKE) BOXMODEL=$${boxmodel} DISTRIBUTE_BOX=y distribute-images distribute-pkg-feed || true; \
	done
	$(MAKE) boxes-clean

# what goes to the server: of all boxes, or with DISTRIBUTE_BOX=y of
# BOXMODEL only, its list and its feeds (the box, its group, its BOXTYPE)
ifeq ($(DISTRIBUTE_BOX),y)
DISTRIBUTE_LISTS = $(IMAGE_DIR)/$(IMAGE_MD5FILE)
DISTRIBUTE_FEEDS = $(foreach d,$(ADDONS_DIR) $(PACKAGES_DIR),\
	$(foreach a,$(BOXMODEL) $(NI_OPKG_GROUP) $(NI_OPKG_GROUP_BOXTYPE),$(d)/$(IPK_ABI)/$(a)))
else
DISTRIBUTE_LISTS = $(IMAGE_DIR)/*.txt
DISTRIBUTE_FEEDS = $(ADDONS_DIR) $(PACKAGES_DIR)
endif

# For each box the image of the last line of its list
# (<snapshot>-<box>.txt: <url>/<image> <version> <md5> <description>), with
# what goes with it (<image name>_multi_usb.zip, ..._8gb_multi_usb.zip, ...)
# and the list, also into BACKUP_DIR; the images of the box there before
# go. A box whose image is not there (its build failed) keeps the one it has.
distribute-images:
	mkdir -p $(BACKUP_DIR) $(DIST_DIR)
	for list in $(DISTRIBUTE_LISTS); do \
		[ -f "$$list" ] || continue; \
		image=$$(grep . $$list | tail -n 1 | cut -d' ' -f1); \
		image=$${image##*/}; \
		name=$${image%.*}; \
		if [ -z "$$image" ] || [ ! -f $(IMAGE_DIR)/$$image ]; then \
			echo "$${list##*/}: $$image is not there; the image of the box stays"; \
			continue; \
		fi; \
		box=$$(basename $$list .txt); \
		box=$${box#*-}; \
		rm -f $(DIST_DIR)/*-$$box.* $(DIST_DIR)/*-$${box}_*; \
		for f in $(IMAGE_DIR)/$$name.* $(IMAGE_DIR)/$${name}_* $$list; do \
			[ -f "$$f" ] || continue; \
			cp -p $$f $(DIST_DIR)/ && cp -p $$f $(BACKUP_DIR)/ || exit 1; \
			echo "$${f##*/} -> $(DIST_DIR)"; \
		done; \
	done

# the feeds as they are in STAGING_DIR, to the same place below
# PKG_FEED_DIR: only the newest .ipk of each package and the index
# (ipk-feed); what is gone there goes on the server
distribute-pkg-feed: host-rsync
	for d in $(DISTRIBUTE_FEEDS); do \
		test -d $$d || continue; \
		to=$(PKG_FEED_DIR)/$${d#$(STAGING_DIR)/}; \
		mkdir -p $$to && $(HOST_RSYNC_BINARY) -a --delete $$d/ $$to/ || exit 1; \
		echo "$${d#$(STAGING_DIR)/} -> $(PKG_FEED_DIR)"; \
	done

# -----------------------------------------------------------------------------

PHONY += image ni-image
PHONY += images ni-images
PHONY += personalized-image
PHONY += nightlies nightly-distribute
PHONY += distribute-images distribute-pkg-feed
