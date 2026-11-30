#!/bin/sh
# SPDX-License-Identifier: MIT
# Build test/hello.c, put it on a disk and boot it from the disk in x64sc
# and in x128 (in 64 mode): exits 0 if the toolchain works (see hello.c).
# Uses whatever cl65, c1541, x64sc and x128 are on the PATH.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT

cl65 --version 2>&1 | head -1
x64sc --version 2>&1 | grep -m1 -i vice || true

cl65 -t c64 -O -o "$out/hello.prg" "$here/hello.c"
c1541 -format "hello,ct" d64 "$out/hello.d64" \
      -write "$out/hello.prg" hello >/dev/null

# Boots the disk in the emulator given, with any more options after
# -default (which resets what comes before it), and a cycle limit in case
# it never gets there (the emulator then exits 1). Prints how it went.
boot() {
    name=$1; shift
    set +e
    "$name" -default -silent +sound -warp -debugcart \
         -drive8type 1541 -drive8truedrive \
         -limitcycles 100000000 "$@" \
         -autostart "$out/hello.d64" >"$out/$name.log" 2>&1
    code=$?
    set -e
    case $code in
        0) echo "smoke test, $name: passed" ;;
        1) echo "smoke test, $name: FAILED, it never finished (or VICE failed)"; grep -v "^\(c128\|c64\)\?cartridge\|^CART:\|set_cartridge" "$out/$name.log" | tail -60 ;;
        2) echo "smoke test, $name: FAILED, the screen" ;;
        3) echo "smoke test, $name: FAILED, the character ROM" ;;
        *) echo "smoke test, $name: FAILED, exit $code"; grep -v "^\(c128\|c64\)\?cartridge\|^CART:\|set_cartridge" "$out/$name.log" | tail -60 ;;
    esac
    return $code
}

status=0
boot x64sc || status=$?
# A C128 in 64 mode still starts from its own ROMs, the C128 ones too.
boot x128 -go64 -40col || status=$?
exit $status
