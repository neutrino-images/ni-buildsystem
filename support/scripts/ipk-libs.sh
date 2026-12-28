#!/bin/bash
#
# ipk-libs.sh READELF ROOT DATA IMAGE_PROVIDES LISTDIR SELF [DLOPEN]
#
# For the .ipk SELF (package/pkg-ipk.mk) whose files are in DATA,
# works out where the shared libraries its ELF files need come from:
#
# - from the image, if it provides them (IMAGE_PROVIDES, one entry per line,
#   see elf-deps.sh provides): a dependency on the image
# - from another package, which installed the library into ROOT (the
#   TARGET_DIR) according to its file list in LISTDIR (pkg-files.sh): that
#   package is packed too, and becomes a dependency
# - else the library is taken along from ROOT/lib or ROOT/usr/lib into DATA,
#   with the links to it, and so on for what it needs, with a warning
#
# Prints one line per result:
#   ipk <pkg>      another package to pack
#   depends <dep>  a dependency of SELF: on the image a soname, or
#                  <soname>:<version>; on another package its name, once,
#                  whatever SELF needs of it
#
# The name of the package, not each of its sonames and symbol versions: opkg
# resolves each entry of Depends on its own, and one package satisfying
# several of them makes it say "Breaking circular dependency" for each but
# the first.
#
# DLOPEN are sonames SELF opens with dlopen(), which no NEEDED entry names;
# they count as needed too, but one that is nowhere is only left out, with a
# warning. It fails when a library SELF needs is nowhere, or when the image
# has a library but not a symbol version of it SELF needs (an older image
# than the one it was built for).
#
# Scripts need their interpreter (#!/bin/sh, #!/usr/bin/env python3), and
# Python modules (/usr/lib/python3.*/) python3: the package whose file list
# has it is packed and becomes a dependency too, unless the image has it
# (IPK_IMAGE_ROOT, its root filesystem) or SELF itself. An interpreter in
# IPK_INTERPRETERS (<path>=<package>, the applets of busybox) that no file
# list has becomes a dependency on that package all the same: a package
# packed before busybox is built needs it too.
#
# With IPK_MODE=package (every package as .ipk, no image to depend on)
# IMAGE_PROVIDES is empty and a library no package has is an error, not
# taken along: it would be in two packages then.

LC_ALL=C

readelf=$1
root=$2
data=$3
image=$4
listdir=$5
self=$6
dlopen=$7
image_root=$IPK_IMAGE_ROOT
mode=${IPK_MODE:-addon}

deps=$(dirname "$0")/elf-deps.sh
filter=$(dirname "$0")/elf-filter.sh

data_needs()
{
	{
		find "$data" -type f -print0 | "$filter" | xargs -0 -r "$deps" needs "$readelf"
		for so in $dlopen; do echo "$so"; done
	} | sort -u
}

# also of the directories below lib and usr/lib (/usr/lib/hisilicon of the
# hd6x, whose libraries need each other)
data_provides()
{
	local d dirs=()
	for d in "$data/lib" "$data/usr/lib"; do
		[ -d "$d" ] || continue
		while IFS= read -r -d '' d; do dirs+=("$d"); done < <(find "$d" -type d -print0)
	done
	[ ${#dirs[@]} -eq 0 ] || "$deps" provides "$readelf" "${dirs[@]}"
}

# the package whose file list has one of the paths
owner_of_path()
{
	local l p args=()
	for p; do args+=(-e "$p"); done
	for l in "$listdir"/*.target-list; do
		[ -e "$l" ] && [ "$l" != "$listdir/$self.target-list" ] || continue
		if grep -qxF "${args[@]}" "$l"; then
			l=${l##*/}
			echo "${l%.target-list}"
			return
		fi
	done
}

# the package IPK_INTERPRETERS names for the path
interpreter_package()
{
	local e
	for e in $IPK_INTERPRETERS; do
		[ "${e%%=*}" = "$1" ] && { echo "${e#*=}"; return; }
	done
}

# the package whose file list has the library: in /lib or /usr/lib, else
# in a directory below them (/usr/lib/hisilicon)
owner()
{
	local l p
	p=$(owner_of_path "/lib/$1" "/usr/lib/$1")
	if [ -n "$p" ]; then
		echo "$p"
		return
	fi
	for l in "$listdir"/*.target-list; do
		[ -e "$l" ] && [ "$l" != "$listdir/$self.target-list" ] || continue
		if awk -v so="$1" '{ n = split($0, p, "/") }
			p[n] == so && ($0 ~ "^/lib/" || $0 ~ "^/usr/lib/") { found = 1; exit }
			END { exit !found }' "$l"; then
			l=${l##*/}
			echo "${l%.target-list}"
			return
		fi
	done
}

# the interpreters the scripts and Python modules in DATA need, as paths on
# the box; '#!/usr/bin/env foo' needs env and foo
interpreters()
{
	local f line interp arg d
	find "$data" -type f | while IFS= read -r f; do
		IFS= read -r -n 2 line < "$f" 2>/dev/null
		[ "$line" = '#!' ] || continue
		IFS= read -r line < "$f"
		line=${line#\#!}
		read -r interp arg _ <<< "$line"
		[ -n "$interp" ] || continue
		echo "$interp"
		if [ "${interp##*/}" = env ] && [ -n "$arg" ]; then
			case "$arg" in
				/*) echo "$arg" ;;
				-*) ;;
				*)
					for d in /bin /sbin /usr/bin /usr/sbin; do
						if [ -e "$root$d/$arg" ] || [ -L "$root$d/$arg" ]; then
							echo "$d/$arg"
							break
						fi
					done
				;;
			esac
		fi
	done
	if [ -n "$(find "$data" -path "$data/usr/lib/python3*/*" -type f -print -quit)" ]; then
		echo /usr/bin/python3
	fi
}

owners=" "
owned=" "
declare -A owner_of
while :; do
	# needed sonames that neither DATA, the image nor another package provides
	missing=$(comm -23 <(data_needs | grep -v ':') \
		<(sort -u <(data_provides) "$image" <(for so in $owned; do echo "$so"; done)))
	[ -z "$missing" ] && break
	for so in $missing; do
		pkg=$(owner "$so")
		if [ -n "$pkg" ]; then
			case "$owners" in *" $pkg "*) ;; *) owners="$owners$pkg " ;; esac
			owned="$owned$so "
			owner_of[$so]=$pkg
			echo "ipk-libs.sh: $so comes from $pkg" >&2
			continue
		fi
		found=
		for d in /lib /usr/lib; do
			if [ -e "$root$d/$so" ] && [ "$mode" = package ]; then
				echo "ipk-libs.sh: no package has $d/$so" >&2
				exit 1
			elif [ -e "$root$d/$so" ]; then
				(cd "$root" && cp -a --parents ".$d/$so" "$data") || exit 1
				real=$(cd "$root" && realpath --relative-to=. ".$d/$so")
				(cd "$root" && cp -a --parents "./$real" "$data") || exit 1
				echo "ipk-libs.sh: WARNING: no package has $d/$so, taking it along" >&2
				found=y
				break
			fi
		done
		if [ -z "$found" ]; then
			# dlopen() copes with a missing library, the dynamic linker not
			case " $dlopen " in
				*" $so "*)
					echo "ipk-libs.sh: $so (dlopen) is neither in the image nor in $root, left out" >&2
					dlopen=$(for d in $dlopen; do [ "$d" = "$so" ] || echo "$d"; done)
				;;
				*)
					echo "ipk-libs.sh: $so is neither in the image nor in $root" >&2
					exit 1
				;;
			esac
		fi
	done
done

depends=$(comm -23 <(data_needs) <(data_provides))

# what the image must have: all but what the other packages bring
unmet=$(printf '%s\n' "$depends" | grep -v '^$' | while IFS= read -r d; do
	case "$owned" in *" ${d%%:*} "*) continue ;; esac
	echo "$d"
done | comm -23 - <(sort -u "$image"))
if [ -n "$unmet" ]; then
	echo "ipk-libs.sh: the image lacks:" $unmet >&2
	exit 1
fi

# the packages of the interpreters (interp_fixed: of IPK_INTERPRETERS,
# a dependency, but not packed here)
interp_owners=" "
interp_fixed=" "
for p in $(interpreters | sort -u); do
	[ -e "$data$p" ] || [ -L "$data$p" ] && continue
	grep -qxF "$p" "$listdir/$self.target-list" 2>/dev/null && continue
	if [ -n "$image_root" ] && { [ -e "$image_root$p" ] || [ -L "$image_root$p" ]; }; then
		continue
	fi
	pkg=$(owner_of_path "$p")
	fixed=$(interpreter_package "$p")
	if [ -n "$pkg" ]; then
		echo "ipk-libs.sh: $p comes from $pkg" >&2
		case "$interp_owners" in *" $pkg "*) ;; *) interp_owners="$interp_owners$pkg " ;; esac
	elif [ -n "$fixed" ]; then
		[ "$fixed" = "$self" ] && continue
		echo "ipk-libs.sh: $p comes from $fixed" >&2
		case "$interp_fixed" in *" $fixed "*) ;; *) interp_fixed="$interp_fixed$fixed " ;; esac
	elif [ -e "$root$p" ] || [ -L "$root$p" ]; then
		echo "ipk-libs.sh: WARNING: no package has $p, which scripts of $self need" >&2
	else
		echo "ipk-libs.sh: WARNING: $p, which scripts of $self need, is nowhere" >&2
	fi
done

for pkg in $owners $interp_owners; do echo "ipk $pkg"; done | sort -u
# on another package by its name, on the image by soname and symbol version
{
	printf '%s\n' "$depends" | grep -v '^$' | while IFS= read -r d; do
		so=${d%%:*}
		echo "${owner_of[$so]:-$d}"
	done
	for pkg in $interp_owners $interp_fixed; do echo "$pkg"; done
} | sort -u | sed 's/^/depends /'
exit 0
