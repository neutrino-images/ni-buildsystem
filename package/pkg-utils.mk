################################################################################
#
# This file contains various utility functions used by the package
# infrastructure, or by the packages themselves.
#
################################################################################

pkgname = $(basename $(@F))

pkg = $(call LOWERCASE,$(pkgname))
PKG = $(call UPPERCASE,$(pkg))

pkg_parent = $(subst host-,,$(pkgname))
PKG_PARENT = $(call UPPERCASE,$(pkg_parent))

PKG_DESTINATION = $(if $(filter $(firstword $(subst -, ,$(pkg))),host),HOST,TARGET)

PKG_BUILD_DIR = $(BUILD_DIR)/$($(PKG)_DIR)$(if $($(PKG)_SUBDIR),/$($(PKG)_SUBDIR))
# package/<pkg>, or package/<group>/<pkg> for packages kept in a group
# directory (e.g. package/qt5/qt5base, included by package/qt5/qt5.mk)
PKG_PACKAGE_DIR = $(or $(wildcard $(PACKAGE_DIR)/$(pkg_parent)),$(firstword $(wildcard $(PACKAGE_DIR)/*/$(pkg_parent))),$(PACKAGE_DIR)/$(pkg_parent))
PKG_FILES_DIR = $(PKG_PACKAGE_DIR)/files
PKG_PATCHES_DIR = $(PKG_PACKAGE_DIR)/patches

# -----------------------------------------------------------------------------

# check for necessary $(PKG) variables
define PKG_CHECK_VARIABLES

# auto-assign HOST_ variables
ifeq ($(PKG_DESTINATION),HOST)
  ifndef $(PKG)_VERSION
    $(PKG)_VERSION = $$($(PKG_PARENT)_VERSION)
  endif
  ifndef $(PKG)_DIR
    $(PKG)_DIR = $$($(PKG_PARENT)_DIR)
  endif
  ifndef $(PKG)_SOURCE
    $(PKG)_SOURCE = $$($(PKG_PARENT)_SOURCE)
  endif
  ifndef $(PKG)_SITE
    $(PKG)_SITE = $$($(PKG_PARENT)_SITE)
  endif
  ifndef $(PKG)_SITE_METHOD
    $(PKG)_SITE_METHOD = $$($(PKG_PARENT)_SITE_METHOD)
  endif
  ifndef $(PKG)_SUBDIR
    ifdef $(PKG_PARENT)_SUBDIR
      $(PKG)_SUBDIR = $$($(PKG_PARENT)_SUBDIR)
    endif
  endif
  ifeq ($(PKG_MODE),CMAKE)
    ifndef $(PKG)_SUPPORTS_IN_SOURCE_BUILD
      ifdef $(PKG_PARENT)_SUPPORTS_IN_SOURCE_BUILD
        $(PKG)_SUPPORTS_IN_SOURCE_BUILD = $$($(PKG_PARENT)_SUPPORTS_IN_SOURCE_BUILD)
      endif
    endif
  endif
  ifeq ($(PKG_MODE),PYTHON)
    ifndef $(PKG)_SETUP_TYPE
      ifdef $(PKG_PARENT)_SETUP_TYPE
        $(PKG)_SETUP_TYPE = $$($(PKG_PARENT)_SETUP_TYPE)
      endif
    endif
  endif
  ifeq ($(PKG_MODE),LUAROCKS)
    ifndef $(PKG)_ROCKSPEC
      ifdef $(PKG_PARENT)_ROCKSPEC
        $(PKG)_ROCKSPEC = $$($(PKG_PARENT)_ROCKSPEC)
      endif
    endif
  endif
  ifeq ($(PKG_MODE),PERL)
    ifndef $(PKG)_PREFER_INSTALLER
      ifdef $(PKG_PARENT)_PREFER_INSTALLER
        $(PKG)_PREFER_INSTALLER = $$($(PKG_PARENT)_PREFER_INSTALLER)
      endif
    endif
  endif
  ifeq ($(PKG_MODE),GOLANG)
    ifndef $(PKG)_GOMOD
      ifdef $(PKG_PARENT)_GOMOD
        $(PKG)_GOMOD = $$($(PKG_PARENT)_GOMOD)
      endif
    endif
    ifndef $(PKG)_BUILD_TARGETS
      ifdef $(PKG_PARENT)_BUILD_TARGETS
        $(PKG)_BUILD_TARGETS = $$($(PKG_PARENT)_BUILD_TARGETS)
      endif
    endif
  endif
endif

# extract
ifndef $(PKG)_EXTRACT_DIR
  $(PKG)_EXTRACT_DIR =
endif

# patch
ifndef $(PKG)_PATCH
  $(PKG)_PATCH = $$(PKG_PATCHES_DIR)
endif
ifndef $(PKG)_PATCH_CUSTOM
  $(PKG)_PATCH_CUSTOM =
endif
ifndef $(PKG)_PATCH_STRIP
  $(PKG)_PATCH_STRIP = 1
endif

# common
ifndef $(PKG)_ENV
  $(PKG)_ENV =
endif

# autoreconf
ifndef $(PKG)_AUTORECONF
  $(PKG)_AUTORECONF = NO
endif
ifndef $(PKG)_AUTORECONF_CMD
  $(PKG)_AUTORECONF_CMD = autoreconf -fi
endif
ifndef $(PKG)_AUTORECONF_ENV
  $(PKG)_AUTORECONF_ENV =
endif
ifndef $(PKG)_AUTORECONF_OPTS
  $(PKG)_AUTORECONF_OPTS =
endif
ifndef $(PKG)_AUTORECONF_CMDS
  $(PKG)_AUTORECONF_CMDS = $$(AUTORECONF_CMDS_DEFAULT)
endif

# cmake
ifndef $(PKG)_CMAKE_BACKEND
  $(PKG)_CMAKE_BACKEND = make
endif

ifeq ($$($(PKG)_CMAKE_BACKEND),make)
  $(PKG)_GENERATOR = "Unix Makefiles"
  $(PKG)_GENERATOR_PROGRAM = $$(firstword $$(MAKE))
else ifeq ($$($(PKG)_CMAKE_BACKEND),ninja)
  $(PKG)_GENERATOR = "Ninja"
  $(PKG)_GENERATOR_PROGRAM = $$(HOST_NINJA_BINARY)
else
  $$(error Invalid $(PKG)_CMAKE_BACKEND. Valid options are 'make' or 'ninja')
endif

# out-of-source build by default; this is what all cmake packages
# effectively used so far
ifndef $(PKG)_SUPPORTS_IN_SOURCE_BUILD
  $(PKG)_SUPPORTS_IN_SOURCE_BUILD = NO
endif

# configure
ifndef $(PKG)_CONFIGURE_CMD
  $(PKG)_CONFIGURE_CMD = configure
endif
ifndef $(PKG)_CONF_ENV
  $(PKG)_CONF_ENV =
endif
ifndef $(PKG)_CONF_OPTS
  $(PKG)_CONF_OPTS =
endif
ifneq ($$(BS_PACKAGE_$(PKG)_CONF_OPTS),$(empty))
  $(PKG)_CONF_OPTS += $$(BS_PACKAGE_$(PKG)_CONF_OPTS)
endif

# configure commands
ifndef $(PKG)_CONFIGURE_CMDS
  ifeq ($(PKG_MODE),AUTOTOOLS)
    ifeq ($(PKG_DESTINATION),HOST)
      $(PKG)_CONFIGURE_CMDS = $$(HOST_CONFIGURE_CMDS_DEFAULT)
    else
      $(PKG)_CONFIGURE_CMDS = $$(TARGET_CONFIGURE_CMDS_DEFAULT)
    endif
  else ifeq ($(PKG_MODE),GENERIC)
    # no default configure commands in generic packages, but we allow it
    # for packages with non-autotools configure call, e.g. zlib
    $(PKG)_CONFIGURE_CMDS =
  else ifeq ($(PKG_MODE),CMAKE)
    ifeq ($(PKG_DESTINATION),HOST)
      $(PKG)_CONFIGURE_CMDS = $$(HOST_CMAKE_CONFIGURE_CMDS_DEFAULT)
    else
      $(PKG)_CONFIGURE_CMDS = $$(TARGET_CMAKE_CONFIGURE_CMDS_DEFAULT)
    endif
  else ifeq ($(PKG_MODE),MESON)
    ifeq ($(PKG_DESTINATION),HOST)
      $(PKG)_CONFIGURE_CMDS = $$(HOST_MESON_CMDS_DEFAULT)
    else
      $(PKG)_CONFIGURE_CMDS = $$(TARGET_MESON_CMDS_DEFAULT)
    endif
  else ifeq ($(PKG_MODE),LUKE)
    # no default configure commands in luke packages
    $(PKG)_CONFIGURE_CMDS =
  else ifeq ($(PKG_MODE),WAF)
    $(PKG)_CONFIGURE_CMDS = $$(WAF_CONFIGURE_CMDS_DEFAULT)
  else ifeq ($(PKG_MODE),QMAKE)
    $(PKG)_CONFIGURE_CMDS = $$(QMAKE_CONFIGURE_CMDS_DEFAULT)
  else ifeq ($(PKG_MODE),GOLANG)
    $(PKG)_CONFIGURE_CMDS = $$(GOLANG_CONFIGURE_CMDS_DEFAULT)
  else ifeq ($(PKG_MODE),PERL)
    ifeq ($(PKG_DESTINATION),HOST)
      $(PKG)_CONFIGURE_CMDS = $$(HOST_PERL_CONFIGURE_CMDS_DEFAULT)
    endif
  else
    $(PKG)_CONFIGURE_CMDS = echo "$(PKG_NO_CONFIGURE)"
  endif
endif

# make
ifndef $(PKG)_MAKE
  $(PKG)_MAKE = $$(MAKE)
endif
ifndef $(PKG)_MAKE_ENV
  $(PKG)_MAKE_ENV =
endif
ifndef $(PKG)_MAKE_ARGS
  $(PKG)_MAKE_ARGS =
endif
ifndef $(PKG)_MAKE_OPTS
  $(PKG)_MAKE_OPTS =
endif

# python
ifeq ($(PKG_MODE),PYTHON)
  ifdef $(PKG)_SETUP_TYPE
    # setuptools
    ifeq ($$($(PKG)_SETUP_TYPE),setuptools)
      ifeq ($(PKG_DESTINATION),HOST)
        $(PKG)_PYTHON_BASE_ENV = $(HOST_PKG_PYTHON_SETUPTOOLS_ENV)
        $(PKG)_PYTHON_BASE_BUILD_CMD = ./setup.py build $(HOST_PKG_PYTHON_SETUPTOOLS_BUILD_OPTS)
        $(PKG)_PYTHON_BASE_INSTALL_CMD = ./setup.py install $(HOST_PKG_PYTHON_SETUPTOOLS_INSTALL_OPTS)
      else
        $(PKG)_PYTHON_BASE_ENV = $(TARGET_PKG_PYTHON_SETUPTOOLS_ENV)
        $(PKG)_PYTHON_BASE_BUILD_CMD = ./setup.py build $(TARGET_PKG_PYTHON_SETUPTOOLS_BUILD_OPTS)
        $(PKG)_PYTHON_BASE_INSTALL_CMD = ./setup.py install $(TARGET_PKG_PYTHON_SETUPTOOLS_INSTALL_OPTS)
      endif
    # flit, hatch, pep517
    else ifeq ($$($(PKG)_SETUP_TYPE),$$(filter $$($(PKG)_SETUP_TYPE),flit hatch pep517))
      ifeq ($(PKG_DESTINATION),HOST)
        $(PKG)_PYTHON_BASE_ENV = $(HOST_PKG_PYTHON_PEP517_ENV)
        $(PKG)_PYTHON_BASE_BUILD_CMD = -m build -n -w $(HOST_PKG_PYTHON_PEP517_BUILD_OPTS)
        $(PKG)_PYTHON_BASE_INSTALL_CMD = $(PYINSTALLER) dist/* $(HOST_PKG_PYTHON_PEP517_INSTALL_OPTS)
      else
        $(PKG)_PYTHON_BASE_ENV = $(TARGET_PKG_PYTHON_PEP517_ENV)
        $(PKG)_PYTHON_BASE_BUILD_CMD = -m build -n -w $(TARGET_PKG_PYTHON_PEP517_BUILD_OPTS)
        $(PKG)_PYTHON_BASE_INSTALL_CMD = $(PYINSTALLER) dist/* $(TARGET_PKG_PYTHON_PEP517_INSTALL_OPTS)
      endif
    # flit-bootstrap
    else ifeq ($$($(PKG)_SETUP_TYPE),flit-bootstrap)
      ifeq ($(PKG_DESTINATION),HOST)
        $(PKG)_PYTHON_BASE_ENV = $(HOST_PKG_PYTHON_PEP517_ENV)
        $(PKG)_PYTHON_BASE_BUILD_CMD = -m flit_core.wheel $(HOST_PKG_PYTHON_PEP517_BUILD_OPTS)
        $(PKG)_PYTHON_BASE_INSTALL_CMD ?= $(PYINSTALLER) dist/* $(HOST_PKG_PYTHON_PEP517_INSTALL_OPTS)
      else
        $$(error Invalid $(PKG)_SETUP_TYPE. flit-bootstrap only supported for host packages)
      endif
    else
      $$(error Invalid $(PKG)_SETUP_TYPE. Valid options are 'setuptools', 'pep517', 'hatch' or 'flit')
    endif
  else
    $$(error $(PKG_PARENT)_SETUP_TYPE must be set)
  endif
endif

# luarocks
ifeq ($(PKG_MODE),LUAROCKS)
  ifndef $(PKG)_ROCKSPEC
    $$(error $(PKG_PARENT)_ROCKSPEC must be set)
  endif
  # a rock unpacks its sources into a folder of their own
  ifeq ($(suffix $($(PKG)_SOURCE)),.rock)
    ifndef $(PKG)_SUBDIR
      $$(error $(PKG_PARENT)_SUBDIR must be set)
    endif
  endif
endif

# perl
ifeq ($(PKG_MODE),PERL)
  ifeq ($(PKG_DESTINATION),HOST)
    ifndef $(PKG)_PREFER_INSTALLER
      $(PKG)_PREFER_INSTALLER = MB
    endif
  endif
endif

# golang
ifeq ($(PKG_MODE),GOLANG)
  ifndef $(PKG)_GOMOD
    ifneq ($$(filter $$($(PKG)_SITE_METHOD),git ni-git hg),)
      $(PKG)_GOMOD = $$(call golang-module-path,$$($(PKG)_SITE)/$$($(PKG)_SOURCE))
    else
      $(PKG)_GOMOD = $$(call golang-module-path,$$($(PKG)_SITE))
    endif
  endif
  ifndef $(PKG)_GO_CGO
    $(PKG)_GO_CGO = NO
  endif
  ifndef $(PKG)_GO_ENV
    $(PKG)_GO_ENV =
  endif
  ifndef $(PKG)_LDFLAGS
    $(PKG)_LDFLAGS =
  endif
  ifndef $(PKG)_EXTLDFLAGS
    $(PKG)_EXTLDFLAGS =
  endif
  ifndef $(PKG)_TAGS
    $(PKG)_TAGS =
  endif
  ifndef $(PKG)_BUILD_TARGETS
    $(PKG)_BUILD_TARGETS = .
  endif
  # If the build target is just ".", then we assume the binary to be
  # produced is named after the package. If however, a build target has
  # been specified, we assume that the binaries to be produced are named
  # after each build target building them.
  ifeq ($$($(PKG)_BUILD_TARGETS),.)
    ifndef $(PKG)_BIN_NAME
      $(PKG)_BIN_NAME = $(pkg_parent)
    endif
    ifndef $(PKG)_INSTALL_BINS
      $(PKG)_INSTALL_BINS = $$($(PKG)_BIN_NAME)
    endif
  else ifeq ($$(words $$($(PKG)_BUILD_TARGETS)),1)
    ifndef $(PKG)_BIN_NAME
      $(PKG)_BIN_NAME = $$(notdir $$($(PKG)_BUILD_TARGETS))
    endif
    ifndef $(PKG)_INSTALL_BINS
      $(PKG)_INSTALL_BINS = $$($(PKG)_BIN_NAME)
    endif
  else
    ifneq ($$($(PKG)_BIN_NAME),)
      $$(error $(PKG)_BIN_NAME is set while there are multiple targets in $(PKG)_BUILD_TARGETS)
    endif
    ifndef $(PKG)_INSTALL_BINS
      $(PKG)_INSTALL_BINS = $$(notdir $$($(PKG)_BUILD_TARGETS))
    endif
  endif
endif

# common
ifndef $(PKG)_BUILD_ENV
  $(PKG)_BUILD_ENV =
endif
ifndef $(PKG)_BUILD_OPTS
  $(PKG)_BUILD_OPTS =
endif

# build commands
ifndef $(PKG)_BUILD_CMDS
  ifeq ($(PKG_MODE),$(filter $(PKG_MODE),AUTOTOOLS GENERIC KCONFIG))
    ifeq ($(PKG_DESTINATION),HOST)
      $(PKG)_BUILD_CMDS = $$(HOST_MAKE_BUILD_CMDS_DEFAULT)
    else
      $(PKG)_BUILD_CMDS = $$(TARGET_MAKE_BUILD_CMDS_DEFAULT)
    endif
  else ifeq ($(PKG_MODE),CMAKE)
    ifeq ($(PKG_DESTINATION),HOST)
      $(PKG)_BUILD_CMDS = $$(HOST_CMAKE_BUILD_CMDS_DEFAULT)
    else
      $(PKG)_BUILD_CMDS = $$(TARGET_CMAKE_BUILD_CMDS_DEFAULT)
    endif
  else ifeq ($(PKG_MODE),MESON)
    ifeq ($(PKG_DESTINATION),HOST)
      $(PKG)_BUILD_CMDS = $$(HOST_NINJA_BUILD_CMDS_DEFAULT)
    else
      $(PKG)_BUILD_CMDS = $$(TARGET_NINJA_BUILD_CMDS_DEFAULT)
    endif
  else ifeq ($(PKG_MODE),PYTHON)
    ifeq ($(PKG_DESTINATION),HOST)
      $(PKG)_BUILD_CMDS = $$(HOST_PYTHON_BUILD_CMDS_DEFAULT)
    else
      $(PKG)_BUILD_CMDS = $$(TARGET_PYTHON_BUILD_CMDS_DEFAULT)
    endif
  else ifeq ($(PKG_MODE),LUAROCKS)
    ifeq ($(PKG_DESTINATION),HOST)
      $(PKG)_BUILD_CMDS = $$(HOST_LUAROCKS_BUILD_CMDS_DEFAULT)
    else
      $(PKG)_BUILD_CMDS = $$(TARGET_LUAROCKS_BUILD_CMDS_DEFAULT)
    endif
  else ifeq ($(PKG_MODE),KERNEL_MODULE)
    $(PKG)_BUILD_CMDS = $$(KERNEL_MODULE_BUILD_CMDS_DEFAULT)
  else ifeq ($(PKG_MODE),LUKE)
    $(PKG)_BUILD_CMDS = $$(LUKE_BUILD_CMDS_DEFAULT)
  else ifeq ($(PKG_MODE),WAF)
    $(PKG)_BUILD_CMDS = $$(WAF_BUILD_CMDS_DEFAULT)
  else ifeq ($(PKG_MODE),QMAKE)
    $(PKG)_BUILD_CMDS = $$(QMAKE_BUILD_CMDS_DEFAULT)
  else ifeq ($(PKG_MODE),GOLANG)
    ifeq ($(PKG_DESTINATION),HOST)
      $(PKG)_BUILD_CMDS = $$(HOST_GOLANG_BUILD_CMDS_DEFAULT)
    else
      $(PKG)_BUILD_CMDS = $$(TARGET_GOLANG_BUILD_CMDS_DEFAULT)
    endif
  else ifeq ($(PKG_MODE),PERL)
    ifeq ($(PKG_DESTINATION),HOST)
      $(PKG)_BUILD_CMDS = $$(HOST_PERL_BUILD_CMDS_DEFAULT)
    endif
  else
    $(PKG)_BUILD_CMDS = echo "$(PKG_NO_BUILD)"
  endif
endif

# make install
ifndef $(PKG)_MAKE_INSTALL
  $(PKG)_MAKE_INSTALL = $$($(PKG)_MAKE)
endif
ifndef $(PKG)_MAKE_INSTALL_ENV
  $(PKG)_MAKE_INSTALL_ENV = $$($(PKG)_MAKE_ENV)
endif
ifndef $(PKG)_MAKE_INSTALL_ARGS
  ifeq ($(PKG_MODE),KERNEL_MODULE)
    $(PKG)_MAKE_INSTALL_ARGS = modules_install
  else
    $(PKG)_MAKE_INSTALL_ARGS = install
  endif
endif
ifndef $(PKG)_MAKE_INSTALL_OPTS
  $(PKG)_MAKE_INSTALL_OPTS = $$($(PKG)_MAKE_OPTS)
endif

# common
ifndef $(PKG)_INSTALL_ENV
  $(PKG)_INSTALL_ENV =
endif
ifndef $(PKG)_INSTALL_OPTS
  $(PKG)_INSTALL_OPTS =
endif

# install commands
ifndef $(PKG)_INSTALL_CMDS
  ifeq ($(PKG_MODE),$(filter $(PKG_MODE),AUTOTOOLS GENERIC KCONFIG))
    ifeq ($(PKG_DESTINATION),HOST)
      $(PKG)_INSTALL_CMDS = $$(HOST_MAKE_INSTALL_CMDS_DEFAULT)
    else
      $(PKG)_INSTALL_CMDS = $$(TARGET_MAKE_INSTALL_CMDS_DEFAULT)
    endif
  else ifeq ($(PKG_MODE),CMAKE)
    ifeq ($(PKG_DESTINATION),HOST)
      $(PKG)_INSTALL_CMDS = $$(HOST_CMAKE_INSTALL_CMDS_DEFAULT)
    else
      $(PKG)_INSTALL_CMDS = $$(TARGET_CMAKE_INSTALL_CMDS_DEFAULT)
    endif
  else ifeq ($(PKG_MODE),MESON)
    ifeq ($(PKG_DESTINATION),HOST)
      $(PKG)_INSTALL_CMDS = $$(HOST_NINJA_INSTALL_CMDS_DEFAULT)
    else
      $(PKG)_INSTALL_CMDS = $$(TARGET_NINJA_INSTALL_CMDS_DEFAULT)
    endif
  else ifeq ($(PKG_MODE),PYTHON)
    ifeq ($(PKG_DESTINATION),HOST)
      $(PKG)_INSTALL_CMDS = $$(HOST_PYTHON_INSTALL_CMDS_DEFAULT)
    else
      $(PKG)_INSTALL_CMDS = $$(TARGET_PYTHON_INSTALL_CMDS_DEFAULT)
    endif
  else ifeq ($(PKG_MODE),KERNEL_MODULE)
    $(PKG)_INSTALL_CMDS = $$(KERNEL_MODULE_INSTALL_CMDS_DEFAULT)
  else ifeq ($(PKG_MODE),LUKE)
    $(PKG)_INSTALL_CMDS = $$(LUKE_INSTALL_CMDS_DEFAULT)
  else ifeq ($(PKG_MODE),WAF)
    $(PKG)_INSTALL_CMDS = $$(WAF_INSTALL_CMDS_DEFAULT)
  else ifeq ($(PKG_MODE),QMAKE)
    $(PKG)_INSTALL_CMDS = $$(QMAKE_INSTALL_CMDS_DEFAULT)
  else ifeq ($(PKG_MODE),GOLANG)
    ifeq ($(PKG_DESTINATION),HOST)
      $(PKG)_INSTALL_CMDS = $$(HOST_GOLANG_INSTALL_CMDS_DEFAULT)
    else
      $(PKG)_INSTALL_CMDS = $$(TARGET_GOLANG_INSTALL_CMDS_DEFAULT)
    endif
  else ifeq ($(PKG_MODE),PERL)
    ifeq ($(PKG_DESTINATION),HOST)
      $(PKG)_INSTALL_CMDS = $$(HOST_PERL_INSTALL_CMDS_DEFAULT)
    endif
  else
    $(PKG)_INSTALL_CMDS = echo "$(PKG_NO_INSTALL)"
  endif
endif

# ninja
ifndef $(PKG)_NINJA_ENV
  $(PKG)_NINJA_ENV =
endif
ifndef $(PKG)_NINJA_OPTS
  $(PKG)_NINJA_OPTS =
endif

# kconfig
ifeq ($(PKG_MODE),KCONFIG)
  ifndef $(PKG)_KCONFIG_FILE
    $(PKG)_KCONFIG_FILE = .config
  endif
  $(PKG)_KCONFIG_DOTCONFIG = $$($(PKG)_KCONFIG_FILE)
endif

# waf
ifndef $(PKG)_NEEDS_EXTERNAL_WAF
  $(PKG)_NEEDS_EXTERNAL_WAF = NO
endif
ifeq ($$($(PKG)_NEEDS_EXTERNAL_WAF),YES)
  $(PKG)_WAF = $$(HOST_WAF_BINARY)
else
  ifndef $(PKG)_WAF
    $(PKG)_WAF = ./waf
  endif
endif
ifndef $(PKG)_WAF_OPTS
  $(PKG)_WAF_OPTS =
endif

# auto-assign some hooks
ifeq ($$($(PKG)_NEEDS_EXTERNAL_WAF),YES)
  $(PKG)_PRE_CONFIGURE_HOOKS += WAF_PACKAGE_REMOVE_WAF_LIB
endif
ifeq ($$($(PKG)_AUTORECONF),YES)
  $(PKG)_AUTORECONF_HOOKS += AUTORECONF_MESSAGE
  $(PKG)_AUTORECONF_HOOKS += $(PKG)_AUTORECONF_CMDS
endif
ifeq ($(PKG_MODE),PYTHON)
  ifeq ($$($(PKG)_SETUP_TYPE),setuptools)
    $(PKG)_POST_PATCH_HOOKS += PYTHON_SETUPTOOLS_CHECK_SETUP_PY
  endif
endif
ifeq ($(PKG_MODE),QMAKE)
  ifeq ($$($(PKG)_SYNC_QT_HEADERS),YES)
    $(PKG)_PRE_CONFIGURE_HOOKS += QT_HEADERS_SYNC_HOOK
  endif
endif

# auto-assign some dependencies
ifndef $(PKG)_DEPENDENCIES
  $(PKG)_DEPENDENCIES =
endif
ifeq ($(PKG_MODE),CMAKE)
  $(PKG)_DEPENDENCIES += host-cmake
  ifeq ($$($(PKG)_CMAKE_BACKEND),ninja)
    $(PKG)_DEPENDENCIES += host-ninja
  endif
endif
ifeq ($(PKG_MODE),MESON)
  $(PKG)_DEPENDENCIES += host-meson
endif
ifeq ($(PKG_MODE),PYTHON)
  $(PKG)_DEPENDENCIES += host-python3
  ifeq ($$($(PKG)_SETUP_TYPE),setuptools)
    $(PKG)_DEPENDENCIES += host-python-setuptools
  else ifeq ($$($(PKG)_SETUP_TYPE),$$(filter $$($(PKG)_SETUP_TYPE),flit hatch pep517))
    $(PKG)_DEPENDENCIES += host-python-pypa-build host-python-installer
    ifeq ($$($(PKG)_SETUP_TYPE),hatch)
      $(PKG)_DEPENDENCIES += host-python-hatchling
    else ifeq ($$($(PKG)_SETUP_TYPE),flit)
      $(PKG)_DEPENDENCIES += host-python-flit-core
    endif
  else ifeq ($$($(PKG)_SETUP_TYPE),flit-bootstrap)
    # Don't add dependency on host-python-installer for
    # host-python-installer itself, and its dependencies.
    $(PKG)_DEPENDENCIES += $$(if $$(filter $$(pkg),host-python-flit-core host-python-installer),,host-python-installer)
  endif
  ifeq ($(PKG_DESTINATION),TARGET)
    $(PKG)_DEPENDENCIES += python3
  endif
endif
ifeq ($(PKG_MODE),LUAROCKS)
  $(PKG)_DEPENDENCIES += host-luarocks
  ifeq ($(PKG_DESTINATION),TARGET)
    $(PKG)_DEPENDENCIES += luainterpreter
  endif
endif
# a kernel module names the kernel among its dependencies itself too, so it
# is in its fingerprint (package/pkg-cache.mk), made before this is read
ifeq ($(PKG_MODE),KERNEL_MODULE)
  $(PKG)_DEPENDENCIES := $(sort $($(PKG)_DEPENDENCIES) kernel)
endif
ifeq ($(PKG_MODE),LUKE)
  $(PKG)_DEPENDENCIES += host-luainterpreter
endif
ifeq ($(PKG_MODE),WAF)
  $(PKG)_DEPENDENCIES += host-python3
  ifeq ($$($(PKG)_NEEDS_EXTERNAL_WAF),YES)
    $(PKG)_DEPENDENCIES += host-waf
  endif
endif
ifeq ($(PKG_MODE),GOLANG)
  $(PKG)_DEPENDENCIES += host-go
endif
ifeq ($(PKG_MODE),QMAKE)
  ifneq ($(pkg),$(QMAKE_QT_BASE))
    $(PKG)_DEPENDENCIES += $(QMAKE_QT_BASE)
  endif
endif
ifeq ($(PKG_MODE),PERL)
  ifeq ($(PKG_DESTINATION),HOST)
    $(PKG)_DEPENDENCIES += host-perl
  endif
endif

# cleanup
ifndef $(PKG)_KEEP_BUILD_DIR
  $(PKG)_KEEP_BUILD_DIR = NO
endif

endef # PKG_CHECK_VARIABLES

pkg-check-variables = $(call PKG_CHECK_VARIABLES)

# -----------------------------------------------------------------------------

# debug variables
define PKG_DEBUG_VARIABLES # (control-flag(s))
	@echo "control-flags:   $(1)"
	@echo "pkgname:         $(pkgname)"
	@echo "pkg:             $(pkg)"
	@echo "PKG:             $(PKG)"
	@echo "pkg_parent:      $(pkg_parent)"
	@echo "PKG_PARENT:      $(PKG_PARENT)"
	@echo "PKG_DESTINATION: $(PKG_DESTINATION)"
	@echo "PKG_MODE:        $(PKG_MODE)"
	@echo "PKG_BUILD_DIR:   $(PKG_BUILD_DIR)"
	@echo "PKG_FILES_DIR:   $(PKG_FILES_DIR)"
	@echo "PKG_PATCHES_DIR: $(PKG_PATCHES_DIR)"
	@$(call draw_line);
	@echo "$(PKG)_VERSION:        $($(PKG)_VERSION)"
	@echo "$(PKG)_DIR:            $($(PKG)_DIR)"
	@echo "$(PKG)_SOURCE:         $($(PKG)_SOURCE)"
	@echo "$(PKG)_SITE:           $($(PKG)_SITE)"
	@echo "$(PKG)_SITE_METHOD:    $($(PKG)_SITE_METHOD)"
	@echo "$(PKG)_DEPENDENCIES:   $($(PKG)_DEPENDENCIES)"
	@echo "$(PKG)_PATCH_STRIP:    $($(PKG)_PATCH_STRIP)"
	#false
endef

# -----------------------------------------------------------------------------

pkg-mode = $(call UPPERCASE,$(subst -package,,$(subst host-,,$(0))))

# set by the *-package macros when the recipe is expanded
PKG_MODE = $(empty)

# -----------------------------------------------------------------------------

# PKG "control-flag" variables
PKG_NO_DOWNLOAD = pkg-no-download
PKG_NO_EXTRACT = pkg-no-extract
PKG_NO_PATCHES = pkg-no-patches
PKG_NO_CONFIGURE = pkg-no-configure
PKG_NO_BUILD = pkg-no-build
PKG_NO_INSTALL = pkg-no-install
PKG_NO_TOUCH = pkg-no-touch
# no file lists: a step of a package that installs nothing (kernel.prepare)
PKG_NO_FILES_LIST = pkg-no-files-list

# -----------------------------------------------------------------------------

# clean-up
define CLEANUP
	if [ "$($(PKG)_DIR)" -a -e $(BUILD_DIR)/$($(PKG)_DIR) ]; then \
	  $(call MESSAGE,"Clean-up $(pkgname)"); \
	  $(CD) $(BUILD_DIR); \
	    rm -rf $($(PKG)_DIR); \
	fi
endef

# -----------------------------------------------------------------------------

# start-up build
define STARTUP
	@$(call MESSAGE,"Start-up build $(pkgname)")
	$(Q)$(call CLEANUP)
endef

# -----------------------------------------------------------------------------

# end-up build
define ENDUP
	@$(call SUCCESS,"End-up build $(pkgname)")
	@$(call draw_line);
endef

# -----------------------------------------------------------------------------

# resolve dependencies; those that are order-only prerequisites of the
# package's target (Makefile, BS_REBUILD_ON_MK_CHANGE) are made already,
# without another make for them
define DEPENDENCIES
	$(if $(call pkg-recipe-dependencies,$($(PKG)_DEPENDENCIES)),
	@$(call MESSAGE,"Resolving dependencies for $(pkgname)")
	+$(MAKE) $(call pkg-recipe-dependencies,$($(PKG)_DEPENDENCIES)))
endef

# helpers to resolve dependencies only
%-deps \
%-dependencies:
	@$(MAKE) $($(call UPPERCASE,$(subst -deps,-dependencies,$(@))))

# -----------------------------------------------------------------------------

# download archives into download directory
GET_ARCHIVE = wget --no-check-certificate -t3 -T60 -c -P

GET_GIT_ARCHIVE = support/scripts/get-git-archive.sh
GET_GIT_SOURCE = support/scripts/get-git-source.sh
GET_HG_SOURCE = support/scripts/get-hg-source.sh
GET_SVN_SOURCE = support/scripts/get-svn-source.sh

define DOWNLOAD # (site,source)
	@$(call MESSAGE,"Downloading $(pkgname)")
	$(foreach hook,$($(PKG)_PRE_DOWNLOAD_HOOKS),$(call $(hook))$(sep))
	$(Q)( \
	DOWNLOAD_SITE=$(1); \
	DOWNLOAD_SOURCE=$(2); \
	case "$($(PKG)_SITE_METHOD)" in \
	  ni-git) \
	    $(GET_GIT_SOURCE) $${DOWNLOAD_SITE}/$${DOWNLOAD_SOURCE} $(SOURCE_DIR)/$${DOWNLOAD_SOURCE}; \
	  ;; \
	  git) \
	    $(GET_GIT_SOURCE) $${DOWNLOAD_SITE}/$${DOWNLOAD_SOURCE} $(DL_DIR)/$${DOWNLOAD_SOURCE}; \
	  ;; \
	  hg) \
	    $(GET_HG_SOURCE) $${DOWNLOAD_SITE}/$${DOWNLOAD_SOURCE} $(DL_DIR)/$${DOWNLOAD_SOURCE}; \
	  ;; \
	  svn) \
	    $(GET_SVN_SOURCE) $${DOWNLOAD_SITE} $(DL_DIR)/$${DOWNLOAD_SOURCE}; \
	  ;; \
	  curl) \
	    $(CD) $(DL_DIR); \
	      curl --location --remote-name --time-cond $${DOWNLOAD_SOURCE} $${DOWNLOAD_SITE}/$${DOWNLOAD_SOURCE} || true; \
	  ;; \
	  *) \
	    if [ ! -f $(DL_DIR)/$${DOWNLOAD_SOURCE} ]; then \
	      $(GET_ARCHIVE) $(DL_DIR) $${DOWNLOAD_SITE}/$${DOWNLOAD_SOURCE}; \
	    fi; \
	  ;; \
	esac \
	)
	$(foreach hook,$($(PKG)_POST_DOWNLOAD_HOOKS),$(call $(hook))$(sep))
endef

# just a wrapper for niceness
download-package = $(call DOWNLOAD,$($(PKG)_SITE),$($(PKG)_SOURCE))

# -----------------------------------------------------------------------------

# unpack archives into given directory
define EXTRACT # (directory)
	@$(call MESSAGE,"Extracting $(pkgname)")
	$(foreach hook,$($(PKG)_PRE_EXTRACT_HOOKS),$(call $(hook))$(sep))
	$(Q)( \
	EXTRACT_DIR=$(1); \
	if [ "$($(PKG)_EXTRACT_DIR)" ]; then \
	  EXTRACT_DIR=$(1)/$($(PKG)_EXTRACT_DIR); \
	  $(INSTALL) -d $${EXTRACT_DIR}; \
	fi; \
	case "$($(PKG)_SITE_METHOD)" in \
	  ni-git) \
	    cp -a -t $${EXTRACT_DIR} $(SOURCE_DIR)/$($(PKG)_SOURCE); \
	    $(call MESSAGE,"git checkout $($(PKG)_VERSION)"); \
	    $(CD) $${EXTRACT_DIR}/$($(PKG)_DIR); git checkout $($(PKG)_VERSION); \
	  ;; \
	  git) \
	    cp -a -t $${EXTRACT_DIR} $(DL_DIR)/$($(PKG)_SOURCE); \
	    $(call MESSAGE,"git checkout $($(PKG)_VERSION)"); \
	    $(CD) $${EXTRACT_DIR}/$($(PKG)_DIR); git checkout $($(PKG)_VERSION); \
	  ;; \
	  hg) \
	    cp -a -t $${EXTRACT_DIR} $(DL_DIR)/$($(PKG)_SOURCE); \
	    $(call MESSAGE,"hg checkout $($(PKG)_VERSION)"); \
	    $(CD) $${EXTRACT_DIR}/$($(PKG)_DIR); hg checkout $($(PKG)_VERSION); \
	  ;; \
	  svn) \
	    cp -a -t $${EXTRACT_DIR} $(DL_DIR)/$($(PKG)_SOURCE); \
	    $(call MESSAGE,"svn checkout $($(PKG)_VERSION)"); \
	    $(CD) $${EXTRACT_DIR}/$($(PKG)_DIR); svn checkout $($(PKG)_SITE) -r $($(PKG)_VERSION); \
	  ;; \
	  *) \
	    case "$($(PKG)_SOURCE)" in \
	      *.tar | *.tar.bz2 | *.tbz | *.tar.gz | *.tgz | *.tar.lz | *.tlz | *.tar.xz | *.txz) \
	        tar -xf $(DL_DIR)/$($(PKG)_SOURCE) -C $${EXTRACT_DIR}; \
	      ;; \
	      *.zip) \
	        unzip -o -q $(DL_DIR)/$($(PKG)_SOURCE) -d $${EXTRACT_DIR}; \
	      ;; \
	      *.src.rock) \
	        $(CD) $${EXTRACT_DIR}; \
	          $(HOST_LUAROCKS_BINARY) unpack --force $(DL_DIR)/$($(PKG)_SOURCE); \
	      ;; \
	      *) \
	        $(call WARNING,"Cannot extract $($(PKG)_SOURCE)"); \
	        false; \
	      ;; \
	    esac; \
	  ;; \
	esac \
	)
	$(foreach hook,$($(PKG)_POST_EXTRACT_HOOKS),$(call $(hook))$(sep))
endef

# -----------------------------------------------------------------------------

PATCHES = \
	*.patch \
	*.patch-$(TARGET_CPU) \
	*.patch-$(TARGET_ARCH) \
	*.patch-$(BOXTYPE) \
	*.patch-$(BOXSERIES) \
	*.patch-$(BOXFAMILY) \
	*.patch-$(BOXMODEL)

# apply single patches or patch sets
define APPLY_PATCHES # (patches or directory)
	@$(call MESSAGE,"Patching $(pkgname)")
	$(foreach hook,$($(PKG)_PRE_PATCH_HOOKS),$(call $(hook))$(sep))
	$(Q)( \
	$(CD) $(BUILD_DIR)/$($(PKG)_DIR); \
	for i in $(1) $(2); do \
	  if [ "$($(PKG)_PATCH_STRIP)" == "0" ]; then \
	    patch="$(PATCH0)"; \
	  else \
	    patch="$(PATCH)"; \
	  fi; \
	  if [ "$$i" == "$(PKG_PATCHES_DIR)" -a ! -d $$i ]; then \
	    continue; \
	  fi; \
	  if [ -d $$i ]; then \
	    v=; \
	    if [ -d $$i/$($(PKG)_VERSION) ]; then \
	      v="$($(PKG)_VERSION)/"; \
	    fi; \
	    for p in $(addprefix $$i/$$v,$(PATCHES)); do \
	      if [ -e $$p ]; then \
	        $(call MESSAGE,"Applying $${p#$(PKG_PATCHES_DIR)/} (*)"); \
	        $$patch $$p; \
	      fi; \
	    done; \
	  elif [ -f $$i ]; then \
	    $(call MESSAGE,"Applying $$i"); \
	    $$patch $$i; \
	  else \
	    $(call MESSAGE,"Applying $${i#$(PKG_PATCHES_DIR)/}"); \
	    $$patch $(PKG_PATCHES_DIR)/$$i; \
	  fi; \
	done; \
	)
	$(foreach hook,$($(PKG)_POST_PATCH_HOOKS),$(call $(hook))$(sep))
endef

# -----------------------------------------------------------------------------

# prepare for build
define PREPARE # (control-flag(s))
	$(eval $(pkg-check-variables))
	$(if $(VERBOSE),$(call PKG_DEBUG_VARIABLES,$(1)))
	$(call STARTUP)
	$(if $($(PKG)_DEPENDENCIES),$(call DEPENDENCIES))
	$(if $(filter $(PKG_DESTINATION),TARGET),$(if $(filter $(1),$(PKG_NO_FILES_LIST)),,$(call TARGET_FILES_LIST,before)))
	$(call PKG_CACHE_BEFORE)
	$(if $(filter $(1),$(PKG_NO_DOWNLOAD)),,$(call DOWNLOAD,$($(PKG)_SITE),$($(PKG)_SOURCE)))
	$(if $(filter $(1),$(PKG_NO_EXTRACT)),,$(call EXTRACT,$(BUILD_DIR)))
	$(if $(filter $(1),$(PKG_NO_PATCHES)),,$(call APPLY_PATCHES,$($(PKG)_PATCH),$($(PKG)_PATCH_CUSTOM)))
endef

# -----------------------------------------------------------------------------

# rewrite libtool libraries
REWRITE_LIBTOOL_RULES = "\
	s,^libdir=.*,libdir='$(1)',; \
	s,\(^dependency_libs='\| \|-L\|^dependency_libs='\)/lib,\ $(1),; \
	/^dependency_libs=/s, /usr/lib/lib\([^ ]*\).la, -l\1,g; "

REWRITE_LIBTOOL_TAG = rewritten=1

define rewrite_libtool # (libdir)
	for la in $$(find $(1) -name "*.la" -type f); do \
		if ! grep -q "$(REWRITE_LIBTOOL_TAG)" $${la}; then \
			$(call MESSAGE,"Rewriting $${la#$(TARGET_DIR)/}"); \
			$(SED) $(REWRITE_LIBTOOL_RULES) $${la}; \
			echo -e "\n# Adapted to buildsystem\n$(REWRITE_LIBTOOL_TAG)" >> $${la}; \
		fi; \
	done
endef

# rewrite libtool libraries automatically
define REWRITE_LIBTOOL
	$(foreach libdir,$(TARGET_base_libdir) $(TARGET_libdir),\
		$(Q)$(call rewrite_libtool,$(libdir))$(sep))
endef

# -----------------------------------------------------------------------------

# rewrite pkg-config files
REWRITE_CONFIG_RULES = "\
	s,^prefix=.*,prefix='$(TARGET_prefix)',; \
	s,^exec_prefix=.*,exec_prefix='$(TARGET_exec_prefix)',; \
	s,^libdir=.*,libdir='$(TARGET_libdir)',; \
	s,^includedir=.*,includedir='$(TARGET_includedir)',"

# into HOST_BOXMODEL_DIR: they have the paths of the box
define rewrite_config_script # (config-script)
	$(INSTALL) -d $(HOST_BOXMODEL_DIR)/bin
	mv $(TARGET_bindir)/$(1) $(HOST_BOXMODEL_DIR)/bin
	$(call MESSAGE,"Rewriting $(1)")
	$(SED) $(REWRITE_CONFIG_RULES) $(HOST_BOXMODEL_DIR)/bin/$(1)
endef

# rewrite config scripts automatically
define REWRITE_CONFIG_SCRIPTS
	$(foreach config_script,$($(PKG)_CONFIG_SCRIPTS),
		$(Q)$(call rewrite_config_script,$(config_script))$(sep))
endef

# -----------------------------------------------------------------------------

define TOUCH
	$(Q)$(INSTALL) -d $(HOST_DEPS_DIR) $(DEPS_DIR)
	$(Q)touch $(if $(findstring host-,$(@)),$(HOST_DEPS_DIR),$(DEPS_DIR))/$(@)
endef

# -----------------------------------------------------------------------------

# record the files a target package installs into TARGET_DIR, in
# $(FILES_LIST_DIR)/<pkg>.target-list, as Buildroot does for graph-size: a
# snapshot after its dependencies are built, another when it is done; the
# .ipk add-ons (package/pkg-ipk.mk) are made from these lists
#
# So for HOST_BOXMODEL_DIR, in <pkg>.host-list next to it: the config
# scripts and Qt's host tools of the box, which go into the cache
# (package/pkg-cache.mk). Not pkg-config (host-boxmodel.sh) and Python's
# bytecode.
HOST_FILES_LIST_EXCLUDE = ^/bin/([^/]*-)?pkg-config$$|/__pycache__/|\.pyc$$

define TARGET_FILES_LIST # (before|after)
	$(Q)PKG_FILES_QUIET='$(subst $(space),|,$(strip $(IPK_FILES_EXCLUDE)))' \
		$(SUPPORT_DIR)/scripts/pkg-files.sh $(1) $(TARGET_DIR) $(FILES_LIST_DIR) $(pkgname) target
	$(Q)$(SUPPORT_DIR)/scripts/pkg-files.sh $(1) $(HOST_BOXMODEL_DIR) $(FILES_LIST_DIR) $(pkgname) host '$(HOST_FILES_LIST_EXCLUDE)'
endef

# -----------------------------------------------------------------------------

# follow-up build
define FOLLOWUP # (control-flag(s))
	@$(call MESSAGE,"Follow-up build $(pkgname)")
	$(foreach hook,$($(PKG)_PRE_FOLLOWUP_HOOKS),$(call $(hook))$(sep))
	$(Q)$(if $(filter $($(PKG)_KEEP_BUILD_DIR),NO),$(call CLEANUP))
	$(if $(filter $(PKG_DESTINATION),HOST),$(call HOST_FOLLOWUP),$(call TARGET_FOLLOWUP))
	$(foreach hook,$($(PKG)_POST_FOLLOWUP_HOOKS),$(call $(hook))$(sep))
	$(if $(filter $(PKG_DESTINATION),TARGET),$(call TARGET_FILES_LIST,after))
	$(call PKG_CACHE_STORE)
	$(call PKG_CACHE_NOTE_NESTED)
	$(Q)$(if $(filter $(1),$(PKG_NO_TOUCH)),,$(call TOUCH))
	$(Q)$(call ENDUP)
endef

define HOST_FOLLOWUP
	$(foreach hook,$($(PKG)_HOST_FINALIZE_HOOKS),$(call $(hook))$(sep))
endef

define TARGET_FOLLOWUP
	$(Q)$(call REWRITE_CONFIG_SCRIPTS)
	$(Q)$(call REWRITE_LIBTOOL)
	$(if $(filter $(BS_INIT_SYSV),y),$($(PKG)_INSTALL_INIT_SYSV))
	$(foreach hook,$($(PKG)_TARGET_FINALIZE_HOOKS),$(call $(hook))$(sep))
endef
