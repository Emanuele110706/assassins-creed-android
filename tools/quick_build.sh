#!/bin/sh
# Fast APK rebuild when only the runtime, the D3D9 bridge, DXVK or the Android app changed: the lifted
# game code comes from work/prebuilt/libac_guest.a (tools/save_prebuilt.sh, after one full build)
# instead of being lifted and compiled again. Runs in the build image:  ./quick.sh
# Changes to the lifter, runtime/include or the guest ABI need a full ./build.sh again.
set -e
ROOT=$(cd "$(dirname "$0")/.." && pwd); cd "$ROOT"
PRE=$ROOT/work/prebuilt/libac_guest.a
[ -f "$PRE" ] || { echo "missing $PRE: run a full ./build.sh and then ./quick.sh save"; exit 1; }
SDK=${ANDROID_SDK:-/sdk}
NDK=$SDK/ndk/27.3.13750724
CMB=$SDK/cmake/3.31.6/bin
step() { echo; echo "=== $(date +%H:%M:%S) $*"; }
step "1/4 third-party sources"
sh tools/fetch_deps.sh
step "2/4 DXVK source"
WANT=$(sha256sum gfx/dxvk9/prepare.py | cut -d' ' -f1)
HAVE=$(cat work/dxvk9-source/ANDROID_PREPARE_SHA256 2>/dev/null || true)
if [ "$WANT" != "$HAVE" ] || [ ! -d work/dxvk9-source/generated ]; then
  python3 gfx/dxvk9/prepare.py third_party/dxvk-native work/dxvk9-source
  python3 gfx/dxvk9/shaders.py work/dxvk9-source
else
  echo "  up to date"
fi
step "3/4 libacrecomp.so (prebuilt game code + runtime, bridge, DXVK)"
BD=$ROOT/work/build-quick
$CMB/cmake -S android/native -B "$BD" -G Ninja -DCMAKE_MAKE_PROGRAM=$CMB/ninja \
  -DCMAKE_TOOLCHAIN_FILE=$NDK/build/cmake/android.toolchain.cmake -DANDROID_ABI=arm64-v8a -DANDROID_PLATFORM=android-29 \
  -DANDROID_STL=c++_static -DCMAKE_BUILD_TYPE=Release -DPREBUILT_GUEST="$PRE" > work/build-quick.cmake.log 2>&1 \
  || { tail -30 work/build-quick.cmake.log; exit 1; }
$CMB/ninja -C "$BD" -j${JOBS:-4}
mkdir -p android/app/src/main/jniLibs/arm64-v8a
$NDK/toolchains/llvm/prebuilt/linux-x86_64/bin/llvm-strip --strip-debug -o android/app/src/main/jniLibs/arm64-v8a/libacrecomp.so "$BD/libacrecomp.so"
step "4/4 APK"
echo "sdk.dir=$SDK" > android/local.properties
export GRADLE_USER_HOME="$ROOT/work/gradle" ANDROID_USER_HOME="$ROOT/work/android-user"
rm -rf android/app/build/outputs/apk android/app/build/intermediates/apk android/app/build/intermediates/incremental/packageDebug
(cd android && sh ./gradlew --no-daemon -q assembleDebug)
VER=$(sed -n 's/.*versionName = "\(.*\)".*/\1/p' android/app/build.gradle.kts)
mkdir -p out
cp android/app/build/outputs/apk/debug/app-debug.apk "out/AssassinsCreed-Android-$VER-quick.apk"
step "done: out/AssassinsCreed-Android-$VER-quick.apk"
ls -la "out/AssassinsCreed-Android-$VER-quick.apk"
