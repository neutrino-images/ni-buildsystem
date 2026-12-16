################################################################################
#
# edision-libgles
#
################################################################################

# as edision-libv3d of oe-alliance (meta-edision): Broadcom's v3d driver
# with its own platform layer (libv3dplatform, v3dplatform.h), not nxpl,
# and the EGL/GLES headers that go with it
EDISION_LIBGLES_VERSION = 2.0
EDISION_LIBGLES_DIR = edision-libv3d-$(EDISION_LIBGLES_VERSION)
EDISION_LIBGLES_SOURCE = edision-libv3d-$(EDISION_LIBGLES_VERSION).tar.xz
EDISION_LIBGLES_SITE = https://source.mynonpublic.com/edision

osmini4k-libgles \
osmio4k-libgles \
osmio4kplus-libgles: edision-libgles

# the libraries with links for their sonames (libv3ddriver.so.2,
# libv3dplatform.so.2; oe-alliance sets libv3ddriver.so instead), EGL and
# GLESv2 as links to the driver, also by the sonames of Mesa's libraries,
# which programs built against them dlopen (libepoxy: libEGL.so.1,
# libGLESv2.so.2)
define EDISION_LIBGLES_INSTALL_FILES
	$(INSTALL) -d $(TARGET_libdir)
	$(INSTALL_EXEC) $(PKG_BUILD_DIR)/lib/libv3dplatform.so.$(EDISION_LIBGLES_VERSION) $(TARGET_libdir)
	$(INSTALL_EXEC) $(PKG_BUILD_DIR)/lib/libv3ddriver.so.$(EDISION_LIBGLES_VERSION) $(TARGET_libdir)
	$(foreach lib,libv3dplatform libv3ddriver,\
		ln -sf $(lib).so.$(EDISION_LIBGLES_VERSION) $(TARGET_libdir)/$(lib).so.2$(sep)\
		ln -sf $(lib).so.$(EDISION_LIBGLES_VERSION) $(TARGET_libdir)/$(lib).so$(sep))
	$(foreach lib,libEGL.so libEGL.so.1 libGLESv2.so libGLESv2.so.2,\
		ln -sf libv3ddriver.so.$(EDISION_LIBGLES_VERSION) $(TARGET_libdir)/$(lib)$(sep))
	$(INSTALL) -d $(TARGET_includedir)
	$(INSTALL_DATA) $(PKG_BUILD_DIR)/include/v3dplatform.h $(TARGET_includedir)
	$(foreach dir,EGL GLES GLES2 GLES3 KHR,\
		$(INSTALL) -d $(TARGET_includedir)/$(dir)$(sep)\
		$(INSTALL_DATA) $(PKG_BUILD_DIR)/include/$(dir)/*.h $(TARGET_includedir)/$(dir)$(sep))
endef
EDISION_LIBGLES_INDIVIDUAL_HOOKS += EDISION_LIBGLES_INSTALL_FILES

# pkg-config files for EGL, GLESv2 and the platform layer; the driver's
# eglplatform.h takes X11 for its native types unless BROADCOM_PLATFORM
# is set (oe-alliance's edision-libv3d has no egl.pc / glesv2.pc)
EDISION_LIBGLES_CFLAGS_egl = -DBROADCOM_PLATFORM
EDISION_LIBGLES_CFLAGS_glesv2 = -DBROADCOM_PLATFORM

define EDISION_LIBGLES_INSTALL_PC
	$(INSTALL) -d $(TARGET_libdir)/pkgconfig
	$(foreach pc,egl:EGL glesv2:GLESv2 v3dplatform:v3dplatform,\
		printf '%s\n' \
			'prefix=$(prefix)' \
			'libdir=$${prefix}/lib' \
			'includedir=$${prefix}/include' \
			'' \
			'Name: $(word 1,$(subst :, ,$(pc)))' \
			'Description: Broadcom v3d $(word 2,$(subst :, ,$(pc))) (Edision)' \
			'Version: $(EDISION_LIBGLES_VERSION)' \
			'Libs: -L$${libdir} -l$(word 2,$(subst :, ,$(pc)))' \
			'Cflags: -I$${includedir} $(EDISION_LIBGLES_CFLAGS_$(word 1,$(subst :, ,$(pc))))' \
			> $(TARGET_libdir)/pkgconfig/$(word 1,$(subst :, ,$(pc))).pc$(sep))
endef
EDISION_LIBGLES_INDIVIDUAL_HOOKS += EDISION_LIBGLES_INSTALL_PC

edision-libgles: | $(TARGET_DIR)
	$(call individual-package)
