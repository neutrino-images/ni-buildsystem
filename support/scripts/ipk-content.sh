#!/bin/bash
#
# ipk-content.sh DIR VERSION
#
# A checksum of what an .ipk packed in DIR (package/pkg-ipk.mk) holds: the
# files of DIR/CONTROL but the Version of its control, and of DIR/data the
# path, type, mode and content (or target, for a link) of each entry, but
# not the times. VERSION is the version without the date of the build.
#
# The same checksum as for the last .ipk of the package means nothing
# changed: that one stays, with its version, and opkg sees no update.

LC_ALL=C

dir=$1
version=$2

[ -d "$dir/CONTROL" ] && [ -d "$dir/data" ] || { echo "ipk-content.sh: no CONTROL and data in $dir" >&2; exit 1; }

{
	echo "version $version"
	for f in $(cd "$dir/CONTROL" && ls); do
		echo "control $f"
		if [ "$f" = control ]; then
			grep -v '^Version: ' "$dir/CONTROL/$f"
		else
			cat "$dir/CONTROL/$f"
		fi
	done
	(cd "$dir/data" && find . -mindepth 1 -printf '%p\t%y\t%#m\n' | sort) \
		| while IFS=$'\t' read -r p y m; do
			case "$y" in
				f) echo "$p f $m $(sha256sum < "$dir/data/$p" | cut -d' ' -f1)" ;;
				l) echo "$p l $(readlink "$dir/data/$p")" ;;
				*) echo "$p $y $m" ;;
			esac
		done
} | sha256sum | cut -d' ' -f1
