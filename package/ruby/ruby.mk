################################################################################
#
# ruby
#
################################################################################

RUBY_VERSION_MAJOR = 3.3
RUBY_VERSION = $(RUBY_VERSION_MAJOR).6
RUBY_DIR = ruby-$(RUBY_VERSION)
RUBY_SOURCE = ruby-$(RUBY_VERSION).tar.gz
RUBY_SITE = https://cache.ruby-lang.org/pub/ruby/$(RUBY_VERSION_MAJOR)

# -----------------------------------------------------------------------------

# Only the host interpreter: WebKit (wpewebkit) generates sources with it.
# As Buildroot's host-ruby, psych needs host-libyaml.
HOST_RUBY_DEPENDENCIES = host-libyaml host-zlib host-libffi

HOST_RUBY_CONF_OPTS = \
	--disable-install-doc \
	--disable-rpath \
	--without-gmp \
	--with-libyaml-dir=$(HOST_DIR)

host-ruby: | $(HOST_DIR)
	$(call host-autotools-package)
