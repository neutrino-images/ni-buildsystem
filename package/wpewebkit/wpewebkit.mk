################################################################################
#
# wpewebkit
#
################################################################################

WPEWEBKIT_VERSION = 2.54.4
WPEWEBKIT_DIR = wpewebkit-$(WPEWEBKIT_VERSION)
WPEWEBKIT_SOURCE = wpewebkit-$(WPEWEBKIT_VERSION).tar.xz
WPEWEBKIT_SITE = https://wpewebkit.org/releases

# What a set-top box browser (a TV interface, HbbTV) needs. The hard
# requirements of OptionsWPE.cmake, woff2 for web fonts, glib-networking
# for https at run time; no XSLT (libxslt), no GStreamer: no <video> and
# Web Audio of its own (the boxes play through their own players), no
# AVIF/JPEG-XL/lcms/hyphenation/speech/gamepad. The libwpe ("legacy") API
# only, with a box backend (wpebackend-stb) instead of the WPE platform
# (DRM/Wayland). Options after Buildroot's wpewebkit.mk.
WPEWEBKIT_DEPENDENCIES = host-ruby host-unifdef \
	glib2 glib-networking libsoup3 icu harfbuzz harfbuzz-icu freetype fontconfig \
	libepoxy libgcrypt libtasn1 libxml2 libjpeg-turbo libpng libwebp sqlite zlib woff2 \
	libwpe libgles

WPEWEBKIT_CMAKE_BACKEND = ninja

WPEWEBKIT_CONF_OPTS = \
	-DPORT=WPE \
	-DCMAKE_INSTALL_LIBDIR=lib \
	-DCMAKE_FIND_ROOT_PATH=$(TARGET_DIR) \
	-DCMAKE_FIND_ROOT_PATH_MODE_PROGRAM=NEVER \
	-DCMAKE_FIND_ROOT_PATH_MODE_LIBRARY=ONLY \
	-DCMAKE_FIND_ROOT_PATH_MODE_INCLUDE=ONLY \
	-DCMAKE_FIND_ROOT_PATH_MODE_PACKAGE=ONLY \
	-DRUBY_EXECUTABLE=$(HOST_DIR)/bin/ruby \
	-DUSE_SYSTEM_UNIFDEF=ON \
	-DENABLE_WPE_LEGACY_API=ON \
	-DENABLE_WPE_PLATFORM=OFF \
	-DENABLE_WPE_QT_API=OFF \
	-DUSE_GSTREAMER=OFF \
	-DENABLE_VIDEO=OFF \
	-DENABLE_WEB_AUDIO=OFF \
	-DENABLE_MEDIA_STREAM=OFF \
	-DENABLE_MEDIA_RECORDER=OFF \
	-DENABLE_WEB_CODECS=OFF \
	-DENABLE_ENCRYPTED_MEDIA=OFF \
	-DENABLE_MEDIA_SESSION=OFF \
	-DENABLE_XSLT=OFF \
	-DENABLE_WEBDRIVER=OFF \
	-DENABLE_DOCUMENTATION=OFF \
	-DENABLE_INTROSPECTION=OFF \
	-DENABLE_BUBBLEWRAP_SANDBOX=OFF \
	-DENABLE_JOURNALD_LOG=OFF \
	-DENABLE_SPEECH_SYNTHESIS=OFF \
	-DENABLE_SPELLCHECK=OFF \
	-DENABLE_PDFJS=OFF \
	-DENABLE_GAMEPAD=OFF \
	-DENABLE_GPU_PROCESS=OFF \
	-DENABLE_WEBXR=OFF \
	-DENABLE_NOTIFICATIONS=OFF \
	-DENABLE_MINIBROWSER=OFF \
	-DENABLE_API_TESTS=OFF \
	-DENABLE_LAYOUT_TESTS=OFF \
	-DUSE_WOFF2=ON \
	-DUSE_LCMS=OFF \
	-DUSE_AVIF=OFF \
	-DUSE_JPEGXL=OFF \
	-DUSE_LIBBACKTRACE=OFF \
	-DUSE_ATK=OFF \
	-DUSE_FLITE=OFF \
	-DUSE_LIBHYPHEN=OFF \
	-DUSE_SYSPROF_CAPTURE=OFF \
	-DUSE_GBM=OFF \
	-DUSE_LIBDRM=OFF

# -g1 instead of -g: with full debug info libWPEWebKit grows to 5.7 GB,
# past what 32-bit ELF holds (ld: "ELF section name out of range"); -g1
# keeps the functions and line tables for backtraces
WPEWEBKIT_CFLAGS = $(filter-out -g,$(TARGET_CFLAGS)) -g1 -DNDEBUG

WPEWEBKIT_CONF_OPTS += \
	-DCMAKE_C_FLAGS="$(WPEWEBKIT_CFLAGS)" \
	-DCMAKE_CXX_FLAGS="$(WPEWEBKIT_CFLAGS)"

# the libraries' own dependencies (glib's libffi, pcre2, ...) for the link
# of the programs (WPEWebProcess, jsc)
WPEWEBKIT_CONF_OPTS += \
	-DCMAKE_EXE_LINKER_FLAGS="-Wl,-rpath-link,$(TARGET_base_libdir):$(TARGET_libdir)" \
	-DCMAKE_SHARED_LINKER_FLAGS="-Wl,-rpath-link,$(TARGET_base_libdir):$(TARGET_libdir)"

# ninja jobs: one per core, but at most one per 2.4 GB of memory: the
# unified sources of WebCore take up to 4 GB per compiler, 2 GB on average
# at the peak; one job per core had the OOM killer stop cc1plus;
# set WPEWEBKIT_NINJA_JOBS in config.local to override
WPEWEBKIT_NINJA_JOBS ?= $(shell \
	cpus=$$(nproc); \
	mem=$$(awk '/^MemTotal:/ { print int($$2 / 2516582) }' /proc/meminfo); \
	[ $$mem -lt 1 ] && mem=1; \
	[ $$mem -lt $$cpus ] && echo $$mem || echo $$cpus)

# ccache keeps what is compiled with a precompiled header (most of WebKit)
# only when told so. WebKit's cmake files leave ccache alone here, as the
# compiler is a link to it already.
#
# gcc tells by its whole content, comments included, whether a header with
# #pragma once is in the precompiled one already. ccache leaves the comments
# out by default and handed out a precompiled header made with another
# Bytecodes.h (see 0003-jsc-generator-fixed-year.patch): "redefinition of
# bytecodeCheckpointCountTable". CCACHE_COMMENTS has it look at them too.
WPEWEBKIT_BUILD_ENV = \
	CCACHE_SLOPPINESS=pch_defines,time_macros \
	CCACHE_COMMENTS=1

define WPEWEBKIT_BUILD_CMDS
	@echo "wpewebkit: building with $(WPEWEBKIT_NINJA_JOBS) ninja jobs"
	$(TARGET_MAKE_ENV) $(WPEWEBKIT_BUILD_ENV) \
	$(HOST_CMAKE_BINARY) --build $(CMAKE_PKG_BUILD_DIR) -j$(WPEWEBKIT_NINJA_JOBS)
endef

# The images' fontconfig is built without a configuration of its own
# (--sysconfdir=$(REMOVE_sysconfdir)): WebKit gets one for the fonts in
# /usr/share/fonts, which the browsers point to with FONTCONFIG_FILE.
define WPEWEBKIT_FONTS_CONF
	$(INSTALL) -d $(TARGET_sysconfdir)/fonts
	printf '%s\n' \
		'<?xml version="1.0"?>' \
		'<!DOCTYPE fontconfig SYSTEM "fonts.dtd">' \
		'<fontconfig>' \
		'  <dir>$(datadir)/fonts</dir>' \
		'  <cachedir>/tmp/fontconfig</cachedir>' \
		'  <alias><family>sans-serif</family><prefer><family>Ubuntu</family></prefer></alias>' \
		'  <alias><family>serif</family><prefer><family>Ubuntu</family></prefer></alias>' \
		'  <alias><family>monospace</family><prefer><family>Ubuntu</family></prefer></alias>' \
		'</fontconfig>' \
		> $(TARGET_sysconfdir)/fonts/fonts.conf
endef
WPEWEBKIT_TARGET_FINALIZE_HOOKS += WPEWEBKIT_FONTS_CONF

define WPEWEBKIT_TARGET_CLEANUP
	$(TARGET_RM) $(TARGET_datadir)/wpe-webkit-2.0/inspector.gresource
endef
WPEWEBKIT_TARGET_FINALIZE_HOOKS += WPEWEBKIT_TARGET_CLEANUP

wpewebkit: | $(TARGET_DIR)
	$(call cmake-package)
