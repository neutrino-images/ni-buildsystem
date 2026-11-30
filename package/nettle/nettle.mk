################################################################################
#
# nettle
#
################################################################################

NETTLE_VERSION = 3.10.2
NETTLE_DIR = nettle-$(NETTLE_VERSION)
NETTLE_SOURCE = nettle-$(NETTLE_VERSION).tar.gz
NETTLE_SITE = $(GNU_MIRROR)/nettle

NETTLE_DEPENDENCIES = gmp

# don't include openssl support for (unused) examples as it has problems
# with static linking
NETTLE_CONF_OPTS = \
	--libdir=$(libdir) \
	--disable-documentation \
	--disable-openssl

ifneq ($(findstring -mfpu=neon,$(TARGET_ABI)),)
  NETTLE_CONF_OPTS += --enable-arm-neon
else
  NETTLE_CONF_OPTS += --disable-arm-neon
endif

nettle: | $(TARGET_DIR)
	$(call autotools-package)
