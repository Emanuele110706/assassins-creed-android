#!/bin/sh
# After one full ./build.sh: keep the compiled lifted game code (work/prebuilt/libac_guest.a) and the
# symbol list of the unstripped libacrecomp.so (work/prebuilt/syms.txt, for tools/perf_agg.py), so
# that tools/quick_build.sh can rebuild the APK without lifting and compiling gen/ again.
# Runs in the build image:  ./quick.sh save    (everything stays in work/, never committed)
set -e
ROOT=$(cd "$(dirname "$0")/.." && pwd); cd "$ROOT"
SDK=${ANDROID_SDK:-/sdk}
BIN=$SDK/ndk/27.3.13750724/toolchains/llvm/prebuilt/linux-x86_64/bin
BD=work/build-android
[ -f "$BD/libacrecomp.so" ] || { echo "no $BD/libacrecomp.so: run a full ./build.sh first"; exit 1; }
mkdir -p work/prebuilt
rm -f work/prebuilt/libac_guest.a work/prebuilt/objects.txt
for d in "$BD/CMakeFiles/ac_guest.dir" "$BD/CMakeFiles/ac_guest_cold.dir"; do
  [ -d "$d" ] && find "$d" -name '*.o' | sort >> work/prebuilt/objects.txt
done
echo "$(wc -l < work/prebuilt/objects.txt) lifted objects"
xargs "$BIN/llvm-ar" qc work/prebuilt/libac_guest.a < work/prebuilt/objects.txt
"$BIN/llvm-ar" s work/prebuilt/libac_guest.a
"$BIN/llvm-nm" -n -C "$BD/libacrecomp.so" > work/prebuilt/syms.txt
date -u +%Y-%m-%dT%H:%MZ > work/prebuilt/BUILT_AT
ls -la work/prebuilt
