#!/bin/bash
#
# ipk-abi.sh CC
#
# Prints the ABI level of the .ipk add-ons (package/pkg-ipk.mk): the gcc
# and the glibc version of the toolchain CC belongs to, as
# gcc<version>-glibc<version>, e.g. gcc16.2.0-glibc2.44. The image and its
# add-ons are built with that toolchain, and the add-ons need the
# libraries of the image in the versions it brings (libc, libstdc++,
# libgcc_s), so all images of one level can share one feed.
#
# The versions are those of the toolchain in use, which after
# 'make crosstool-restore' need not be those of the crosstool-ng config.
# Prints nothing if it cannot tell them.

cc=$1

gcc=$($cc -dumpfullversion 2>/dev/null) || gcc=$($cc -dumpversion 2>/dev/null)
glibc=$(printf '#include <features.h>\n__GLIBC__ __GLIBC_MINOR__\n' \
	| $cc -E -P -x c - 2>/dev/null | awk 'NF == 2 && $1 ~ /^[0-9]+$/ { v = $1 "." $2 } END { print v }')

[ -n "$gcc" ] && [ -n "$glibc" ] || exit 0
echo "gcc$gcc-glibc$glibc"
