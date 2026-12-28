################################################################################
#
# qt5 - common settings of the Qt 5 modules
#
################################################################################

QT5_VERSION_MAJOR = 5.15
QT5_VERSION = $(QT5_VERSION_MAJOR).19
# the 5.15 LTS branches KDE maintains: newer than the last tarballs of
# download.qt.io (5.15.16), and only there qt5webengine builds with python 3
QT5_SITE = https://invent.kde.org/qt/qt

# qmake of the cross build of qt5base, a host tool; Qt modules and
# applications are built with it through qmake-package (pkg-qmake.mk),
# make install puts them into the target tree, the sysroot qt5base was
# configured with; for the box, in HOST_BOXMODEL_DIR
QT5_QMAKE = $(HOST_BOXMODEL_DIR)/bin/qmake

# gcc/g++ wrappers adding -w into a directory put first in PATH, for what is
# built with the host compiler (qtbase's qmake and bootstrap tools,
# chromium's host toolchains): warnings stay out of the output, errors not.
# They call the system compiler by its path; a gcc/g++ in PATH that is a
# ccache link is kept as "ccache <compiler>" (ccache called through the link
# would look up gcc/g++ in PATH, find the wrapper and loop)
define QT5_HOST_COMPILER_WRAPPERS # (directory)
	$(INSTALL) -d $(1)
	for c in gcc g++; do \
		real=$$(PATH=/usr/local/bin:/usr/bin:/bin command -v $$c); \
		case "$$(readlink -f "$$(command -v $$c)")" in \
			*/ccache) real="$$(readlink -f "$$(command -v $$c)") $$real" ;; \
		esac; \
		sed "s|@COMPILER@|$$real|" $(PACKAGE_DIR)/qt5/host-wrapper.in > $(1)/$$c; \
		chmod 755 $(1)/$$c; \
	done
endef

# the modules: package/qt5/<module>
include $(sort $(wildcard package/qt5/*/*.mk))
