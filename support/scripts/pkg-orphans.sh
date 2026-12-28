#!/bin/bash
#
# pkg-orphans.sh DIR LISTDIR PKG [SUBDIR] [EXCLUDE]
#
# Writes the file list LISTDIR/PKG.target-list (as pkg-files.sh does) of what is
# in DIR (the TARGET_DIR), or in DIR/SUBDIR only, but in no other list of
# LISTDIR: the files and links, and the empty directories. These came not
# from a package of the buildsystem, but from a step of its own (the
# toolchain's libraries, the kernel modules, the skeleton of the root
# filesystem, ...); packed as PKG they are not left out of an image made of
# packages (package/pkg-ipk.mk).
#
# EXCLUDE is an extended regular expression; paths that match it are left
# out. One path per line, as on the box (/usr/bin/foo), sorted.

LC_ALL=C

dir=$1
listdir=$2
pkg=$3
subdir=$4
exclude=$5

list=$listdir/$pkg.target-list

[ -d "$dir$subdir" ] || { echo "pkg-orphans.sh: $dir$subdir does not exist" >&2; exit 1; }
mkdir -p "$listdir" || exit 1

(cd "$dir" && find ".$subdir" \( -type f -o -type l -o -type d -empty \) -printf '%p\n') \
	| sed 's/^\.//' | grep . | sort > "$list.all"

for other in "$listdir"/*.target-list; do
	[ -e "$other" ] && [ "$other" != "$list" ] || continue
	cat "$other"
done | sort -u > "$list.owned"

comm -23 "$list.all" "$list.owned" \
	| if [ -n "$exclude" ]; then grep -vE "$exclude"; else cat; fi > "$list.new"
mv "$list.new" "$list"
rm -f "$list.all" "$list.owned"
