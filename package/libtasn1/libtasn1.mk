################################################################################
#
# libtasn1
#
################################################################################

LIBTASN1_VERSION = 4.21.0
LIBTASN1_DIR = libtasn1-$(LIBTASN1_VERSION)
LIBTASN1_SOURCE = libtasn1-$(LIBTASN1_VERSION).tar.gz
LIBTASN1_SITE = $(GNU_MIRROR)/libtasn1

LIBTASN1_CONF_ENV = \
	MAKEINFO=true

LIBTASN1_CONF_OPTS = \
	--disable-doc

# only the library is needed
define LIBTASN1_TARGET_CLEANUP
	$(TARGET_RM) $(addprefix $(TARGET_bindir)/,asn1Coding asn1Decoding asn1Parser)
endef
LIBTASN1_TARGET_FINALIZE_HOOKS += LIBTASN1_TARGET_CLEANUP

libtasn1: | $(TARGET_DIR)
	$(call autotools-package)
