#!/bin/sh
# verify that nukleo and kapa agree on the syscall ABI

set -eu

root=$(cd "$(dirname "$0")/../.." && pwd)
nukleo=${NUKLEO:-"$root/nukleo"}
kapa=${KAPA:-"$root/kapa"}

kernel_abi="$nukleo/src/lib/syscall.h"
kapa_abi="$kapa/include/kebax/syscall.h"

for file in "$kernel_abi" "$kapa_abi"; do
    if [ ! -f "$file" ]; then
        echo "error: missing ABI header: $file" >&2
        exit 1
    fi
done

extract() {
    awk '/^[[:space:]]*#define[[:space:]]+SYS_[A-Z0-9_]+[[:space:]]/ {
        name = $2
        $1 = ""
        $2 = ""
        sub(/^[[:space:]]+/, "")
        sub(/[[:space:]]*\/\/.*$/, "")
        sub(/[[:space:]]+$/, "")
        print name "=" $0
    }' "$1" | LC_ALL=C sort
}

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM

extract "$kernel_abi" > "$tmp/kernel"
extract "$kapa_abi" > "$tmp/kapa"

if ! diff -u --label "$kernel_abi" --label "$kapa_abi" \
        "$tmp/kernel" "$tmp/kapa"; then
    echo "error: syscall ABI drift between nukleo and kapa" >&2
    exit 1
fi

entries=$(wc -l < "$tmp/kernel" | tr -d ' ')
echo "syscall ABI: ok ($entries entries)"
