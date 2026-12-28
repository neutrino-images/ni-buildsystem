################################################################################
#
# QMake package infrastructure - TARGET only
#
################################################################################

# the Qt base module every other qmake package depends on, and the qmake
# it installed (QT5_QMAKE, see package/qt5/qt5.mk)
QMAKE_QT_BASE = qt5base
QMAKE_BINARY = $(QT5_QMAKE)

# Qt snapshots from git are not release tarballs: the forwarding headers are
# not generated yet, configure/qmake runs syncqt.pl only for a source dir
# with a .git; the branches still say <major>.x in MODULE_VERSION.
# Enabled with <PKG>_SYNC_QT_HEADERS = YES.
define QT_HEADERS_SYNC_HOOK
	$(SED) '/^MODULE_VERSION/s/$(subst .,\.,$(QT5_VERSION_MAJOR))\.[0-9]*/$(QT5_VERSION)/' \
		$(PKG_BUILD_DIR)/.qmake.conf
	touch $(PKG_BUILD_DIR)/.git
endef

# -----------------------------------------------------------------------------

define QMAKE_CONFIGURE_CMDS_DEFAULT
	$(CD) $(PKG_BUILD_DIR); \
		$(TARGET_MAKE_ENV) $($(PKG)_CONF_ENV) \
		$(QMAKE_BINARY) $($(PKG)_CONF_OPTS)
endef

define QMAKE_CONFIGURE
	@$(call MESSAGE,"Configuring $(pkgname)")
	$(foreach hook,$($(PKG)_PRE_CONFIGURE_HOOKS),$(call $(hook))$(sep))
	$(Q)$(call $(PKG)_CONFIGURE_CMDS)
	$(foreach hook,$($(PKG)_POST_CONFIGURE_HOOKS),$(call $(hook))$(sep))
endef

define QMAKE_BUILD_CMDS_DEFAULT
	$(CD) $(PKG_BUILD_DIR); \
		$(TARGET_MAKE_ENV) $($(PKG)_MAKE_ENV) \
		$($(PKG)_MAKE) $($(PKG)_MAKE_ARGS) \
			$($(PKG)_MAKE_OPTS)
endef

define QMAKE_BUILD
	@$(call MESSAGE,"Building $(pkgname)")
	$(foreach hook,$($(PKG)_PRE_BUILD_HOOKS),$(call $(hook))$(sep))
	$(Q)$(call $(PKG)_BUILD_CMDS)
	$(foreach hook,$($(PKG)_POST_BUILD_HOOKS),$(call $(hook))$(sep))
endef

# no DESTDIR: the install paths of the qmake Makefiles already carry the
# sysroot, and DESTDIR is the output directory of the build in them
define QMAKE_INSTALL_CMDS_DEFAULT
	$(CD) $(PKG_BUILD_DIR); \
		$(TARGET_MAKE_ENV) $($(PKG)_MAKE_INSTALL_ENV) \
		$($(PKG)_MAKE_INSTALL) $($(PKG)_MAKE_INSTALL_ARGS) \
			$($(PKG)_MAKE_INSTALL_OPTS)
endef

define QMAKE_INSTALL
	@$(call MESSAGE,"Installing $(pkgname)")
	$(foreach hook,$($(PKG)_PRE_INSTALL_HOOKS),$(call $(hook))$(sep))
	$(Q)$(call $(PKG)_INSTALL_CMDS)
	$(foreach hook,$($(PKG)_POST_INSTALL_HOOKS),$(call $(hook))$(sep))
endef

# -----------------------------------------------------------------------------

define qmake-package
	$(eval PKG_MODE = $(pkg-mode))
	$(if $(pkg-cache-hit),$(call PKG_CACHE_RESTORE,$(1)),
	$(call PREPARE,$(1))
	$(if $(filter $(1),$(PKG_NO_CONFIGURE)),,$(call QMAKE_CONFIGURE))
	$(if $(filter $(1),$(PKG_NO_BUILD)),,$(call QMAKE_BUILD))
	$(if $(filter $(1),$(PKG_NO_INSTALL)),,$(call QMAKE_INSTALL))
	$(call FOLLOWUP,$(1)))
endef
