################################################################################
#
# neutrino
#
################################################################################

NEUTRINO_VERSION = $(BS_PACKAGE_NEUTRINO_BRANCH)
NEUTRINO_DIR = $(NEUTRINO_FLAVOUR)
NEUTRINO_SOURCE = $(NEUTRINO_FLAVOUR)
ifeq ($(BS_PACKAGE_NEUTRINO_FLAVOUR),ni)
NEUTRINO_SITE = https://github.com/neutrino-images
else ifeq ($(BS_PACKAGE_NEUTRINO_FLAVOUR),tc)
NEUTRINO_SITE = $(TC_GITHUB)
else ifeq ($(BS_PACKAGE_NEUTRINO_FLAVOUR),tuxbox)
NEUTRINO_SITE = $(TUXBOX_GITHUB)
endif
NEUTRINO_SITE_METHOD = ni-git

NEUTRINO_DEPENDENCIES = ffmpeg freetype libcurl libdvbsi libjpeg-turbo libsigc \
	openssl openthreads zlib

NEUTRINO_SRC_DIR = $(SOURCE_DIR)/$(NEUTRINO_DIR)
NEUTRINO_OBJ_DIR = $(BUILD_DIR)/$(NEUTRINO_DIR)-obj

NEUTRINO_MISSING = $(wildcard $(NEUTRINO_SRC_DIR)/missing)
NEUTRINO_CONFIG_STATUS = $(wildcard $(NEUTRINO_OBJ_DIR)/config.status)

NEUTRINO_INST_DIR ?= $(TARGET_DIR)

NEUTRINO_CFLAGS = -Wall -W -Wshadow -D__STDC_CONSTANT_MACROS
ifeq ($(DEBUG),yes)
  NEUTRINO_CFLAGS += -ggdb3 -rdynamic -I$(TARGET_includedir) $(CXX11_ABI)
else
  NEUTRINO_CFLAGS += $(TARGET_CFLAGS)
endif
NEUTRINO_CFLAGS += -Wno-psabi

# neutrino uses own LDFLAGS instead of TARGET_LDFLAGS,
# so add CORTEX_STRINGS_LDFLAG here too; first, as in TARGET_LDFLAGS (hd2 only)
NEUTRINO_LDFLAGS  = $(CORTEX_STRINGS_LDFLAG)
NEUTRINO_LDFLAGS += -L$(TARGET_base_libdir) -L$(TARGET_libdir)
NEUTRINO_LDFLAGS += -Wl,-rpath,$(TARGET_libdir) -Wl,-rpath-link,$(TARGET_libdir)
ifeq ($(DEBUG),yes)
  NEUTRINO_LDFLAGS += -Wl,-O0
else
  NEUTRINO_LDFLAGS += -Wl,-O1 $(TARGET_EXTRA_LDFLAGS)
endif
NEUTRINO_LDFLAGS += -lcrypto -ldl -lz

NEUTRINO_CONF_ENV = \
	$(TARGET_CONFIGURE_ENVIRONMENT) \
	\
	CFLAGS="$(NEUTRINO_CFLAGS)" \
	CPPFLAGS="$(NEUTRINO_CFLAGS)" \
	CXXFLAGS="$(NEUTRINO_CFLAGS) -std=c++11" \
	LDFLAGS="$(NEUTRINO_LDFLAGS)"

NEUTRINO_CONF_ENV += \
	PKG_CONFIG=$(PKG_CONFIG) \
	PKG_CONFIG_PATH="$(PKG_CONFIG_PATH)" \
	PKG_CONFIG_SYSROOT_DIR=$(PKG_CONFIG_SYSROOT_DIR)

NEUTRINO_CONF_OPTS = \
	--build=$(GNU_HOST_NAME) \
	--host=$(GNU_TARGET_NAME) \
	--target=$(GNU_TARGET_NAME) \
	--prefix=$(prefix) \
	$(if $(findstring 1,$(KBUILD_VERBOSE)),--disable-silent-rules,--enable-silent-rules) \
	--enable-maintainer-mode \
	\
	--enable-freesatepg \
	--enable-mdev \
	\
	--with-omdb-api-key="$(BS_PACKAGE_NEUTRINO_OMDB_API_KEY)" \
	--with-tmdb-api-key="$(BS_PACKAGE_NEUTRINO_TMDB_API_KEY)" \
	--with-shoutcast-dev-id="$(BS_PACKAGE_NEUTRINO_SHOUTCAST_DEV_ID)" \
	--with-youtube-api-key="$(BS_PACKAGE_NEUTRINO_YOUTUBE_API_KEY)" \
	--with-weather-api-key="$(BS_PACKAGE_NEUTRINO_WEATHER_API_KEY)" \
	\
	--with-target=cdk \
	--with-targetprefix=$(prefix) \
	--with-boxtype=$(BOXTYPE)

ifeq ($(BOXSERIES),$(filter $(BOXSERIES),hd1 hd2))
  NEUTRINO_CONF_OPTS += --with-boxmodel=$(BOXSERIES)
else
  NEUTRINO_CONF_OPTS += --with-boxmodel=$(BOXMODEL)
endif

ifeq ($(BOXTYPE),coolstream)
  NEUTRINO_DEPENDENCIES += coolstream-drivers
  NEUTRINO_DEPENDENCIES += coolstream-libs
  ifeq ($(HAS_LIBCOOLSTREAM),yes)
    NEUTRINO_DEPENDENCIES += libcoolstream
    ifeq ($(DEBUG),yes)
      NEUTRINO_CONF_OPTS += \
	--enable-libcoolstream-static \
	--with-libcoolstream-static-dir=$(TARGET_libdir)
    endif
  endif

  NEUTRINO_CONF_OPTS += --disable-aitscan

  # the libstb-hal of ni and tc holds libcoolstream's headers and
  # get_hwcaps(); the libstb-hal of tuxbox does not know the coolstream
  # boxes, so for it nothing changes
  ifneq ($(filter $(BS_PACKAGE_NEUTRINO_FLAVOUR),ni tc),)
    NEUTRINO_DEPENDENCIES += libstb-hal
    NEUTRINO_CONF_OPTS += \
	--with-stb-hal-includes=$(SOURCE_DIR)/$(LIBSTB_HAL_FLAVOUR)/include \
	--with-stb-hal-build=$(LIBSTB_HAL_OBJ_DIR)
  endif

else
  NEUTRINO_DEPENDENCIES += libstb-hal
  NEUTRINO_CONF_OPTS += \
	--with-stb-hal-includes=$(SOURCE_DIR)/$(LIBSTB_HAL_FLAVOUR)/include \
	--with-stb-hal-build=$(LIBSTB_HAL_OBJ_DIR)

  NEUTRINO_DEPENDENCIES += graphlcd-base
  NEUTRINO_CONF_OPTS += --enable-graphlcd

  # WebP pictures in the picture viewer (configure finds it with pkg-config)
  NEUTRINO_DEPENDENCIES += libwebp

  # tuxbox-neutrino has no Python API
  ifneq ($(filter $(BS_PACKAGE_NEUTRINO_FLAVOUR),ni tc),)
    NEUTRINO_DEPENDENCIES += python3
    NEUTRINO_CONF_OPTS += --enable-python
  endif

  ifeq ($(BOXTYPE),armbox)
    #NEUTRINO_CONF_OPTS += --disable-arm-acc
  endif
  ifeq ($(BOXTYPE),mipsbox)
    #NEUTRINO_CONF_OPTS += --disable-mips-acc
  endif
  #NEUTRINO_CONF_OPTS += --enable-dynamicdemux

endif

NEUTRINO_DEPENDENCIES += fribidi
NEUTRINO_CONF_OPTS += --enable-fribidi

NEUTRINO_DEPENDENCIES += giflib
NEUTRINO_CONF_OPTS += --enable-giflib

NEUTRINO_DEPENDENCIES += lcd4linux
NEUTRINO_CONF_OPTS += --enable-lcd4linux

NEUTRINO_DEPENDENCIES += lua
NEUTRINO_CONF_OPTS += --enable-lua

NEUTRINO_DEPENDENCIES += pugixml
NEUTRINO_CONF_OPTS += --enable-pugixml

ifeq ($(BS_PACKAGE_NEUTRINO_PIP),y)
  NEUTRINO_CONF_OPTS += --enable-pip
endif

# the package manager (Paketverwaltung) for the .ipk add-ons,
# where opkg is in the image; see NI_OPKG in package/pkg-configuration.mk
ifeq ($(NI_OPKG),y)
  NEUTRINO_DEPENDENCIES += opkg
  NEUTRINO_CONF_OPTS += --enable-pkg-management

# the image itself (ni-image, rootfs-opkg-status in make/target-rootfs.mk) is
# no package to install or remove there
define NEUTRINO_INSTALL_BAD_PACKAGE_PATTERN_LIST
	$(INSTALL) -d $(TARGET_localstatedir)/tuxbox/config
	echo "^ni-image" > $(TARGET_localstatedir)/tuxbox/config/bad_package_pattern.list
endef
NEUTRINO_POST_INSTALL_HOOKS += NEUTRINO_INSTALL_BAD_PACKAGE_PATTERN_LIST
endif

ifeq ($(BS_PACKAGE_NEUTRINO_AUDIODEC_FFMPEG),y)
  NEUTRINO_CONF_OPTS += --enable-ffmpegdec
else
  NEUTRINO_DEPENDENCIES += libid3tag
  NEUTRINO_DEPENDENCIES += libmad

  NEUTRINO_DEPENDENCIES += libvorbisidec
  NEUTRINO_CONF_OPTS += --with-tremor

  NEUTRINO_DEPENDENCIES += flac
  NEUTRINO_CONF_OPTS += --enable-flac
endif

# what only ni-neutrino and its fork tc-neutrino have: the web interface and
# API docs, MCP, PythonAPI (above) and SoftCSA; tuxbox-neutrino brings its
# own web interface
ifneq ($(filter $(BS_PACKAGE_NEUTRINO_FLAVOUR),ni tc),)

  ifeq ($(BS_PACKAGE_NEUTRINO_API_DOC),y)
    NEUTRINO_DEPENDENCIES += swagger-ui
  else
    NEUTRINO_CONF_OPTS += --disable-api-doc
  endif

  ifeq ($(BS_PACKAGE_NEUTRINO_NI_WEB),y)
    NEUTRINO_DEPENDENCIES += libmicrohttpd
    NEUTRINO_DEPENDENCIES += preact htm preact-router
    ifeq ($(BS_PACKAGE_NEUTRINO_WEB_PLAYER),y)
      # no browser decodes Layer II or AC-3 and this ffmpeg builds no AAC
      # encoder, so a coolstream cannot feed a demuxer
      ifneq ($(BOXTYPE),coolstream)
        NEUTRINO_DEPENDENCIES += mpegts-js
      endif
      NEUTRINO_DEPENDENCIES += hls-js
    endif
    ifeq ($(BS_PACKAGE_NEUTRINO_WEB_STRIP),y)
      # its JavaScript and CSS minified at install time, by esbuild
      NEUTRINO_DEPENDENCIES += host-esbuild
      NEUTRINO_CONF_OPTS += --enable-web-strip
      NEUTRINO_CONF_ENV += ESBUILD=$(HOST_ESBUILD_BINARY)
    endif
  else
    NEUTRINO_CONF_OPTS += --disable-ni-web
  endif

  # outside the web server block, so configure refuses it without one
  ifeq ($(BS_PACKAGE_NEUTRINO_MCP),y)
    NEUTRINO_CONF_OPTS += --enable-mcp
    # the QR code the KI area draws for two-factor sign-in
    NEUTRINO_DEPENDENCIES += qrcode-generator
  endif

  ifeq ($(BS_PACKAGE_NEUTRINO_SOFTCSA),y)
    ifneq ($(BOXTYPE),coolstream)
      NEUTRINO_DEPENDENCIES += libdvbcsa
      NEUTRINO_CONF_OPTS += --enable-softcsa
    endif
  endif

endif

# what tuxbox-neutrino needs on top
ifeq ($(BS_PACKAGE_NEUTRINO_FLAVOUR),tuxbox)

  # its configure asks for libpng, and on coolstream for libbluray
  NEUTRINO_DEPENDENCIES += libpng
  ifeq ($(BOXTYPE),coolstream)
    NEUTRINO_DEPENDENCIES += libbluray
  endif

  # its configure would take luajit over lua, were luajit in the target
  NEUTRINO_CONF_OPTS += --with-lua-provider=lua

endif

define NEUTRINO_AUTOGEN_SH
	$(INSTALL) -d $(NEUTRINO_OBJ_DIR)
	$(CD) $(NEUTRINO_OBJ_DIR); \
		$(NEUTRINO_SRC_DIR)/autogen.sh
endef
NEUTRINO_PRE_CONFIGURE_HOOKS += NEUTRINO_AUTOGEN_SH

define NEUTRINO_CONFIGURE_CMDS
	$(CD) $(NEUTRINO_OBJ_DIR); \
		$($(PKG)_CONF_ENV) \
		$(NEUTRINO_SRC_DIR)/configure \
			$($(PKG)_CONF_OPTS)
endef

define NEUTRINO_BUILD_CMDS
	$(MAKE) -C $(NEUTRINO_OBJ_DIR)
endef

define NEUTRINO_INSTALL_CMDS
	$(MAKE) -C $(NEUTRINO_OBJ_DIR) install DESTDIR=$(NEUTRINO_INST_DIR)
endef

define NEUTRINO_INSTALL_STARTSCRIPT
	$(INSTALL_EXEC) $(PKG_FILES_DIR)/start_neutrino $(TARGET_sysconfdir)/init.d/start_neutrino
endef
NEUTRINO_POST_INSTALL_HOOKS += NEUTRINO_INSTALL_STARTSCRIPT

define NEUTRINO_UNINSTALL_STARTSCRIPT
	rm -f $(TARGET_sysconfdir)/init.d/start_neutrino
endef
NEUTRINO_PRE_UNINSTALL_HOOKS += NEUTRINO_UNINSTALL_STARTSCRIPT

# needed to build neutrino-bin target only
NEUTRINO_PKG_FLAGS ?=

# source/ names tuxbox-neutrino by its flavour, not as the repo is, so the
# download could not clone it; the rule for it in buildsystem-prerequisites.mk
# does, before neutrino is built (tc-neutrino waits for its rule as well)
neutrino: | $(TARGET_DIR) $(if $(filter-out $(BS_PACKAGE_NEUTRINO_FLAVOUR),ni),$(SOURCE_DIR)/$(NEUTRINO_FLAVOUR))
	$(call autotools-package,$(PKG_NO_EXTRACT) $(PKG_NO_PATCHES) $(if $(NEUTRINO_MISSING),$(if $(NEUTRINO_CONFIG_STATUS),$(PKG_NO_CONFIGURE))) $(call qstrip,$(NEUTRINO_PKG_FLAGS)))
