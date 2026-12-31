################################################################################
#
# neutrino-plugins
#
################################################################################

NEUTRINO_PLUGINS_VERSION = master
NEUTRINO_PLUGINS_DIR = $(NI_NEUTRINO_PLUGINS)
NEUTRINO_PLUGINS_SOURCE = $(NI_NEUTRINO_PLUGINS)
NEUTRINO_PLUGINS_SITE = https://github.com/neutrino-images
NEUTRINO_PLUGINS_SITE_METHOD = ni-git

NEUTRINO_PLUGINS_DEPENDENCIES = ffmpeg libcurl libpng libjpeg-turbo giflib \
	freetype lua-curl lua-feedparser luaexpat luajson luaposix

NEUTRINO_PLUGINS_SRC_DIR = $(SOURCE_DIR)/$(NEUTRINO_PLUGINS_DIR)
NEUTRINO_PLUGINS_OBJ_DIR = $(BUILD_DIR)/$(NEUTRINO_PLUGINS_DIR)-obj

NEUTRINO_PLUGINS_MISSING = $(wildcard $(NEUTRINO_PLUGINS_SRC_DIR)/missing)
NEUTRINO_PLUGINS_CONFIG_STATUS = $(wildcard $(NEUTRINO_PLUGINS_OBJ_DIR)/config.status)

NEUTRINO_PLUGINS_CONF_ENV = \
	$(TARGET_CONFIGURE_ENV)

NEUTRINO_PLUGINS_CONF_OPTS = \
	--build=$(GNU_HOST_NAME) \
	--host=$(GNU_TARGET_NAME) \
	--target=$(GNU_TARGET_NAME) \
	--prefix=$(prefix) \
	--sysconfdir=$(sysconfdir) \
	$(if $(findstring 1,$(KBUILD_VERBOSE)),--disable-silent-rules,--enable-silent-rules) \
	--enable-maintainer-mode \
	\
	--with-lua-libdir=$(libdir)/lua/$(LUA_ABIVERSION) \
	--with-lua-datadir=$(datadir)/lua/$(LUA_ABIVERSION) \
	\
	--with-neutrino-source=$(SOURCE_DIR)/$(NEUTRINO_FLAVOUR) \
	--with-neutrino-build=$(NEUTRINO_BUILD_DIR) \
	\
	--with-target=cdk \
	--with-targetprefix=$(prefix) \
	--with-boxtype=$(BOXTYPE)

ifeq ($(BOXSERIES),$(filter $(BOXSERIES),hd1 hd2))
  NEUTRINO_PLUGINS_CONF_OPTS += --with-boxmodel=$(BOXSERIES)
else
  NEUTRINO_PLUGINS_CONF_OPTS += --with-boxmodel=$(BOXMODEL)
endif

NEUTRINO_PLUGINS_CONF_OPTS += \
	--disable-ard_mediathek \
	--disable-filmon \
	--disable-logoupdater \
	--disable-logoview \
	--disable-mountpointmanagement \
	--disable-plutotv \
	--disable-rakutentv \
	--disable-stbup

# dropbox_uploader is a bash script; not where the image has no bash, and
# where it has, bash first, so the .ipk depends on it
NEUTRINO_PLUGINS_DEPENDENCIES += $(filter $(IMAGE_PACKAGES),bash)
NEUTRINO_PLUGINS_CONF_OPTS += $(if $(filter $(IMAGE_PACKAGES),bash),,--disable-dropbox_uploader)

ifeq ($(BOXTYPE),coolstream)
  ifeq ($(BOXSERIES),hd1)
    NEUTRINO_PLUGINS_CONF_OPTS += \
	--disable-dailyme \
	--disable-spiegel_tv_doc \
	--disable-sysinfo \
	--disable-tierwelt
  endif
  NEUTRINO_PLUGINS_CONF_OPTS += \
	--disable-showiframe \
	--disable-stb_startup \
	--disable-imgbackup \
	--disable-replay-lua \
	--disable-rcu_switcher
endif

define NEUTRINO_PLUGINS_AUTOGEN_SH
	$(INSTALL) -d $(NEUTRINO_PLUGINS_OBJ_DIR)
	$(CD) $(NEUTRINO_PLUGINS_OBJ_DIR); \
		$(NEUTRINO_PLUGINS_SRC_DIR)/autogen.sh
endef
NEUTRINO_PLUGINS_PRE_CONFIGURE_HOOKS += NEUTRINO_PLUGINS_AUTOGEN_SH

define NEUTRINO_PLUGINS_CONFIGURE_CMDS
	$(CD) $(NEUTRINO_PLUGINS_OBJ_DIR); \
		$($(PKG)_CONF_ENV) \
		$(NEUTRINO_PLUGINS_SRC_DIR)/configure \
			$($(PKG)_CONF_OPTS)
endef

define NEUTRINO_PLUGINS_BUILD_CMDS
	$(MAKE) -C $(NEUTRINO_PLUGINS_OBJ_DIR)
endef

define NEUTRINO_PLUGINS_INSTALL_CMDS
	$(MAKE) -C $(NEUTRINO_PLUGINS_OBJ_DIR) install DESTDIR=$(TARGET_DIR)
endef

NEUTRINO_PLUGINS_INIT_SCRIPTS_DEFAULTS =
NEUTRINO_PLUGINS_INIT_SCRIPTS_DEFAULTS += emmrd
NEUTRINO_PLUGINS_INIT_SCRIPTS_DEFAULTS += fritzcallmonitor
NEUTRINO_PLUGINS_INIT_SCRIPTS_DEFAULTS += openvpn
NEUTRINO_PLUGINS_INIT_SCRIPTS_DEFAULTS += plugins-hide
NEUTRINO_PLUGINS_INIT_SCRIPTS_DEFAULTS += rcu_switcher
#NEUTRINO_PLUGINS_INIT_SCRIPTS_DEFAULTS += stbup
NEUTRINO_PLUGINS_INIT_SCRIPTS_DEFAULTS += tuxcald
NEUTRINO_PLUGINS_INIT_SCRIPTS_DEFAULTS += tuxmaild

NEUTRINO_PLUGINS_INIT_SCRIPTS  = $(NEUTRINO_PLUGINS_INIT_SCRIPTS_DEFAULTS)
NEUTRINO_PLUGINS_INIT_SCRIPTS += initfb
NEUTRINO_PLUGINS_INIT_SCRIPTS += turnoff_power

define NEUTRINO_PLUGINS_RUNLEVEL_LINKS_INSTALL
	for script in $(NEUTRINO_PLUGINS_INIT_SCRIPTS_DEFAULTS); do \
		if [ -x $(TARGET_sysconfdir)/init.d/$$script ]; then \
			$(UPDATE-RC.D) $$script defaults 80 20; \
		fi; \
	done
	if [ -x $(TARGET_sysconfdir)/init.d/initfb ]; then \
		$(UPDATE-RC.D) initfb start 06 S .; \
	fi
	if [ -x $(TARGET_sysconfdir)/init.d/turnoff_power ]; then \
		$(UPDATE-RC.D) turnoff_power start 99 0 .; \
	fi
endef
NEUTRINO_PLUGINS_POST_INSTALL_HOOKS += NEUTRINO_PLUGINS_RUNLEVEL_LINKS_INSTALL

define NEUTRINO_PLUGINS_RUNLEVEL_LINKS_UNINSTALL
	for script in $(NEUTRINO_PLUGINS_INIT_SCRIPTS); do \
		if [ -x $(TARGET_DIR)/etc/init.d/$$script ]; then \
			$(REMOVE-RC.D) $$script remove; \
		fi; \
	done
endef
NEUTRINO_PLUGINS_PRE_UNINSTALL_HOOKS += NEUTRINO_PLUGINS_RUNLEVEL_LINKS_UNINSTALL

neutrino-plugins: | $(TARGET_DIR)
	$(call autotools-package,$(PKG_NO_EXTRACT) $(PKG_NO_PATCHES) $(if $(NEUTRINO_PLUGINS_MISSING),$(if $(NEUTRINO_PLUGINS_CONFIG_STATUS),$(PKG_NO_CONFIGURE))))
