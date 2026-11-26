# Changelog

## 0.4.5 — 2026-11-26
- Start screen, import dialogs, settings and touch pad localized in English, German, French,
  Italian and Spanish; follows the device language and switches live from Settings → Language.
- Fixed ZIP import stripping so `Resources/` and `Videos/` are imported cleanly from ZIP archives.
- Release kit: top-level `./build.sh` (folder or ZIP), packed address-only function catalogs in
  `port/catalog/`, full `binkw32.dll` + extra catalog lifting in `tools/build_all.sh`, clean-tree
  audit script, `LICENSE`, `THIRD_PARTY_NOTICES.md`, English and German READMEs.

## 0.4.4 — 2026-11-24
- Dynamic vertex/index buffer shadowing in the D3D9 bridge (copies only changed 64-byte chunks on
  unlock; Masyaf ring-buffer copy volume 9.8 MB → 1.2 MB per frame).

## 0.4.3 — 2026-11-23
- Fixed single-frame checkerboard tile glitches on Adreno 830 by drawing full-screen `DrawPrimitiveUP`
  quads as single triangles (`drawQuadAsTriangle`) and presenting with VSync (`AC_VSYNC=1`).
- Hot-file `-O2` profile (`config/hot_files.txt`, 27 files) alongside `-O0` cold-file pool
  (`config/cold_files.txt`).

## 0.3.2 — 2026-11-23
- AAudio disconnect recovery and silence-fallback audio clock so dialogue and cut-scenes never stall
  if Android reroutes or disconnects the audio stream.
- Verified controller gameplay on device (walking, crowd interaction, camera, 30.0 fps).

## 0.3.1 — 2026-11-23
- DirectInput8 gamepad enumeration + automatic Xbox 360 profile selection when a controller or the
  on-screen touch pad is present.

## 0.2.0 — 2026-11-23
- Statically recompiled `binkw32.dll` (876 functions at `0x18000000`) for logo and intro video
  playback with audio through the DirectSound 8 software mixer (DS3D + AAudio).
- Language selection (German, English, French, Italian, Spanish texts/subtitles) with voice fallback
  to the installed language archives.
- On-screen Xbox-style touch pad and soft-keyboard button for profile names.

## 0.1.0 — 2026-11-23
- First Android arm64 build (`libacrecomp.so` via DXVK 1.9.2b + Vulkan): boots to title screen,
  profile creation, Animus main menu, and loads the first memory on AYN Odin 3.
