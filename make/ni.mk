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
ifeq ($(BOXSERIES),$(filter $(BOXSERIES),hd2 hd5x hd6x))
IMAGE_PACKAGES += rtl8192eu
endif
ifeq ($(BOXSERIES),$(filter $(BOXSERIES),hd5x hd6x))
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
ifeq ($(BOXSERIES),$(filter $(BOXSERIES),hd2 hd5x hd6x vusolo4k vuduo4k vuduo4kse vuultimo4k vuzero4k vuuno4k vuuno4kse edision4k vuduo))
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
  ifeq ($(BOXSERIES),$(filter $(BOXSERIES),hd5x hd6x vusolo4k vuduo4k vuduo4kse vuultimo4k vuzero4k vuuno4k vuuno4kse edision4k vuduo))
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

IMAGES_BOXMODELS =
ifneq ($(DEBUG),yes)
  IMAGES_BOXMODELS += nevis
endif
IMAGES_BOXMODELS += apollo kronos kronos_v2
IMAGES_BOXMODELS += hd51 bre2ze4k h7
IMAGES_BOXMODELS += e4hdultra protek4k
IMAGES_BOXMODELS += hd60 hd61 multibox multiboxse
IMAGES_BOXMODELS += osmini4k osmio4k osmio4kplus
ifeq ($(BUILD_DAY),saturday)
  IMAGES_BOXMODELS += vusolo4k vuduo4k vuduo4kse vuultimo4k vuzero4k vuuno4k vuuno4kse
  #IMAGES_BOXMODELS += vuduo
endif

images \
ni-images:
	for boxmodel in $(IMAGES_BOXMODELS); do \
		$(MAKE) BOXMODEL=$${boxmodel} clean image || true; \
	done;
	$(MAKE) clean

personalized-image:
	$(MAKE) image PERSONALIZE=yes

# -----------------------------------------------------------------------------

PHONY += image ni-image
PHONY += images ni-images
PHONY += personalized-image
