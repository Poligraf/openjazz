#!/bin/sh
# Cross-build OpenJazz for the Pandory DX. Usage: sh ports/pandory/build.sh [--sdk DIR] [--out DIR]
set -e
SDK=/opt/pandorydx
SRC=$(cd "$(dirname "$0")/../.." && pwd)
OUT=$SRC/build/pandory
while [ $# -gt 0 ]; do
	case $1 in
		--sdk) SDK=$2; shift 2 ;;
		--out) OUT=$2; shift 2 ;;
		*) echo "usage: $0 [--sdk DIR] [--out DIR]" >&2; exit 2 ;;
	esac
done
LAUNCHER=
if command -v ccache >/dev/null 2>&1; then LAUNCHER=-DCMAKE_CXX_COMPILER_LAUNCHER=ccache; fi
cmake -S "$SRC" -B "$OUT" -G Ninja $LAUNCHER \
	-DCMAKE_TOOLCHAIN_FILE="$SRC/ports/pandory/linaro_armhf.cmake" -DPANDORY_SDK="$SDK" \
	-DSDL2_DIR="$SRC/ports/pandory/cmake" -DCMAKE_BUILD_TYPE=Release \
	-DPANDORY=ON -DPORTABLE=ON -DSCALE=OFF -DNETWORK=OFF
cmake --build "$OUT" --target OpenJazz
echo "built: $OUT/OpenJazz"
