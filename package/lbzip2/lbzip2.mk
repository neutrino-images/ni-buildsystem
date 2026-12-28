################################################################################
#
# lbzip2
#
################################################################################

# no release since 2.5 (2014); maintained again on GitHub since 2025, with
# CMake and without gnulib
LBZIP2_VERSION = 724352c
LBZIP2_DIR = lbzip2.git
LBZIP2_SOURCE = lbzip2.git
LBZIP2_SITE = https://github.com/kjn
LBZIP2_SITE_METHOD = git

# -----------------------------------------------------------------------------

# bzip2 on all cores, for the root filesystem of the images
# (make/flash-images.mk)
HOST_LBZIP2_BINARY = $(HOST_DIR)/bin/lbzip2

# only the program, not the test drivers; its CMakeLists.txt installs nothing
HOST_LBZIP2_BUILD_OPTS = \
	--target lbzip2

define HOST_LBZIP2_INSTALL_CMDS
	$(INSTALL_EXEC) -D $(CMAKE_PKG_BUILD_DIR)/lbzip2 $(HOST_LBZIP2_BINARY)
endef

host-lbzip2: | $(HOST_DIR)
	$(call host-cmake-package)
