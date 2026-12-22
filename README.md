# Dead Air · Crush Depth

Single-station survival typing game for Godot 4.8 stable, standard GDScript. The shipping ZIP is independent of the editor. Open project.godot and run the main scene with F6 from Station.tscn or F5 from anywhere in the project. Allow the initial resource imports to finish first. For Windows export, install the matching official 4.8 stable export templates in the editor and select Windows Desktop in Project > Export. Choose a writable output directory outside this folder. Export is x86-64 release with an embedded pack. No C# runtime, native extension or C++ toolchain is used.

## Release and updates

The Windows game stays native. Cloudflare Workers serves only the download page from public/ (deploy with npx wrangler deploy). Its download button uses the latest published GitHub Release. The game checks the same repository on demand via F5 or the menu button. Starting with 1.0.4 a single click downloads the Windows ZIP into user data, checks the GitHub asset size and SHA-256, then stages only the embedded executable. The verified build runs headlessly to wait for the game to close, swap files and relaunch once. Keep DeadAir.exe in a writable folder with room for two copies plus the previous backup. The previous binary is retained as DeadAir.previous. No browser, admin rights or external installer required. Earlier versions require one manual extraction.

To publish a new Windows build, raise config/version in project.godot (three integers, e.g. 1.0.2) on main. The Windows workflow imports, tests and exports using Godot 4.8, then publishes DeadAir-Win64.zip under the corresponding v-prefixed tag. It needs GitHub Actions and write access to contents. A workflow dispatch can retry an unpublished version.

## Content

- Station.tscn starts station.gd. It assembles the station, fixtures, viewport, lighting and actors at runtime. The editor viewport is empty before running. See CONTROLS.txt.
- signals.gd contains the 49 original English transmissions. The deadline is the slowest remaining AI operator. The difficulty, phrase length, current round and random reaction time determine the deadline.
- panel.gd draws directly into a 1560 x 308 SubViewport on the instrument panel. A second instance draws menus and live statistics.
- art/deck0 through deck3 are prebuilt ArrayMesh sections. The static light and occlusion bake is stored in vertex color. UV2.x selects surface treatment. Hull maps are 1024 px and facial maps 2048 px. The station uses two local shadow casters, simple direct lights, analytic wet reflections, normal maps, fog and CPU particles. It has a small console occluder. Its sightline is intentionally open. No real-time GI or ray tracing.
- rig.gd binds the preconverted resources to Skeleton3D nodes. The suit uses 49 world-space joint channels. The operator uses 22 per glove. The keyboard uses 27. The diver switches between two meshes, with the facial insert visible only around the reveal. Dynamic meshes are not rebuilt on the CPU each frame.
- art/motion.dat contains 1602 little-endian float32 frames at 60 Hz. Each has 93 transforms (X, Y, Z, origin), camera position, forward, up, zoom and visor opening. Frames 0–671 cover approach and withdrawal, 672–1061 cover the chair death. From 1062 each key uses a 20-frame finger clip in LAYOUT order. The face uses eight relative morphs with 43 sets of coefficients in art/expression.dat sampled every fourth attack frame from 138 to 306. The player interpolates the tracks between samples.
- The room, suit, gloves, face, audio and phrases were adapted from the earlier Dead Air authoring files. All required runtime assets are included. The old Unreal and native projects are not dependencies. Texture imports generate S3TC mipmaps. Reimport after changing textures.
- art/routes.dat adds two 390-frame attacks (breach and pin) and a guard sample for interpolation. The original chair track and these alternate tracks use shared visor and facial curves. Attacks are authored, not a physical collision simulation. The gameplay keyboard is reserved for the operator. The suit leaves the stage to the right while the player continues typing.
- dread.gd controls the three pressure levels, the heartbeat, audio filtering, camera, tracking and a director with 20 weighted incidents. Each has a separate cooldown. The previous four incidents are excluded. The main attack avoids consecutive repeats and has a variable delay. The test deliberately replays one fixed attack.
- incidents.gd owns the secondary effects including moving props, steam, a small live reflection viewport, wet prints and glass damage. claw.gd poses the connected arm against the exterior glass. gait.gd uses world-space foot plants and two-link leg solves for both meshes. Keyboard events drive the operator clips independently of the helmet pose. The shader in lens.gdshader uses a projected protected region around the physical typing display.
- Audio is a stereo mix, including synthetic whispered speech. The environment is low-pass filtered during panic. F2 toggles the comfort preset, F3 and F4 can then be changed separately. These are session settings. The attack retains head movement even in comfort mode.

## Validation

Use F9 from the menu to run the same input sequence on the target GPU. It uses wall-clock timings, with separate typing and attack means and a combined P99. Warm up before comparison. The first run may compile shaders.

For optional developer checks after importing the project, run these from the project directory with Godot 4.8:

```
godot --headless --script check.gd
godot --rendering-method gl_compatibility --write-movie preview.avi --fixed-fps 24 -- capture
```

The check covers winning on every difficulty, fault recovery, a timeout, the replay fatal error, all incident IDs, foot planting, helmet stability, release validation, withdrawal and all three camera tracks. Performance counters in a headless test have no graphics meaning. Movie Maker uses synthetic key events in the regular input path and a fixed time step. It does not benchmark the GPU. Use the actual game for measurements. The optional editor-only user argument shots saves selected frames in user data.

Fonts are licensed in Fonts.txt and art/OFL.txt. Godot license details accompany the Windows build.

## Windows audio

F10 in the menu switches between Godot WASAPI and Windows multimedia playback. WaveOut uses the Windows default endpoint. The game routes only its own stereo output to DeadAirAudio.exe over a local pipe, without microphone access. The helper is included in the exported game data, written alongside the portable game on first use and exits when the stream closes. The selection is saved in user data. For local builds run the MinGW command from release.yml before exporting to include WaveOut. The normal WASAPI path runs without the helper. The Windows CI check measures real mix levels from the release build and exercises the pipe and PCM conversion without requiring speakers.
