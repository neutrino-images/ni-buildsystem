#
# makefile for basic prerequisites
#
# -----------------------------------------------------------------------------

init: preqs crosstool bootstrap

# -----------------------------------------------------------------------------

preqs: download ni-sources $(if $(filter-out $(BS_PACKAGE_NEUTRINO_FLAVOUR),ni),flavour-sources) install-git-hooks checkout-branches

$(CCACHE):
	@$(call draw_line);
	@echo "ccache package on host missing."
	@$(call draw_line);
	@false

download:
	@$(call draw_line);
	@echo "Download directory missing."
	@echo
	@echo "You need to make a directory named 'download' by executing 'mkdir download' or create a symlink to the directory where you keep your sources, e.g. by typing 'ln -s /path/to/my/Archive download'."
	@$(call draw_line);
	@false

# -----------------------------------------------------------------------------

$(SOURCE_DIR):
	$(INSTALL) -d $(@)

$(GENERIC_PC):
	git clone $(NI_GITHUB)/$(NI_BUILDSYSTEM_GENERIC_PC).git $(GENERIC_PC)

$(SOURCE_DIR)/$(NI_NEUTRINO): | $(SOURCE_DIR)
	$(CD) $(SOURCE_DIR); \
		git clone $(NI_GITHUB)/$(@F).git
ifeq ($(NI_ADMIN),true)
	$(CD) $(@); \
		git remote add --no-tags tango  $(GITHUB)/tangocash/tc-neutrino.git; \
		git remote add --no-tags tuxbox $(GITHUB)/tuxbox-neutrino/neutrino.git; \
		git remote add --no-tags ddt    $(GITHUB)/duckbox-developers/neutrino-ddt.git; \
		git fetch --all
endif

$(SOURCE_DIR)/$(NI_LIBSTB_HAL): | $(SOURCE_DIR)
	$(CD) $(SOURCE_DIR); \
		git clone $(NI_GITHUB)/$(@F).git
ifeq ($(NI_ADMIN),true)
	$(CD) $(@); \
		git remote add --no-tags tango  $(GITHUB)/tangocash/tc-libstb-hal.git; \
		git remote add --no-tags tuxbox $(GITHUB)/tuxbox-neutrino/libstb-hal.git; \
		git remote add --no-tags ddt    $(GITHUB)/duckbox-developers/libstb-hal-ddt.git; \
		git fetch --all
endif

# for BS_PACKAGE_NEUTRINO_FLAVOUR = tc
$(SOURCE_DIR)/$(TC_NEUTRINO) \
$(SOURCE_DIR)/$(TC_LIBSTB_HAL): | $(SOURCE_DIR)
	$(CD) $(SOURCE_DIR); \
		git clone $(TC_GITHUB)/$(@F).git

# for BS_PACKAGE_NEUTRINO_FLAVOUR = tuxbox
$(SOURCE_DIR)/$(TUXBOX_NEUTRINO): | $(SOURCE_DIR)
	$(CD) $(SOURCE_DIR); \
		git clone $(TUXBOX_GITHUB)/$(TUXBOX_NEUTRINO_REPO).git $(@F)

$(SOURCE_DIR)/$(TUXBOX_LIBSTB_HAL): | $(SOURCE_DIR)
	$(CD) $(SOURCE_DIR); \
		git clone $(TUXBOX_GITHUB)/$(TUXBOX_LIBSTB_HAL_REPO).git $(@F)

ifeq ($(HAS_LIBCOOLSTREAM),yes)
$(SOURCE_DIR)/$(NI_LIBCOOLSTREAM): | $(SOURCE_DIR)
	$(CD) $(SOURCE_DIR); \
		git clone $(NI_GITHUB_WITH_TOKEN)/$(@F).git
endif

# upstream for rebase
$(SOURCE_DIR)/$(NI_FFMPEG): | $(SOURCE_DIR)
	$(CD) $(SOURCE_DIR); \
		git clone $(NI_GITHUB)/$(@F).git
ifeq ($(NI_ADMIN),true)
	$(CD) $(@); \
		git remote add upstream $(GITHUB)/ffmpeg/ffmpeg.git; \
		git fetch --all
endif

# upstream for rebase
# torvalds for cherry-picking
$(SOURCE_DIR)/$(NI_LINUX_KERNEL): | $(SOURCE_DIR)
	$(CD) $(SOURCE_DIR); \
		git clone $(NI_GITHUB)/$(@F).git
ifeq ($(NI_ADMIN),true)
	$(CD) $(@); \
		git remote add upstream https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux-stable.git; \
		git remote add torvalds https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git; \
		git fetch --all
endif

# upstream for rebase
$(SOURCE_DIR)/$(NI_OFGWRITE): | $(SOURCE_DIR)
	$(CD) $(SOURCE_DIR); \
		git clone $(NI_GITHUB)/$(@F).git
ifeq ($(NI_ADMIN),true)
	$(CD) $(@); \
		git remote add upstream $(GITHUB)/oe-alliance/ofgwrite.git; \
		git fetch --all
endif

# upstream for rebase
$(SOURCE_DIR)/$(NI_RTMPDUMP): | $(SOURCE_DIR)
	$(CD) $(SOURCE_DIR); \
		git clone $(NI_GITHUB)/$(@F).git
ifeq ($(NI_ADMIN),true)
	$(CD) $(@); \
		git remote add upstream https://git.ffmpeg.org/rtmpdump; \
		git fetch --all
endif

$(SOURCE_DIR)/$(NI_DRIVERS_BIN) \
$(SOURCE_DIR)/$(NI_LOGO_STUFF) \
$(SOURCE_DIR)/$(NI_NEUTRINO_MEDIATHEK_BACKEND) \
$(SOURCE_DIR)/$(NI_NEUTRINO_PLUGINS) \
$(SOURCE_DIR)/$(NI_OPENTHREADS) \
$(SOURCE_DIR)/$(NI_STREAMRIPPER): | $(SOURCE_DIR)
	$(CD) $(SOURCE_DIR); \
		git clone $(NI_GITHUB)/$(@F).git

ni-sources: $(SOURCE_DIR) $(SOURCE_DIR_GIT) \
	$(GENERIC_PC) \
	$(SOURCE_DIR)/$(NI_DRIVERS_BIN) \
	$(SOURCE_DIR)/$(NI_FFMPEG) \
	$(if $(filter $(HAS_LIBCOOLSTREAM),yes),$(SOURCE_DIR)/$(NI_LIBCOOLSTREAM)) \
	$(SOURCE_DIR)/$(NI_LIBSTB_HAL) \
	$(SOURCE_DIR)/$(NI_LINUX_KERNEL) \
	$(SOURCE_DIR)/$(NI_LOGO_STUFF) \
	$(SOURCE_DIR)/$(NI_NEUTRINO) \
	$(SOURCE_DIR)/$(NI_NEUTRINO_MEDIATHEK_BACKEND) \
	$(SOURCE_DIR)/$(NI_NEUTRINO_PLUGINS) \
	$(SOURCE_DIR)/$(NI_OFGWRITE) \
	$(SOURCE_DIR)/$(NI_OPENTHREADS) \
	$(SOURCE_DIR)/$(NI_RTMPDUMP) \
	$(SOURCE_DIR)/$(NI_STREAMRIPPER)

# the libstb-hal and neutrino of BS_PACKAGE_NEUTRINO_FLAVOUR
flavour-sources: \
	$(SOURCE_DIR)/$(LIBSTB_HAL_FLAVOUR) \
	$(SOURCE_DIR)/$(NEUTRINO_FLAVOUR)

install-git-hooks:
ifeq ($(NI_ADMIN),true)
	@if ! diff -q support/git-hooks/ni-buildsystem-pre-push .git/hooks/pre-push; then \
		$(INSTALL_EXEC) support/git-hooks/ni-buildsystem-pre-push .git/hooks/pre-push; \
	fi
	@if ! diff -q support/git-hooks/ni-libstb-hal-pre-push $(SOURCE_DIR)/$(NI_LIBSTB_HAL)/.git/hooks/pre-push; then \
		$(INSTALL_EXEC) support/git-hooks/$(NI_LIBSTB_HAL)-pre-push $(SOURCE_DIR)/$(NI_LIBSTB_HAL)/.git/hooks/pre-push; \
	fi
	@if ! diff -q support/git-hooks/ni-neutrino-pre-push $(SOURCE_DIR)/$(NI_NEUTRINO)/.git/hooks/pre-push; then \
		$(INSTALL_EXEC) support/git-hooks/$(NI_NEUTRINO)-pre-push $(SOURCE_DIR)/$(NI_NEUTRINO)/.git/hooks/pre-push; \
	fi
	@if ! diff -q support/git-hooks/ni-neutrino-plugins-pre-push $(SOURCE_DIR)/$(NI_NEUTRINO_PLUGINS)/.git/hooks/pre-push; then \
		$(INSTALL_EXEC) support/git-hooks/$(NI_NEUTRINO_PLUGINS)-pre-push $(SOURCE_DIR)/$(NI_NEUTRINO_PLUGINS)/.git/hooks/pre-push; \
	fi
	# this repo versions its hook itself in .git-hooks
	$(CD) $(SOURCE_DIR)/$(NI_NEUTRINO_MEDIATHEK_BACKEND); \
		git config core.hooksPath .git-hooks
endif

# with BS_PACKAGE_NEUTRINO_FLAVOUR changed, its neutrino and libstb-hal may not
# be cloned yet; make clean comes here before anything else would clone them
checkout-branches: | $(if $(filter-out $(BS_PACKAGE_NEUTRINO_FLAVOUR),ni),flavour-sources)
ifneq ($(KERNEL_BRANCH),$(empty))
	$(CD) $(SOURCE_DIR)/$(NI_LINUX_KERNEL); git checkout $(KERNEL_BRANCH)
endif
ifneq ($(BS_PACKAGE_FFMPEG2_BRANCH),$(empty))
	$(CD) $(SOURCE_DIR)/$(NI_FFMPEG); git checkout $(BS_PACKAGE_FFMPEG2_BRANCH)
endif
	$(CD) $(SOURCE_DIR)/$(LIBSTB_HAL_FLAVOUR); git checkout $(BS_PACKAGE_LIBSTB_HAL_BRANCH)
	$(CD) $(SOURCE_DIR)/$(NEUTRINO_FLAVOUR); git checkout $(BS_PACKAGE_NEUTRINO_BRANCH)

# -----------------------------------------------------------------------------

PHONY += init
PHONY += preqs
PHONY += ni-sources
PHONY += flavour-sources
