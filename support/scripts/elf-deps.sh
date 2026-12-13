#!/bin/bash
#
# elf-deps.sh provides READELF DIR...
#   What the shared libraries directly in the DIRs provide to the dynamic
#   linker: their sonames, and their symbol versions as <soname>:<version>.
#   A library without a soname counts with its file name, and with the
#   names of the links to it in the DIRs: what links against such a link
#   (-lEGL for libEGL.so -> libv3ddriver.so) needs the name of the link.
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

soname()
{
	$readelf -d "$1" 2>/dev/null | sed -n 's/.*(SONAME).*\[\(.*\)\]/\1/p'
}

# the file a link in DIR points to, within the tree DIR is in: an absolute
# target is taken from the root of that tree, not of the build host
link_target()
{
	local dir=$1 link=$2 root target
	root=${dir%/usr/lib}
	root=${root%/lib}
	target=$(readlink "$link") || return 1
	case "$target" in
		/*) target=$root$target ;;
		*) target=$dir/$target ;;
	esac
	# links to links, up to a few
	local n=0
	while [ -L "$target" ] && [ $n -lt 8 ]; do
		link=$target
		target=$(readlink "$link") || return 1
		case "$target" in
			/*) target=$root$target ;;
			*) target=${link%/*}/$target ;;
		esac
		n=$((n + 1))
	done
	echo "$target"
}

provides()
{
	local dir f soname target
	for dir; do
		[ -d "$dir" ] || continue
		for f in "$dir"/*; do
			if [ -L "$f" ]; then
				case "${f##*/}" in *.so|*.so.*) ;; *) continue ;; esac
				target=$(link_target "$dir" "$f") || continue
				[ -f "$target" ] && is_elf "$target" || continue
				[ -z "$(soname "$target")" ] && echo "${f##*/}"
				continue
			fi
			[ -f "$f" ] && is_elf "$f" || continue
			soname=$(soname "$f")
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
