################################################################################
#
# harfbuzz-icu
#
################################################################################

# libharfbuzz-icu (WebKit needs it) of the same harfbuzz as package/harfbuzz,
# whose own build stays without ICU (its 14 MB of data would otherwise go
# into every image with harfbuzz). The tree is built again with ICU and
# only the ICU part is installed.
HARFBUZZ_ICU_VERSION = $(HARFBUZZ_VERSION)
HARFBUZZ_ICU_DIR = $(HARFBUZZ_DIR)
HARFBUZZ_ICU_SOURCE = $(HARFBUZZ_SOURCE)
HARFBUZZ_ICU_SITE = $(HARFBUZZ_SITE)

HARFBUZZ_ICU_DEPENDENCIES = harfbuzz icu

# the ICU headers want C++17 (harfbuzz 8.4 builds as C++11)
HARFBUZZ_ICU_CONF_OPTS = \
	$(subst -Dicu=disabled,-Dicu=enabled,$(HARFBUZZ_CONF_OPTS)) \
	-Dcpp_std=c++17

define HARFBUZZ_ICU_INSTALL_CMDS
	rm -rf $(PKG_BUILD_DIR)/inst
	DESTDIR=$(PKG_BUILD_DIR)/inst $(HOST_NINJA_CMD) -C $(PKG_BUILD_DIR)/build install
	$(INSTALL) -d $(TARGET_includedir)/harfbuzz $(TARGET_libdir)/pkgconfig
	cp -a $(PKG_BUILD_DIR)/inst$(includedir)/harfbuzz/hb-icu.h $(TARGET_includedir)/harfbuzz/
	cp -a $(PKG_BUILD_DIR)/inst$(libdir)/libharfbuzz-icu.so* $(TARGET_libdir)/
	cp -a $(PKG_BUILD_DIR)/inst$(libdir)/pkgconfig/harfbuzz-icu.pc $(TARGET_libdir)/pkgconfig/
endef

harfbuzz-icu: | $(TARGET_DIR)
	$(call meson-package)
