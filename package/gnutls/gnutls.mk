################################################################################
#
# gnutls
#
################################################################################

GNUTLS_VERSION_MAJOR = 3.8
GNUTLS_VERSION = $(GNUTLS_VERSION_MAJOR).14
GNUTLS_DIR = gnutls-$(GNUTLS_VERSION)
GNUTLS_SOURCE = gnutls-$(GNUTLS_VERSION).tar.xz
GNUTLS_SITE = https://www.gnupg.org/ftp/gcrypt/gnutls/v$(GNUTLS_VERSION_MAJOR)

# * libtasn1 and libunistring are taken from the gnutls sources
#   (--with-included-*), so we don't need extra packages for them.

GNUTLS_DEPENDENCIES = nettle zlib

GNUTLS_CONF_ENV = \
	gl_cv_socket_ipv6=yes \
	ac_cv_header_wchar_h=yes \
	gt_cv_c_wchar_t=yes \
	gt_cv_c_wint_t=yes \
	gl_cv_func_gettimeofday_clobber=no

GNUTLS_CONF_OPTS = \
	--libdir=$(libdir) \
	--datarootdir=$(REMOVE_datarootdir) \
	--disable-cxx \
	--disable-doc \
	--disable-gost \
	--disable-libdane \
	--disable-nls \
	--disable-openssl-compatibility \
	--disable-rpath \
	--disable-ssl2-support \
	--disable-tests \
	--disable-tools \
	--with-included-libtasn1 \
	--with-included-unistring \
	--with-zlib \
	--without-brotli \
	--without-idn \
	--without-leancrypto \
	--without-p11-kit \
	--without-tpm \
	--without-tpm2 \
	--without-zstd \
	--without-libcrypto-prefix \
	--without-libdl-prefix \
	--without-libev-prefix \
	--without-libiconv-prefix \
	--without-libintl-prefix \
	--without-libpthread-prefix \
	--without-libseccomp-prefix \
	--without-librt-prefix \
	--without-libz-prefix \
	--with-default-trust-store-file=$(CA_BUNDLE_CERTS_DIR)/$(CA_BUNDLE_CERT)

gnutls: | $(TARGET_DIR)
	$(call autotools-package)
