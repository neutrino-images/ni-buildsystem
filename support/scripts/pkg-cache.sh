#!/bin/bash
#
# pkg-cache.sh store PKG FINGERPRINT ARCHIVE INDEX TARGET_DIR HOST_BOXMODEL_DIR LISTDIR NESTED
# pkg-cache.sh restore PKG ARCHIVE TARGET_DIR HOST_BOXMODEL_DIR LISTDIR
# pkg-cache.sh nested ARCHIVE
#
# The build archive of a target package (package/pkg-cache.mk).
#
# store packs what PKG put into TARGET_DIR and HOST_BOXMODEL_DIR (the part
# of HOST_DIR for the box: config scripts, Qt's host tools), by its file lists
# (pkg-files.sh) LISTDIR/PKG.target-list and LISTDIR/PKG.host-list, as
# they are there, unstripped, to ARCHIVE (a .tar.gz with target/, host/ and
# meta/: the lists, PKG.target-overwrites, the packages from the file NESTED, which PKG
# built in hooks); then it writes FINGERPRINT to INDEX.
#
# restore puts the files back. A file that is there already and in the list
# of another package stays, unless PKG overwrote it when it was built
# (PKG.target-overwrites): as when it was built, after that package, which keeps it
# (or before: then that one overwrites it again). Directories of the list
# are made with their mode. Files for HOST_BOXMODEL_DIR are put back as
# they are; of an archive made before that (host/ was HOST_DIR then, and
# could have files of host packages: no meta/host-boxmodel) only the config
# scripts in bin, and all of Qt (qt5*), which are for the box.
#
# nested prints the packages PKG built in hooks.

LC_ALL=C
set -o pipefail

die() { echo "pkg-cache.sh: $*" >&2; exit 1; }

# the work directory and the archive being written, removed on exit; not
# local in the functions, as the trap runs after they return
tmp=
partial=
trap 'rm -rf "$tmp" ${partial:+"$partial"}' EXIT

# the paths of a list that are there, as ./path
existing() # dir list
{
	[ -f "$2" ] || return 0
	while IFS= read -r f; do
		[ -n "$f" ] || continue
		if [ -e "$1$f" ] || [ -L "$1$f" ]; then printf '.%s\n' "$f"; fi
	done < "$2"
}

store()
{
	local pkg=$1 fp=$2 archive=$3 index=$4 tdir=$5 hdir=$6 listdir=$7 nested=$8
	[ -f "$listdir/$pkg.target-list" ] || die "$pkg has no file list"
	mkdir -p "${archive%/*}" "${index%/*}" || exit 1
	# next to the archive, not in /tmp, which may be small; target and host
	# are links, so one tar makes the archive, without a copy
	tmp=$(mktemp -d "${archive%/*}/.store.XXXXXX") || exit 1
	partial=$archive.tmp
	mkdir -p "$tmp/meta" || exit 1
	ln -s "$tdir" "$tmp/target" && ln -s "$hdir" "$tmp/host" || exit 1

	existing "$tdir" "$listdir/$pkg.target-list" > "$tmp/target.list"
	existing "$hdir" "$listdir/$pkg.host-list" > "$tmp/host.list"
	sed 's/^\.//' "$tmp/target.list" > "$tmp/meta/target.list"
	sed 's/^\.//' "$tmp/host.list" > "$tmp/meta/host.list"
	[ -f "$listdir/$pkg.target-overwrites" ] && cp "$listdir/$pkg.target-overwrites" "$tmp/meta/overwrites"
	[ -s "$nested" ] && sort -u "$nested" > "$tmp/meta/nested"
	echo "$fp" > "$tmp/meta/fingerprint"
	: > "$tmp/meta/host-boxmodel"

	{
		sed 's,^\.,target,' "$tmp/target.list"
		sed 's,^\.,host,' "$tmp/host.list"
		echo meta
		(cd "$tmp" && find meta -mindepth 1)
	} > "$tmp/members"
	tar -C "$tmp" --no-recursion --numeric-owner -czf "$archive.tmp" -T "$tmp/members" || exit 1
	mv -f "$archive.tmp" "$archive" || exit 1
	partial=
	echo "$fp" > "$index" || exit 1
	echo "pkg-cache.sh: $pkg: $(wc -l < "$tmp/target.list") files, $(wc -l < "$tmp/host.list") in HOST_BOXMODEL_DIR, into ${archive##*/}"
}

# the package whose list has the path, but PKG
owner() # listdir pkg path
{
	local l
	for l in "$1"/*.target-list; do
		[ -e "$l" ] && [ "$l" != "$1/$2.target-list" ] || continue
		if grep -qxF "$3" "$l"; then
			l=${l##*/}
			echo "${l%.target-list}"
			return
		fi
	done
}

restore()
{
	local pkg=$1 archive=$2 tdir=$3 hdir=$4 listdir=$5
	local f o skipped=0
	[ -f "$archive" ] || die "$archive does not exist"
	# next to the archive, not in /tmp, which may be small
	tmp=$(mktemp -d "${archive%/*}/.restore.XXXXXX") || exit 1
	tar -C "$tmp" -xpzf "$archive" || exit 1
	: > "$tmp/copy"
	: > "$tmp/dirs"

	while IFS= read -r f; do
		[ -n "$f" ] || continue
		if [ -d "$tmp/target$f" ] && [ ! -L "$tmp/target$f" ]; then
			mkdir -p "$tdir$f" && chmod "$(stat -c %a "$tmp/target$f")" "$tdir$f" || exit 1
			printf '%s\n' "$f" >> "$tmp/dirs"
			continue
		fi
		if [ -e "$tdir$f" ] || [ -L "$tdir$f" ]; then
			o=$(owner "$listdir" "$pkg" "$f")
			if [ -n "$o" ] && ! grep -qxF "$f $o" "$tmp/meta/overwrites" 2>/dev/null; then
				echo "pkg-cache.sh: $pkg: $f stays, of $o" >&2
				skipped=$((skipped + 1))
				continue
			fi
			if [ -d "$tdir$f" ] && [ ! -L "$tdir$f" ]; then
				die "$pkg: $f is a directory in TARGET_DIR"
			fi
			rm -f "$tdir$f" || exit 1
		fi
		printf '%s\n' "${f#/}" >> "$tmp/copy"
	done < "$tmp/meta/target.list"
	# all in one, not a cp for each file
	if [ -s "$tmp/copy" ]; then
		tar -C "$tmp/target" -cf - --no-recursion --verbatim-files-from -T "$tmp/copy" | \
			tar -C "$tdir" -xpf - || exit 1
	fi

	: > "$tmp/hostcopy"
	if [ -f "$tmp/meta/host.list" ]; then
		while IFS= read -r f; do
			[ -n "$f" ] || continue
			[ -e "$tmp/host$f" ] || [ -L "$tmp/host$f" ] || continue
			if [ ! -f "$tmp/meta/host-boxmodel" ]; then
				case "$pkg:$f" in
					*:/bin/*pkg-config) continue ;;
					qt5*:*) ;;
					*:/bin/*/*) continue ;;
					*:/bin/*-config) ;;
					*) continue ;;
				esac
			fi
			printf '%s\n' "${f#/}" >> "$tmp/hostcopy"
		done < "$tmp/meta/host.list"
	fi
	if [ -s "$tmp/hostcopy" ]; then
		mkdir -p "$hdir" || exit 1
		tar -C "$tmp/host" -cf - --no-recursion --verbatim-files-from -T "$tmp/hostcopy" | \
			tar -C "$hdir" -xpf - || exit 1
	fi
	# what it put where, for pkg-files.sh restored: the file lists without
	# snapshots of TARGET_DIR and HOST_BOXMODEL_DIR
	mkdir -p "$listdir" || exit 1
	{ cat "$tmp/dirs"; sed 's|^|/|' "$tmp/copy"; } > "$listdir/$pkg.target-restored" || exit 1
	sed 's|^|/|' "$tmp/hostcopy" > "$listdir/$pkg.host-restored" || exit 1
	echo "pkg-cache.sh: $pkg: $(grep -c . "$tmp/meta/target.list") files$( [ $skipped -eq 0 ] || echo ", $skipped of them left") from ${archive##*/}"
}

nested()
{
	[ -f "$1" ] || exit 0
	tar -xzOf "$1" meta/nested 2>/dev/null | tr '\n' ' '
	return 0
}

cmd=$1
shift
case "$cmd" in
	store) [ $# -eq 8 ] || die "store needs 8 arguments"; store "$@" ;;
	restore) [ $# -eq 5 ] || die "restore needs 5 arguments"; restore "$@" ;;
	nested) [ $# -eq 1 ] || die "nested needs 1 argument"; nested "$@" ;;
	*) die "unknown command '$cmd'" ;;
esac
