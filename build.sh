#!/bin/sh
# Builds the Android APK from your own Assassin's Creed (PC, GOG Director's Cut 1.02) installation, in Docker.
#   ./build.sh "/path/to/Assassins Creed"       (the extracted game folder)
#   ./build.sh "/path/to/AssassinsCreed.zip"    (or a ZIP of it)
# Result: out/AssassinsCreed-Android-<version>.apk   (see README.md)
set -e
cd "$(dirname "$0")"
GAME=${1:?usage: ./build.sh <game folder or ZIP>}
[ -e "$GAME" ] || { echo "$GAME does not exist"; exit 2; }
GAME_ABS=$(cd "$(dirname "$GAME")" && pwd)/$(basename "$GAME")
# The Android SDK/NDK tools only exist for x86-64 Linux; on ARM hosts (Apple Silicon) Docker emulates it.
docker build --platform linux/amd64 -t ac-build build
mkdir -p work/home
docker run --rm --platform linux/amd64 -u "$(id -u):$(id -g)" -e HOME=/w/work/home \
  ${JOBS:+-e JOBS=$JOBS} ${LIFT_JOBS:+-e LIFT_JOBS=$LIFT_JOBS} \
  ${GUEST_OPT:+-e GUEST_OPT=$GUEST_OPT} ${GUEST_HOT_OPT:+-e GUEST_HOT_OPT=$GUEST_HOT_OPT} \
  -v "$PWD:/w" -v "$GAME_ABS:/game:ro" ac-build sh /w/tools/build_all.sh /game
