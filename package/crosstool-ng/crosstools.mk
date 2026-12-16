################################################################################
#
# crosstools
#
################################################################################

CROSSTOOLS_BOXSERIES = \
	hd1 hd2 \
	hd5x hd6x \
	vusolo4k vuduo4k vuduo4kse vuultimo4k vuzero4k vuuno4k vuuno4kse \
	edision4k \
	vuduo

crosstool: build-clean deps-clean crosstool-ng crosstool-backup clean

crosstools:
	$(foreach boxseries,$(CROSSTOOLS_BOXSERIES),\
		$(MAKE) BOXSERIES=$(boxseries) crosstool$(sep))

crosstool.renew: ccache-clean cross-clean
	$(MAKE) crosstool

# several box series share a toolchain; remove all toolchains first, so that
# 'crosstools' builds each of them once and skips it for the other box series
crosstools.renew:
	$(foreach boxseries,$(CROSSTOOLS_BOXSERIES),\
		$(MAKE) BOXSERIES=$(boxseries) ccache-clean cross-clean$(sep))
	$(MAKE) crosstools

# A toolchain is defined by TARGET_ARCH, TARGET_OS and KERNEL_VERSION (see
# CROSS_DIR); list which BOXSERIES share one.
crosstool.show:
	@echo "$(notdir $(CROSS_DIR)) $(BOXSERIES)"

crosstools.list:
	@( $(foreach boxseries,$(CROSSTOOLS_BOXSERIES),\
		$(MAKE) -s --no-print-directory BOXSERIES=$(boxseries) crosstool.show;) ) \
	| awk '!($$1 in s) {o[n++] = $$1} {s[$$1] = s[$$1] " " $$2} \
		END {for (i = 0; i < n; i++) printf "%-24s%s\n", o[i], s[o[i]]}'

# -----------------------------------------------------------------------------

CROSSTOOLS_UPGRADECONFIG_BOXTYPES = \
	armbox \
	mipsbox

crosstool.upgradeconfig: build-clean deps-clean crosstool-ng.upgradeconfig

crosstools.upgradeconfig:
	$(foreach boxtype,$(CROSSTOOLS_UPGRADECONFIG_BOXTYPES),\
		$(MAKE) BOXTYPE=$(boxtype) crosstool.upgradeconfig$(sep))

################################################################################
#
# crosstool-backup
#
################################################################################

CROSSTOOL_BACKUP = $(DL_DIR)/crosstool-ng-$(CROSSTOOL_NG_VERSION)-$(TARGET_ARCH)-$(TARGET_OS)-$(KERNEL_VERSION)-backup.tar.gz

$(CROSSTOOL_BACKUP):
	@$(call draw_line);
	@echo "CROSSTOOL_BACKUP does not exist. You probably need to run 'make crosstool-backup' first."
	@$(call draw_line);
	@false

crosstool-backup:
	tar czvf $(CROSSTOOL_BACKUP) -C $(CROSS_DIR) .

crosstool-restore: $(CROSSTOOL_BACKUP) cross-clean $(CROSS_BASE_GIT)
	$(INSTALL) -d $(CROSS_DIR)
	tar xzvf $(CROSSTOOL_BACKUP) -C $(CROSS_DIR)
	touch $(CROSSTOOL_NG_STAMP)

# restore the backup, if it exists and is newer than the toolchain
crosstool-restore.if-newer:
	@if [ ! -e $(CROSSTOOL_BACKUP) ]; then \
		echo "$(BOXSERIES): no $(notdir $(CROSSTOOL_BACKUP)), skipped"; \
	elif [ $(CROSSTOOL_BACKUP) -nt $(CROSSTOOL_NG_STAMP) ]; then \
		$(MAKE) crosstool-restore; \
	fi

# restore all existing backups; box series sharing a toolchain (see
# crosstools.list) share the backup too, it's restored only once
crosstools-restore:
	$(foreach boxseries,$(CROSSTOOLS_BOXSERIES),\
		$(MAKE) BOXSERIES=$(boxseries) crosstool-restore.if-newer$(sep))
