#!/bin/bash
#
# host-boxmodel.sh switch HOST_DIR FILES_LIST_BASE DEPS_BASE BOXMODEL TARGET_DIR
# host-boxmodel.sh clean  HOST_DIR FILES_LIST_BASE BOXMODEL
#
# HOST_DIR is shared by all boxes, but target packages put files there that
# are for one box: config scripts with the paths of its TARGET_DIR, Qt's
# host tools. Their lists are FILES_LIST_BASE/<box>/<pkg>.host-list
# (TARGET_FILES_LIST in package/pkg-utils.mk); HOST_DIR/.boxmodel tells
# the box they are there for.
#
# switch, when that is another box than BOXMODEL: takes the files of that
# box out of HOST_DIR and removes the stamps of its packages
# (DEPS_BASE/<box>/<pkg>), so they are made again when it is built next;
# removes the stamps of the packages of BOXMODEL that have files there,
# so they are made again now (unpacked from the cache, package/pkg-cache.mk,
# or built); then BOXMODEL is the box of HOST_DIR. Its TARGET_DIR goes to
# HOST_DIR/.target-dir, where pkg-config looks (package/pkgconf).
#
# clean takes the files of BOXMODEL out of HOST_DIR, when they are there
# ('make clean'); with no lists (a box built before they were made), the
# config scripts in HOST_DIR/bin, as host-bin-config-clean did.
#
# Both first rename the lists as they were named before: FILES_LIST_BASE/
# <box>/<pkg>.list, .before, .overwrites to <pkg>.target-list, ... and
# <box>/host/<pkg>.list, ... to <box>/<pkg>.host-list, ...
#
# Messages go to stderr; 'make' runs it as it reads the makefiles.

LC_ALL=C

mode=$1
host=$2
lists=$3
stamp=$host/.boxmodel

# takes the files of the lists of a box out of HOST_DIR; prints the packages
remove_files() # box
{
	local l f pkg
	for l in "$lists/$1"/*.host-list; do
		[ -s "$l" ] || continue
		while IFS= read -r f; do
			[ -n "$f" ] || continue
			if [ -d "$host$f" ] && [ ! -L "$host$f" ]; then
				rmdir "$host$f" 2>/dev/null
			else
				rm -f "$host$f"
			fi
		done < "$l"
		pkg=${l##*/}
		echo "${pkg%.host-list}"
	done
}

# the lists as they were named before
rename_lists()
{
	local d f k
	for d in "$lists"/*/; do
		d=${d%/}
		for f in "$d"/*.list "$d"/*.before "$d"/*.overwrites "$d"/host/*.list "$d"/host/*.before "$d"/host/*.overwrites; do
			[ -e "$f" ] || continue
			k=target
			[ "${f%/*}" = "$d/host" ] && k=host
			f2=${f##*/}
			mv -f "$f" "$d/${f2%.*}.$k-${f2##*.}" || return 1
		done
		[ -d "$d/host" ] && rmdir "$d/host" 2>/dev/null
	done
	return 0
}

[ -d "$host" ] || exit 0

if [ -n "$(ls -d "$lists"/*/*.list "$lists"/*/host 2>/dev/null | head -n 1)" ]; then
	(flock 8 && rename_lists) 8> "$host/.boxmodel.lists.lock"
fi

case "$mode" in
	switch)
		deps=$4
		box=$5
		target=$6
		exec 9> "$host/.boxmodel.lock" && flock 9
		if [ "$(cat "$host/.target-dir" 2>/dev/null)" != "$target" ]; then
			echo "$target" > "$host/.target-dir"
		fi
		prev=$(cat "$stamp" 2>/dev/null)
		[ "$prev" = "$box" ] && exit 0
		if [ -n "$prev" ]; then
			pkgs=$(remove_files "$prev")
			for p in $pkgs; do rm -f "$deps/$prev/$p"; done
			[ -z "$pkgs" ] || echo "host-boxmodel.sh: took the files of $prev out of $host:" $pkgs >&2
		fi
		pkgs=
		for l in "$lists/$box"/*.host-list; do
			[ -s "$l" ] || continue
			p=${l##*/}
			p=${p%.host-list}
			if [ -e "$deps/$box/$p" ]; then
				rm -f "$deps/$box/$p"
				pkgs="$pkgs $p"
			fi
		done
		[ -z "$pkgs" ] || echo "host-boxmodel.sh: made again for $box, as they have files in $host:$pkgs" >&2
		echo "$box" > "$stamp"
	;;
	clean)
		box=$4
		prev=$(cat "$stamp" 2>/dev/null)
		[ -z "$prev" ] || [ "$prev" = "$box" ] || exit 0
		if [ -n "$(ls "$lists/$box"/*.host-list 2>/dev/null)" ]; then
			remove_files "$box" > /dev/null
		else
			find "$host/bin" -name '*-config' ! -name '*pkg-config' -delete 2>/dev/null
		fi
		rm -f "$stamp"
	;;
	*)
		echo "host-boxmodel.sh: unknown mode '$mode'" >&2
		exit 1
	;;
esac
exit 0
