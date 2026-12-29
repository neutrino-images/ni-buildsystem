#
# Master makefile
#
# -----------------------------------------------------------------------------

UID := $(shell id -u)
ifeq ($(UID),0)
warn:
	@echo "You are running as root. Do not do this, it is dangerous."
	@echo "Aborting the build. Log in as a regular user and retry."
else

# Delete default rules. We don't use them. This saves a bit of time.
.SUFFIXES:

# we want bash as shell
SHELL := $(shell if [ -x "$$BASH" ]; then echo $$BASH; \
	 else if [ -x /bin/bash ]; then echo /bin/bash; \
	 else echo sh; fi; fi)

# Include some helper macros and variables
include support/misc/utils.mk

# bash prints the name of the directory on 'cd <dir>' if CDPATH is
# set, so unset it here to not cause problems. Notice that the export
# line doesn't affect the environment of $(shell ..) calls.
export CDPATH :=

# Disable top-level parallel build if per-package directories is not
# used. Indeed, per-package directories is necessary to guarantee
# determinism and reproducibility with top-level parallel build.
.NOTPARALLEL:

# To put more focus on warnings, be less verbose as default
# Use 'make V=1' to see the full commands
ifeq ("$(origin V)", "command line")
  KBUILD_VERBOSE = $(V)
endif
ifndef KBUILD_VERBOSE
  KBUILD_VERBOSE = 0
endif

ifeq ($(KBUILD_VERBOSE),1)
  Q =
ifndef VERBOSE
  VERBOSE = 1
endif
export VERBOSE
else
  Q = @
  VERBOSE ?=
endif

# kconfig uses CONFIG_SHELL
CONFIG_SHELL := $(SHELL)

# fix unknown terminal
TERMINFO := /usr/lib/terminfo

export SHELL CONFIG_SHELL Q KBUILD_VERBOSE TERMINFO

# -----------------------------------------------------------------------------

# first target is default ...
default: all

local-files: config.local Makefile.local local-scripts

config.local:
	@clear
	@echo ""
	@echo "    ###   ###  ###"
	@echo "     ###   ##  ##"
	@echo "     ####  ##  ##"
	@echo "     ## ## ##  ##"
	@echo "     ##  ####  ##"
	@echo "     ##   ###  ##"
	@echo "     ##    ##  ##      http://www.neutrino-images.de"
	@echo "            #"
	@echo ""
	@$(call draw_line);
	@echo ""
	@echo "   1)  Coolstream Nevis (HD1, BSE, Neo, Neo², Zee)"
	@echo "   2)  Coolstream Apollo (Tank)"
	@echo "   3)  Coolstream Shiner (Trinity)"
	@echo "   4)  Coolstream Kronos (Zee², Trinity V2)"
	@echo "   5)  Coolstream Kronos V2 (Link, Trinity Duo)"
	@echo "  11)  AX/Mutant HD51"
	@echo "  12)  AX/Mutant HD60"
	@echo "  13)  AX/Mutant HD61"
	@echo "  14)  Maxytec Multibox 4K"
	@echo "  15)  Maxytec Multibox SE 4K"
	@echo "  21)  WWIO BRE2ZE4K"
	@echo "  31)  Air Digital Zgemma H7"
	@echo "  35)  AXAS E4HD 4K Ultra"
	@echo "  36)  Protek 4K UHD"
	@echo "  37)  Edision OS mini 4K"
	@echo "  38)  Edision OS mio 4K"
	@echo "  39)  Edision OS mio+ 4K"
	@echo "  41)  VU+ Solo 4k"
	@echo "  42)  VU+ Duo 4k"
	@echo "  43)  VU+ Duo 4k SE"
	@echo "  44)  VU+ Ultimo 4k"
	@echo "  45)  VU+ Zero 4k"
	@echo "  46)  VU+ Uno 4k"
	@echo "  47)  VU+ Uno 4k SE"
	@echo "  51)  VU+ Duo"
	@echo ""
	@read -p "Select your boxmodel? [default: 11] " boxmodel; \
	boxmodel=$${boxmodel:-11}; \
	case "$$boxmodel" in \
		 1)	boxmodel=nevis;; \
		 2)	boxmodel=apollo;; \
		 3)	boxmodel=shiner;; \
		 4)	boxmodel=kronos;; \
		 5)	boxmodel=kronos_v2;; \
		11)	boxmodel=hd51;; \
		12)	boxmodel=hd60;; \
		13)	boxmodel=hd61;; \
		14)	boxmodel=multibox;; \
		15)	boxmodel=multiboxse;; \
		21)	boxmodel=bre2ze4k;; \
		31)	boxmodel=h7;; \
		35)	boxmodel=e4hdultra;; \
		36)	boxmodel=protek4k;; \
		37)	boxmodel=osmini4k;; \
		38)	boxmodel=osmio4k;; \
		39)	boxmodel=osmio4kplus;; \
		41)	boxmodel=vusolo4k;; \
		42)	boxmodel=vuduo4k;; \
		43)	boxmodel=vuduo4kse;; \
		44)	boxmodel=vuultimo4k;; \
		45)	boxmodel=vuzero4k;; \
		46)	boxmodel=vuuno4k;; \
		47)	boxmodel=vuuno4kse;; \
		51)	boxmodel=vuduo;; \
		*)	boxmodel=hd51;; \
	esac; \
	install -m 0644 support/config.example $@; \
	sed -i -e "s|^#BOXMODEL = $$boxmodel|BOXMODEL = $$boxmodel|" $@

Makefile.local:
	@install -m 0644 support/Makefile.example $@

local:
	@install -d $(@)/{root,scripts}

local-scripts: local \
	local/scripts/personalize

local/scripts/personalize:
	@install -m 0755 support/local/personalize.example $(@)

printenv:
	@$(call draw_line);
	@echo "Build Environment Varibles:"
	@echo "PATH:            `type -p fmt>/dev/null&&echo $(PATH)|sed 's/:/ /g'|fmt -64|sed 's/ /:/g; 2,$$s/^/                 /;'||echo $(PATH)`"
	@echo "ARCHIVE_DIR:     $(DL_DIR)"
	@echo "BASE_DIR:        $(BASE_DIR)"
	@echo "CROSS_DIR:       $(CROSS_DIR)"
	@echo "SOURCE_DIR:      $(SOURCE_DIR)"
	@echo "HOST_DIR:        $(HOST_DIR)"
	@echo "GNU_HOST_NAME:   $(GNU_HOST_NAME)"
	@echo "TARGET_DIR:      $(TARGET_DIR)"
	@echo "GNU_TARGET_NAME: $(GNU_TARGET_NAME)"
	@echo "TARGET_ARCH:     $(TARGET_ARCH)"
	@echo "TARGET_CPU:      $(TARGET_CPU)"
	@echo "BOXTYPE:         $(BOXTYPE)"
	@echo "BOXSERIES:       $(BOXSERIES)"
	@echo "BOXMODEL:        $(BOXMODEL)"
	@$(call draw_line);
	@echo ""
	@echo "'make help' lists useful targets."
	@echo ""
	@$(MAKE) --no-print-directory toolcheck
	@$(MAKE) --no-print-directory crosscheck
	@$(MAKE) -i -s $(TARGET_DIR)
	@if ! LANG=C $(MAKE) -n preqs|grep -q "Nothing to be done"; then \
		echo; \
		echo "Your next target to do is probably 'make preqs'"; \
	fi
	@if ! test -e $(BASE_DIR)/config.local; then \
		echo; \
		echo "If you want to change the configuration, then run 'make local-files'"; \
		echo "and edit config.local to fit your needs. See the comments in there."; \
		echo; \
	fi

help:
	@$(call draw_line);
	@echo "A few helpful make targets:"
	@echo " * make preqs      - Downloads necessary stuff"
	@echo " * make crosstool  - Build cross toolchain"
	@echo " * make bootstrap  - Prepares for building"
	@echo " * make neutrino   - Builds Neutrino"
	@echo " * make image      - Builds our beautiful NI-Image"
	@echo ""
	@echo "Later, you might find those useful:"
	@echo " * make update     - Update buildsystem and all sources"
	@echo ""
	@echo "Cleanup:"
	@echo " * make clean      - Clean up from previous build an prepare for a new one"
	@echo ""
	@echo "Total renew:"
	@echo " * make all-clean  - Reset buildsystem to delivery state"
	@echo "                     but doesn't touch your local stuff"
	@$(call draw_line);

all:
	@echo "'make all' is not a valid target."

# target for testing only. not useful otherwise
everything: $(shell find package/*/*.mk package/*/*/*.mk -type f | awk -F/ '{ n = $$NF; sub(/\.mk$$/, "", n); if (n == $$(NF-1) && n != "qt5") print n }' | sort | uniq)

# print all present targets
print-targets:
	@LC_ALL=C $(MAKE) -pRrq -f $(firstword $(MAKEFILE_LIST)) : 2>/dev/null | awk -v RS= -F: '/(^|\n)# Files(\n|$$)/,/(^|\n)# Finished Make data base/ {if ($$1 !~ "^[#.]") {print $$1}}' | sort | grep -E -v -e '^[^[:alnum:]]' -e '^$@$$'

# -----------------------------------------------------------------------------

-include config.local

# at least one of these is given by config.local or the command line
BOXSERIES ?=
BOXFAMILY ?=
BOXMODEL ?=

# fallback for the first start, i.e. without config.local
ifeq ($(BOXSERIES)$(BOXFAMILY)$(BOXMODEL),)
  BOXMODEL = hd51
endif

include make/environment-box.mk
include make/environment-linux.mk
include make/environment-build.mk
include make/environment-image.mk
include make/environment-update.mk

include make/environment-internal.mk
-include internal/internal.mk

include package/Makefile.in

include make/buildsystem-bootstrap.mk
include make/buildsystem-clean.mk
include make/buildsystem-helpers.mk
include make/buildsystem-prerequisites.mk
include make/buildsystem-toolcheck.mk
include make/buildsystem-update.mk
include make/flash-updates.mk
include make/flash-images.mk
include make/target-rootfs.mk
include make/host-tools.mk

# If SOURCE_DATE_EPOCH has not been set then use the last commit date.
# See: https://reproducible-builds.org/specs/source-date-epoch/
BS_VERSION_GIT_EPOCH := $(shell git log -1 --format=%at 2>/dev/null)
export SOURCE_DATE_EPOCH ?= $(BS_VERSION_GIT_EPOCH)

include $(sort $(wildcard package/*/*.mk))

# The <PKG>_DEPENDENCIES of a package are order-only prerequisites of its
# target, so make has made them before the package's recipe runs, in the
# same make; not those only for building (PKG_CACHE_BUILD_ONLY): PREPARE
# makes them when the package is built, and one from the cache needs none.
# Only packages whose target <pkg> or host-<pkg> is defined in
# package/<pkg>/*.mk or package/<group>/<pkg>/*.mk are covered.
# With BS_REBUILD_ON_MK_CHANGE, a package is also rebuilt if its makefile
# (version, options, hooks, ...) changed after the package's stamp in
# $(DEPS_DIR) or $(HOST_DEPS_DIR) was written; packages depending on it are
# not rebuilt.
BS_REBUILD_ON_MK_CHANGE ?= y
# value of $(1) if it is defined; no warning with --warn-undefined-variables
pkg-mk-dependencies = $(if $(filter-out $(origin $(1)),undefined),$($(1)))
PKG_MK_PREREQUISITES := $(shell grep -H -o -E '^(host-)?[a-z0-9][a-z0-9._+-]*:' package/*/*.mk package/*/*/*.mk 2>/dev/null | \
	awk -F: '{ n = split($$1, d, "/"); if ($$2 == d[n-1] || $$2 == "host-" d[n-1]) print $$2 "|" $$1 }')
$(foreach p,$(PKG_MK_PREREQUISITES),\
	$(eval PKG_MK_DEPENDENCIES_$(word 1,$(subst |, ,$(p))) := \
		$(filter-out $(PKG_CACHE_BUILD_ONLY),$(call pkg-mk-dependencies,$(call UPPERCASE,$(word 1,$(subst |, ,$(p))))_DEPENDENCIES)))\
	$(eval $(word 1,$(subst |, ,$(p))): $(if $(filter $(BS_REBUILD_ON_MK_CHANGE),y),$(word 2,$(subst |, ,$(p)))) | $$(PKG_MK_DEPENDENCIES_$(word 1,$(subst |, ,$(p))))))
# what of <PKG>_DEPENDENCIES (1) the recipe of the package still has to
# make: these are made before it already
pkg-recipe-dependencies = $(filter-out $(call pkg-mk-dependencies,PKG_MK_DEPENDENCIES_$(pkgname)),$(1))

include make/ni.mk

# for your local extensions, e.g. special plugins or similar ...
-include ./Makefile.local

# -----------------------------------------------------------------------------

.print-phony:
	@echo $(PHONY)

PHONY += local-files
PHONY += printenv help all everything print-targets
PHONY += .print-phony
.PHONY: $(PHONY)

endif
