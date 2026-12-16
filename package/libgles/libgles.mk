################################################################################
#
# libgles
#
################################################################################

# EGL/GLES of the box (as Buildroot's virtual libegl/libgles), with the
# Khronos headers the drivers come without (the same choice as qt5base).
LIBGLES_VERSION = virtual

ifeq ($(BOXMODEL),$(filter $(BOXMODEL),hd51 bre2ze4k h7 e4hdultra protek4k))
  LIBGLES_DEPENDENCIES = hd5x-libgles khronos-headers
else ifeq ($(BOXMODEL),$(filter $(BOXMODEL),vusolo4k vuduo4k vuduo4kse vuultimo4k vuzero4k vuuno4k vuuno4kse))
  LIBGLES_DEPENDENCIES = vuplus-libgles
else ifeq ($(BOXMODEL),$(filter $(BOXMODEL),hd60 hd61 multibox multiboxse))
  LIBGLES_DEPENDENCIES = hd6x-libgles khronos-headers
else ifeq ($(BOXMODEL),$(filter $(BOXMODEL),osmini4k osmio4k osmio4kplus))
  # the driver brings its headers and pkg-config files itself
  LIBGLES_DEPENDENCIES = edision-libgles
endif

# Broadcom (v3ddriver): the sonames of Mesa's libraries, which programs
# built against them dlopen (libepoxy: libEGL.so.1, libGLESv2.so.2), and
# pkg-config files for them
LIBGLES_NXPL_BOXES = hd51 bre2ze4k h7 e4hdultra protek4k vusolo4k vuduo4k vuduo4kse vuultimo4k vuzero4k vuuno4k vuuno4kse

define LIBGLES_NXPL_FILES
	ln -sf libv3ddriver.so $(TARGET_libdir)/libEGL.so.1
	ln -sf libv3ddriver.so $(TARGET_libdir)/libGLESv2.so.2
	$(INSTALL) -d $(TARGET_libdir)/pkgconfig
	$(foreach pc,egl:EGL glesv2:GLESv2,\
		printf '%s\n' \
			'prefix=$(prefix)' \
			'libdir=$${prefix}/lib' \
			'includedir=$${prefix}/include' \
			'' \
			'Name: $(word 1,$(subst :, ,$(pc)))' \
			'Description: Broadcom v3d $(word 2,$(subst :, ,$(pc))) (nxpl)' \
			'Version: 1.4' \
			'Libs: -L$${libdir} -l$(word 2,$(subst :, ,$(pc)))' \
			'Cflags: -I$${includedir}' \
			> $(TARGET_libdir)/pkgconfig/$(word 1,$(subst :, ,$(pc))).pc$(sep))
endef
ifeq ($(BOXMODEL),$(filter $(BOXMODEL),$(LIBGLES_NXPL_BOXES)))
  LIBGLES_INDIVIDUAL_HOOKS += LIBGLES_NXPL_FILES
endif

libgles: | $(TARGET_DIR)
	$(call virtual-package)
