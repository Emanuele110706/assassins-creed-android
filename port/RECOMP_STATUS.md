# Assassin's Creed (PC) → Android (arm64) — static recompilation status

Evidence ledger. "Verified" means executed and observed; everything else is marked.

## Gate 0 — target (verified by static inspection, 2026-11-23)

| Item | Evidence |
|---|---|
| Source | GOG installer `setup_assassins_creed_1.02_v2_(german)_(28524)` (.exe + 2 .bin, 6.0 GB), extracted with innoextract 1.9 to `ref/game/` (6.9 GB), originals untouched |
| Main module | `AssassinsCreed_Dx9.exe` PE32 x86, 24,666,760 bytes, SHA-256 `2fa8d50c…a713`, MSVC 2005 (linker 8.0), static CRT |
| Layout | image base 0x00400000, entry 0x00F9F445, `.text` 0x401000–0x167B7B3 (19.4 MB), **no base relocations**, static TLS (0x2A1 bytes, callbacks at 0x0168010C), 14,349 SafeSEH handlers, 178 exports |
| Imports | 260 across 17 DLLs: kernel32 157, user32 32, ws2_32 30, binkw32 14, advapi32 7, d3d9 `Direct3DCreate9`, d3dx9_36 `D3DXGetShaderConstantTable` + `D3DXCheckTextureRequirements`, dsound (ordinals 2, 11), eax.dll #6 (`EAXDirectSoundCreate8`), xinput1_3 (ordinals 2–4), dinput8, winmm, wininet, iphlpapi, ole32, shell32 |
| Graphics choice | DX9 executable (no runtime shader compilation; the DX10 executable imports `D3D10CompileShader`) |
| Data | 18 `DataPC*.forge` archives (6.1 GB), `Videos/*.bik`, `Resources/`, `DefaultBindings.map` |
| Bundled DLLs | `binkw32.dll` (Bink video, 193 KB), `eax.dll` (EAX DirectSound wrapper) |

## Route (decided)

- AOT PE32 with pcrecomp `disasm32` + `lift32` (35548b8 + Trackmania port patches 0001–0021 + own
  0022: pass-1 linear scans stop at already decoded instructions; a 100 KB function went from
  2.4 M decodes / 50 s to 1 s).
- Function seeds without relocations: entry, RTTI virtual methods (27,121), structural vtable
  scan (44,361), exports, TLS callbacks; data-pointer scan and branch closure inside disasm32.
- Runtime from the owner's Trackmania Turbo port (4 GB guest space, machine lock, TLS register
  file, PE loader, strict stops on unimplemented imports/instructions/indirect targets), with
  Assassin's Creed additions in `runtime/src/ac_*.c` (ANSI Win32 variants, INI read/write,
  XInput 1.3 ordinals, D3DX9 constant tables, first-stage audio/Bink stubs).
- Direct3D 9: guest COM bridge from nfsu2-recompiled (MIT) over DXVK native 1.9.2b d3d9
  (Android WSI, BC fallback), one runtime shim per (interface, method) as guest vtable entries.

## Milestones

| Milestone | State |
|---|---|
| M0 target inventoried | **verified** |
| M1 catalog + lift | **verified** 2026-11-23: 151,315 functions (7 discovery rounds, 26 min), 32.0 M lines C in 384 files, 0 lift failures, 348 RECOMP_UNIMPL sites (data decoded as code: arpl/bound/int/BCD/privileged; real x87 `ficom` ×8 and SSE3 `fisttp` ×2 noted), 62 functions with C++ try blocks wrapped (tools/eh_funcs.py), 5 branches into undecoded code guarded |
| M2 desktop host boots game code | **verified** 2026-11-23 (Linux x86-64, Xvfb + lavapipe, run 17): CRT init, 7 engine threads, DARE audio on the DirectSound mixer, DirectInput8, overlapped reads of `DataPC*.forge`, `ScimitarEngineWindowClass` window, Direct3DCreate9 → DXVK device, intro videos requested (skipped by the Bink stub), **title screen "Press Any Key To Continue" rendered** (`work/run17.png`, local only) |
| M3 Android boots game code | **verified on device** 2026-11-23: AYN Odin3 (Snapdragon 8 Elite, Android 15), APK 0.1.0 (152 MB, `libacrecomp.so` 641 MB, -O1, 3 huge cold files -O0), game data in the app's external files dir |
| M4 interactive menu | **verified on device**: title screen 1920x1080 via DXVK on Adreno, "Press Any Key", profile creation with the Android soft keyboard (paced key presses), main menu NEW/CONTINUE/OPTIONS/EXIT, profile + save files written |
| M5 gameplay | **partly verified on device**: NEW loads the first memory (`DataPC_Flashback_Paradise.forge`, ~20 s), Abstergo lab dialogue finishes, Animus training crowd + Masyaf village square render and play with physical controller (walking, camera, crowd interaction) at 30.0 fps (or ~28–36 fps uncapped in crowds). Not yet verified: combat, later memories, full campaign |
| M6 audio, videos, language | **verified on host** 2026-11-23: the game's own `binkw32.dll` is lifted as a module at 0x18000000 (876 functions, 0 lift failures; patch 0024) and plays the logo/intro videos (frames captured); Bink audio runs through the DirectSound mixer (WAV capture: peaks 0.36 during the logo and intro, silence in between). DARE (the game's sound engine) streams a 48 kHz stereo buffer ~85 ms ahead of the play cursor plus 80 DS3D voices. Language: registry emulation (`Language`, `InstallDir`), German/English/French/Italian/Spanish texts verified on the title screen; voice archives the installation lacks fall back to the installed one (GOG DE: German) |

## Build-only evidence (not a game run)

- 2026-11-23: DXVK d3d9 (`libac_dxvk9.a`) and the bridge (`libac_d3d9.a`) compile for Linux
  x86-64 (clang 14) and Android arm64 (NDK r27); 54 DXVK built-in shaders validated for Vulkan 1.1.

## Lifter bugs found with the Unicorn oracle

`tools/diag/replay.py` replays ORIGINAL x86 code from a guest snapshot (runtime hooks in
`runtime/src/ac_game.c`, `AC_DIAG_*` variables) and compares memory with the lifted run.

1. **rep movs with overlapping destination ahead of the source** (patch 0023). Host run 1
   crashed at 0x00928F00 (Judy-array copy loop): JudyLIns returned PPJERR, errno 9 (corrupt),
   Judy line 1629, on insert 845. The oracle ran the same loop from the same snapshot through
   all 2,164 inserts; per-insert results matched up to 844; the only memory difference before
   845 was a 1,200-byte JP table at 0x03B9E740 whose type bytes (0x0A) the original writes at
   insert 753 with `mov [ebp],ebx; mov [ebp+4],edx; mov ecx,0x3e; rep movsd` from ebp to
   ebp+8 (pattern fill). lift32 emitted memmove, which does not replicate. Fixed by
   `recomp_rep_movs` (element-wise in the DF direction when the destination is ahead).
2. **Overlapped file I/O** (runtime): `Gear::AsynchDevice` reads the forge archives with
   OVERLAPPED offsets and events; ReadFile ignored the OVERLAPPED, so the loader waited forever.
   ReadFile/WriteFile now run at the OVERLAPPED offset, complete synchronously, set
   Internal/InternalHigh and signal hEvent; GetOverlappedResult reports EOF/errors.
3. Runtime additions for this boot: DirectSound 8 software mixer with DS3D (`ac_dsound.c`),
   D3D9 volume-texture locks (bridge), extra catalog for indirect-only targets
   (`config/extra_funcs.txt`, `tools/add_extra.sh`; 2 so far).
4. **binkw32.dll** needed 34 more imports (user32 window helpers, gdi32 for its BinkBuffer
   blitter, waveOut for its own sound output, Get{Windows,System}DirectoryA); the game uses
   neither the blitter nor waveOut (frames are copied into D3D textures, sound goes through
   BinkOpenDirectSound), so these answer plausibly without doing anything.
5. **Build memory**: the 251 MB generated file was OOM-killed when compiled next to 13 other jobs;
   the cold files now form their own object library in a ninja pool of depth 1.
6. **Controller detection** (runtime): the game never polled XInput. It looks for game
   controllers with IDirectInput8::EnumDevices(DI8DEVCLASS_GAMECTRL) and only then (for an Xbox
   360 pad, checked with XInputGetCapabilities) polls XInputGetState. The runtime enumerated
   nothing. Controller 0 is now also a DirectInput gamepad presented like Windows presents an
   Xbox 360 pad (VID 045E / PID 028E, X/Y, Rx/Ry, Z = triggers, 10 buttons, POV); host run
   `xin2`: EnumDevices reported → CreateDevice → XInputGetCapabilities(0) → XInputGetState(0)
   polled every frame. The Android touch pad and any controller feed slot 0.
7. **Input device of the profile**: the game reads `[Input] SelectedInput` from the profile's
   `.map` (and `Default.map` before a profile is loaded); unset means keyboard + mouse, and then
   the controller only works after choosing it in Optionen → Steuerung ändern. The runtime now
   answers "Controller (XBOX 360 For Windows)" when the value is unset and controller 0 (a real
   pad or the touch pad) is present; a choice made in the game is written to the `.map` and wins
   (`AC_INPUT=keyboard` keeps the game's default). Device run 0.3.1: intro videos and title
   skipped with A, profile list navigated with the D-pad, main menu with D-pad/A/B, NEU started
   the game - controller only.
8. Background apps on a shared test device can take focus; the game pauses and resumes cleanly
   where it was (verified), though unattended tests can be interrupted.
9. **Stuck cut-scenes = frozen audio clock** (runtime, 0.3.2). The opening lab dialogue looped
   for 10+ minutes on the Odin3. DARE advances dialogue when streamed speech has played, which
   needs moving DirectSound play cursors; those were driven only by the AAudio data callback. Another
   app started a VOICE_COMMUNICATION capture, the audio route
   changed, our stream was disconnected and AAudio never called back again. Now an error callback
   reopens the stream (supervisor thread), and the supervisor mixes into silence whenever no
   callback has come for 100 ms, so game timing never depends on the audio device. First version
   had an unsigned age underflow (callback stamping after `now`) that made the fallback mix in
   parallel; fixed before release. Device run 0.3.2: audio statistics every 10 s without gaps,
   9 buffers / peak 0.64 during the lab dialogue (speech), the dialogue ends after ~5 min and the
   Animus training area loads.
10. **Controller in gameplay verified on device** (0.3.2): menus with D-pad/A/B, left stick walks
   Altaïr into the crowd (next tutorial "Friedliches Stoßen" appears), right stick turns the camera,
   Y switches the camera in the lab dialogue. Measured 30.0 fps (SurfaceFlinger, 33.3 ms per frame).
11. **Checkerboard flicker (fixed in 0.4.3)**. Screen recordings on the Odin3 (Adreno 830, Qualcomm
   driver 512.800.72), analysed frame by frame (`work/rec`, local only):
   - The fault: single frames in which the lower-right half of the picture shows other data in 2 of
     every 3 32-px tiles (diagonal stripes = the 3 GPU slices): a flat colour in the Animus menu, a
     shifted copy of the scene in Masyaf. The game's post-processing (StretchRect of the back buffer,
     ~15 bloom/blur passes, composite back) draws every pass as a 4-vertex `DrawPrimitiveUP` triangle
     strip; its second triangle is exactly that lower-right half. An in-game check (`AC_FRAME_CHECK=1`,
     back buffer sampled to 48x27 before Present) shows the same single-frame jumps, so the fault is in
     the rendered image, not in the recording path (the compositor scans the game layer out as a
     hardware overlay).
   - Measured in the Animus menu, 120 s each: 19-39 glitches without vsync or with the 30 fps limiter;
     barriers in DXVK only reduced them (render-pass barriers 3, full barrier after every render pass
     19, host-write barrier 4, acquire fence 10, GPU idle after every Present 19); 60 fps paced by vsync
     alone showed 0. The driver mechanism stays unknown.
   - **Fix** (`drawQuadAsTriangle` in `gfx/d3d9/d3d9_bridge.cpp`): a UP strip whose 4 vertices form a
     parallelogram of plain floats with constant w is drawn as one triangle covering the same pixels
     (all attributes interpolate linearly, identical image; `AC_UP_TRI=0` turns it off). 30 fps mode:
     0 glitches in 120 s (before 17-39); Animus menu screenshot identical apart from its animation;
     Masyaf crowd walk at 36 fps: 0 in 25 s, post-processing intact.
   - The app also always presents with vsync now (`AC_VSYNC=1`); the 30 fps setting adds the frame
     limiter on top. DXVK experiment switches stay off by default (`AC_VK_RPBARRIER`, `AC_VK_RPFULL`,
     `AC_VK_HOSTBARRIER`, `AC_VK_ACQFENCE`, `AC_VK_PRESENTWAIT`; `gfx/dxvk9/prepare.py`).
   - Diagnostics added: `AC_D3D_TRACE=1|2`, `AC_D3D_DUMP_FILE=<path>` (all D3D9 calls of the next frame
     with vertex data when that file appears), `AC_FRAME_CHECK=1`, DXVK hazard log.
   - Not bugs: white full-screen flashes with a ~0.7 s fade (the game's Animus transitions) and edge
     shimmer on foliage while the camera moves (Multisampling=0).
12. **Dynamic buffer locks (0.4.3)**. The game streams UI and particle vertices through a 32 KB ring,
   locking NOOVERWRITE from the current offset to the end of the buffer (1,274 locks per Animus-menu
   frame, 394 in the Masyaf village square); the bridge copied every locked range in and out (81 MB per
   menu frame, 9.8 MB per Masyaf frame). Dynamic vertex/index buffers now get a persistent guest copy
   and a host mirror; unlock writes back only changed 64-byte chunks, after a DISCARD the locked range
   once (`AC_VB_SHADOW=0` = old path; per-frame statistics in the 5 s frame log). Host: Animus menu
   renders correctly. Odin3, Masyaf village square, same scene: 9.8 MB -> 1.2 MB copied per frame,
   0.37 -> 0.31 ms per frame; frame time unchanged (35.5 ms, 28 fps). The copies were cheap on this
   device (~30 GB/s); the crowd frame time is spent in the recompiled game code itself (earlier
   profile: 81% libacrecomp.so spread over many functions, 10% Adreno driver).
   - Found on the way: the game streams UI/particle vertices through a 32 KB ring buffer, locking
     `NOOVERWRITE` from the current offset to the end of the buffer (1,274 locks per Animus-menu frame);
     the bridge copies each locked range in and out (~80 MB per frame), a CPU cost to remove next.
