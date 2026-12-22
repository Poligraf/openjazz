#!/bin/sh
# Text drawing against the device's SDL 2.0.7 under qemu (the PC's SDL does not
# show the colour key problem). usage: sh text_test.sh <Jazz data folder> [build dir]
set -e
SRC=$(cd "$(dirname "$0")/../../.." && pwd)
SDK=${PANDORY_SDK:-/opt/pandorydx}
[ -f "$1/PANEL.000" ] || { echo "usage: $0 <Jazz data folder> [build dir]" >&2; exit 2; }
DATA=$(cd "$1" && pwd)/
OUT=${2:-$SRC/build/arm-test}
cmake -S "$SRC" -B "$OUT" -G Ninja -DCMAKE_TOOLCHAIN_FILE="$SRC/ports/pandory/linaro_armhf.cmake" \
	-DPANDORY_SDK="$SDK" -DSDL2_DIR="$SRC/ports/pandory/cmake" -DCMAKE_BUILD_TYPE=Release \
	"-DCMAKE_CXX_FLAGS=-DPANDORY_TEST -mcpu=cortex-a7 -mfpu=neon-vfpv4 -mfloat-abi=hard -fsigned-char" \
	-DPANDORY=ON -DPORTABLE=ON -DSCALE=OFF -DNETWORK=OFF >/dev/null
cmake --build "$OUT" --target OpenJazz >/dev/null
W=$(mktemp -d)
(cd "$W" && HOME="$W" SDL_VIDEODRIVER=dummy SDL_RENDER_DRIVER=software SDL_AUDIODRIVER=disk SDL_DISKAUDIOFILE=/dev/null \
	OPENJAZZ_TEST_KEYS="40:30:d;43:30:u;100:4:d;103:4:u" OPENJAZZ_TEST_END=160 OPENJAZZ_TEST_SHOT="130:$W/shot.bmp" \
	timeout 300 qemu-arm-static -L "$SDK/ports/.sysroot" -E LD_LIBRARY_PATH="$SDK/libraries_from_pandoradx" \
	"$OUT/OpenJazz" "$DATA" >log 2>&1) || true
RESULT=0
python3 "$SRC/ports/pandory/tests/check_text.py" "$W/shot.bmp" || RESULT=1
rm -rf "$W"
exit $RESULT
