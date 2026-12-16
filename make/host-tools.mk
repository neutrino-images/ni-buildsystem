#
# makefile to build all needed host-binaries
#
# -----------------------------------------------------------------------------

$(HOST_DIR) \
$(HOST_DEPS_DIR):
	$(INSTALL) -d $(@)

# -----------------------------------------------------------------------------

host-tools: $(BUILD_DIR) $(HOST_DIR) $(HOST_DIR_GIT) $(HOST_DEPS_DIR) \
	host-cmake \
	host-pkgconf \
	$(PKG_CONFIG) \
	host-m4 \
	host-gperf \
	host-bison \
	host-flex \
	host-help2man \
	host-texinfo \
	host-ncurses \
	host-kmod \
	host-mtd-utils \
	host-u-boot \
	host-zic \
	host-parted \
	host-python3 \
	host-meson \
	host-dosfstools \
	host-mtools \
	host-e2fsprogs \
	host-fakeroot \
	host-qrencode \
	host-lua \
	host-luarocks \
	host-ccache

host-tools.renew: host-clean host-tools clean

# -----------------------------------------------------------------------------

PKG_CONFIG_DEPENDENCIES = host-pkgconf

$(PKG_CONFIG): $(PKG_CONFIG_DEPENDENCIES) | $(HOST_DIR)
	ln -sf $(HOST_PKG_CONFIG_BINARY) $(@)

# -----------------------------------------------------------------------------

PHONY += host-tools
