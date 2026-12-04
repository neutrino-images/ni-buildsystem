#!/bin/bash
#
# elf-filter.sh - pass on the ELF files of a NUL separated file list
#
# Reads file names separated by NUL (find -print0) on stdin and writes the
# ones that start with the ELF magic, again separated by NUL, e.g.
#   find DIR -type f -print0 | elf-filter.sh | xargs -0 -r strip
# Only bash builtins per file, so it is fast for thousands of files.

LC_ALL=C

while IFS= read -r -d '' f; do
	IFS= read -r -n 4 -d '' magic < "$f" 2>/dev/null || [ -n "$magic" ] || continue
	[ "$magic" = $'\177ELF' ] && printf '%s\0' "$f"
done

exit 0
