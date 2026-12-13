#!/bin/sh
# fails if a generated abi file is stale: run `make abi`
set -eu
here=$(cd "$(dirname "$0")/.." && pwd)
ok=1
check() {
    if ! "$here/scripts/gen-abi.sh" "$1" | cmp -s - "$here/$2"; then
        echo "error: $2 is out of date, run 'make abi'" >&2
        ok=0
    fi
}
check kernel nukleo/src/lib/abi.h
check user   kapa/include/kebax/abi.h
check asm    kapa/include/kebax/abi.inc

# a syscall number must always be spelled SYS_*
if grep -rnE 'sys_call[0-9]\(\s*(0[xX][0-9a-fA-F]+|[0-9]+)' \
        "$here/nukleo/src" "$here/kapa/src" \
        "$here/komienzo/src" "$here/koncha/src" "$here/utils/src" 2>/dev/null; then
    echo "error: raw syscall number, use SYS_*" >&2
    ok=0
fi

# assembly must include abi.inc instead of defining its own numbers
if grep -rnE '%define\s+(SYS|ERR)_' "$here/nukleo/src" "$here/kapa/src" \
        "$here/komienzo/src" "$here/koncha/src" "$here/utils/src" 2>/dev/null; then
    echo "error: private SYS_/ERR_ define in assembly, %include abi.inc" >&2
    ok=0
fi

[ "$ok" = 1 ] && echo "abi: ok"
[ "$ok" = 1 ]
