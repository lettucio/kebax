#!/bin/sh
# verify that nukleo and kapa agree on the syscall ABI:
# the syscall numbers (SYS_*) and the error numbers (E*)

set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
nukleo=${NUKLEO:-"$root/nukleo"}
kapa=${KAPA:-"$root/kapa"}

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM

extract() {
    awk -v re="$2" '$0 ~ "^[[:space:]]*#define[[:space:]]+" re "[[:space:]]" {
        name = $2
        $1 = ""
        $2 = ""
        sub(/^[[:space:]]+/, "")
        sub(/[[:space:]]*\/\/.*$/, "")
        sub(/[[:space:]]+$/, "")
        print name "=" $0
    }' "$1" | LC_ALL=C sort
}

compare() {
    label=$1; kernel_abi=$2; kapa_abi=$3; pattern=$4

    for file in "$kernel_abi" "$kapa_abi"; do
        if [ ! -f "$file" ]; then
            echo "error: missing ABI header: $file" >&2
            exit 1
        fi
    done

    extract "$kernel_abi" "$pattern" > "$tmp/kernel"
    extract "$kapa_abi" "$pattern" > "$tmp/kapa"

    if ! diff -u --label "$kernel_abi" --label "$kapa_abi" \
            "$tmp/kernel" "$tmp/kapa"; then
        echo "error: $label drift between nukleo and kapa" >&2
        exit 1
    fi

    entries=$(wc -l < "$tmp/kernel" | tr -d ' ')
    echo "$label: ok ($entries entries)"
}

compare "syscall ABI" "$nukleo/src/lib/syscall.h" \
        "$kapa/include/kebax/syscall.h" 'SYS_[A-Z0-9_]+'
compare "clock ABI" "$nukleo/src/lib/syscall.h" \
        "$kapa/include/kebax/syscall.h" 'CLOCK_[A-Z0-9_]+'
compare "errno ABI" "$nukleo/src/lib/errno.h" \
        "$kapa/include/kebax/errno.h" 'E[A-Z0-9]+'
