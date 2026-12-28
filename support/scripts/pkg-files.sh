#!/bin/bash
#
# pkg-files.sh before   DIR LISTDIR PKG KIND [EXCLUDE]
# pkg-files.sh after    DIR LISTDIR PKG KIND [EXCLUDE]
# pkg-files.sh restored DIR LISTDIR PKG KIND
#
# Records which files a package installs into DIR (the TARGET_DIR for KIND
# target, the HOST_BOXMODEL_DIR for KIND host), as Buildroot's step_pkg_size does:
# 'before' takes a snapshot of DIR after the dependencies of PKG are
# built, 'after' another one when PKG is done; what is new or changed
# between them goes to LISTDIR/PKG.KIND-list, one path per line, as on the
# box (/usr/bin/foo). Empty directories PKG made count
# too, as the .ipk needs them (a spool directory, say); a directory can be
# in several lists.
#
# A file of another package's list (of the same KIND) that PKG changed is
# moved to PKG's list, with a warning: the last package that writes a file
# owns it. It is noted in LISTDIR/PKG.KIND-overwrites, '<path> <package>' per line, for packing PKG
# as .ipk (package/pkg-ipk.mk); the note stays while the file is PKG's.
# When PKG is built again and leaves such a file, it goes back to the
# package it came from.
# Packages built while PKG is (a hook that runs $(MAKE) <pkg>) keep their
# files.
#
# 'restored' takes what pkg-cache.sh put into DIR when it unpacked PKG
# from the cache, LISTDIR/PKG.KIND-restored, instead of two snapshots, and
# goes on as 'after' does, without the warnings (the build of PKG gave
# them).
#
# PKG_FILES_QUIET in the environment, an extended regular expression: no
# warning for files that match it (what is not packed, IPK_FILES_EXCLUDE of
# package/pkg-ipk.mk).
#
# EXCLUDE, an extended regular expression, leaves out paths of DIR that
# match it (as /path): pkg-config and Python's bytecode in
# HOST_BOXMODEL_DIR (package/pkg-utils.mk).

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
overwrites=$listdir/$pkg.$kind-overwrites

snapshot()
{
	[ -d "$dir" ] || return 0
	(cd "$dir" && find . \( -type f -o -type l -o -type d -empty \) -printf '%T@:%i:%#m:%y:%s,%p\n') \
		| EXCLUDE=$exclude awk '{ p = $0; sub(/^[^,]*,\./, "", p); if (ENVIRON["EXCLUDE"] == "" || p !~ ENVIRON["EXCLUDE"]) print }' | sort
}

mkdir -p "$listdir" || exit 1

case "$mode" in
	before)
		snapshot > "$state"
	;;
	after|restored)
		if [ "$mode" = restored ]; then
			[ -f "$listdir/$pkg.$kind-restored" ] || { echo "pkg-files.sh: nothing restored for $pkg" >&2; exit 1; }
			sort -u "$listdir/$pkg.$kind-restored" > "$list.fresh"
			rm -f "$listdir/$pkg.$kind-restored"
		else
			[ -f "$state" ] || { echo "pkg-files.sh: no snapshot for $pkg" >&2; exit 1; }
			snapshot | comm -13 "$state" - | sed 's/^[^,]*,\.//' | sort -u > "$list.fresh"
		fi
		# a rebuild keeps the files it left as they were; but one it took
		# from another package before (PKG.KIND-overwrites) and left now goes
		# back to that one
		{
			cat "$list.fresh"
			if [ -f "$list" ]; then
				while IFS= read -r f; do
					[ -e "$dir$f" -o -L "$dir$f" ] || continue
					o=
					[ -f "$overwrites" ] && o=$(awk -v f="$f" '$1 == f { print $2; exit }' "$overwrites")
					if [ -n "$o" ] && ! grep -qxF "$f" "$list.fresh" && [ -f "$listdir/$o.$kind-list" ]; then
						echo "pkg-files.sh: $pkg leaves $f, back to $o" >&2
						echo "$f" >> "$listdir/$o.$kind-list"
						sort -u -o "$listdir/$o.$kind-list" "$listdir/$o.$kind-list"
						continue
					fi
					echo "$f"
				done < "$list"
			fi
		} | sort -u > "$list.new"
		rm -f "$list.fresh"
		# a package built in between, e.g. with $(MAKE) <pkg> from a hook,
		# recorded its files itself: they stay its own
		if [ "$mode" = after ]; then
			for other in "$listdir"/*.$kind-list; do
				[ -e "$other" ] && [ "$other" != "$list" ] && [ "$other" -nt "$state" ] || continue
				grep -vFxf "$other" "$list.new" > "$list.tmp"
				mv "$list.tmp" "$list.new"
			done
			rm -f "$state"
		fi
		# what PKG overwrote before, while the file is still its own
		if [ -f "$overwrites" ]; then
			while read -r f o; do
				grep -qxF "$f" "$list.new" && printf '%s %s\n' "$f" "$o"
			done < "$overwrites"
		fi > "$overwrites.new"
		# files of other packages that this one wrote again; a directory
		# stays in all lists that have it
		for other in "$listdir"/*.$kind-list; do
			[ -e "$other" ] && [ "$other" != "$list" ] || continue
			taken=$(grep -Fxf "$list.new" "$other" | while IFS= read -r f; do
				[ -d "$dir$f" ] && [ ! -L "$dir$f" ] || echo "$f"
			done)
			[ -n "$taken" ] || continue
			o=${other##*/}
			o=${o%.$kind-list}
			for f in $taken; do
				# not for what is not packed anyway (PKG_FILES_QUIET: docs,
				# man pages, the index of the kernel modules), which many
				# packages install or write alike
				if [ "$mode" = after ] && { [ -z "$PKG_FILES_QUIET" ] || ! printf '%s\n' "$f" | grep -qE "$PKG_FILES_QUIET"; }; then
					echo "pkg-files.sh: WARNING: $pkg overwrites $f of $o" >&2
				fi
				printf '%s %s\n' "$f" "$o" >> "$overwrites.new"
			done
			grep -vFxf <(printf '%s\n' $taken) "$other" > "$other.tmp"
			mv "$other.tmp" "$other"
		done
		mv "$list.new" "$list"
		sort -u "$overwrites.new" > "$overwrites"
		rm -f "$overwrites.new"
		[ -s "$overwrites" ] || rm -f "$overwrites"
	;;
	*)
		echo "usage: $0 before|after|restored DIR LISTDIR PKG target|host [EXCLUDE]" >&2
		exit 1
	;;
esac
