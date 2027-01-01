#!/bin/bash
#
# ipk-depends.sh FIXED DIR... < DEPENDS
#
# Adds to each package in DEPENDS (one dependency per line, from ipk-libs.sh)
# the version the .ipk was built with, as the oldest it runs with:
#   glib2              glib2 (>= 2.88.4)
# so a package that is updated on its own brings the libraries it needs.
# The sonames a package needs of the image (libz.so.1) stay as they are.
#
# The version is the one of the last .ipk of that package, from the
# checksums of their contents in the DIRs (<DIR>/<pkg>: <checksum>
# <version>, package/pkg-ipk.mk), the first that has it; or from FIXED
# (<pkg>=<version without date> ...), for what may be packed later. A
# package found in neither stays without a version.
#
# The date of the build is left out: a package would get a new version each
# time one it needs is packed anew. But where the version without it says
# nothing (a branch: master; 0 for a commit), it is with the date.

LC_ALL=C

fixed=$1
shift

while IFS= read -r dep; do
	[ -n "$dep" ] || continue
	version=
	base=
	for f in $fixed; do
		[ "${f%%=*}" = "$dep" ] && base=${f#*=}
	done
	if [ -z "$base" ]; then
		for d; do
			[ -f "$d/$dep" ] || continue
			read -r _ version < "$d/$dep"
			base=${version%-*}
			break
		done
	fi
	case "$base" in
		0) ;;
		# opkg takes what is after the last - for the revision
		[0-9]*-*|v[0-9]*-*) version=$base-0 ;;
		[0-9]*|v[0-9]*) version=$base ;;
	esac
	echo "$dep${version:+ (>= $version)}"
done
