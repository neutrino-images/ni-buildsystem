################################################################################
#
# less
#
################################################################################

LESS_VERSION = 710
LESS_DIR = less-$(LESS_VERSION)
LESS_SOURCE = less-$(LESS_VERSION).tar.gz
LESS_SITE = http://www.greenwoodsoftware.com/less

LESS_DEPENDENCIES = ncurses

less: | $(TARGET_DIR)
	$(call autotools-package)
