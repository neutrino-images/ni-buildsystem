################################################################################
#
# libc
#
# The libraries of the toolchain that libs-cross (make/buildsystem-bootstrap.mk)
# copies into TARGET_DIR: the C library, libstdc++, libgcc_s, ... No package
# installs them, so 'make libc' only writes their file list, for
# 'make libc-ipk' and to find them as dependency of other packages
# (package/pkg-ipk.mk, IPK_MODE=package).
#
################################################################################

# the version of the C library, from the ABI level (gcc16.2.0-glibc2.44,
# gcc14.3.0-uclibc1.0.24)
LIBC_VERSION = $(patsubst glibc%,%,$(patsubst uclibc%,%,$(lastword $(subst -, ,$(IPK_ABI)))))

LIBC_IPK_DESCRIPTION = libraries of the toolchain: the C library, libstdc++, libgcc_s
LIBC_IPK_SECTION = base
LIBC_IPK_ESSENTIAL = YES

LIBC_SYSROOT_LIBDIR = $(CROSS_DIR)/$(GNU_TARGET_NAME)/sys-root/lib

libc: | $(TARGET_DIR)
	@test -d $(LIBC_SYSROOT_LIBDIR) || \
		{ echo "$(LIBC_SYSROOT_LIBDIR) does not exist; build the toolchain first"; false; }
	$(INSTALL) -d $(FILES_LIST_DIR)
	{ \
		for f in $(LIBC_SYSROOT_LIBDIR)/*so*; do \
			echo "$(base_libdir)/$${f##*/}"; \
		done; \
		echo "$(base_libdir)/ld-linux.so.3"; \
		echo "$(libdir)/libgcc_s.so.1"; \
	} | while IFS= read -r f; do \
		if [ -e "$(TARGET_DIR)$$f" ] || [ -L "$(TARGET_DIR)$$f" ]; then echo "$$f"; fi; \
	done | sort -u > $(FILES_LIST_DIR)/libc.target-list
	@$(call MESSAGE,"libc: $$(grep -c . $(FILES_LIST_DIR)/libc.target-list) files")

PHONY += libc
