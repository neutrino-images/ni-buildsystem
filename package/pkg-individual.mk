################################################################################
#
# Individual package infrastructure
#
################################################################################

define INDIVIDUAL_HOOKS
	@$(call MESSAGE,"Individual build and/or install $(pkgname)")
	$(foreach hook,$($(PKG)_INDIVIDUAL_HOOKS),$(call $(hook))$(sep))
endef

# -----------------------------------------------------------------------------

define individual-package
	$(eval PKG_MODE = $(pkg-mode))
	$(if $(pkg-cache-hit),$(call PKG_CACHE_RESTORE,$(1)),
	$(call PREPARE,$(1))
	$(if $($(PKG)_INDIVIDUAL_HOOKS),$(call INDIVIDUAL_HOOKS))
	$(call FOLLOWUP,$(1)))
endef

# -----------------------------------------------------------------------------

define host-individual-package
	$(eval PKG_MODE = $(pkg-mode))
	$(call PREPARE,$(1))
	$(if $($(PKG)_INDIVIDUAL_HOOKS),$(call INDIVIDUAL_HOOKS))
	$(call FOLLOWUP,$(1))
endef
