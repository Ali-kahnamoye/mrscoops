# Mr. Scoops: The Last Scoop

A **1-4 player co-op first-person horror** shift inside an abandoned ice-cream factory, built with **Godot 4.8** (Forward+, GDScript) and **Blender 5.3** headless tools.

![Factory render](docs/factory_render.png)

## v25 highlights

- **Anime-styled player character**: the third-person hero is now cel-shaded with two-tone light bands, a warm rim light and an inverted-hull ink outline (`shaders/anime_char.gdshader`, `shaders/anime_outline.gdshader`, `player.gd::_apply_anime_look`) while the factory keeps its realistic PBR/HDR look.

## v24 highlights

- **PBR material language**: every flat-colour prop now goes through `Cfg.pbr` (ramped-noise albedo variation, roughness map 0.45-1.0, noise normal map, anisotropic filtering).
- **Prop kit 11 -> 39 pieces** (28 new headless-Blender GLBs: conveyor, control cabinet, cable tray, duct, crane beam, pallet, crates, beacons, cage lamps, ice blocks, cones, drains, posters, clock, valve wheels...) and ~50 clustered placements in `_decor_v24`.
- **Rendering**: `forward_plus` + canvas_items stretch + 1080p window override, MSAA 2x + TAA on High / FXAA on Medium, cool moon DirectionalLight (shadows on High), tone rebalance bringing 03_spawn luma from 34.0 to 39.8.
- Perf on High @1080p: 94-110 fps; selftest 70/70, v13test 54/54.

## v23 highlights

- **Art pass, phase A**: ACES tonemap, sharper SSAO (1.5 / 2.4 / 1.5 + detail/horizon), SSIL + SSR on High, volumetric fog 0.012 with temporal reprojection, height fog, new glow and adjustment values; new preset table - Low = glow, Medium = + SSAO + volumetric fog, High = + SSR + SSIL.
- Phase H numbers: 107-124 fps on High at 1920x1080, screenshots mean-luma table in the FA report, selftest 70/70, v13test 54/54.

## v22 highlights

- **New Mr. Scoops**: the villain was rebuilt from scratch in Blender from the ice-cream golem concept - cream/pink/chocolate scoop body over exposed ribs, skull head with hollow sockets and glowing amber eyes, needle-tooth maw, cherry and syrup, a broken waffle-cone horn, red bow tie, sprinkles, waffle spikes on shoulders/forearms/shin, long taloned arms dripping syrup, clawed feet in puddles - 10,068 tris, 13-bone rig, 0 unweighted vertices.

## v21 highlights

- **Higgsfield graphics pass**: an AI-generated key art now backs the main menu, the filling-hall and freezer concept paintings back the character select and loading cover, and a Mr. Scoops turnaround sheet ships as the character reference (`assets/art/`, originals in `out/hf`).
- Menu panel made translucent so the art shows through; procedural cartoon logo hidden while key art is on screen.

## v20 highlights

- **FROSTBITE map**: the whole plant was rebuilt from the FROSTBITE design kit - a 30 x 20 m filling hall with 9 m ceilings (Line 1 / Line 2, mixing vats, catwalk, QC lab, staff lockers), the industrial freezer with frost racks and the three mascot statues, the manager's office on a raised mezzanine, and the basement with the boiler room, mascot archive and secret recipe room - all connected by the C1 / S1 / B1 / D2 corridors.
- Every objective, pickup, seat, golden scoop and hint was re-seated in the new rooms; lighting, fog, wall styles and decor are set per zone.
- Design kit reference (PDFs + SVG floor plans) in `docs/frostbite-design/`, layout table in `docs/frostbite-map.md`.

## v19 highlights

- **Flashlight fixed**: the old GLB viewmodel was hiding the handheld torch and blocking its beam; the light now sits in front of the lens (measured centre luminance 64.5 off -> 69.0 on).
- **Taller ceilings**: production hall 8.8 m, warehouse 7.6 m, corridors 4.1 m, safe room 3.9 m - lights scale with the room height.
- **Progress-driven hunter mode**: every 10 minutes when nothing has been done, down to every 45 s in the final chase; early on Mr. Scoops mostly ignores you walking past, late game he never does.
- **HP = 1**: one hit and you are down. **Jump scare** (face slam + synth screech) whenever he catches you.
- `docs/video-ai-prompts.md`: ready-to-paste prompts (8 intro + 4 victory shots) for video-AI tools.

## v18 highlights

- **Settings inside the ESC pause menu**: pause -> SETTINGS opens the full options mid-game (graphics preset, display, V-Sync, render scale, FOV, FPS limit, complete key mapping) plus the AUDIO / INPUT / ACCESSIBILITY page; the game stays paused, ESC/BACK returns to the pause panel and every change applies instantly.
- **Villain-mode music**: four synthesised loops - calm (patrol), suspicious (search), hunt (150 BPM drive) and feast - crossfaded live by Mr. Scoops' state, ducked in the safe room.

## v17 highlights

- **Mr. Scoops rebuilt**: 2.95 m, leaner and stretched, fresh 13-bone skeleton with clean skinning and procedural bone posing; new **FEAST** state after a kill (22 s, blind and deaf to you); in **HUNTER MODE** the building lights stutter and his sprinting footsteps echo from everywhere.
- **State-driven ambience**: looping plant hum, hunt tension layer, hunt footsteps and a feeding growl mixed live by his state and distance.
- **Handheld flashlight** in one gloved hand (new viewmodel) — F toggles the light *and* the lens; switching it off cuts his sight range to 55%.
- **Night windows**: 50 windows on the outer walls look out to a starry sky, moon and treeline.
- Fixed: the gate's orange interactable box no longer blocks the doorway after opening.

## v16 highlights

- **HOW TO PLAY** page (controls from your live key bindings, the plan, rules & tips, about), **RECORDS** page (local stats + 6 achievements: First Shift, Crew of Four, Golden Hunter, Untouchable, Speed Shift, Blade Master) and a first-run auto guide.
- **Settings page 2**: master volume, mouse sensitivity, screen-shake accessibility scale (0/50/100%) and reset-all.
- **Pause menu CONTROLS card** (F1), **co-op TEAM HUD** (HP / DOWN per player), loading cover before the shift.
- Local profile saved to `user://profile.cfg`; no account, no telemetry.

## v15 highlights

- **Story intro cutscene** (75 s, Ogg Theora, skippable) plays before the first shift: CHILLBITE's founding, the Batch 13 incident, the four-person crew, the 5-step plan and the rules.
- **SAFE ROOM (loading dock)**: you spawn outside the plant behind a sealed gate. Nothing works there (no interactions, no abilities, no noise) and Mr. Scoops cannot see, hear or path to you. Press E on the gate to enter — the shift and the danger start there. Co-op host opens the gate for everyone (state synced in snapshots).

## What is in the game

- **Old-factory plant**: 24 rooms on a 64x42 grid - production hall (6.4 m ceiling), warehouse (5.6 m, raised loading platform), packaging, generator room, lab, cooler, control room, pipe room, storage, break room, pantry, lobby, corridors - with **varied ceiling heights**, **raised floors with ramps**, **354+ extra props** (pipes, ducts, chains, hooks, lockers, panels, vents, extinguishers, crates, pallets, barrels, cones, oil stains, workbenches, corner downpipes).
- **Atmosphere**: exponential + volumetric fog, per-lamp haze cones, 12 ground-mist volumes, 16 dust-mote emitters, flickering lights, lens post-processing (vignette / film grain / chromatic aberration), PSSM 4-split shadows, SSR on wet floor patches, POM floor, ripple puddles, clearcoat gold flakes, AgX-era tone grading.
- **Mr. Scoops**: patrol -> investigate noise -> hunt -> search AI with HUNTER MODE, sight/hearing, lures and a trap in the production hall.
- **Mission chain**: formula -> 3 ingredients -> pipes / fuse / main power / cooler -> STANDBY -> HATCH -> bell -> lever -> ending -> credits -> QC scene.
- **Co-op (LAN, up to 4 players)**: host-authoritative ENet (UDP 7777). Host runs the simulation and broadcasts snapshots; clients move their own character, pick up items through the host, and see each other's avatars. Each player picks one of four characters with their own ability.
- **Player verbs**: walk / sprint / crouch (quiet) / sit on chairs (10 seats) / interact / ability / spirit blade / flashlight / third-person toggle / pause menu (ESC).
- **Game feel**: trauma-based screen shake, hit-stop, FOV kick on sprint, hit feedback tiers (from the *awesome-gamedev-skills* game-feel skill).

## Run

Download the latest release (`MrScoops.exe`, Windows x64, no install needed) or open `project/project.godot` in Godot 4.8.

## Build from source

```bash
godot --headless --path project --import
godot --headless --path project --export-release "Windows Desktop" out/MrScoops.exe
```

## Controls

| Key | Action |
|---|---|
| WASD / mouse | move / look |
| Shift | sprint (loud) |
| C / Ctrl / Alt | crouch (quiet) |
| E | interact / sit / stand / revive |
| Q | character ability |
| LMB | swing spirit blade |
| F | flashlight |
| V | third-person view |
| ESC | pause menu |

## Co-op (LAN)

1. Everyone on the same LAN / hotspot.
2. Host: `MrScoops.exe` -> **HOST CO-OP 4P** -> pick a character -> share the LAN IP.
3. Friends: **JOIN CO-OP** -> type the host IP -> CONNECT -> pick a character.
4. Host presses **START CO-OP (n)**. UDP 7777 must be open on the host.

## Tests

```bash
MrScoops.exe -- --selftest --shots=out/screens   # 70 checks + 21 screenshots
MrScoops.exe -- --v13test                         # 14 checks: crouch, sit, pause, game-feel
MrScoops.exe -- --perf                            # 5-position FPS probe
MrScoops.exe -- --nettest-host                    # co-op test (with --nettest-client=<ip>)
```

## Project layout

- `project/` - Godot 4.8 game (scripts, shaders, GLB assets, portraits, sprites)
- `tools/` - Blender 5.3 headless tools (model/prop generation, `render_factory.py` diorama render)
- `steam/` - SteamPipe templates, store page copy, capsule images, upload script
- `docs/` - screenshots and the factory render

## Credits & licences

- Game code, shaders, tools: MIT (see LICENSE).
- `awesome-gamedev-skills` (Apache-2.0) used as design reference for game-feel/camera/audio tuning.
- Blender 5.3.1, Godot 4.8 (MIT).
