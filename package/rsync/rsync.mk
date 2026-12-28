################################################################################
#
# rsync
#
################################################################################

RSYNC_VERSION = 3.5.2
RSYNC_DIR = rsync-$(RSYNC_VERSION)
RSYNC_SOURCE = rsync-$(RSYNC_VERSION).tar.gz
RSYNC_SITE = https://download.samba.org/pub/rsync/src

RSYNC_DEPENDENCIES = zlib popt

RSYNC_CONF_OPTS = \
	--with-included-zlib=no \
	--with-included-popt=no \
	--disable-roll-simd \
	--disable-md5-asm \
	--disable-openssl \
	--disable-xxhash \
	--disable-zstd \
	--disable-lz4 \
	--disable-idn

rsync: | $(TARGET_DIR)
	$(call autotools-package)

# -----------------------------------------------------------------------------

# for the opkg feeds on the server (distribute-pkg-feed of ni.mk)
HOST_RSYNC_BINARY = $(HOST_DIR)/bin/rsync

# zlib and popt as they come with it, so no host packages for them
HOST_RSYNC_CONF_OPTS = \
	--with-included-zlib=yes \
	--with-included-popt=yes \
	--disable-roll-simd \
	--disable-md5-asm \
	--disable-openssl \
	--disable-xxhash \
	--disable-zstd \
	--disable-lz4 \
	--disable-idn \
	--disable-md2man

host-rsync: | $(HOST_DIR)
	$(call host-autotools-package)
