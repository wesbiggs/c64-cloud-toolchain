#!/bin/sh
# SPDX-License-Identifier: MIT
# The GTK VICE takes keys: boot test/keys.c in x64sc on its own Xvfb and
# press F1 in its window with xdotool until it exits (see keys.c). Needs
# the GTK build (C64TC_UI=gtk), Xvfb and xdotool.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
out=$(mktemp -d)
xvfb=
vice=
cleanup() {
    [ -z "$vice" ] || kill "$vice" 2>/dev/null || true
    [ -z "$xvfb" ] || kill "$xvfb" 2>/dev/null || true
    rm -rf "$out"
}
trap cleanup EXIT

cl65 -t c64 -O -o "$out/keys.prg" "$here/keys.c"

export DISPLAY=:98
Xvfb "$DISPLAY" -screen 0 1024x768x24 -nolisten tcp >/dev/null 2>&1 &
xvfb=$!
i=0
while [ ! -S /tmp/.X11-unix/X98 ] && [ $i -lt 100 ]; do
    sleep 0.1; i=$((i + 1))
done

# Real speed, no -warp: xdotool presses keys in real time. About a minute
# of cycles, in case F1 never gets there.
x64sc -default -silent +sound -debugcart -limitcycles 60000000 \
      -autostart "$out/keys.prg" >"$out/vice.log" 2>&1 &
vice=$!

sleep 3
while kill -0 "$vice" 2>/dev/null; do
    xdotool key F1 2>/dev/null || true
    sleep 1
done
set +e
wait "$vice"
code=$?
set -e
vice=

case $code in
    0) echo "keys test: passed" ;;
    1) echo "keys test: FAILED, no key arrived (or VICE failed)"; tail -20 "$out/vice.log" ;;
    4) echo "keys test: FAILED, a key arrived, but not F1" ;;
    *) echo "keys test: FAILED, exit $code"; tail -20 "$out/vice.log" ;;
esac
exit $code
