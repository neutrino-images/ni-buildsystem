#!/bin/bash
#
# host-boxmodel.sh setup HOST_DIR FILES_LIST_BASE DEPS_BASE BOXMODEL TARGET_DIR TRIPLET TEMPLATE [LINK REL]
#
# HOST_DIR is shared by all boxes; what of it is for one box is in
# HOST_DIR/boxmodels/<box> (HOST_BOXMODEL_DIR, in front of HOST_DIR in
# PATH): pkg-config for its TARGET_DIR, the config scripts of its target
# packages, Qt's host tools. setup makes pkg-config there of TEMPLATE
# (package/pkgconf/files/pkg-config.in), as <TRIPLET>-pkg-config too,
# and LINK (TARGET_BASE/<box>) a link REL to TARGET_DIR.
#
# A tree where these were in HOST_DIR itself and HOST_DIR/.boxmodel told
# the box they were for is moved over once: the config scripts and Qt's
# host tools of the lists FILES_LIST_BASE/<box>/<pkg>.host-list go out of
# HOST_DIR, with these lists, and the stamps of their packages
# (DEPS_BASE/<box>/<pkg>), so they are made again into HOST_BOXMODEL_DIR.
# Other files of these lists stay: they may be files of host packages.
#
# Before that, the lists as they were named before are renamed:
# FILES_LIST_BASE/<box>/<pkg>.list, .before, .overwrites to
# <pkg>.target-list, ... and <box>/host/<pkg>.list, ... to
# <box>/<pkg>.host-list, ...
#
# Messages go to stderr; 'make' runs it as it reads the makefiles.

LC_ALL=C

mode=$1
host=$2
lists=$3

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

# the files of a box in HOST_DIR itself, as before HOST_BOXMODEL_DIR
move_over()
{
	local deps=$1 l f p box pkgs
	for l in "$lists"/*/*.host-list; do
		[ -s "$l" ] || continue
		box=${l%/*}
		box=${box##*/}
		p=${l##*/}
		p=${p%.host-list}
		while IFS= read -r f; do
			case "$p:$f" in
				*:/bin/*pkg-config) continue ;;
				qt5*:*) ;;
				*:/bin/*/*) continue ;;
				*:/bin/*-config) ;;
				*) continue ;;
			esac
			if [ -d "$host$f" ] && [ ! -L "$host$f" ]; then
				rmdir "$host$f" 2>/dev/null
			else
				rm -f "$host$f"
			fi
		done < "$l"
		rm -f "$l" "$deps/$box/$p"
		pkgs="$pkgs $box/$p"
	done
	# the pkg-config of before, which looked into .target-dir
	if grep -qs 'target-dir' "$host/bin/pkg-config"; then
		find "$host/bin" -maxdepth 1 -name '*-pkg-config' -lname '*pkg-config' -delete
		rm -f "$host/bin/pkg-config"
	fi
	rm -f "$host/.boxmodel" "$host/.target-dir" "$host/.boxmodel.lock"
	[ -z "$pkgs" ] || echo "host-boxmodel.sh: moved over to $host/boxmodels, made again:$pkgs" >&2
}

[ -d "$host" ] || exit 0

if [ -n "$(ls -d "$lists"/*/*.list "$lists"/*/host 2>/dev/null | head -n 1)" ]; then
	(flock 8 && rename_lists) 8> "$host/.boxmodel.lists.lock"
fi

case "$mode" in
	setup)
		deps=$4
		box=$5
		target=$6
		triplet=$7
		template=$8
		exec 9> "$host/.boxmodels.lock" && flock 9
		if [ -e "$host/.boxmodel" ] || [ -e "$host/.target-dir" ]; then
			move_over "$deps"
		fi
		bin=$host/boxmodels/$box/bin
		mkdir -p "$bin" || exit 1
		sed -e "s|@TARGET_DIR@|$target|g" -e "s|@PKGCONF@|$host/bin/pkgconf|g" "$template" > "$bin/.pkg-config.new" || exit 1
		if cmp -s "$bin/.pkg-config.new" "$bin/pkg-config"; then
			rm -f "$bin/.pkg-config.new"
		else
			chmod 755 "$bin/.pkg-config.new" && mv -f "$bin/.pkg-config.new" "$bin/pkg-config" || exit 1
		fi
		[ "$(readlink "$bin/$triplet-pkg-config")" = pkg-config ] || ln -sfn pkg-config "$bin/$triplet-pkg-config"
		# TARGET_DIR is in the build directory of the box, TARGET_BASE/<box>
		# a link to it; before, TARGET_DIR was TARGET_BASE/<box> itself:
		# moved over, with its stamps and file lists it stays as it is
		link=$9
		rel=${10}
		if [ -n "$link" ]; then
			if [ -d "$link" ] && [ ! -L "$link" ]; then
				if [ -e "$target" ]; then
					echo "host-boxmodel.sh: both $link and $target are there; 'make clean' for $box" >&2
				else
					mkdir -p "${target%/*}" && mv "$link" "$target" || exit 1
				fi
			fi
			if [ ! -e "$link" ] || [ -L "$link" ]; then
				[ "$(readlink "$link")" = "$rel" ] || { mkdir -p "${link%/*}" && ln -sfn "$rel" "$link"; } || exit 1
			fi
		fi
	;;
	*)
		echo "host-boxmodel.sh: unknown mode '$mode'" >&2
		exit 1
	;;
esac
exit 0
