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

define HOST_PERL_BUILD_CMDS_DEFAULT
	$(CD) $(PKG_BUILD_DIR); \
		if $(PERL_USE_MB); then \
			$(PERL_RUN) Build $($(PKG)_BUILD_OPTS) build; \
		else \
			$(MAKE1) $($(PKG)_BUILD_OPTS) pure_all; \
		fi
endef

define HOST_PERL_INSTALL_CMDS_DEFAULT
	$(CD) $(PKG_BUILD_DIR); \
		if $(PERL_USE_MB); then \
			$(PERL_RUN) Build $($(PKG)_INSTALL_OPTS) install; \
		else \
			$(MAKE1) $($(PKG)_INSTALL_OPTS) pure_install; \
		fi
endef

# -----------------------------------------------------------------------------

define host-perl-package
	$(eval PKG_MODE = $(pkg-mode))
	$(call PREPARE,$(1))
	$(if $(filter $(1),$(PKG_NO_CONFIGURE)),,$(call HOST_MAKE_CONFIGURE))
	$(if $(filter $(1),$(PKG_NO_BUILD)),,$(call HOST_MAKE_BUILD))
	$(if $(filter $(1),$(PKG_NO_INSTALL)),,$(call HOST_MAKE_INSTALL))
	$(call FOLLOWUP,$(1))
endef
