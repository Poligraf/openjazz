#!/bin/sh
# Profile-guided build for the Pandory DX, trained under qemu with scripted play.
# Usage: sh ports/pandory/pgo.sh <Jazz data folder> [--sdk DIR] [--out DIR]
# The profile stays in the build folder; no game data goes into the program.
set -e
SRC=$(cd "$(dirname "$0")/../.." && pwd)
[ -f "$1/PANEL.000" ] || { echo "usage: $0 <Jazz data folder> [--sdk DIR] [--out DIR]" >&2; exit 2; }
DATA=$(cd "$1" && pwd)/; shift
SDK=/opt/pandorydx
OUT=$SRC/build/pandory
while [ $# -gt 0 ]; do
	case $1 in
		--sdk) SDK=$2; shift 2 ;;
		--out) OUT=$2; shift 2 ;;
		*) echo "unknown option $1" >&2; exit 2 ;;
	esac
done
ARCH="-mcpu=cortex-a7 -mfpu=neon-vfpv4 -mfloat-abi=hard -fsigned-char"

configure () { # <extra flags>
	cmake -S "$SRC" -B "$OUT" -G Ninja -DCMAKE_TOOLCHAIN_FILE="$SRC/ports/pandory/linaro_armhf.cmake" \
		-DPANDORY_SDK="$SDK" -DSDL2_DIR="$SRC/ports/pandory/cmake" -DCMAKE_BUILD_TYPE=Release \
		-DPANDORY=ON -DPORTABLE=ON -DSCALE=OFF -DNETWORK=OFF -DCMAKE_CXX_COMPILER_LAUNCHER= \
		"-DCMAKE_C_FLAGS=$ARCH $1" "-DCMAKE_CXX_FLAGS=$ARCH $1" >/dev/null
	cmake --build "$OUT" --target OpenJazz
}

play () { # <key script> <frames of level> <game options...>
	keys=$1; end=$2; shift 2
	W=$(mktemp -d)
	rc=0
	(cd "$W" && HOME="$W" SDL_VIDEODRIVER=dummy SDL_RENDER_DRIVER=software SDL_AUDIODRIVER=disk \
		SDL_DISKAUDIOFILE=/dev/null OPENJAZZ_TEST_KEYS="$keys" OPENJAZZ_TEST_END="$end" \
		timeout 900 qemu-arm-static -L "$SDK/ports/.sysroot" -E LD_LIBRARY_PATH="$SDK/libraries_from_pandoradx" \
		"$OUT/OpenJazz" "$@" "$DATA" >log 2>&1) || rc=$?
	echo "training run $*: exit $rc, $(grep -c 'screen=level' "$W/log") level frames"
	rm -rf "$W"
	[ $rc = 3 ] || { echo "training run failed" >&2; exit 1; }
}

# keys: right=79 left=80 down=81 up=82, A=4 jump, B=5 fire, C=6 weapon, Start=30
PLAYKEYS="L30:79:d"
i=60
while [ $i -lt 1400 ]; do
	PLAYKEYS="$PLAYKEYS;L$i:4:d;L$((i + 25)):4:u;L$((i + 30)):5:d;L$((i + 70)):5:u;L$((i + 80)):6:d;L$((i + 83)):6:u"
	i=$((i + 110))
done
PLAYKEYS="$PLAYKEYS;L700:79:u;L701:80:d;L950:80:u;L951:79:d"

find "$OUT" -name '*.gcda' -delete 2>/dev/null || true
configure "-fprofile-generate -DPANDORY_TEST -DPANDORY_PGO_TRAIN"
# through the real menus, then the game menu and a save
play "40:30:d;43:30:u;100:4:d;103:4:u;140:4:d;143:4:u;180:4:d;183:4:u;215:30:d;218:30:u;L60:30:d;L63:30:u;L90:81:d;L93:81:u;L120:4:d;L123:4:u;L170:4:d;L173:4:u" 400
# straight into levels of several worlds (A picks the difficulty, Start skips the planet)
for spec in 0:0 0:1 1:0 1:1 2:0 2:1 0:2; do
	w=${spec%:*}; l=${spec#*:}
	[ -f "$DATA/LEVEL$l.00$w" ] || continue
	play "40:4:d;43:4:u;100:30:d;103:30:u;$PLAYKEYS" 1500 -w "$w" -l "$l"
done
echo "profiles: $(find "$OUT" -name '*.gcda' | wc -l)"
# functions with test hooks differ from the training build: they get no profile
configure "-fprofile-use -fprofile-correction -Wno-coverage-mismatch -Wno-error=coverage-mismatch"
echo "built with profile: $OUT/OpenJazz"
