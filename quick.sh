#!/bin/sh
# Fast rebuilds without lifting the game again (see tools/quick_build.sh), in the same Docker image as build.sh.
#   ./quick.sh save    once, after a full ./build.sh: keep the compiled game code in work/prebuilt/
#   ./quick.sh         rebuild the APK from work/prebuilt/ + the current runtime, bridge, DXVK and app
set -e
cd "$(dirname "$0")"
SCRIPT=tools/quick_build.sh
[ "$1" = save ] && SCRIPT=tools/save_prebuilt.sh
docker build --platform linux/amd64 -q -t ac-build build > /dev/null
mkdir -p work/home
docker run --rm --platform linux/amd64 -u "$(id -u):$(id -g)" -e HOME=/w/work/home \
  ${JOBS:+-e JOBS=$JOBS} -v "$PWD:/w" ac-build sh /w/$SCRIPT
