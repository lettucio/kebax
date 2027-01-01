#!/bin/sh
# usage: gen-abi.sh <kernel|user|asm>
# writes the generated header to stdout
set -eu

here=$(cd "$(dirname "$0")/.." && pwd)
case "${1:-}" in
    kernel) types='lib/types.h' ;;
    user)   types='kebax/types.h' ;;
    asm)    types='' ;;
    *) echo "usage: $0 kernel|user|asm" >&2; exit 2 ;;
esac

# nasm include: the same numbers for assembly
if [ "$1" = asm ]; then
    awk '
    BEGIN { print "; GENERATED from abi/abi.def by scripts/gen-abi.sh, do not edit" }
    /^c-begin/ { inc = 1; next }
    /^c-end/   { inc = 0; next }
    inc { next }
    { sub(/[ \t]*#.*/, "") }
    NF == 0 { next }
    $1 == "syscall" { printf "%%define SYS_%-10s %s\n", toupper($2), $3; next }
    $1 == "error"   { printf "%%define ERR_%-8s %s\n", $2, $3; next }
    $1 == "const"   { printf "%%define %-14s %s\n", $2, $3; next }
    ' "$here/abi/abi.def"
    exit 0
fi

# the license header is nukleo's, for now
if [ "$1" = kernel ]; then
    printf '// SPDX-License-Identifier: MIT\n// Copyright (c) 2027 kebax contributors\n\n'
    printf '/*\n * syscall numbers, errors and constants shared with userspace\n */\n\n'
fi

awk -v types="$types" '
function fail(msg) { print "abi.def:" NR ": " msg > "/dev/stderr"; bad = 1; exit 1 }
function esc(s,   out, i, c) {
    out = ""
    for (i = 1; i <= length(s); i++) {
        c = substr(s, i, 1)
        if (c == "\\" || c == "\"") out = out "\\" c
        else out = out c
    }
    return out
}
function claim(kind, name, num) {
    if (name in names) fail("duplicate name " name)
    if (num in nums)   fail("number " num " used twice")
    names[name] = 1; nums[num] = 1
}
BEGIN {
    print "// GENERATED from abi/abi.def by scripts/gen-abi.sh, do not edit"
    print "#ifndef _KEBAX_ABI_H"
    print "#define _KEBAX_ABI_H"
    print ""
    print "#include \"" types "\""
    print ""
}
/^c-begin/ { inc = 1; next }
/^c-end/   { inc = 0; next }
inc        { cbody = cbody $0 "\n"; next }
{ sub(/[ \t]*#.*/, "") }
NF == 0    { next }
$1 == "syscall"  { claim("sys", $2, "s" $3); if ($3 + 0 > top) top = $3 + 0; sys[++ns] = sprintf("#define SYS_%-10s %s", toupper($2), $3); next }
$1 == "reserved" { claim("sys", $2, "s" $3); if ($3 + 0 > top) top = $3 + 0; next }
$1 == "error" {
    if ($2 in names) fail("duplicate name " $2)
    names[$2] = 1
    if ($3 !~ /^-[0-9]+$/) fail("error " $2 ": the number must be negative")
    if ($3 in errn) fail("error number " $3 " used twice")
    errn[$3] = 1
    text = $4; for (i = 5; i <= NF; i++) text = text " " $i
    errs[++ne] = sprintf("#define ERR_%-8s (%s)", $2, $3)
    ecode[ne] = $3; emsg[ne] = text
    next
}
$1 == "const"    {
    if ($2 in names) fail("duplicate name " $2)
    names[$2] = 1
    consts[++nc] = sprintf("#define %-14s %s", $2, $3)
    next
}
{ fail("unknown line: " $0) }
END {
    if (bad) exit 1
    print "// syscall numbers"
    for (i = 1; i <= ns; i++) print sys[i]
    print "#define SYS_MAX        " top "    // highest number in use, reserved ones included"
    print ""
    print "// errors: a syscall returns one of these (all negative) on failure"
    for (i = 1; i <= ne; i++) print errs[i]
    print ""
    print "// constants"
    for (i = 1; i <= nc; i++) print consts[i]
    print ""
    printf "%s\n", cbody
    print "static inline const char* abi_error_text(i64 err) {"
    print "    switch (err) {"
    print "        case 0: return \"ok\";"
    for (i = 1; i <= ne; i++) printf "        case (%s): return \"%s\";\n", ecode[i], esc(emsg[i])
    print "        default: return \"unknown error\";"
    print "    }"
    print "}"
    print ""
    print "#endif"
}' "$here/abi/abi.def"
