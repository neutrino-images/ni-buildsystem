#!/bin/sh
#
# kernel-fixups.sh <kernel source dir>
#
# The toolchain parts of kernel_fixups_apply() of oe-alliance
# (meta-oe/classes/kernel-fixups.bbclass): fixes for building the old box
# kernels with new compilers and binutils, detected by content, so they
# apply to every kernel version that needs them and to no other.
#
# Left out: the SMB3 default dialect and the NFS rsize/wsize change of
# oe-alliance, which change behaviour, and the yylloc fix, which is
# LINUX_FIX_YYLLOC in kernel.mk.

S="$1"

if [ ! -d "$S" ]; then
	echo "kernel-fixups: no kernel source dir '$S'" >&2
	exit 1
fi

note() {
	echo "kernel-fixups: $*"
}

# unifdef with C23 host compilers: constexpr is a keyword there
# (upstream renamed the variable to constexpression)
if [ -f "$S/scripts/unifdef.c" ] && grep -q '^static bool[[:space:]]*constexpr;' "$S/scripts/unifdef.c"; then
	sed -i 's/\bconstexpr\b/constexpression/g' "$S/scripts/unifdef.c"
	note "applied unifdef constexpr fix"
fi

# ARM assembler: Sun/Solaris style section flags #alloc/#execinstr are
# gone in binutils 2.41+; use GNU style "a"/"ax" (ARM: 8933/1)
for f in \
	"$S/arch/arm/boot/bootp/init.S" \
	"$S/arch/arm/boot/compressed/big-endian.S" \
	"$S/arch/arm/boot/compressed/head.S" \
	"$S/arch/arm/boot/compressed/piggy.lzma.S" \
	"$S/arch/arm/mm/proc-v7.S"; do
	if [ -f "$f" ] && grep -q '#alloc' "$f"; then
		sed -i \
			-e 's/,#alloc,#execinstr/, "ax"/' \
			-e 's/, #alloc, #execinstr/, "ax"/' \
			-e 's/,#alloc/, "a"/' \
			-e 's/, #alloc/, "ax"/' \
			"$f"
		note "applied ARM-8933 section flag fix to ${f#$S/}"
	fi
done

# const register variable in the ARM uaccess.h (kernels 3.x/4.x)
UACCESS="$S/arch/arm/include/asm/uaccess.h"
if [ -f "$UACCESS" ] && grep -q 'register const typeof.*(.*) __r2 asm' "$UACCESS"; then
	sed -i 's/register const typeof(\*(p)) __r2 asm/register typeof(*(p)) __r2 asm/' "$UACCESS"
	note "applied const-register fix to uaccess.h"
fi

# GCC 14+ -Werror=address: without SPARSEMEM_EXTREME, mem_section is a
# 2D array whose elements are never NULL; check only with it
MMZONE="$S/include/linux/mmzone.h"
if [ -f "$MMZONE" ] && grep -q 'if (!mem_section\[SECTION_NR_TO_ROOT' "$MMZONE" && \
   ! grep -B1 'if (!mem_section\[SECTION_NR_TO_ROOT' "$MMZONE" | grep -q 'CONFIG_SPARSEMEM_EXTREME'; then
	sed -i '/if (!mem_section\[SECTION_NR_TO_ROOT/{
		i\#ifdef CONFIG_SPARSEMEM_EXTREME
		n
		a\#endif
	}' "$MMZONE"
	note "wrapped mem_section NULL check in SPARSEMEM_EXTREME guard"
fi

# log2 of tools/: the same as include/linux/log2.h
if [ -f "$S/tools/include/linux/log2.h" ] && grep -q '____ilog2_NaN' "$S/tools/include/linux/log2.h"; then
	sed -i '/extern __attribute__((const, noreturn))/,/____ilog2_NaN(void);/d' "$S/tools/include/linux/log2.h"
	sed -i 's/____ilog2_NaN()/1/' "$S/tools/include/linux/log2.h"
	note "applied log2 tools fix"
fi

exit 0
