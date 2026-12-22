#!/bin/sh
# Picture test with the host build from buttons_test.sh.
# usage: sh scaling_test.sh <Jazz data folder> <host test binary> <output folder>
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
DATA=$(cd "$1" && pwd)/
BIN=$(cd "$(dirname "$2")" && pwd)/$(basename "$2")
mkdir -p "$3"; OUT=$(cd "$3" && pwd)
KEYS="40:30:d;43:30:u;100:4:d;103:4:u;140:4:d;143:4:u;180:4:d;183:4:u;215:30:d;218:30:u"
FAIL=0
for SPEC in 640x480:320:240 1280x720:320:240 1024x600:320:240 336x240:320:240 384x224:320:200; do
	SIZE=${SPEC%%:*}; REST=${SPEC#*:}; GW=${REST%:*}; GH=${REST#*:}
	W=$(mktemp -d)
	(cd "$W" && HOME="$W" SDL_VIDEODRIVER=offscreen SDL_RENDER_DRIVER=software SDL_AUDIODRIVER=dummy \
		OPENJAZZ_TEST_WINDOW=$SIZE OPENJAZZ_TEST_KEYS="$KEYS" OPENJAZZ_TEST_END=260 \
		OPENJAZZ_TEST_SHOT="400:$OUT/$SIZE.bmp" timeout 120 "$BIN" "$DATA" >log 2>&1) || true
	grep 'display:' "$W/log" | sed 's/^.*display:/     display:/'
	python3 "$HERE/check_picture.py" "$OUT/$SIZE.bmp" $GW $GH || FAIL=1
	rm -rf "$W"
done
exit $FAIL
