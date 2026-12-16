################################################################################
#
# python-brotli
#
################################################################################

PYTHON_BROTLI_VERSION = 1.2.1
PYTHON_BROTLI_DIR = brotli-$(PYTHON_BROTLI_VERSION)
PYTHON_BROTLI_SOURCE = brotli-$(PYTHON_BROTLI_VERSION).tar.gz
PYTHON_BROTLI_SITE = $(PYPI_MIRROR)/b/brotli

PYTHON_BROTLI_SETUP_TYPE = setuptools

# The bundled C sources are built, but TARGET_CFLAGS puts $(TARGET_includedir)
# first, where the brotli package has its headers: both packages stay on the
# same version. brotli also extracts to brotli-$(BROTLI_VERSION), so the
# dependency keeps the two from building at once.
PYTHON_BROTLI_DEPENDENCIES = brotli

python-brotli: | $(TARGET_DIR)
	$(call python-package)
