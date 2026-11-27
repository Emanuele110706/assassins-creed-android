# Project: assassins-creed-android

Static recompilation of Assassin's Creed: Director's Cut (PC, GOG 1.02) for Android arm64.
x86 `AssassinsCreed_Dx9.exe` + `binkw32.dll` → C (pcrecomp `lift32`) → NDK clang → `libacrecomp.so`,
own Win32 runtime, Direct3D 9 → DXVK native 1.9.2b → Vulkan, DirectSound 8 software mixer → AAudio.
No Wine/Box64/emulator.

## Source and legal boundary
- Supported build: GOG Director's Cut 1.02 (`port/ref-hashes.sha256`). Extract your own copy (e.g.
  with `innoextract`) into `ref/game/` (gitignored).
- Never commit or publish game files, generated C (`gen/`), `work/`, `out/`, `.so` or APKs.
  The repo holds only own code, tools, patches and address-only function catalogs (`port/catalog/`).
- Run `python3 tools/audit_clean_tree.py` before committing.

## Layout
- `runtime/` portable Win32 runtime (`tm_` prefix kept from the shared base), `runtime/src/ac_*.c`
  = Assassin's Creed additions (ANSI Win32, INI/registry, XInput 1.3, D3DX9 constant tables,
  DirectSound 8 + DS3D software mixer, Bink glue).
- `gfx/d3d9/` guest COM bridge (adapted from nfsu2-recompiled, MIT) + `d3d9_glue.cpp` (vtable thunks).
- `gfx/dxvk9/` DXVK 1.9.2b D3D9-only build + Android WSI (adapted from nfsu2-recompiled, MIT/zlib).
- `host/` Linux x86-64 debug host (Xvfb + lavapipe), `android/` app (package `ch.plum.acrecomp`).
- `port/catalog/` compressed address-only function maps (`tools/catalog_pack.py`).
- `tools/run_lift.py` catalog/lift driver, `tools/lift_dll.py` DLL lifter (`binkw32.dll` at `0x18000000`),
  `tools/patches/pcrecomp/` lifter patches (0001–0026 + `TREE` verification hash).
- Status/evidence ledger: `port/RECOMP_STATUS.md` (keep current; separate host-verified vs device-verified).

## Build
- Full build-it-yourself APK (Docker): `./build.sh "/path/to/Assassins Creed"` (or a ZIP).
- Developer loop (host-dev image `docker/hostdev/Dockerfile`, local overrides in `work/local.env`,
  see `tools/env.sh`):
  - Catalog: `python3 tools/run_lift.py catalog ref/AssassinsCreed_Dx9.exe work/seeds_all.json work/catalog.json`
  - Pack catalog after changes: `python3 tools/catalog_pack.py pack work/catalog.json port/catalog/AssassinsCreed_Dx9.json.xz`
  - Lift: `python3 tools/run_lift.py lift ref/AssassinsCreed_Dx9.exe work/catalog.json gen --shard i/8`
  - Lift extra / Bink: `tools/add_extra.sh`, `python3 tools/lift_dll.py binkw32.dll bk 18000000`
  - Host: `cmake -S host -B work/build-host -G Ninja -DGEN_DIR=/w/gen && ninja -C work/build-host achost`
  - Android `.so`: `ANDROID_SDK=/sdk tools/build_android_so.sh /w/gen`
  - APK: `tools/build_apk.sh` → `out/AssassinsCreed-Android-<ver>.apk`
  - Device: `tools/device.sh install|data|run|log|shot|sh|stop`

## Gotchas
- `pkill -f <pattern>` kills the calling shell when the pattern is in its own command line: use `pkill -f "[r]un_lift"`.
- The EXE has no relocations: seeds come from RTTI, vtables, exports, TLS callbacks and data pointers.
- `config/cold_files.txt`: 3 huge generated files (50–250 MB of C) compile at `-O0` in a ninja pool
  of depth 1 (`cold=1`); at `-O1` clang needs >20 GB RAM each.
- `config/hot_files.txt`: 127 hottest generated files compile at `-O2`; `config/hot_order.txt` packs
  1,427 hot symbols contiguously at the front of `.text` via LLD `--symbol-ordering-file`.
- Lifter bugs: use the Unicorn oracle (`tools/diag/replay.py`, snapshots from `runtime/src/ac_game.c` hooks).
