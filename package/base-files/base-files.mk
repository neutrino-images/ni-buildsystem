################################################################################
#
# base-files
#
# What is in TARGET_DIR but no package installed: the skeleton of the root
# filesystem (target-dir in make/buildsystem-bootstrap.mk), and what
# target-finish (make/target-rootfs.mk) and personalize add. 'make base-files' only writes
# its file list, for 'make base-files-ipk' (package/pkg-ipk.mk,
# IPK_MODE=package): build it after all the packages, or their files end
# up here.
#
# Left out are the files that tell this build of the image: for the image.
#
################################################################################

BASE_FILES_VERSION = $(IMAGE_VERSION)

BASE_FILES_IPK_DESCRIPTION = files of the root filesystem of no other package
BASE_FILES_IPK_SECTION = base
BASE_FILES_IPK_ESSENTIAL = YES

BASE_FILES_EXCLUDE = \
	^/\.version$$ \
	^$(sysconfdir)/image-version$$ \
	^$(sysconfdir)/issue$$

base-files: target-finish libc | $(TARGET_DIR)
	$(SUPPORT_DIR)/scripts/pkg-orphans.sh $(TARGET_DIR) $(FILES_LIST_DIR) $(@) "" \
		'$(subst $(space),|,$(strip $(BASE_FILES_EXCLUDE)))'
	@$(call MESSAGE,"base-files: $$(grep -c . $(FILES_LIST_DIR)/$(@).target-list) files")

PHONY += base-files
