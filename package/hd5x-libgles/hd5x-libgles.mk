################################################################################
#
# hd5x-libgles
#
################################################################################

# versions as in oe-alliance (meta-gfutures, meta-airdigital, meta-ceryon);
# the 20250217 archives of hd51, h7 and 8100s are identical (all BCM7251S)
# and carry the hd51's libnexus.so
HD51_LIBGLES_VERSION = 20250217
HD51_LIBGLES_DIR = hd51-v3ddriver
HD51_LIBGLES_SOURCE = hd51-v3ddriver-$(HD51_LIBGLES_VERSION).zip
HD51_LIBGLES_SITE = https://source.mynonpublic.com/gfutures

# there is no bre2ze4k-v3ddriver of 20250217; it takes the one of the hd51
BRE2ZE4K_LIBGLES_VERSION = 20250217
BRE2ZE4K_LIBGLES_DIR = hd51-v3ddriver
BRE2ZE4K_LIBGLES_SOURCE = hd51-v3ddriver-$(BRE2ZE4K_LIBGLES_VERSION).zip
BRE2ZE4K_LIBGLES_SITE = https://source.mynonpublic.com/gfutures

H7_LIBGLES_VERSION = 20250217
H7_LIBGLES_DIR = h7-v3ddriver
H7_LIBGLES_SOURCE = h7-v3ddriver-$(H7_LIBGLES_VERSION).zip
H7_LIBGLES_SITE = https://source.mynonpublic.com/zgemma

# the e4hd/protek4k drivers need the libnexus.so of the 20191101 archive
# (built for their Nexus, with VideoEncoder); the 20250217 one is the hd51's
# and leaves a client join without heaps: libv3ddriver crashes at its first
# GPU allocation (tested on an e4hdultra with the 20191101 drivers)
E4HDULTRA_LIBGLES_VERSION = 20191101
E4HDULTRA_LIBGLES_DIR = 8100s-v3ddriver
E4HDULTRA_LIBGLES_SOURCE = 8100s-v3ddriver-$(E4HDULTRA_LIBGLES_VERSION).zip
E4HDULTRA_LIBGLES_SITE = https://source.mynonpublic.com/ceryon

PROTEK4K_LIBGLES_VERSION = 20191101
PROTEK4K_LIBGLES_DIR = 8100s-v3ddriver
PROTEK4K_LIBGLES_SOURCE = 8100s-v3ddriver-$(PROTEK4K_LIBGLES_VERSION).zip
PROTEK4K_LIBGLES_SITE = https://source.mynonpublic.com/ceryon

hd51-libgles \
bre2ze4k-libgles \
h7-libgles \
e4hdultra-libgles \
protek4k-libgles: hd5x-libgles

# -----------------------------------------------------------------------------

HD5X_LIBGLES_VERSION = $($(call UPPERCASE,$(BOXMODEL))_LIBGLES_VERSION)
HD5X_LIBGLES_DIR = $($(call UPPERCASE,$(BOXMODEL))_LIBGLES_DIR)
HD5X_LIBGLES_SOURCE = $($(call UPPERCASE,$(BOXMODEL))_LIBGLES_SOURCE)
HD5X_LIBGLES_SITE = $($(call UPPERCASE,$(BOXMODEL))_LIBGLES_SITE)

# fix non-existing subdir in zip
HD5X_LIBGLES_EXTRACT_DIR = $($(PKG)_DIR)

define HD5X_LIBGLES_INSTALL_FILES
	$(INSTALL_COPY) $(PKG_BUILD_DIR)/* $(TARGET_libdir)
endef
HD5X_LIBGLES_INDIVIDUAL_HOOKS += HD5X_LIBGLES_INSTALL_FILES

define HD5X_LIBGLES_LINKING_FILES
	ln -sf libv3ddriver.so $(TARGET_libdir)/libEGL.so
	ln -sf libv3ddriver.so $(TARGET_libdir)/libGLESv2.so
endef
HD5X_LIBGLES_INDIVIDUAL_HOOKS += HD5X_LIBGLES_LINKING_FILES

hd5x-libgles: | $(TARGET_DIR)
	$(call individual-package)
