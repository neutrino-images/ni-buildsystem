#!/bin/bash
#
# elf-deps.sh provides READELF DIR...
#   What the shared libraries directly in the DIRs provide to the dynamic
#   linker: their sonames, and their symbol versions as <soname>:<version>.
#   A library without a soname counts with its file name.
#
# elf-deps.sh needs READELF FILE...
#   What the ELF FILEs need from the dynamic linker: the sonames of their
#   NEEDED entries, and the symbol versions they need as <soname>:<version>.
#
# One entry per line, sorted, each once. Files that are not ELF are skipped,
# so whole directories can be passed with find (see elf-filter.sh).
#
# The <soname>:<version> form matches what opkg allows in a package name, so
# the output goes as it is into Provides and Depends (package/pkg-ipk.mk).

LC_ALL=C

mode=$1
readelf=$2
shift 2

is_elf()
{
	local magic
	IFS= read -r -n 4 -d '' magic < "$1" 2>/dev/null || [ -n "$magic" ] || return 1
	[ "$magic" = $'\177ELF' ]
}

provides()
{
	local dir f soname
	for dir; do
		[ -d "$dir" ] || continue
		for f in "$dir"/*; do
			[ -f "$f" ] && [ ! -L "$f" ] && is_elf "$f" || continue
			soname=$($readelf -d "$f" 2>/dev/null | sed -n 's/.*(SONAME).*\[\(.*\)\]/\1/p')
			if [ -z "$soname" ]; then
				case "${f##*/}" in
					*.so|*.so.*) soname=${f##*/} ;;
					*) continue ;;
				esac
			fi
			echo "$soname"
			# the definitions but the BASE one, which is the soname itself
			$readelf -V "$f" 2>/dev/null | awk -v soname="$soname" '
				/^Version definition section/ { def = 1; next }
				/^Version (needs|symbols) section/ { def = 0; next }
				def && /Flags: / && !/Flags: BASE/ {
					for (i = 1; i < NF; i++)
						if ($i == "Name:") print soname ":" $(i + 1)
				}'
		done
	done
}

needs()
{
	local f
	for f; do
		[ -f "$f" ] && is_elf "$f" || continue
		$readelf -d "$f" 2>/dev/null | sed -n 's/.*(NEEDED).*\[\(.*\)\]/\1/p'
		$readelf -V "$f" 2>/dev/null | awk '
			/^Version needs section/ { need = 1; next }
			/^Version (definition|symbols) section/ { need = 0; next }
			need && /File: / { for (i = 1; i < NF; i++) if ($i == "File:") file = $(i + 1) }
			need && /Name: / && file { for (i = 1; i < NF; i++) if ($i == "Name:") print file ":" $(i + 1) }'
	done
}

case "$mode" in
	provides|needs)
		$mode "$@" | sort -u
	;;
	*)
		echo "usage: $0 provides|needs READELF DIR|FILE..." >&2
		exit 1
	;;
esac
