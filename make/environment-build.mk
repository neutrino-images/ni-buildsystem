#
# set up build environment for other makefiles
#
# -----------------------------------------------------------------------------

LD_LIBRARY_PATH =
export LD_LIBRARY_PATH

# -----------------------------------------------------------------------------

TARGET_VENDOR = NI-Buildsystem
TARGET_BOX = "$(shell echo $(BOXTYPE) | sed 's/.*/\u&/') $(BOXNAME) ($(BOXMODEL))"

TARGET_OS = linux

# -----------------------------------------------------------------------------

ifeq ($(BOXSERIES),hd1)
  DRIVERS_BIN_DIR        = $(BOXTYPE)/$(BOXFAMILY)
  CORTEX_STRINGS_LDFLAG  =
  GNU_TARGET_NAME        = arm-cx2450x-linux-gnueabi
  TARGET_OPTIMIZATION    = -Os
  TARGET_DEBUGGING       = -g
  TARGET_ARCH            = arm
  TARGET_CPU             = armv6
  TARGET_ABI             = -march=$(TARGET_CPU) -mfloat-abi=soft -mlittle-endian
  TARGET_ENDIAN          = little
  TARGET_EXTRA_CFLAGS    = -fdata-sections -ffunction-sections
  TARGET_EXTRA_LDFLAGS   = -Wl,--gc-sections
  CXX11_ABI              =

else ifeq ($(BOXSERIES),hd2)
  DRIVERS_BIN_DIR        = $(BOXTYPE)/$(BOXFAMILY)
  # link the optimized string routines of cortex-strings into every binary;
  # uClibc-ng has less optimized ones (see package/cortex-strings)
  CORTEX_STRINGS_LDFLAG  = -lcortex-strings
  GNU_TARGET_NAME        = arm-cortex-linux-uclibcgnueabi
  TARGET_OPTIMIZATION    = -O2
  TARGET_DEBUGGING       = -g
  TARGET_ARCH            = arm
  TARGET_CPU             = armv7-a
  TARGET_ABI             = -march=$(TARGET_CPU) -mtune=cortex-a9 -mfpu=vfpv3-d16 -mfloat-abi=hard -mlittle-endian
  TARGET_ENDIAN          = little
  TARGET_EXTRA_CFLAGS    =
  TARGET_EXTRA_LDFLAGS   =
  ifeq ($(BOXMODEL),kronos_v2)
    TARGET_OPTIMIZATION  = -Os
    TARGET_EXTRA_CFLAGS  = -fdata-sections -ffunction-sections
    TARGET_EXTRA_LDFLAGS = -Wl,--gc-sections
  endif
  CXX11_ABI              = -D_GLIBCXX_USE_CXX11_ABI=0

else ifeq ($(BOXSERIES),$(filter $(BOXSERIES),hd5x hd6x edision4k vusolo4k vuduo4k vuduo4kse vuultimo4k vuzero4k vuuno4k vuuno4kse))
  DRIVERS_BIN_DIR        = $(BOXTYPE)/$(BOXMODEL)
  CORTEX_STRINGS_LDFLAG  =
  GNU_TARGET_NAME        = arm-cortex-linux-gnueabihf
  TARGET_OPTIMIZATION    = -O2
  TARGET_DEBUGGING       = -g
  TARGET_ARCH            = arm
  TARGET_CPU             = armv7ve
  TARGET_ABI             = -march=$(TARGET_CPU) -mtune=cortex-a15 -mfpu=neon-vfpv4 -mfloat-abi=hard
  TARGET_ENDIAN          = little
  TARGET_EXTRA_CFLAGS    =
  TARGET_EXTRA_LDFLAGS   =
  CXX11_ABI              =

else ifeq ($(BOXSERIES),$(filter $(BOXSERIES),vuduo))
  DRIVERS_BIN_DIR        = $(BOXTYPE)/$(BOXMODEL)
  CORTEX_STRINGS_LDFLAG  =
  GNU_TARGET_NAME        = mipsel-unknown-linux-gnu
  TARGET_OPTIMIZATION    = -O2
  TARGET_DEBUGGING       = -g
  TARGET_ARCH            = mips
  TARGET_CPU             = mips32
  TARGET_ABI             = -march=$(TARGET_CPU) -mtune=mips32
  TARGET_ENDIAN          = little
  TARGET_EXTRA_CFLAGS    =
  TARGET_EXTRA_LDFLAGS   =
  CXX11_ABI              =

else
  $(error BOXSERIES '$(BOXSERIES)' has no target configuration)
endif

# -----------------------------------------------------------------------------

BASE_DIR     := $(CURDIR)
DL_DIR        = $(BASE_DIR)/download

# Each box has its own build directory (by the toolchain, then the box),
# stamps, file lists and TARGET_DIR (make/environment-target.mk); 'make
# clean' removes only those of BOXMODEL. HOST_DIR is shared, what of it is
# for one box is in HOST_BOXMODEL_DIR (make/environment-host.mk); and
# SOURCE_DIR, whose branches 'make clean' sets for BOXMODEL
# (checkout-branches): after another BOXMODEL is set, 'make clean' first.
BUILD_BASE    = $(BASE_DIR)/.build
BUILD_DIR     = $(BUILD_BASE)/$(TOOLCHAIN_NAME)/$(BOXMODEL)
DEPS_BASE     = $(BASE_DIR)/.deps
DEPS_DIR      = $(DEPS_BASE)/$(BOXMODEL)

# which files each package installed into TARGET_DIR (pkg-files.sh), and
# into HOST_DIR
FILES_LIST_BASE = $(BASE_DIR)/.files-list
FILES_LIST_DIR = $(FILES_LIST_BASE)/$(BOXMODEL)
LOG_DIR       = $(BASE_DIR)/.log
D             = $(DEPS_DIR)
SOURCE_DIR   ?= $(BASE_DIR)/source
MAKE_DIR      = $(BASE_DIR)/make
LOCAL_DIR     = $(BASE_DIR)/local
STAGING_DIR   = $(BASE_DIR)/staging
IMAGE_DIR     = $(STAGING_DIR)/images
UPDATE_DIR    = $(STAGING_DIR)/updates
# the feeds: the .ipk add-ons, and the .ipk of all packages of the image
# (package/pkg-ipk.mk)
ADDONS_DIR    = $(STAGING_DIR)/pkg-addons
PACKAGES_DIR  = $(STAGING_DIR)/pkg-image
# what the feeds need not have: the build archives and fingerprints
# (package/pkg-cache.mk), the checksums of the .ipk (package/pkg-ipk.mk);
# it stays with 'make clean' ('make pkg-cache-clean', 'make distclean')
CACHE_DIR     = $(BASE_DIR)/.pkg-cache
# a toolchain is defined by TARGET_ARCH, TARGET_OS and KERNEL_VERSION; the
# boxes of one share it, its ccache and their build directory
TOOLCHAIN_NAME = $(TARGET_ARCH)-$(TARGET_OS)-$(KERNEL_VERSION)
CROSS_BASE    = $(BASE_DIR)/cross
CROSS_DIR    ?= $(CROSS_BASE)/$(TOOLCHAIN_NAME)
PACKAGE_DIR   = $(BASE_DIR)/package
SUPPORT_DIR   = $(BASE_DIR)/support

MAINTAINER   ?= unknown

# -----------------------------------------------------------------------------

include make/environment-host.mk
include make/environment-target.mk

# -----------------------------------------------------------------------------

HOST_CPPFLAGS   = -I$(HOST_DIR)/include
HOST_CFLAGS    ?= -O2
HOST_CFLAGS    += $(HOST_CPPFLAGS)
HOST_CXXFLAGS  += $(HOST_CFLAGS)
HOST_LDFLAGS   += -L$(HOST_DIR)/lib -Wl,-rpath,$(HOST_DIR)/lib

TARGET_CFLAGS   = -pipe $(TARGET_OPTIMIZATION) $(TARGET_DEBUGGING) $(TARGET_ABI) $(TARGET_EXTRA_CFLAGS) $(CXX11_ABI) -I$(TARGET_includedir)
TARGET_CPPFLAGS = $(TARGET_CFLAGS)
TARGET_CXXFLAGS = $(TARGET_CFLAGS)
# CORTEX_STRINGS_LDFLAG first, so the linker resolves memcpy, strlen, ...
# from libcortex-strings.a before it gets to the C library (hd2 only)
TARGET_LDFLAGS  = $(CORTEX_STRINGS_LDFLAG) $(TARGET_EXTRA_LDFLAGS)
TARGET_LDFLAGS += -L$(TARGET_base_libdir) -L$(TARGET_libdir)
TARGET_LDFLAGS += -Wl,-rpath,$(TARGET_base_libdir),-rpath,$(TARGET_libdir)
TARGET_LDFLAGS += -Wl,-rpath-link,$(TARGET_base_libdir),-rpath-link,$(TARGET_libdir)
TARGET_LDFLAGS += -Wl,-O1

TARGET_CROSS = $(GNU_TARGET_NAME)-

# gcc-4.7 and later ships with wrappers that will automatically pass
# arguments to the binutils tools. Those are paths to necessary linker
# plugins.
TARGET_GCC_WRAPPERS_PREFIX = gcc-

# Define TARGET_xx variables for all common binutils/gcc
TARGET_AR       = $(TARGET_CROSS)$(TARGET_GCC_WRAPPERS_PREFIX)ar
TARGET_AS       = $(TARGET_CROSS)as
TARGET_CC       = $(TARGET_CROSS)gcc
TARGET_CPP      = $(TARGET_CROSS)cpp
TARGET_CXX      = $(TARGET_CROSS)g++
TARGET_LD       = $(TARGET_CROSS)ld
TARGET_NM       = $(TARGET_CROSS)$(TARGET_GCC_WRAPPERS_PREFIX)nm
TARGET_RANLIB   = $(TARGET_CROSS)$(TARGET_GCC_WRAPPERS_PREFIX)ranlib
TARGET_READELF  = $(TARGET_CROSS)readelf
TARGET_OBJCOPY  = $(TARGET_CROSS)objcopy
TARGET_OBJDUMP  = $(TARGET_CROSS)objdump
TARGET_STRIP    = $(TARGET_CROSS)strip

GNU_HOST_NAME  := $(shell support/gnuconfig/config.guess)

# -----------------------------------------------------------------------------

# search path(s) for all prerequisites
VPATH = $(DEPS_DIR) $(HOST_DEPS_DIR)

PATH := $(HOST_BOXMODEL_DIR)/bin:$(HOST_DIR)/bin:$(HOST_DIR)/sbin:$(CROSS_DIR)/bin:$(PATH)

# host packages without HOST_BOXMODEL_DIR: its config scripts (freetype-config,
# libpng-config, ncursesw6-config, xml2-config, ...) are for the box and
# have the names of those of the host packages in HOST_DIR/bin
host-%: PATH := $(subst $(HOST_BOXMODEL_DIR)/bin:,,$(PATH))

# -----------------------------------------------------------------------------

PKG_CONFIG = $(HOST_BOXMODEL_DIR)/bin/$(GNU_TARGET_NAME)-pkg-config
PKG_CONFIG_LIBDIR = $(TARGET_base_libdir):$(TARGET_libdir)
PKG_CONFIG_PATH = $(TARGET_base_libdir)/pkgconfig:$(TARGET_libdir)/pkgconfig
PKG_CONFIG_SYSROOT_DIR=$(TARGET_DIR)

# -----------------------------------------------------------------------------

include package/pkg-utils.mk
include package/pkg-configuration.mk

# -----------------------------------------------------------------------------

GITHUB			= https://github.com
GITHUB_WITH_TOKEN	= https://$(GITHUB_TOKEN)@github.com
GITHUB_SSH		= git@github.com
BITBUCKET		= https://bitbucket.org
BITBUCKET_SSH		= git@ssh.bitbucket.org

GNU_MIRROR		= http://ftp.gnu.org/pub/gnu
KERNEL_MIRROR		= https://cdn.kernel.org/pub
CPAN_MIRROR		= https://cpan.metacpan.org
LUAROCKS_MIRROR		= http://rocks.moonscript.org
PYPI_MIRROR		= https://files.pythonhosted.org/packages/source

NI_GITHUB		= $(GITHUB)/neutrino-images
NI_GITHUB_WITH_TOKEN	= $(GITHUB_WITH_TOKEN)/neutrino-images
NI_BITBUCKET		= $(BITBUCKET_SSH):neutrino-images

NI_NEUTRINO		= ni-neutrino
NI_NEUTRINO_PLUGINS	= ni-neutrino-plugins

GENERIC_PC		= generic-pc
NI_BUILDSYSTEM_GENERIC_PC = ni-buildsystem-generic-pc
NI_DRIVERS_BIN		= ni-drivers-bin
NI_FFMPEG		= ni-ffmpeg
NI_LIBSTB_HAL		= ni-libstb-hal
NI_LINUX_KERNEL		= ni-linux-kernel
NI_LOGO_STUFF		= ni-logo-stuff
NI_NEUTRINO_MEDIATHEK_BACKEND = ni-neutrino-mediathek-backend
NI_OFGWRITE		= ni-ofgwrite
NI_OPENTHREADS		= ni-openthreads
NI_RTMPDUMP		= ni-rtmpdump
NI_STREAMRIPPER		= ni-streamripper

# for BS_PACKAGE_NEUTRINO_FLAVOUR = tc; named as the repo is
TC_GITHUB		= $(GITHUB)/TangoCash

TC_NEUTRINO		= tc-neutrino
TC_LIBSTB_HAL		= tc-libstb-hal

# for BS_PACKAGE_NEUTRINO_FLAVOUR = tuxbox; in source/ by its flavour
TUXBOX_GITHUB		= $(GITHUB)/tuxbox-neutrino

TUXBOX_NEUTRINO		= tuxbox-neutrino
TUXBOX_NEUTRINO_REPO	= neutrino
TUXBOX_LIBSTB_HAL	= tuxbox-libstb-hal
TUXBOX_LIBSTB_HAL_REPO	= libstb-hal

# the neutrino and libstb-hal in source/ that are built, by
# BS_PACKAGE_NEUTRINO_FLAVOUR
ifeq ($(BS_PACKAGE_NEUTRINO_FLAVOUR),ni)
  NEUTRINO_FLAVOUR	= $(NI_NEUTRINO)
  LIBSTB_HAL_FLAVOUR	= $(NI_LIBSTB_HAL)
else ifeq ($(BS_PACKAGE_NEUTRINO_FLAVOUR),tc)
  NEUTRINO_FLAVOUR	= $(TC_NEUTRINO)
  LIBSTB_HAL_FLAVOUR	= $(TC_LIBSTB_HAL)
else ifeq ($(BS_PACKAGE_NEUTRINO_FLAVOUR),tuxbox)
  NEUTRINO_FLAVOUR	= $(TUXBOX_NEUTRINO)
  LIBSTB_HAL_FLAVOUR	= $(TUXBOX_LIBSTB_HAL)
endif

# images and updates with another neutrino than ni-neutrino name it
# and keep them apart in staging/
ifeq ($(BS_PACKAGE_NEUTRINO_FLAVOUR),ni)
  NEUTRINO_FLAVOUR_TAG	= $(empty)
  NEUTRINO_FLAVOUR_DESC	= $(empty)
else
  NEUTRINO_FLAVOUR_TAG	= -$(NEUTRINO_FLAVOUR)
  NEUTRINO_FLAVOUR_DESC	= [$(BS_PACKAGE_NEUTRINO_FLAVOUR)]

  IMAGE_DIR     := $(IMAGE_DIR)/$(NEUTRINO_FLAVOUR)
  UPDATE_DIR    := $(UPDATE_DIR)/$(NEUTRINO_FLAVOUR)
endif
