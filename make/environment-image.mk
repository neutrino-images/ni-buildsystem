#
# set up image environment for other makefiles
#
# -----------------------------------------------------------------------------

# Debug image
DEBUG ?= no

# Personalized image, see 'make personalized-image'
PERSONALIZE ?= no

# Versioning
GITTAG = $(call lazy-once,GITTAG,$$(shell git tag -l --sort=version:refname "NI-*" | tail -n1))
GITREV = $(call lazy-once,GITREV,$$(shell git rev-list $(GITTAG)..HEAD --count))

# *Must* be a four-digit number, the year (YYYY)
IMAGE_VERSION_MAJOR = 2027
# *Must* be a two-digit number, the month (MM)
IMAGE_VERSION_MINOR = 01
IMAGE_VERSION_MICRO = $(GITREV)

IMAGE_VERSION = $(IMAGE_VERSION_MAJOR).$(IMAGE_VERSION_MINOR).$(IMAGE_VERSION_MICRO)

# Release date
# fixed on first use, so all names and files of one make run match
IMAGE_DATE = $(call lazy-once,IMAGE_DATE,$$(shell date +%Y%m%d%H%M))

# The files of the rootfs belong to the user who built them: what goes
# onto the box gives them to root, whose they are there
TAR_ROOT_OWNER = --owner=0 --group=0 --numeric-owner

# Image names; the neutrino of a flavour goes behind the suffix
IMAGE_PREFIX = ni$(IMAGE_VERSION_MAJOR)$(IMAGE_VERSION_MINOR)-$(IMAGE_DATE)
IMAGE_SUFFIX = $(BOXTYPE_SC)-$(BOXMODEL)
IMAGE_NAME   = $(IMAGE_PREFIX)-$(IMAGE_SUFFIX)$(NEUTRINO_FLAVOUR_TAG)

# Image type
# Release    = 0
# Beta       = 1
# Nightly    = 2
# Selfmade   = 9
IMAGE_TYPE  ?= 9

IMAGE_VERSION_STRING = $(IMAGE_TYPE)$(IMAGE_VERSION_MAJOR)$(IMAGE_VERSION_MINOR)$(IMAGE_DATE)

# JFFS2-Summary
IMAGE_SUMMARIZE = yes

# newimage-flag
IMAGE_NEW = no

# Beta/Release Server
NI_SERVER = http://neutrino-images.de/neutrino-images
ifeq ($(IMAGE_TYPE),0)
  # Release
  NI_SUBDIR = release
  IMAGE_SNAPSHOT = release
else ifeq ($(IMAGE_TYPE),1)
  # Beta
  NI_SUBDIR = beta
  IMAGE_SNAPSHOT = beta
else ifeq ($(IMAGE_TYPE),2)
  # Nightly
  NI_SUBDIR = nightly
  IMAGE_SNAPSHOT = nightly
else
  # Selfmade; just for compatibility; not needed for our builds
  NI_SUBDIR = selfmade
  IMAGE_SNAPSHOT = selfmade
endif

# Saturday nightlies
BUILD_DOW = $(shell date +%u)
BUILD_DAY =
ifeq ($(BUILD_DOW)-$(IMAGE_SNAPSHOT),6-nightly)
  BUILD_DAY = saturday
endif

ifeq ($(BOXTYPE),$(filter $(BOXTYPE),coolstream))
  IMAGE_DESC ="$(BOXNAME) [$(IMAGE_SUFFIX)][$(BOXSERIES)]$(NEUTRINO_FLAVOUR_DESC) $(shell echo $(BUILD_DAY) $(IMAGE_SNAPSHOT) | sed 's/.*/\u&/')"
else
  IMAGE_DESC ="$(BOXNAME) [$(IMAGE_SUFFIX)]$(NEUTRINO_FLAVOUR_DESC) $(shell echo $(BUILD_DAY) $(IMAGE_SNAPSHOT) | sed 's/.*/\u&/')"
endif

IMAGE_SITE = $(NI_SERVER)/$(NI_SUBDIR)
IMAGE_MD5FILE = $(IMAGE_SNAPSHOT)-$(IMAGE_SUFFIX)$(NEUTRINO_FLAVOUR_TAG).txt

# where 'make nightlies' (make/ni.mk) puts the images and the opkg feeds on
# the server: the images below NI_SUBDIR, a copy of them in BACKUP_DIR, the
# feeds pkg-addons and pkg-image (as in STAGING_DIR) below PKG_FEED_DIR,
# which is BS_PACKAGE_OPKG_FEED_URL
DIST_DIR     ?= $${HOME}/$(NI_SUBDIR)
BACKUP_DIR   ?= $(DIST_DIR)/backup/$(shell date +%Y%m%d)
PKG_FEED_DIR ?= $${HOME}/pkg-feed

ifeq ($(BOXMODEL),$(filter $(BOXMODEL),hd51 bre2ze4k h7 hd60 hd61 multibox multiboxse))
  IMAGE_LAYOUT = subdirboot
else
  IMAGE_LAYOUT = single
endif

IMAGE_BUILD_DIR = $(BUILD_DIR)/image-build

ifeq ($(BOXMODEL),$(filter $(BOXMODEL),vusolo4k vuduo4k vuduo4kse vuultimo4k vuzero4k vuuno4k vuuno4kse vuduo))
  IMAGE_SUBDIR = $(subst vu,vuplus/,$(BOXMODEL))
else ifeq ($(BOXMODEL),$(filter $(BOXMODEL),h7))
  IMAGE_SUBDIR = zgemma/$(BOXMODEL)
else ifeq ($(BOXMODEL),$(filter $(BOXMODEL),e4hdultra))
  IMAGE_SUBDIR = e4hd
else
  IMAGE_SUBDIR = $(BOXMODEL)
endif
