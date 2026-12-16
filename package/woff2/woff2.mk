################################################################################
#
# woff2
#
################################################################################

WOFF2_VERSION = 1.0.2
WOFF2_DIR = woff2-$(WOFF2_VERSION)
WOFF2_SOURCE = woff2-$(WOFF2_VERSION).tar.gz
WOFF2_SITE = $(call github,google,woff2,v$(WOFF2_VERSION))

WOFF2_DEPENDENCIES = brotli

# the libraries (WebKit decodes WOFF2 web fonts with libwoff2dec); the
# tools, removed afterwards, link only with the rpath-link to libbrotlicommon
WOFF2_CONF_OPTS = \
	-DCANONICAL_PREFIXES=ON \
	-DNOISY_LOGGING=OFF \
	-DCMAKE_SKIP_INSTALL_RPATH=ON \
	-DCMAKE_EXE_LINKER_FLAGS="-Wl,-rpath-link,$(TARGET_libdir)"

WOFF2_CMAKE_BACKEND = ninja

define WOFF2_TARGET_CLEANUP
	$(TARGET_RM) $(addprefix $(TARGET_bindir)/,woff2_compress woff2_decompress woff2_info)
endef
WOFF2_TARGET_FINALIZE_HOOKS += WOFF2_TARGET_CLEANUP

woff2: | $(TARGET_DIR)
	$(call cmake-package)
