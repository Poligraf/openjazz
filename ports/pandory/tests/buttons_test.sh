#!/bin/sh
# Host-native button test. usage: sh buttons_test.sh <folder with Jazz Jackrabbit data> [build dir]
set -e
SRC=$(cd "$(dirname "$0")/../../.." && pwd)
DATA=$1
OUT=${2:-$SRC/build/host-test}
[ -f "$DATA/PANEL.000" ] || { echo "usage: $0 <Jazz data folder> [build dir]" >&2; exit 2; }
g++ -std=c++14 -fsigned-char -Wall -o "${TMPDIR:-/tmp}/oj_keys_test" "$SRC/ports/pandory/tests/keys_test.cpp"
"${TMPDIR:-/tmp}/oj_keys_test"
cmake -S "$SRC" -B "$OUT" -G Ninja -DCMAKE_BUILD_TYPE=Release "-DCMAKE_CXX_FLAGS=-DPANDORY_TEST -fsigned-char" \
	-DPANDORY=ON -DPORTABLE=ON -DSCALE=OFF -DNETWORK=OFF -DCMAKE_DISABLE_FIND_PACKAGE_libxmp=ON >/dev/null
cmake --build "$OUT" >/dev/null
python3 "$SRC/ports/pandory/tests/check_buttons.py" "$OUT/OpenJazz" "$DATA"
