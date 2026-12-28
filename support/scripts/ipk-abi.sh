#!/bin/bash
#
# ipk-abi.sh CC
#
# Prints the ABI level of the .ipk add-ons (package/pkg-ipk.mk): the gcc
# and the C library version of the toolchain CC belongs to, as
# gcc<version>-glibc<version>, e.g. gcc16.2.0-glibc2.44, or
# gcc<version>-uclibc<version> for uClibc-ng (cst hd2), which claims to be
# glibc 2.2 in features.h. The image and its
# add-ons are built with that toolchain, and the add-ons need the
# libraries of the image in the versions it brings (libc, libstdc++,
# libgcc_s), so all images of one level can share one feed.
#
# The versions are those of the toolchain in use, which after
# 'make crosstool-restore' need not be those of the crosstool-ng config.
# Prints nothing if it cannot tell them.

cc=$1

gcc=$($cc -dumpfullversion 2>/dev/null) || gcc=$($cc -dumpversion 2>/dev/null)
libc=$(printf '#include <features.h>\n#ifdef __UCLIBC__\nuclibc __UCLIBC_MAJOR__ __UCLIBC_MINOR__ __UCLIBC_SUBLEVEL__\n#else\nglibc __GLIBC__ __GLIBC_MINOR__\n#endif\n' \
	| $cc -E -P -x c - 2>/dev/null | awk '
		$1 == "uclibc" && NF == 4 && $2 ~ /^[0-9]+$/ { v = "uclibc" $2 "." $3 "." $4 }
		$1 == "glibc" && NF == 3 && $2 ~ /^[0-9]+$/ { v = "glibc" $2 "." $3 }
		END { print v }')

[ -n "$gcc" ] && [ -n "$libc" ] || exit 0
echo "gcc$gcc-$libc"
