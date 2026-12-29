################################################################################
#
# The cache of built packages
#
# A target package that is built is packed afterwards: as .ipk for the box
# (package/pkg-ipk.mk, IPK_MODE=package), and as build archive with all it
# put into TARGET_DIR and HOST_BOXMODEL_DIR, unstripped, for the buildsystem
# (support/scripts/pkg-cache.sh). The archive goes with a fingerprint of all
# the build depends on. When the package is to be built again (after
# 'make clean', say) and its fingerprint is the same, the archive is
# unpacked instead; else the package is built, and packed again.
#
# The fingerprint covers
#   - the files of the package's directory: makefile, patches, files (and
#     the makefiles of its group, package/<group>/*.mk)
#   - the box, config.local, the variables of the command line (as
#     NEUTRINO_INST_DIR, which neutrino-updates passes on), and BS_*,
#     BOXMODEL and DEBUG from the environment
#   - what of the buildsystem a package is built with: the flags, the
#     toolchain (crosstool-ng.mk, its files and patches, not crosstools.mk;
#     the ABI level of gcc and the C
#     library), the paths, the box, the default options of configure, cmake
#     and the others (PKG_CACHE_BUILD_VARIABLES, with their values), and the
#     scripts that install (PKG_CACHE_INFRA); not the makefiles of the
#     buildsystem (Makefile, make/, package/pkg-*.mk), which change for the
#     packing and the image too. After a change of the steps of building in
#     the infrastructure, build anew with BS_IPK_CACHE_RESTORE=n.
#   - the fingerprints of its dependencies (<PKG>_DEPENDENCIES), also of
#     host packages
#   - <PKG>_CACHE_INPUTS, what else its build depends on (the kernel from
#     git: the commit of its branch)
# Not covered are libraries configure finds in TARGET_DIR without them
# being dependencies.
#
# What it put into HOST_BOXMODEL_DIR comes from its list $(FILES_LIST_DIR)/<pkg>.host-list
# (TARGET_FILES_LIST in package/pkg-utils.mk).
#
# A package fetched by git from a branch (master) is fetched before its
# fingerprint is made, as the download does it (once per make on the command
# line); the commit the branch is at goes into it. A ni-git checkout in
# SOURCE_DIR is not fetched: its commit and the changes not committed go into
# it, as they are. One fetched by
# curl is fetched so too, and the checksum of the file goes into it. One
# fetched by hg or svn can change with each build: it has no fingerprint,
# and neither has what depends on it; such packages are always built. So are
# those with <PKG>_KEEP_BUILD_DIR = YES (others build with their build
# directory, as with python3) or <PKG>_CACHE = NO, but these have a
# fingerprint; <PKG>_CACHE = YES unpacks one that keeps its build directory
# all the same (the kernel: what builds with it builds it first, when it
# is not there).
#
# Packages that a package builds in a hook ($(MAKE) mdev in busybox) are
# noted, and made when it is unpacked.
#
# BS_IPK_CACHE_RESTORE=n builds a package also when the cache has it, and
# packs it again:
#   make zlib-clean zlib BS_IPK_CACHE_RESTORE=n
# Why a package was built: $(PKG_CACHE_WORK_DIR)/<pkg>.inputs is what its
# fingerprint was made of, or why it has none.
#
################################################################################

BS_IPK_CACHE_RESTORE ?= y

# the cache, per box, apart from the feed: build/<pkg>.tar.gz and the
# fingerprint it was built with, index/<pkg> (and content-image/ of pkg-ipk.mk)
PKG_CACHE_DIR = $(CACHE_DIR)/$(IPK_ABI)/$(BOXMODEL)
PKG_CACHE_ARCHIVE_DIR = $(PKG_CACHE_DIR)/build
PKG_CACHE_INDEX_DIR = $(PKG_CACHE_DIR)/index
pkg-cache-archive = $(PKG_CACHE_ARCHIVE_DIR)/$(1).tar.gz
pkg-cache-index = $(PKG_CACHE_INDEX_DIR)/$(1)

# what the fingerprints were made of (<pkg>.inputs) and the fingerprints of
# this make on the command line (<pkg>.fp), the packages built in hooks
# (<pkg>.nested), what was fetched in this make on the command line
# (<pkg>.done) and the locks for that (<pkg>.lock)
PKG_CACHE_WORK_DIR = $(BUILD_DIR)/.pkg-cache

# what goes into every fingerprint
PKG_CACHE_INFRA = \
	package/crosstool-ng/crosstool-ng.mk \
	package/crosstool-ng/files \
	package/crosstool-ng/patches \
	support/gnuconfig \
	support/scripts/pyinstaller.py \
	support/scripts/target-remove.sh \
	support/scripts/update-rc.d

# what of make/ and package/pkg-*.mk a package is built with, with the
# values they have; without PATH=... (TARGET_MAKE_ENV): each make puts
# HOST_DIR and the toolchain in front of it again, so it grows with the
# depth of the make, and it has the PATH of the shell
PKG_CACHE_BUILD_VARIABLES = \
	BOXTYPE BOXSERIES BOXFAMILY \
	GNU_TARGET_NAME TARGET_ARCH TARGET_CROSS \
	TARGET_CFLAGS TARGET_CPPFLAGS TARGET_CXXFLAGS TARGET_LDFLAGS \
	HOST_CFLAGS HOST_CPPFLAGS HOST_CXXFLAGS HOST_LDFLAGS \
	base_prefix base_bindir base_sbindir base_libdir base_includedir \
	base_datarootdir base_datadir prefix exec_prefix bindir sbindir \
	libexecdir datarootdir datadir sysconfdir sharedstatedir localstatedir \
	runstatedir includedir oldincludedir docdir infodir htmldir dvidir \
	pdfdir modulesdir \
	TARGET_CONFIGURE_ENVIRONMENT TARGET_CONFIGURE_ARGS TARGET_CONFIGURE_OPTS \
	HOST_CONFIGURE_OPTS TARGET_CMAKE_CONF_ENV TARGET_CMAKE_CONF_OPTS \
	TARGET_MAKE_ENV WAF_CONFIGURE_OPTS \
	TARGET_PKG_PYTHON_SETUPTOOLS_BUILD_OPTS \
	TARGET_PKG_PYTHON_SETUPTOOLS_INSTALL_OPTS

# variables that do not change what a package installs; BOXMODEL is the
# box line already, from the command line or from config.local alike; the
# kind of image (IMAGE_TYPE=2 for the nightlies, ...) changes the image,
# not its packages
PKG_CACHE_VARIABLES_IGNORE = BS_IPK_CACHE_RESTORE BS_JLEVEL BS_VERSION_GIT_EPOCH \
	VERBOSE IPK_% PKG_CACHE_% BOXMODEL \
	IMAGE_TYPE IMAGE_NEW IMAGE_SUMMARIZE PERSONALIZE

# -----------------------------------------------------------------------------

# a checksum of the files below the paths (relative to BASE_DIR, globs);
# none without paths (find would take the current directory, the whole tree)
pkg-cache-hash-files = $(if $(strip $(1)),$(shell cd $(BASE_DIR) && \
	find $(1) -type f -print0 2>/dev/null | LC_ALL=C sort -z | xargs -0 -r sha256sum | sha256sum | cut -c1-64),none)

# writes the inputs (2) of a fingerprint to $(PKG_CACHE_WORK_DIR)/<name>.inputs
# and gives their checksum
pkg-cache-write-hash = $(shell mkdir -p $(PKG_CACHE_WORK_DIR))$(eval PKG_CACHE_TMP := $(shell mktemp $(PKG_CACHE_WORK_DIR)/.inputs.XXXXXX))$(file >$(PKG_CACHE_TMP),$(2))$(shell sha256sum < $(PKG_CACHE_TMP) | cut -c1-64; \
	chmod $$(printf %o $$((0666 & ~0$$(umask)))) $(PKG_CACHE_TMP); mv -f $(PKG_CACHE_TMP) $(PKG_CACHE_WORK_DIR)/$(1).inputs || rm -f $(PKG_CACHE_TMP))

PKG_CACHE_ENVIRONMENT_VARIABLES = $(filter BS_% BOXMODEL DEBUG,$(.VARIABLES))
pkg-cache-variables = $(foreach v,$(sort $(filter-out $(PKG_CACHE_VARIABLES_IGNORE),$(.VARIABLES))),\
	$(if $(or $(filter $(origin $(v)),command line),\
		$(and $(filter $(firstword $(origin $(v))),environment),$(filter $(v),$(PKG_CACHE_ENVIRONMENT_VARIABLES)))),$(v)))

# TARGET_DIR as the link to it, root/<box> (make/environment-target.mk),
# which was TARGET_DIR before it moved into the build directory of the
# box: the fingerprints stay as they were
PKG_CACHE_TARGET_DIR = $(or $(TARGET_LINK),$(TARGET_DIR))

define pkg-cache-global-inputs
abi $(IPK_ABI)
box $(BOXMODEL)
infra $(call pkg-cache-hash-files,$(PKG_CACHE_INFRA))
$(subst $(sep)$(space),$(sep),$(foreach v,$(PKG_CACHE_BUILD_VARIABLES),$(v)=$(subst $(TARGET_DIR),$(PKG_CACHE_TARGET_DIR),$(strip $(filter-out PATH=%,$($(v)))))$(sep)))
config $(call pkg-cache-hash-files,$(wildcard config.local))
$(subst $(sep)$(space),$(sep),$(foreach v,$(strip $(pkg-cache-variables)),$(v)=$(value $(v))$(sep)))
endef

# the fingerprint of what all packages have in common, once per make
pkg-cache-global = $(if $(PKG_CACHE_GLOBAL_FP),,$(eval PKG_CACHE_GLOBAL_FP := $$(call pkg-cache-write-hash,.global,$$(pkg-cache-global-inputs))))$(PKG_CACHE_GLOBAL_FP)

# <name> without host-, and a variable of it: <NAME>_<var>, else the one of
# the target package (host-zlib: HOST_ZLIB_VERSION, else ZLIB_VERSION)
pkg-cache-parent = $(patsubst host-%,%,$(1))
pkg-cache-var = $(or $($(call UPPERCASE,$(1))_$(2)),$($(call UPPERCASE,$(call pkg-cache-parent,$(1)))_$(2)))

# the files of a package: its directory (and the makefiles of its group);
# a package without one, by the makefiles that have its target, also as one
# of several (e4hdultra-drivers \ in hd5x-drivers.mk)
pkg-cache-pkg-dir = $(or $(wildcard $(PACKAGE_DIR)/$(call pkg-cache-parent,$(1))),$(firstword $(wildcard $(PACKAGE_DIR)/*/$(call pkg-cache-parent,$(1)))))
pkg-cache-pkg-files = $(patsubst $(BASE_DIR)/%,%,$(if $(call pkg-cache-pkg-dir,$(1)),\
	$(call pkg-cache-pkg-dir,$(1)) \
	$(if $(filter-out $(dir $(call pkg-cache-pkg-dir,$(1))),$(PACKAGE_DIR)/),$(wildcard $(dir $(call pkg-cache-pkg-dir,$(1)))*.mk)),\
	$(shell grep -lE '^$(1)[[:space:]]*(:|\\$$)' $(PACKAGE_DIR)/*/*.mk $(PACKAGE_DIR)/*/*/*.mk </dev/null 2>/dev/null)))

# one make on the command line, for fetching each clone once
ifndef PKG_CACHE_RUN
  export PKG_CACHE_RUN := $(shell date +%s%N)
endif

# the clone of a package fetched by git
pkg-cache-git = $(filter $(call pkg-cache-var,$(1),SITE_METHOD),git ni-git)
pkg-cache-clone = $(if $(filter $(call pkg-cache-var,$(1),SITE_METHOD),ni-git),$(SOURCE_DIR),$(DL_DIR))/$(call pkg-cache-var,$(1),SOURCE)

# Fetching for a fingerprint happens while make reads a recipe, with the
# output left out: it must not wait for anyone. No prompt for credentials or
# a merge message, no terminal, and at most PKG_CACHE_FETCH_TIMEOUT seconds;
# what it could not fetch, the build fetches (DOWNLOAD) or the next make.
PKG_CACHE_FETCH_TIMEOUT = 300
PKG_CACHE_FETCH_ENV = export GIT_TERMINAL_PROMPT=0 GIT_ASKPASS=true SSH_ASKPASS=true \
	GIT_MERGE_AUTOEDIT=no GIT_EDITOR=true GIT_SSH_COMMAND="ssh -o BatchMode=yes"
pkg-cache-fetch-run = timeout $(PKG_CACHE_FETCH_TIMEOUT) setsid -w

# fetches the clone of a package from a branch in DL_DIR (git), as DOWNLOAD
# does, once per make on the command line; not for a commit or a tag the
# clone has, and not a checkout of ni-git in SOURCE_DIR: that is the
# developer's, and what it has goes into the fingerprint (make update-all
# fetches it)
pkg-cache-git-fetch = $(if $(filter $(call pkg-cache-var,$(1),SITE_METHOD),git),$(shell \
	version='$(call pkg-cache-var,$(1),VERSION)'; clone='$(call pkg-cache-clone,$(1))'; \
	if printf '%s\n' "$$version" | grep -qxE '[0-9a-f]{7,40}'; then exit 0; fi; \
	if [ -d "$$clone" ] && git -C "$$clone" rev-parse -q --verify "refs/tags/$$version^{commit}" >/dev/null 2>&1; then exit 0; fi; \
	mkdir -p $(PKG_CACHE_WORK_DIR); \
	$(PKG_CACHE_FETCH_ENV); \
	flock $(PKG_CACHE_WORK_DIR)/$(1).lock sh -c ' \
		[ "$$(cat $(PKG_CACHE_WORK_DIR)/$(1).done 2>/dev/null)" = "$(PKG_CACHE_RUN)" ] && exit 0; \
		echo "pkg-cache: fetching $(1) for its fingerprint" >&2; \
		$(pkg-cache-fetch-run) $(GET_GIT_SOURCE) $(call pkg-cache-var,$(1),SITE)/$(call pkg-cache-var,$(1),SOURCE) "$$0" \
			</dev/null >/dev/null 2>&1 || echo "pkg-cache: could not fetch $(1)" >&2; \
		echo $(PKG_CACHE_RUN) > $(PKG_CACHE_WORK_DIR)/$(1).done' "$$clone"))

# the commit a package fetched by git is built from; for ni-git with a
# checksum of the changes not committed, as EXTRACT copies them along
pkg-cache-git-state = $(strip $(call pkg-cache-git-fetch,$(1))$(shell \
	clone='$(call pkg-cache-clone,$(1))'; \
	[ -d "$$clone" ] || exit 0; \
	commit=$$(git -C "$$clone" rev-parse -q --verify '$(call pkg-cache-var,$(1),VERSION)^{commit}' 2>/dev/null) || exit 0; \
	echo $$commit; \
	$(if $(filter $(call pkg-cache-var,$(1),SITE_METHOD),ni-git),\
		cd "$$clone" && { git diff HEAD; git ls-files -o --exclude-standard -z | xargs -0 -r sha256sum; } 2>/dev/null | sha256sum | cut -c1-64)))

# A package fetched by curl (the latest cacert.pem, say) is fetched as
# DOWNLOAD does it, once per make on the command line; the checksum of the
# file goes into the fingerprint.
pkg-cache-curl-state = $(shell \
	mkdir -p $(PKG_CACHE_WORK_DIR); \
	flock $(PKG_CACHE_WORK_DIR)/$(1).lock sh -c ' \
		[ "$$(cat $(PKG_CACHE_WORK_DIR)/$(1).done 2>/dev/null)" = "$(PKG_CACHE_RUN)" ] && exit 0; \
		echo "pkg-cache: fetching $(1) for its fingerprint" >&2; \
		cd $(DL_DIR) && $(pkg-cache-fetch-run) curl --silent --location --remote-name --time-cond $(call pkg-cache-var,$(1),SOURCE) \
			--connect-timeout 30 $(call pkg-cache-var,$(1),SITE)/$(call pkg-cache-var,$(1),SOURCE) \
			</dev/null >/dev/null 2>&1 || echo "pkg-cache: could not fetch $(1)" >&2; \
		echo $(PKG_CACHE_RUN) > $(PKG_CACHE_WORK_DIR)/$(1).done'; \
	test -f $(DL_DIR)/$(call pkg-cache-var,$(1),SOURCE) && \
		sha256sum < $(DL_DIR)/$(call pkg-cache-var,$(1),SOURCE) | cut -c1-64)

# why a package can change with each build, or nothing
pkg-cache-volatile = $(strip \
	$(if $(filter $(call pkg-cache-var,$(1),SITE_METHOD),hg svn),\
		fetched by $(call pkg-cache-var,$(1),SITE_METHOD),\
	$(if $(filter $(call pkg-cache-var,$(1),SITE_METHOD),curl),\
		$(if $(call pkg-cache-curl-state,$(1)),,\
			no $(DL_DIR)/$(call pkg-cache-var,$(1),SOURCE)),\
	$(if $(call pkg-cache-git,$(1)),\
		$(if $(call pkg-cache-git-state,$(1)),,\
			no commit $(call pkg-cache-var,$(1),VERSION) in $(call pkg-cache-clone,$(1)))))))

# the packages it depends on; files as dependencies (sysconfdir: the files
# it installs, $(TARGET_sysconfdir)/fstab) come from its own makefile
pkg-cache-deps = $(sort $(filter-out /%,$($(call UPPERCASE,$(1))_DEPENDENCIES)))

define pkg-cache-inputs
package $(1)
version $(call pkg-cache-var,$(1),VERSION)
$(if $(call pkg-cache-git,$(1)),git $(call pkg-cache-git-state,$(1)))
$(if $(filter $(call pkg-cache-var,$(1),SITE_METHOD),curl),download $(call pkg-cache-curl-state,$(1)))
files $(call pkg-cache-hash-files,$(call pkg-cache-pkg-files,$(1)))
$(call pkg-cache-var,$(1),CACHE_INPUTS)
global $(pkg-cache-global)
$(foreach d,$(call pkg-cache-deps,$(1)),depends $(d) $(call pkg-cache-fp,$(d))$(sep))
endef

pkg-cache-fp-new = $(strip \
	$(if $(call pkg-cache-volatile,$(1)),\
		$(file >$(PKG_CACHE_WORK_DIR)/$(1).inputs,no fingerprint$(comma) always built: $(call pkg-cache-volatile,$(1)))volatile,\
	$(if $(filter $(foreach d,$(call pkg-cache-deps,$(1)),$(call pkg-cache-fp,$(d))),volatile),\
		$(file >$(PKG_CACHE_WORK_DIR)/$(1).inputs,no fingerprint$(comma) always built: depends on $(strip $(foreach d,$(call pkg-cache-deps,$(1)),$(if $(filter $(call pkg-cache-fp,$(d)),volatile),$(d)))))volatile,\
	$(call pkg-cache-write-hash,$(1),$(call pkg-cache-inputs,$(1))))))

# the fingerprint of a package made before in this make on the command line
# (PKG_CACHE_RUN), by another make below it: $(PKG_CACHE_WORK_DIR)/<pkg>.fp,
# '<run> <fingerprint>'
pkg-cache-fp-saved = $(eval PKG_CACHE_SAVED := $(file <$(PKG_CACHE_WORK_DIR)/$(1).fp))$(if $(and $(filter $(word 1,$(PKG_CACHE_SAVED)),$(PKG_CACHE_RUN)),$(word 2,$(PKG_CACHE_SAVED))),$(word 2,$(PKG_CACHE_SAVED)))

pkg-cache-fp-save = $(file >$(PKG_CACHE_WORK_DIR)/$(1).fp,$(PKG_CACHE_RUN) $(2))$(2)

# the fingerprint of a package, or volatile; once per make on the command
# line, for all makes below it (a package depending on itself counts as
# volatile)
pkg-cache-fp = $(if $(filter $(origin PKG_CACHE_FP_$(1)),undefined),$(shell mkdir -p $(PKG_CACHE_WORK_DIR))$(eval PKG_CACHE_FP_$(1) := volatile)$(eval PKG_CACHE_FP_$(1) := $$(or $$(call pkg-cache-fp-saved,$(1)),$$(call pkg-cache-fp-save,$(1),$$(call pkg-cache-fp-new,$(1))))))$(PKG_CACHE_FP_$(1))

# -----------------------------------------------------------------------------

# in the recipe of a target package: whether it goes into the cache, and
# whether the cache has it
pkg-cache-on = $(filter $(PKG_DESTINATION),TARGET)
pkg-cache-storable = $(and $(pkg-cache-on),$(filter-out $(call pkg-cache-fp,$(pkgname)),volatile))
pkg-cache-restorable = $(and $(pkg-cache-storable),$(filter $(BS_IPK_CACHE_RESTORE),y),\
	$(or $(filter $($(PKG)_CACHE),YES),$(filter-out $($(PKG)_KEEP_BUILD_DIR),YES)),\
	$(filter-out $($(PKG)_CACHE),NO))
pkg-cache-hit = $(and $(pkg-cache-restorable),$(shell \
	test "$$(cat $(call pkg-cache-index,$(pkgname)) 2>/dev/null)" = "$(call pkg-cache-fp,$(pkgname))" && \
	test -f $(call pkg-cache-archive,$(pkgname)) && echo y))

# Packages built in a hook: the package whose recipe runs a make passes its
# name on in the environment (PKG_CACHE_PARENT), so the make knows its
# caller (PKG_CACHE_CALLER); a package the caller asked for by name, but
# not as dependency, notes itself in $(PKG_CACHE_WORK_DIR)/<caller>.nested.
PKG_CACHE_CALLER := $(PKG_CACHE_PARENT)
PKG_CACHE_TARGETS := $(sort $(foreach mk,$(wildcard $(PACKAGE_DIR)/*/*.mk $(PACKAGE_DIR)/*/*/*.mk),$(notdir $(patsubst %/,%,$(dir $(mk))))))
$(foreach p,$(PKG_CACHE_TARGETS),$(eval $(p): export PKG_CACHE_PARENT = $(p)))

define PKG_CACHE_NOTE_NESTED
	$(if $(and $(pkg-cache-on),$(PKG_CACHE_CALLER),$(filter $(pkgname),$(MAKECMDGOALS)),\
		$(filter-out $(PKG_CACHE_CALLER),$(pkgname)),\
		$(if $(filter $(pkgname),$($(call UPPERCASE,$(PKG_CACHE_CALLER))_DEPENDENCIES)),,y)),\
		$(Q)mkdir -p $(PKG_CACHE_WORK_DIR); echo $(pkgname) >> $(PKG_CACHE_WORK_DIR)/$(PKG_CACHE_CALLER).nested)
endef

# in PREPARE: the packages it builds in hooks, from now on
define PKG_CACHE_BEFORE
	$(if $(pkg-cache-on),
	$(Q)rm -f $(PKG_CACHE_WORK_DIR)/$(pkgname).nested)
endef

# the .ipk; a package with nothing for the box (headers only, say) has none;
# one that cannot be packed (a file of another package, say) stops the
# build: the root filesystem is made of the .ipk, it would lack the package
define PKG_CACHE_IPK
	$(Q)if grep -vsE '$(subst $(space),|,$(strip $(IPK_FILES_EXCLUDE)))' $(FILES_LIST_DIR)/$(pkgname).target-list | grep -q .; then \
		$(MAKE) $(pkgname)-ipk-pack IPK_MODE=package IPK_FEED=n IPK_RECURSE=n \
			IPK_GROUP=$(if $(and $(filter $($(PKG)_IPK_GROUP),BOXTYPE),$(NI_OPKG_GROUP_BOXTYPE)),boxtype,$(if $(and $(filter $($(PKG)_IPK_GROUP),YES),$(NI_OPKG_GROUP)),y,n)) || \
		{ $(call WARNING,"$(pkgname) is not packed as .ipk; see above"); exit 1; }; \
	else \
		$(call MESSAGE,"$(pkgname) has nothing for the box$(comma) no .ipk"); \
	fi
endef

# The packages whose files it overwrote (<pkg>.target-overwrites of pkg-files.sh;
# what is not packed, as in REMOVE_DIR, aside) lost them: packed again
# without them, so no two .ipk have the same file (opkg refuses that).
# Each in the feed of its own group (ipk-goal-groups of pkg-ipk.mk).
define PKG_CACHE_IPK_OVERWRITTEN
	$(Q)if [ -f $(FILES_LIST_DIR)/$(pkgname).target-overwrites ]; then \
		for o in $$(while read -r f o; do \
				printf '%s\n' "$$f" | grep -qE '$(subst $(space),|,$(strip $(IPK_FILES_EXCLUDE)))' || echo "$$o"; \
			done < $(FILES_LIST_DIR)/$(pkgname).target-overwrites | sort -u); do \
			test -f $(FILES_LIST_DIR)/$$o.target-list || continue; \
			$(call MESSAGE,"$(pkgname) took files of $$o: packing $$o again"); \
			env -u IPK_GROUP $(MAKE) $$o-ipk-pack IPK_MODE=package IPK_FEED=n IPK_RECURSE=n || \
				{ $(call WARNING,"$$o is not packed as .ipk; see above"); exit 1; }; \
		done; \
	fi
endef

# in FOLLOWUP: the .ipk, and the build archive; the package is built, so a
# failure of the archive (a full disk, say) is only a warning
define PKG_CACHE_STORE
	$(if $(pkg-cache-on),
	$(call PKG_CACHE_IPK)
	$(call PKG_CACHE_IPK_OVERWRITTEN)
	$(if $(pkg-cache-storable),
	$(Q)$(SUPPORT_DIR)/scripts/pkg-cache.sh store $(pkgname) $(call pkg-cache-fp,$(pkgname)) \
		$(call pkg-cache-archive,$(pkgname)) $(call pkg-cache-index,$(pkgname)) \
		$(TARGET_DIR) $(HOST_BOXMODEL_DIR) $(FILES_LIST_DIR) \
		$(PKG_CACHE_WORK_DIR)/$(pkgname).nested || \
		$(call WARNING,"$(pkgname) is not put into the cache; see above")))
endef

# Dependencies only for building, made in BUILD_DIR and not installed (the
# headers and the source of the kernel): not made for a package unpacked
# from the cache. Their fingerprint is that of the kernel (kernel.mk).
PKG_CACHE_BUILD_ONLY = kernel-headers kernel-tarball

# instead of PREPARE ... FOLLOWUP, when the cache has the package
define PKG_CACHE_RESTORE # (control-flag(s))
	$(eval $(pkg-check-variables))
	$(call STARTUP)
	$(if $(call pkg-recipe-dependencies,$(filter-out $(PKG_CACHE_BUILD_ONLY),$($(PKG)_DEPENDENCIES))),
	@$(call MESSAGE,"Resolving dependencies for $(pkgname)")
	+$(MAKE) $(call pkg-recipe-dependencies,$(filter-out $(PKG_CACHE_BUILD_ONLY),$($(PKG)_DEPENDENCIES))))
	@$(call MESSAGE,"Restoring $(pkgname) from the cache")
	$(Q)$(SUPPORT_DIR)/scripts/pkg-cache.sh restore $(pkgname) $(call pkg-cache-archive,$(pkgname)) \
		$(TARGET_DIR) $(HOST_BOXMODEL_DIR) $(FILES_LIST_DIR)
	$(call TARGET_FILES_LIST,restored)
	$(Q)nested=$$($(SUPPORT_DIR)/scripts/pkg-cache.sh nested $(call pkg-cache-archive,$(pkgname))); \
		if [ -n "$$nested" ]; then $(MAKE) $$nested || exit 1; fi
	$(if $(wildcard $(CACHE_DIR)/$(IPK_ABI)/*/content-image/$(pkgname)),,$(call PKG_CACHE_IPK))
	$(call PKG_CACHE_IPK_OVERWRITTEN)
	$(call PKG_CACHE_NOTE_NESTED)
	$(Q)$(if $(filter $(1),$(PKG_NO_TOUCH)),,$(call TOUCH))
	$(Q)$(call ENDUP)
endef
