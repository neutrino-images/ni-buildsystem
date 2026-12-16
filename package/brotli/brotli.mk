################################################################################
#
# brotli
#
################################################################################

BROTLI_VERSION = 1.2.1
BROTLI_DIR = brotli-$(BROTLI_VERSION)
# not brotli-$(BROTLI_VERSION).tar.gz: that is python-brotli's PyPI archive
# in $(DL_DIR); GitHub serves the tag under any file name
BROTLI_SOURCE = libbrotli-$(BROTLI_VERSION).tar.gz
BROTLI_SITE = $(call github,google,brotli,v$(BROTLI_VERSION))

BROTLI_CONF_OPTS = \
	-DCMAKE_INSTALL_BINDIR="$(REMOVE_bindir)" \
	-DBROTLI_DISABLE_TESTS=ON

BROTLI_CMAKE_BACKEND = ninja

brotli: | $(TARGET_DIR)
	$(call cmake-package)
