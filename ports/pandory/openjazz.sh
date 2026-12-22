#!/bin/sh
# OpenJazz launcher for Pandory DX. Lives in <card>/roms_pandory/scripts/; the game is in <card>/pandory/openjazz/.
# Put the Jazz Jackrabbit data files in <card>/pandory/openjazz/data/ (see README.txt there).
# Logs to openjazz.log in the game folder; an empty file named "nolog" there stops that.
BIN_NAME="OpenJazz"
GAME_DIR=""
for DIR in \
    "/media/usb0/pandory/openjazz" \
    "/media/sdcard/pandory/openjazz" \
    "/mnt/sdcard/pandory/openjazz" \
    "/media/mmcblk1p1/pandory/openjazz"
do
    if [ -x "${DIR}/${BIN_NAME}" ]; then GAME_DIR="$DIR"; break; fi
done
if [ -z "$GAME_DIR" ]; then echo "ERROR: Could not find ${BIN_NAME}" >&2; exit 1; fi
cd "$GAME_DIR" || exit 1
for GOV in /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor; do
    echo performance > "$GOV" 2>/dev/null
done
LOG="${GAME_DIR}/openjazz.log"
[ -e "${GAME_DIR}/nolog" ] && LOG=/dev/null
echo "governor: $(cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor 2>/dev/null)" > "$LOG"
echo "stack limit: $(ulimit -s), $(grep -E 'MemFree' /proc/meminfo 2>/dev/null | head -1)" >> "$LOG"
# Sound: the stock sound setup, then the stock card (SDL's "default" can be busy).
[ -x /usr/bin/av_config_hp.sh ] && /usr/bin/av_config_hp.sh --set-playback internal >/dev/null 2>&1
amixer cset name='Playback Path' 'HP' >/dev/null 2>&1
AUDIODEV=internal; export AUDIODEV
HOLD=""; for P in $(fuser /dev/snd/pcmC*p 2>/dev/null); do case "$P" in *[!0-9]*) continue;; esac; HOLD="$HOLD $P($(cat /proc/$P/comm 2>/dev/null))"; done
echo "audio: /tmp/alsa_device.cfg = $(cat /tmp/alsa_device.cfg 2>/dev/null), AUDIODEV=$AUDIODEV, card held by:${HOLD:- nobody}" >> "$LOG"
echo "volume: mixer at $(amixer cget name='Master Playback Volume' 2>/dev/null | sed -n 's/.*: values=//p')" >> "$LOG"
# export SDL_GAMECONTROLLERCONFIG="<GUID>,<name>,a:b0,b:b1,...,platform:Linux,"   # if the buttons are not a known controller
# OPENJAZZ_SCALE=fit or stretch changes the integer picture scale.
# OPENJAZZ_PROFILE=1 logs frame timing every 120 frames; add "#" in front once the speed is settled.
export OPENJAZZ_PROFILE=1
set --
[ -d "${GAME_DIR}/data" ] && set -- data/
HOME="$GAME_DIR" ./"$BIN_NAME" "$@" >> "$LOG" 2>&1
EXIT_CODE=$?
echo "${BIN_NAME} exit code: $EXIT_CODE (128 + n: killed by signal n)" >> "$LOG"
exit "$EXIT_CODE"
