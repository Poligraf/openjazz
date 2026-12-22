#!/bin/sh
# Stage and zip the device package. Usage: sh ports/pandory/package.sh <build dir> <output folder> [--sdk DIR]
set -e
SRC=$(cd "$(dirname "$0")/../.." && pwd)
BUILD=$1; DIST=$(mkdir -p "$2" && cd "$2" && pwd)
SDK=/opt/pandorydx
[ "$3" = --sdk ] && SDK=$4
STRIP=$SDK/existing_toolchain_gcc_6.3.1_linaro/bin/arm-linux-gnueabihf-strip
T=$(mktemp -d); G=$T/openjazz/pandory/openjazz
mkdir -p "$G/data" "$G/licenses" "$T/openjazz/roms_pandory/scripts"
cp "$BUILD/OpenJazz" "$G/"; "$STRIP" "$G/OpenJazz"
cp "$SRC/ports/pandory/README.txt" "$G/"
cp "$SRC/COPYING" "$G/LICENSE.txt"
cp "$SRC/doc/licenses.txt" "$G/licenses/"
echo "Put the Jazz Jackrabbit data files in this folder (see ../README.txt)." > "$G/data/PUT-GAME-FILES-HERE.txt"
cp "$SRC/ports/pandory/openjazz.sh" "$T/openjazz/roms_pandory/scripts/"
chmod 755 "$G/OpenJazz" "$T/openjazz/roms_pandory/scripts/openjazz.sh"
rm -f "$DIST/openjazz.zip"
(cd "$T" && zip -q -r -X "$DIST/openjazz.zip" openjazz)
rm -rf "$T"
echo "packaged: $DIST/openjazz.zip"
