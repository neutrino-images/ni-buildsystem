################################################################################
#
# icu
#
################################################################################

ICU_VERSION = 77.1
ICU_DIR = icu
ICU_SOURCE = icu4c-$(subst .,_,$(ICU_VERSION))-src.tgz
ICU_SITE = https://github.com/unicode-org/icu/releases/download/release-$(subst .,-,$(ICU_VERSION))
ICU_SUBDIR = source

# The cross build needs the data tools of a host build of the same tree (as
# Buildroot's host-icu, --with-cross-build); it is made in the package's own
# build directory, which goes away afterwards.
ICU_HOST_BUILD_DIR = $(BUILD_DIR)/$(ICU_DIR)/host

# The data as a file (/usr/share/icu/<version>/icudt*l.dat), not as a
# library: the library of the assembler data is flagged soft-float by the
# linker (no float attributes in it), which ld.so of the hard-float boxes
# refuses ("internal error").
ICU_CONF_OPTS = \
	--with-cross-build=$(ICU_HOST_BUILD_DIR) \
	--with-data-packaging=archive \
	--disable-samples \
	--disable-tests \
	--disable-extras \
	--disable-icuio \
	--disable-layout \
	--disable-tools

ICU_CONFIG_SCRIPTS = icu-config

define ICU_HOST_TOOLS
	$(INSTALL) -d $(ICU_HOST_BUILD_DIR)
	$(CD) $(ICU_HOST_BUILD_DIR); \
		$(HOST_CONFIGURE_ENV) $(PKG_BUILD_DIR)/configure \
			--disable-samples --disable-tests --disable-extras; \
		$(MAKE)
endef
ICU_PRE_CONFIGURE_HOOKS += ICU_HOST_TOOLS

# Only the locales of the interfaces (German, English): the data shrinks
# from 31 to 14 MB. The locale resources of all other languages are taken
# out of the prebuilt data with icupkg; everything else (collation and
# break rules, normalisation, converters, time zones) stays.
ICU_DATA_LOCALES = root en en_GB en_001 en_150 de de_DE de_AT de_CH de_LU de_LI de_BE de_IT

define ICU_DATA_FILTER
	$(CD) $(PKG_BUILD_DIR)/data/in; \
		export LD_LIBRARY_PATH=$(ICU_HOST_BUILD_DIR)/lib; \
		$(ICU_HOST_BUILD_DIR)/bin/icupkg -l icudt*l.dat | \
		grep -E '(^|/)[a-z]{2,3}(_[A-Za-z0-9]*)*\.res$$' | \
		grep -vE '(^|/)($(subst $(space),|,$(strip $(ICU_DATA_LOCALES))))\.res$$' > $(ICU_HOST_BUILD_DIR)/remove.txt; \
		$(ICU_HOST_BUILD_DIR)/bin/icupkg -r $(ICU_HOST_BUILD_DIR)/remove.txt icudt*l.dat
	# data/Makefile writes its list there without creating it when the
	# prebuilt archive is used as it is (--with-data-packaging=archive)
	$(INSTALL) -d $(PKG_BUILD_DIR)/data/out/tmp
endef
ICU_PRE_CONFIGURE_HOOKS += ICU_DATA_FILTER

define ICU_TARGET_CLEANUP
	$(TARGET_RM) $(TARGET_libdir)/icu
	$(TARGET_RM) $(TARGET_datadir)/icu/$(ICU_VERSION)/install-sh
	$(TARGET_RM) $(TARGET_datadir)/icu/$(ICU_VERSION)/mkinstalldirs
	$(TARGET_RM) $(TARGET_datadir)/icu/$(ICU_VERSION)/config
	$(TARGET_RM) $(TARGET_datadir)/icu/$(ICU_VERSION)/LICENSE
endef
ICU_TARGET_FINALIZE_HOOKS += ICU_TARGET_CLEANUP

icu: | $(TARGET_DIR)
	$(call autotools-package)
