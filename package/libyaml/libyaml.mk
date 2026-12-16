################################################################################
#
# libyaml
#
################################################################################

LIBYAML_VERSION = 0.2.5
LIBYAML_DIR = yaml-$(LIBYAML_VERSION)
LIBYAML_SOURCE = yaml-$(LIBYAML_VERSION).tar.gz
LIBYAML_SITE = https://github.com/yaml/libyaml/releases/download/$(LIBYAML_VERSION)

# -----------------------------------------------------------------------------

# host-ruby's psych (YAML), used by WebKit's code generators
host-libyaml: | $(HOST_DIR)
	$(call host-autotools-package)
