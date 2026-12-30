#!/bin/bash
# HintsRight.asi, and its test on a pretend game with Wine. Usage: build.sh [out folder]
set -e; cd "$(dirname "$0")"; o="${1:-/tmp/hr}"; mkdir -p "$o"
C="clang --target=x86_64-w64-windows-gnu -fms-extensions -O2 -s -fuse-ld=lld -Wall"
$C -shared -o "$o/HintsRight.asi" hintsright.c
$C -shared -o "$o/ViceHook.dll" vh.c; $C -o "$o/t.exe" t.c -Wno-unused-function
cd "$o"; mkdir -p wh; W="env -i HOME=$o/wh PATH=/usr/bin:/bin WINEDEBUG=-all /usr/lib/wine/wine64"; $W wineboot -i >/dev/null 2>&1 || true
for i in 0 1 2 3 4 5 6 7 8 9 10; do (timeout 50 $W t.exe $i > out$i 2>&1 || echo "exit $?" >> out$i) & done; wait; cat out? out10
