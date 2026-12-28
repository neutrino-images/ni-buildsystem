#!/bin/bash
#
# pkg-files.sh before DIR LISTDIR PKG KIND [EXCLUDE]
# pkg-files.sh after  DIR LISTDIR PKG KIND [EXCLUDE]
#
# Records which files a package installs into DIR (the TARGET_DIR for KIND
# target, the HOST_DIR for KIND host), as Buildroot's step_pkg_size does:
# 'before' takes a snapshot of DIR after the dependencies of PKG are
# built, 'after' another one when PKG is done; what is new or changed
# between them goes to LISTDIR/PKG.KIND-list, one path per line, as on the
# box (/usr/bin/foo).
#
# A file of another package's list (of the same KIND) that PKG changed is
# moved to PKG's list, with a warning: the last package that writes a file
# owns it.
# Packages built while PKG is (a hook that runs $(MAKE) <pkg>) keep their
# files.
#
# EXCLUDE, an extended regular expression, leaves out paths of DIR that
# match it (as /path): for HOST_DIR, which target packages change too
# (package/pkg-cache.mk).

LC_ALL=C

mode=$1
dir=$2
listdir=$3
pkg=$4
kind=$5
exclude=$6

case "$kind" in
	target|host) ;;
	*) echo "pkg-files.sh: KIND is target or host, not '$kind'" >&2; exit 1 ;;
esac

state=$listdir/$pkg.$kind-before
list=$listdir/$pkg.$kind-list

snapshot()
{
	[ -d "$dir" ] || return 0
	(cd "$dir" && find . \( -type f -o -type l \) -printf '%T@:%i:%#m:%y:%s,%p\n') \
		| EXCLUDE=$exclude awk '{ p = $0; sub(/^[^,]*,\./, "", p); if (ENVIRON["EXCLUDE"] == "" || p !~ ENVIRON["EXCLUDE"]) print }' | sort
}

mkdir -p "$listdir" || exit 1

case "$mode" in
	before)
		snapshot > "$state"
	;;
	after)
		[ -f "$state" ] || { echo "pkg-files.sh: no snapshot for $pkg" >&2; exit 1; }
		{
			snapshot | comm -13 "$state" - | sed 's/^[^,]*,\.//'
			# a rebuild keeps the files it left as they were
			if [ -f "$list" ]; then
				while IFS= read -r f; do
					[ -e "$dir$f" -o -L "$dir$f" ] && echo "$f"
				done < "$list"
			fi
		} | sort -u > "$list.new"
		# a package built in between, e.g. with $(MAKE) <pkg> from a hook,
		# recorded its files itself: they stay its own
		for other in "$listdir"/*.$kind-list; do
			[ -e "$other" ] && [ "$other" != "$list" ] && [ "$other" -nt "$state" ] || continue
			grep -vFxf "$other" "$list.new" > "$list.tmp"
			mv "$list.tmp" "$list.new"
		done
		rm -f "$state"
		# files of other packages that this one wrote again
		for other in "$listdir"/*.$kind-list; do
			[ -e "$other" ] && [ "$other" != "$list" ] || continue
			taken=$(grep -Fxf "$list.new" "$other")
			[ -n "$taken" ] || continue
			o=${other##*/}
			o=${o%.$kind-list}
			for f in $taken; do
				echo "pkg-files.sh: WARNING: $pkg overwrites $f of $o" >&2
			done
			grep -vFxf "$list.new" "$other" > "$other.tmp"
			mv "$other.tmp" "$other"
		done
		mv "$list.new" "$list"
	;;
	*)
		echo "usage: $0 before|after DIR LISTDIR PKG target|host [EXCLUDE]" >&2
		exit 1
	;;
esac
