################################################################################
#
# This file contains various configurations used by the packages.
# Configuration keys may be overridden in config.local
#
################################################################################

# ffmpeg2: branch
BS_PACKAGE_FFMPEG2_BRANCH ?= ni/ffmpeg/2.8
#BS_PACKAGE_FFMPEG2_BRANCH ?= ni/ffmpeg/master
#BS_PACKAGE_FFMPEG2_BRANCH ?= ffmpeg/master

# ffmpeg: build ffplay
BS_PACKAGE_FFMPEG_FFPLAY ?= n

# ffmpeg: build ffprobe (needed by yt-dlp)
BS_PACKAGE_FFMPEG_FFPROBE ?= y

# libxcrypt: crypt() for glibc 2.39 and later, which has no libcrypt
# anymore; the coolstream toolchains still have their own. This follows
# the toolchain, so it is not meant to be overridden in config.local.
ifeq ($(BOXTYPE),coolstream)
  BS_PACKAGE_LIBXCRYPT = n
else
  BS_PACKAGE_LIBXCRYPT = y
endif

# lua interpreter for neutrino, its plugins and all lua modules: lua or luajit
# (see package/luainterpreter)
BS_PACKAGE_LUAINTERPRETER ?= lua
ifeq ($(filter $(BS_PACKAGE_LUAINTERPRETER),lua luajit),)
  $(error BS_PACKAGE_LUAINTERPRETER must be lua or luajit, not '$(BS_PACKAGE_LUAINTERPRETER)')
endif

# ncurses: build wide-character libraries
BS_PACKAGE_NCURSES_WCHAR ?= y

# neutrino: which neutrino to build
BS_PACKAGE_NEUTRINO_FLAVOUR ?= ni
ifeq ($(filter $(BS_PACKAGE_NEUTRINO_FLAVOUR),ni tc tuxbox),)
  $(error BS_PACKAGE_NEUTRINO_FLAVOUR must be ni, tc or tuxbox, not '$(BS_PACKAGE_NEUTRINO_FLAVOUR)')
endif

# libstb-hal: branch
BS_PACKAGE_LIBSTB_HAL_BRANCH ?=
ifeq ($(BS_PACKAGE_LIBSTB_HAL_BRANCH),$(empty))
BS_PACKAGE_LIBSTB_HAL_BRANCH = master
endif

# neutrino: branch
BS_PACKAGE_NEUTRINO_BRANCH ?=
ifeq ($(BS_PACKAGE_NEUTRINO_BRANCH),$(empty))
BS_PACKAGE_NEUTRINO_BRANCH = master
endif

# neutrino: use ffmpeg audio decoder
BS_PACKAGE_NEUTRINO_AUDIODEC_FFMPEG ?= y

# neutrino: use pip
BS_PACKAGE_NEUTRINO_PIP ?= y

# neutrino: use softcsa
BS_PACKAGE_NEUTRINO_SOFTCSA ?= n

# dmxcsa: the in-kernel CSA-ALT descrambler (package/dmxcsa), on the boxes
# with a module of the release; it takes over the CSA-ALT channels, so
# neutrino goes without SoftCSA there
BS_PACKAGE_DMXCSA ?= y

DMXCSA_BOXMODELS = \
	hd51 bre2ze4k h7 e4hdultra protek4k \
	hd60 hd61 multibox multiboxse \
	osmini4k osmio4k osmio4kplus \
	vusolo4k vuduo4k vuduo4kse vuultimo4k vuzero4k vuuno4k vuuno4kse vuduo \
	apollo shiner kronos kronos_v2 nevis

NI_DMXCSA = n
ifeq ($(BS_PACKAGE_DMXCSA),y)
  ifneq ($(filter $(BOXMODEL),$(DMXCSA_BOXMODELS)),)
    NI_DMXCSA = y
    override BS_PACKAGE_NEUTRINO_SOFTCSA = n
  endif
endif

# opkg: the group of boxes that share add-ons built against the GL driver,
# as Qt is (qt5base): v3d, the Broadcom driver of the hd5x and Vu+
# armboxes, or mali, the one of the hd6x; their add-ons are packed once for
# all boxes of the group, in a feed of its own (package/pkg-ipk.mk)
NI_OPKG_GROUP_V3D = \
	hd5x \
	vusolo4k vuduo4k vuduo4kse vuultimo4k vuzero4k vuuno4k vuuno4kse
NI_OPKG_GROUP_MALI = \
	hd6x

NI_OPKG_GROUP = $(strip \
	$(if $(filter $(BOXSERIES),$(NI_OPKG_GROUP_V3D)),v3d) \
	$(if $(filter $(BOXSERIES),$(NI_OPKG_GROUP_MALI)),mali))

# opkg: the BOXTYPEs whose boxes share add-ons that are the same on all of
# them, whatever their GL driver (the WPE browser, whose backend chooses
# the driver at run time): packed once, in a feed of their own named after
# the BOXTYPE, which every image of the BOXTYPE looks in; as the feed is one
# of the ABI level too (<abi>/<BOXTYPE>), boxes of a BOXTYPE with another C
# library get one of their own
NI_OPKG_GROUP_BOXTYPES = armbox

# the feed of all boxes of the BOXTYPE, empty where there is none
NI_OPKG_GROUP_BOXTYPE = $(if $(filter $(BOXTYPE),$(NI_OPKG_GROUP_BOXTYPES)),$(BOXTYPE))

# opkg: the feeds of the .ipk, laid out as in STAGING_DIR: pkg-addons for
# the add-ons, pkg-image for the packages of the image; the image looks in
# <box model> below <url>/pkg-addons/<abi> and <url>/pkg-image/<abi>, and
# in <group> and <BOXTYPE> there where the box is in one, <abi> from the toolchain, e.g.
# gcc16.2.0-glibc2.44 ('make ipk-feed' in package/pkg-ipk.mk,
# rootfs-opkg-feed in make/target-rootfs.mk); empty for no feed
BS_PACKAGE_OPKG_FEED_URL ?= http://neutrino-images.de/neutrino-images/pkg-feed

# boxes with no room in the root filesystem for the web interface extras
NI_SHORT_OF_FLASH = nevis

NI_TIGHT = $(if $(filter $(BOXMODEL),$(NI_SHORT_OF_FLASH)),y,n)

# neutrino: ship the swagger-ui docs page and the descriptions it reads
ifeq ($(NI_TIGHT),y)
  BS_PACKAGE_NEUTRINO_API_DOC ?= n
else
  BS_PACKAGE_NEUTRINO_API_DOC ?= y
endif

# neutrino: ship the libraries a browser needs to play what the box sends
ifeq ($(NI_TIGHT),y)
  BS_PACKAGE_NEUTRINO_WEB_PLAYER ?= n
else
  BS_PACKAGE_NEUTRINO_WEB_PLAYER ?= y
endif

# neutrino: ship the new web interface
BS_PACKAGE_NEUTRINO_NI_WEB ?= y

# neutrino: install the web interface minified (builds host-esbuild)
ifeq ($(NI_TIGHT),y)
  BS_PACKAGE_NEUTRINO_WEB_STRIP ?= y
else
  BS_PACKAGE_NEUTRINO_WEB_STRIP ?= n
endif

# neutrino: let AI clients reach the box over MCP with OAuth
ifeq ($(NI_TIGHT),y)
  BS_PACKAGE_NEUTRINO_MCP ?= n
else
  BS_PACKAGE_NEUTRINO_MCP ?= y
endif

# neutrino: omdb api key
BS_PACKAGE_NEUTRINO_OMDB_API_KEY ?=
ifeq ($(BS_PACKAGE_NEUTRINO_OMDB_API_KEY),$(empty))
BS_PACKAGE_NEUTRINO_OMDB_API_KEY = 20711f9e
endif

# neutrino: tmdb api key
BS_PACKAGE_NEUTRINO_TMDB_API_KEY ?=
ifeq ($(BS_PACKAGE_NEUTRINO_TMDB_API_KEY),$(empty))
BS_PACKAGE_NEUTRINO_TMDB_API_KEY = 7270f1b571c4ecbb5b204ddb7f8939b1
endif

# neutrino: shoutcast developer id
BS_PACKAGE_NEUTRINO_SHOUTCAST_DEV_ID ?=
ifeq ($(BS_PACKAGE_NEUTRINO_SHOUTCAST_DEV_ID),$(empty))
BS_PACKAGE_NEUTRINO_SHOUTCAST_DEV_ID = fa1669MuiRPorUBw
endif

# neutrino: youtube api key
BS_PACKAGE_NEUTRINO_YOUTUBE_API_KEY ?=
ifeq ($(BS_PACKAGE_NEUTRINO_YOUTUBE_API_KEY),$(empty))
BS_PACKAGE_NEUTRINO_YOUTUBE_API_KEY = AIzaSyBLdZe7M3rpNMZqSj-3IEvjbb2hATWJIdM
endif

# neutrino: weather api key; no default key available
BS_PACKAGE_NEUTRINO_WEATHER_API_KEY ?=

# -----------------------------------------------------------------------------

# image: add own packages
BS_PACKAGES_OWN ?=
