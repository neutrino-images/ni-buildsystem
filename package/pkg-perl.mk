################################################################################
#
# Perl package infrastructure - HOST only
#
################################################################################

# Clear PERL5LIB so only modules of host-perl are used
PERL_RUN = PERL5LIB= PERL_USE_UNSAFE_INC=1 $(HOST_PERL_BINARY)

# Use Module::Build (Build.PL) if available, unless $(PKG)_PREFER_INSTALLER
# is set to EUMM; otherwise use ExtUtils::MakeMaker (Makefile.PL).
PERL_USE_MB = [ -f Build.PL ] && [ "$($(PKG)_PREFER_INSTALLER)" != "EUMM" ]

# -----------------------------------------------------------------------------

define HOST_PERL_CONFIGURE_CMDS_DEFAULT
	$(CD) $(PKG_BUILD_DIR); \
		if $(PERL_USE_MB); then \
			$($(PKG)_CONF_ENV) \
			PERL_MM_USE_DEFAULT=1 \
			$(PERL_RUN) Build.PL \
				$($(PKG)_CONF_OPTS); \
		else \
			$($(PKG)_CONF_ENV) \
			PERL_MM_USE_DEFAULT=1 \
			PERL_AUTOINSTALL=--skipdeps \
			$(PERL_RUN) Makefile.PL \
				$($(PKG)_CONF_OPTS); \
		fi
endef

define HOST_PERL_CONFIGURE
	@$(call MESSAGE,"Configuring $(pkgname)")
	$(foreach hook,$($(PKG)_PRE_CONFIGURE_HOOKS),$(call $(hook))$(sep))
	$(Q)$(call $(PKG)_CONFIGURE_CMDS)
	$(foreach hook,$($(PKG)_POST_CONFIGURE_HOOKS),$(call $(hook))$(sep))
endef

define HOST_PERL_BUILD_CMDS_DEFAULT
	$(CD) $(PKG_BUILD_DIR); \
		if $(PERL_USE_MB); then \
			$(PERL_RUN) Build $($(PKG)_BUILD_OPTS) build; \
		else \
			$(MAKE1) $($(PKG)_BUILD_OPTS) pure_all; \
		fi
endef

define HOST_PERL_BUILD
	@$(call MESSAGE,"Building $(pkgname)")
	$(foreach hook,$($(PKG)_PRE_BUILD_HOOKS),$(call $(hook))$(sep))
	$(Q)$(call $(PKG)_BUILD_CMDS)
	$(foreach hook,$($(PKG)_POST_BUILD_HOOKS),$(call $(hook))$(sep))
endef

define HOST_PERL_INSTALL_CMDS_DEFAULT
	$(CD) $(PKG_BUILD_DIR); \
		if $(PERL_USE_MB); then \
			$(PERL_RUN) Build $($(PKG)_INSTALL_OPTS) install; \
		else \
			$(MAKE1) $($(PKG)_INSTALL_OPTS) pure_install; \
		fi
endef

define HOST_PERL_INSTALL
	@$(call MESSAGE,"Installing $(pkgname)")
	$(foreach hook,$($(PKG)_PRE_INSTALL_HOOKS),$(call $(hook))$(sep))
	$(Q)$(call $(PKG)_INSTALL_CMDS)
	$(foreach hook,$($(PKG)_POST_INSTALL_HOOKS),$(call $(hook))$(sep))
endef

# -----------------------------------------------------------------------------

define host-perl-package
	$(eval PKG_MODE = $(pkg-mode))
	$(call PREPARE,$(1))
	$(if $(filter $(1),$(PKG_NO_CONFIGURE)),,$(call HOST_PERL_CONFIGURE))
	$(if $(filter $(1),$(PKG_NO_BUILD)),,$(call HOST_PERL_BUILD))
	$(if $(filter $(1),$(PKG_NO_INSTALL)),,$(call HOST_PERL_INSTALL))
	$(call FOLLOWUP,$(1))
endef
