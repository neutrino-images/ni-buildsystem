#!/bin/bash
#
# ipk-scripts.sh SELF DATA CONTROL APPLETS FILES KERNEL_VERSION
#
# Writes the scripts (preinst, postinst, prerm, postrm) of the .ipk of SELF
# (package/pkg-ipk.mk), whose files are in DATA, to CONTROL: what the
# buildsystem needs to add, and then the package's own one from
# FILES/SELF.<script>, if there is one.
#
# The applet links of busybox: APPLETS is busybox.links, the paths of its
# applets, as busybox installed it to /usr/share/busybox/busybox.links. A
# path is either a link to busybox or a file of another package (coreutils'
# touch, say), so busybox does not pack them, but makes those missing when
# it is installed, and removes them when it is removed. A package with a
# file at such a path removes the link to busybox before it is installed
# (opkg refuses to overwrite a file of no package), and makes it again
# when it is removed.
#
# Kernel modules: a package with modules runs depmod for KERNEL_VERSION
# after it is installed and removed; it packs no modules.dep and the like
# (IPK_FILES_EXCLUDE).
#
# The scripts work on $PKG_ROOT, which opkg sets to the root it installs
# to, / on the box, or the root filesystem of an image it is made in.
#
# Prints the applets SELF has, one per line, on stderr.

LC_ALL=C

self=$1
data=$2
control=$3
applets=$4
files=$5
kernel_version=$6

applets_on_box=/usr/share/busybox/busybox.links

declare -A gen

if [ -n "$applets" ] && [ -f "$applets" ]; then
	if [ "$self" = busybox ]; then
		[ -f "$data$applets_on_box" ] || \
			{ echo "ipk-scripts.sh: busybox packs no $applets_on_box" >&2; exit 1; }
		while IFS= read -r f; do
			[ -n "$f" ] || continue
			if [ -L "$data$f" ]; then
				rm -f "$data$f"
			fi
		done < "$applets"
		gen[postinst]+='# the links to busybox for its applets, where there is no file
root=${PKG_ROOT%/}
while IFS= read -r f; do
	[ -n "$f" ] || continue
	[ -e "$root$f" ] || [ -L "$root$f" ] && continue
	mkdir -p "$root${f%/*}"
	ln -s /bin/busybox "$root$f"
done < "$root'"$applets_on_box"'"
'
		gen[prerm]+='# the links to busybox for its applets
if [ "$1" = remove ]; then
	root=${PKG_ROOT%/}
	while IFS= read -r f; do
		case "$(readlink "$root$f" 2>/dev/null)" in
			busybox|*/busybox) rm -f "$root$f" ;;
		esac
	done < "$root'"$applets_on_box"'"
fi
'
	else
		mine=$(while IFS= read -r f; do
			[ -n "$f" ] || continue
			if [ -e "$data$f" ] || [ -L "$data$f" ]; then
				[ -d "$data$f" ] && [ ! -L "$data$f" ] || echo "$f"
			fi
		done < "$applets")
		if [ -n "$mine" ]; then
			for f in $mine; do echo "ipk-scripts.sh: $self has $f, an applet of busybox" >&2; done
			list=$(printf '%s\n' $mine | sed 's/^/\t/; s/$/ \\/')
			gen[preinst]+="# files at the paths of applets of busybox: away with the links to it
root=\${PKG_ROOT%/}
for f in \\
$list
; do
	case \"\$(readlink \"\$root\$f\" 2>/dev/null)\" in
		busybox|*/busybox) rm -f \"\$root\$f\" ;;
	esac
done
"
			gen[postrm]+="# the links to busybox again, for the applets of these paths
if [ \"\$1\" = remove ] && [ -e \"\${PKG_ROOT%/}/bin/busybox\" ]; then
	root=\${PKG_ROOT%/}
	for f in \\
$list
	; do
		[ -e \"\$root\$f\" ] || [ -L \"\$root\$f\" ] && continue
		mkdir -p \"\$root\${f%/*}\"
		ln -s /bin/busybox \"\$root\$f\"
	done
fi
"
		fi
	fi
fi

if [ -n "$kernel_version" ] && \
	[ -n "$(find "$data/lib/modules/$kernel_version" -name '*.ko' -print -quit 2>/dev/null)" ]; then
	depmod='# the index of the kernel modules
if [ -d "${PKG_ROOT%/}/lib/modules/'"$kernel_version"'" ]; then
	if [ -n "${PKG_ROOT%/}" ]; then
		depmod -a -b "${PKG_ROOT%/}" '"$kernel_version"'
	else
		depmod -a '"$kernel_version"'
	fi
fi
'
	gen[postinst]+=$depmod
	gen[postrm]+=$depmod
fi

for s in preinst postinst prerm postrm; do
	own=$files/$self.$s
	[ -n "${gen[$s]}" ] || [ -f "$own" ] || continue
	{
		echo '#!/bin/sh'
		if [ -n "${gen[$s]}" ]; then
			echo
			printf '%s' "${gen[$s]}"
		fi
		if [ -f "$own" ]; then
			echo
			sed '1{/^#!/d}' "$own"
		fi
	} > "$control/$s" || exit 1
	chmod 0755 "$control/$s"
done
