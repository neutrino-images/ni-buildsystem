################################################################################
#
# unifdef
#
################################################################################

UNIFDEF_VERSION = 2.12
UNIFDEF_DIR = unifdef-$(UNIFDEF_VERSION)
UNIFDEF_SOURCE = unifdef-$(UNIFDEF_VERSION).tar.gz
UNIFDEF_SITE = https://dotat.at/prog/unifdef

# -----------------------------------------------------------------------------

# WebKit (wpewebkit) strips its generated headers with it
define HOST_UNIFDEF_BUILD_CMDS
	$(HOST_MAKE_ENV) $(MAKE) -C $(PKG_BUILD_DIR) CC="$(HOSTCC)" unifdef
endef

define HOST_UNIFDEF_INSTALL_CMDS
	$(INSTALL_EXEC) -D $(PKG_BUILD_DIR)/unifdef $(HOST_DIR)/bin/unifdef
endef

host-unifdef: | $(HOST_DIR)
	$(call host-generic-package)
