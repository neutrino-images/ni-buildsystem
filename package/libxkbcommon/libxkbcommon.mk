################################################################################
#
# libxkbcommon
#
################################################################################

LIBXKBCOMMON_VERSION = 1.7.0
LIBXKBCOMMON_DIR = libxkbcommon-xkbcommon-$(LIBXKBCOMMON_VERSION)
LIBXKBCOMMON_SOURCE = libxkbcommon-$(LIBXKBCOMMON_VERSION).tar.gz
LIBXKBCOMMON_SITE = $(call github,xkbcommon,libxkbcommon,refs/tags/xkbcommon-$(LIBXKBCOMMON_VERSION))

# libwpe needs the key symbols and the keymap API only
LIBXKBCOMMON_CONF_OPTS = \
	-Denable-x11=false \
	-Denable-wayland=false \
	-Denable-docs=false \
	-Denable-tools=false \
	-Denable-xkbregistry=false \
	-Denable-bash-completion=false

libxkbcommon: | $(TARGET_DIR)
	$(call meson-package)
