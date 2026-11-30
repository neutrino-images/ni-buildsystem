################################################################################
#
# perl-parse-yapp
#
################################################################################

PERL_PARSE_YAPP_VERSION = 1.21
PERL_PARSE_YAPP_DIR = Parse-Yapp-$(PERL_PARSE_YAPP_VERSION)
PERL_PARSE_YAPP_SOURCE = Parse-Yapp-$(PERL_PARSE_YAPP_VERSION).tar.gz
PERL_PARSE_YAPP_SITE = $(CPAN_MIRROR)/authors/id/W/WB/WBRASWELL

# -----------------------------------------------------------------------------

# * Needed by samba4's IDL compiler pidl.

host-perl-parse-yapp: | $(HOST_DIR)
	$(call host-perl-package)
