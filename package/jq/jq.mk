################################################################################
#
# jq
#
################################################################################

JQ_VERSION = 1.8.2
JQ_DIR = jq-$(JQ_VERSION)
JQ_SOURCE = jq-$(JQ_VERSION).tar.gz
JQ_SITE = https://github.com/jqlang/jq/releases/download/jq-$(JQ_VERSION)

JQ_DEPENDENCIES = oniguruma

JQ_CONF_OPTS = \
	--datarootdir=$(REMOVE_datarootdir) \
	--disable-docs

jq: | $(TARGET_DIR)
	$(call autotools-package)
