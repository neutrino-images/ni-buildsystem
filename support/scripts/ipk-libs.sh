#!/bin/bash
#
# ipk-libs.sh READELF ROOT DATA IMAGE_PROVIDES LISTDIR SELF [DLOPEN]
#
# For the .ipk add-on SELF (package/pkg-ipk.mk) whose files are in DATA,
# works out where the shared libraries its ELF files need come from:
#
# - from the image, if it provides them (IMAGE_PROVIDES, one entry per line,
#   see elf-deps.sh provides): a dependency on the image
# - from another package, which installed the library into ROOT (the
#   TARGET_DIR) according to its file list in LISTDIR (pkg-files.sh): that
#   package becomes an add-on of its own, and a dependency
# - else the library is taken along from ROOT/lib or ROOT/usr/lib into DATA,
#   with the links to it, and so on for what it needs, with a warning
#
# Prints one line per result:
#   ipk <pkg>      a package to pack as add-on of its own
#   depends <dep>  a dependency of SELF: on the image a soname, or
#                  <soname>:<version>; on another add-on its package
#                  name, once, whatever SELF needs of it
#
# The name of the add-on, not each of its sonames and symbol versions: opkg
# resolves each entry of Depends on its own, and one add-on satisfying
# several of them makes it say "Breaking circular dependency" for each but
# the first.
#
# DLOPEN are sonames the add-on opens with dlopen(), which no NEEDED entry
# names; they count as needed too, but one that is nowhere is only left
# out, with a warning. It fails when a library the add-on needs is nowhere,
# or when the image has a library but not a symbol version of it the add-on
# needs (an older image than the one it was built for).

LC_ALL=C

readelf=$1
root=$2
data=$3
image=$4
listdir=$5
self=$6
dlopen=$7

deps=$(dirname "$0")/elf-deps.sh
filter=$(dirname "$0")/elf-filter.sh

data_needs()
{
	{
		find "$data" -type f -print0 | "$filter" | xargs -0 -r "$deps" needs "$readelf"
		for so in $dlopen; do echo "$so"; done
	} | sort -u
}

data_provides()
{
	"$deps" provides "$readelf" "$data/lib" "$data/usr/lib"
}

# the package whose file list has the library
owner()
{
	local l
	for l in "$listdir"/*.target-list; do
		[ -e "$l" ] && [ "$l" != "$listdir/$self.target-list" ] || continue
		if grep -qxF -e "/lib/$1" -e "/usr/lib/$1" "$l"; then
			l=${l##*/}
			echo "${l%.target-list}"
			return
		fi
	done
}

owners=" "
owned=" "
declare -A owner_of
while :; do
	# needed sonames that neither DATA, the image nor another add-on provides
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
			if [ -e "$root$d/$so" ]; then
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

# what the image must have: all but what the other add-ons bring
unmet=$(printf '%s\n' "$depends" | grep -v '^$' | while IFS= read -r d; do
	case "$owned" in *" ${d%%:*} "*) continue ;; esac
	echo "$d"
done | comm -23 - <(sort -u "$image"))
if [ -n "$unmet" ]; then
	echo "ipk-libs.sh: the image lacks:" $unmet >&2
	exit 1
fi

for pkg in $owners; do echo "ipk $pkg"; done
# on another add-on by its name, on the image by soname and symbol version
printf '%s\n' "$depends" | grep -v '^$' | while IFS= read -r d; do
	so=${d%%:*}
	echo "${owner_of[$so]:-$d}"
done | sort -u | sed 's/^/depends /'
exit 0
