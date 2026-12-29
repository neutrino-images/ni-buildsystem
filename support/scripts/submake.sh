#!/bin/sh
#
# submake.sh MAKE [ARGS...]
#
# Runs MAKE without the jobserver of the make that started it. Started
# from a recipe line in which make sees no $(MAKE) - as in
# $(call autotools-package), the recipe of nearly every package - the
# jobserver's descriptors are closed for it, and it built with -j1
# ("jobserver unavailable"). Without the jobserver in MAKEFLAGS and with
# the -jN of ARGS (package/Makefile.in), it starts one of its own; all
# else in MAKEFLAGS (-n, -s, -k, variables on the command line) stays.
#

MAKEFLAGS=$(printf '%s' "$MAKEFLAGS" | sed -e 's/ *--jobserver-\(auth\|fds\)=[^ ]*//g')
export MAKEFLAGS

exec "$@"
