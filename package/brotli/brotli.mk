################################################################################
#
# brotli
#
################################################################################

BROTLI_VERSION = 1.1.0
BROTLI_DIR = brotli-$(BROTLI_VERSION)
BROTLI_SOURCE = brotli-$(BROTLI_VERSION).tar.gz
BROTLI_SITE = $(call github,google,brotli,v$(BROTLI_VERSION))

BROTLI_CONF_OPTS = \
	-DCMAKE_INSTALL_BINDIR="$(REMOVE_bindir)" \
	-DBROTLI_DISABLE_TESTS=ON

BROTLI_CMAKE_BACKEND = ninja

brotli: | $(TARGET_DIR)
	$(call cmake-package)
