################################################################################
#
# samba4
#
################################################################################

SAMBA4_VERSION = 4.25.1
SAMBA4_DIR = samba-$(SAMBA4_VERSION)
SAMBA4_SOURCE = samba-$(SAMBA4_VERSION).tar.gz
SAMBA4_SITE = https://download.samba.org/pub/samba/stable

# * File server (smbd, nmbd) and client tools (smbclient, libsmbclient).
#   No AD DC, no ADS/LDAP, no winbind, no python bindings.
# * Supported on armbox and mipsbox only; coolstream boxes still use
#   samba33 (hd1) or samba36 (hd2).

SAMBA4_DEPENDENCIES = \
	host-heimdal \
	host-perl \
	host-perl-parse-yapp \
	host-python3 \
	e2fsprogs \
	gnutls \
	libiconv \
	libtirpc \
	popt \
	readline \
	zlib

ifeq ($(BS_PACKAGE_LIBXCRYPT),y)
  SAMBA4_DEPENDENCIES += libxcrypt
endif

SAMBA4_ENV = \
	PYTHON="$(HOST_PYTHON_BINARY)" \
	PERL="$(HOST_PERL_BINARY)" \
	PYTHONHASHSEED=1 \
	WAF_NO_PREFORK=1

# libiconv installs its own iconv.h into the target, which shadows the
# one from glibc, so we need to link against it.
SAMBA4_CONF_ENV = \
	CFLAGS="$(TARGET_CFLAGS) -I$(TARGET_includedir)/tirpc" \
	LDFLAGS="$(TARGET_LDFLAGS) -ltirpc -liconv" \
	XSLTPROC=false \
	python_LDFLAGS="" \
	python_LIBDIR=""

SAMBA4_CROSS_ANSWERS = $(PKG_BUILD_DIR)/cross-answers.txt

# fcntl(F_SETRW_HINT) needs kernel headers >= 4.13
SAMBA4_FCNTL_HINTS = $(if $(filter $(firstword $(shell printf '%s\n' 4.13 $(KERNEL_VERSION) | sort -V)),4.13),OK,NO)

# glibc has 128 signals on MIPS and 64 on ARM
ifeq ($(TARGET_ARCH),mips)
  SAMBA4_NSIG = 128
  SAMBA4_SIGRTMAX = 127
else
  SAMBA4_NSIG = 65
  SAMBA4_SIGRTMAX = 64
endif

define SAMBA4_INSTALL_CROSS_ANSWERS
	$(INSTALL_DATA) $(PKG_FILES_DIR)/samba4-cross-answers.txt $(SAMBA4_CROSS_ANSWERS)
	echo 'Checking whether fcntl supports setting/getting hints: $(SAMBA4_FCNTL_HINTS)' >> $(SAMBA4_CROSS_ANSWERS)
	echo 'Checking uname machine type: "$(TARGET_ARCH)"' >> $(SAMBA4_CROSS_ANSWERS)
	echo 'Checking value of NSIG: "$(SAMBA4_NSIG)"' >> $(SAMBA4_CROSS_ANSWERS)
	echo 'Checking value of _NSIG: "$(SAMBA4_NSIG)"' >> $(SAMBA4_CROSS_ANSWERS)
	echo 'Checking value of SIGRTMAX: "$(SAMBA4_SIGRTMAX)"' >> $(SAMBA4_CROSS_ANSWERS)
endef
SAMBA4_PRE_CONFIGURE_HOOKS += SAMBA4_INSTALL_CROSS_ANSWERS

SAMBA4_CONF_OPTS = \
	--prefix=$(prefix) \
	--sysconfdir=$(sysconfdir) \
	--localstatedir=$(localstatedir) \
	--libdir=$(libdir) \
	--mandir=$(REMOVE_mandir) \
	--enable-fhs \
	--with-privatedir=$(sysconfdir)/samba \
	--with-statedir=$(localstatedir)/samba \
	--with-cachedir=$(localstatedir)/samba \
	--with-lockdir=$(localstatedir)/samba/locks \
	--with-piddir=$(runstatedir) \
	--with-sockets-dir=$(runstatedir)/samba \
	--with-logfilebase=$(localstatedir)/log/samba \
	--with-libiconv=$(TARGET_prefix) \
	--cross-compile \
	--cross-answers=$(SAMBA4_CROSS_ANSWERS) \
	--hostcc=$(HOSTCC) \
	--bundled-libraries='!asn1_compile,!compile_et' \
	--with-shared-modules='!vfs_snapper' \
	--disable-rpath \
	--disable-rpath-install \
	--disable-python \
	--without-ad-dc \
	--without-ads \
	--without-json \
	--without-ldap \
	--without-winbind \
	--without-pam \
	--without-acl-support \
	--without-quotas \
	--without-dmapi \
	--without-fam \
	--without-gettext \
	--without-gpgme \
	--without-ldb-lmdb \
	--without-libarchive \
	--without-libunwind \
	--without-lttng \
	--without-regedit \
	--without-systemd \
	--without-winexe \
	--without-cluster-support \
	--disable-avahi \
	--disable-cephfs \
	--disable-cups \
	--disable-glusterfs \
	--disable-iprint \
	--disable-spotlight

define SAMBA4_CONFIGURE_CMDS
	$(CD) $(PKG_BUILD_DIR); \
		$(SAMBA4_ENV) \
		$(TARGET_CONFIGURE_ENV) \
		$(SAMBA4_CONF_ENV) \
		./configure $(SAMBA4_CONF_OPTS)
endef

SAMBA4_MAKE_ENV = \
	$(SAMBA4_ENV)

define SAMBA4_INSTALL_FILES
	$(INSTALL_DATA) -D $(PKG_FILES_DIR)/smb.conf $(TARGET_sysconfdir)/samba/smb.conf
endef
SAMBA4_POST_INSTALL_HOOKS += SAMBA4_INSTALL_FILES

define SAMBA4_INSTALL_INIT_SYSV
	$(INSTALL_EXEC) -D $(PKG_FILES_DIR)/samba.init $(TARGET_sysconfdir)/init.d/samba
	$(UPDATE-RC.D) samba defaults 75 25
endef

# remove developer, test and unsupported (printing, winbind, registry) tools
SAMBA4_REMOVE_BINS = \
	cifsdd dbwrap_tool gentest ldbadd ldbdel ldbedit ldbmodify ldbrename \
	ldbsearch locktest masktest mdsearch mvxattr ndrdump ntlm_auth \
	oLschema2ldif profiles regdiff regpatch regshell regtree rpcclient \
	samba-log-parser sharesec smbcquotas smbspool tdbbackup tdbdump \
	tdbrestore tdbtool wbinfo wspsearch

define SAMBA4_TARGET_CLEANUP
	$(TARGET_RM) $(addprefix $(TARGET_bindir)/,$(SAMBA4_REMOVE_BINS))
	$(TARGET_RM) $(TARGET_sbindir)/eventlogadm
	$(TARGET_RM) $(addprefix $(TARGET_libexecdir)/samba/,rpcd_spoolss rpcd_winreg samba-bgqd)
endef
SAMBA4_TARGET_FINALIZE_HOOKS += SAMBA4_TARGET_CLEANUP

samba4: | $(TARGET_DIR)
	$(if $(filter $(BOXTYPE),coolstream),\
		$(error $(pkgname) is not supported on $(BOXMODEL); use samba instead))
	$(call generic-package)
