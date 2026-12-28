#
# makefile for clean targets
#
# -----------------------------------------------------------------------------

build-base-clean:
	-rm -rf $(BUILD_BASE)

build-clean:
	# the build of the following targets is different; let's clean this too
	$(foreach target,libstb-hal neutrino neutrino-plugins,\
		-$(MAKE) $(target).distclean$(sep))
	-rm -rf $(BUILD_DIR)

cross-base-clean:
	-rm -rf $(CROSS_BASE)

cross-clean:
	-rm -rf $(CROSS_DIR)

deps-base-clean:
	-rm -rf $(DEPS_BASE)

deps-clean:
	-rm -rf $(DEPS_DIR)

files-list-base-clean:
	-rm -rf $(FILES_LIST_BASE)

host-clean:
	-rm -rf $(HOST_DIR)

host-bin-config-clean:
	-find $(HOST_DIR)/bin -name *-config ! -name *pkg-config -delete

images-clean:
	-rm -rf $(IMAGE_DIR)

# the cache of the packages of all boxes (package/pkg-cache.mk)
pkg-cache-clean:
	-rm -rf $(CACHE_DIR)

staging-clean:
	-rm -rf $(STAGING_DIR)

target-base-clean:
	-rm -rf $(TARGET_BASE)

# what the target packages put into HOST_DIR first, by their lists
target-clean:
	-$(SUPPORT_DIR)/scripts/host-boxmodel.sh clean $(HOST_DIR) $(FILES_LIST_BASE) $(BOXMODEL)
	-rm -rf $(TARGET_DIR)
	-rm -rf $(FILES_LIST_DIR)

# the directories of all boxes; HOST_DIR has the files of the box it is
# for (host-boxmodel.sh), target-clean takes them out first, by its lists
boxes-clean: target-clean build-base-clean deps-base-clean files-list-base-clean target-base-clean

ccache-clean:
	@echo "Clearing $$CCACHE_DIR"
	@$(CCACHE) -C

rebuild-clean: target-clean deps-clean build-clean checkout-branches

all-clean: rebuild-clean staging-clean pkg-cache-clean host-clean
	@$(call WARNING,"Any other key then CTRL-C will now remove CROSS_BASE")
	@read
	$(MAKE) cross-base-clean

clean: rebuild-clean bootstrap

distclean: staging-clean pkg-cache-clean boxes-clean clean

clean-all: update-all distclean

%-clean:
	-find $(if $(findstring host-,$(@)),$(HOST_DEPS_DIR),$(DEPS_DIR)) -name $(subst -clean,,$(@)) -delete

# -----------------------------------------------------------------------------

PHONY += build-base-clean
PHONY += build-clean
PHONY += cross-base-clean
PHONY += cross-clean
PHONY += deps-base-clean
PHONY += deps-clean
PHONY += files-list-base-clean
PHONY += host-clean
PHONY += host-bin-config-clean
PHONY += images-clean
PHONY += pkg-cache-clean
PHONY += staging-clean
PHONY += target-base-clean
PHONY += target-clean
PHONY += boxes-clean
PHONY += ccache-clean
PHONY += rebuild-clean
PHONY += all-clean
PHONY += clean
PHONY += distclean
PHONY += clean-all
