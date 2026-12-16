################################################################################
#
# libepoxy
#
################################################################################

LIBEPOXY_VERSION = 1.5.10
LIBEPOXY_DIR = libepoxy-$(LIBEPOXY_VERSION)
LIBEPOXY_SOURCE = libepoxy-$(LIBEPOXY_VERSION).tar.gz
LIBEPOXY_SITE = $(call github,anholt,libepoxy,refs/tags/$(LIBEPOXY_VERSION))

LIBEPOXY_DEPENDENCIES = libgles

# EGL/GLES2 only; libepoxy dlopens libEGL.so.1 and libGLESv2.so.2
LIBEPOXY_CONF_OPTS = \
	-Degl=yes \
	-Dglx=no \
	-Dx11=false \
	-Dtests=false \
	-Ddocs=false

libepoxy: | $(TARGET_DIR)
	$(call meson-package)
