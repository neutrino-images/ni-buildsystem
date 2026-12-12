#!/bin/bash
#
# ipk-feed.sh FEED ARCH
#
# Makes FEED, where the add-ons of architecture ARCH (the box model, or its
# group) are packed to (package/pkg-ipk.mk), an opkg feed: of each package
# only the newest .ipk stays, the older ones are removed, and the index
# opkg reads is written (Packages, and Packages.gz for 'src/gz'): the
# control of each package with Filename, Size, MD5sum and SHA256sum.
#
# The newest is the one written last, as the version of an add-on ends in
# the date of its build.

LC_ALL=C

feed=$1
arch=$2

control()
{
	ar p "$1" control.tar.gz | tar xzO ./control | sed '/^$/d'
}

mkdir -p "$feed" || exit 1

keep=" "
for ipk in $(ls -t "$feed"/*_"$arch".ipk 2>/dev/null); do
	pkg=$(control "$ipk" | sed -n 's/^Package: //p')
	[ -n "$pkg" ] || { echo "ipk-feed.sh: $ipk has no Package" >&2; exit 1; }
	case "$keep" in
		*" $pkg "*)
			echo "ipk-feed.sh: removing ${ipk##*/}" >&2
			rm -f "$ipk"
		;;
		*)
			keep="$keep$pkg "
			echo "ipk-feed.sh: ${ipk##*/}" >&2
		;;
	esac
done

for ipk in "$feed"/*_"$arch".ipk; do
	[ -e "$ipk" ] || continue
	control "$ipk"
	echo "Filename: ${ipk##*/}"
	echo "Size: $(stat -c %s "$ipk")"
	echo "MD5sum: $(md5sum "$ipk" | cut -d' ' -f1)"
	echo "SHA256sum: $(sha256sum "$ipk" | cut -d' ' -f1)"
	echo
done > "$feed/Packages" || exit 1
gzip -9nc "$feed/Packages" > "$feed/Packages.gz" || exit 1
