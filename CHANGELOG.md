# Changelog

## v25 - anime-styled player character
- anime_char.gdshader (toon bands + rim) and anime_outline.gdshader (inverted hull ink outline); _apply_anime_look in player.gd for all four hero GLBs.
- selftest 70/70, v13test 54/54.

## v24 - art pass A' + B + part of C/D + H'
- project.godot forward_plus, canvas_items stretch, 1080p window override; MSAA 2x + TAA (High), FXAA (Medium).
- Cfg.pbr + Cfg.mat delegate; 28 new kit GLBs (tools/build_prop_kit_v24.py); _decor_v24 placements; moonlight DirectionalLight.
- Tone: ACES 1.46, ambient 1.14; perf 94-110 fps @1080p High; luma table v23->v24.
- Open: audit-props, decals, cookies/beacon, viewmodel sway, UI redesign, LUT.

## v23 - art pass phase A (render pipeline) + H (QA)
- Environment: ACES, SSAO 1.5/2.4/1.5, SSIL 4.0/1.2, SSR 56, glow 1.1/0.05/0.55/1.0, volumetric fog 0.012/0.55/64/2.0, ambient inject 0.6, temporal reprojection, fog_height 3.0/0.02, adjustments 1.08/1.05/1.0.
- Presets: Low glow, Medium +SSAO+volfog, High +SSR+SSIL; selftest assertions updated.
- Perf 107-124 fps @1080p High; luma table; exe 127.3 MB.

## v22 - new Mr. Scoops (ice-cream golem, rigged)
- tools/scoops_v22.py: procedural model, 10,068 tris, 10 PBR materials; 13-bone armature (same bone names), procedural weights (0 unweighted).
- assets/models/scoops.glb replaced; previews in out/.

## v21 - Higgsfield graphics pass
- 5 nano_banana_2 (2k) images: menu key art, filling hall / freezer / recipe room concepts, Mr. Scoops turnaround.
- main.gd art_layer + _set_art(): key art on the main menu, concept backdrops on character select and loading cover; translucent menu panel.

## v20.1 - ESC pause menu fix
- ESC was toggled twice per key press (game.gd fallback + pause_menu.gd) so the pause menu opened and instantly closed; the duplicate handler is gone.
- featuretest now sends a real ESC key event: open + close checks (54/54).

## v20 - FROSTBITE map
- New world layout on a 36 x 26 grid: filling hall + sub-zones, office mezzanine, freezer, basement, corridors; 45 zone-coloured lights, per-room fog, 16 new wall styles.
- New `_decor_fb()` dressing pass (conveyors, vats, catwalk, racks, statues, blast door, office furniture, boiler pipes, costumes, recipe room).
- All interactables, pickups, seats, safe-room gate and HUD hints moved to the new rooms.
- selftest 70/70, v13test 52/52 (editor + exe).

## v19 - flashlight fix, taller ceilings, progress-driven hunter, HP=1, jump scare
- Flashlight viewmodel fixed (old GLB disabled, beam origin ahead of the lens, procedural sway, accent ring + lens glow).
- Ceilings raised across the plant (2.7-6.4 m -> 3.5-8.8 m) with height-scaled lighting.
- hunter_interval() 600 s -> 45 s by danger; ignore_chance() 0.78 -> 0; on_progress caps at the current interval.
- player.hp = 1 everywhere; revive/co-op revive give 1 HP.
- Jump scare overlay + js_screech.ogg on being caught (skipped in staged selftest shots).
- docs/video-ai-prompts.md (video-AI prompt pack); tests: v13test 52/52, selftest 70/70.

## v18 - settings from the pause menu + villain-mode music
- Pause menu: 6 buttons with SETTINGS -> full in-game options (graphics + key mapping + audio/input/accessibility); tree stays paused, ESC/BACK returns to the pause panel; settings UI processes while paused.
- Music: mus_calm / mus_suspicious / mus_hunt / mus_feast loops (tools/make_music.py), live crossfade by villain_music_mode(), -26 dB duck in the safe room.
- Tests: v13test 43/43, selftest 70/70.

## v17 - state-driven ambience, FEAST, taller skinned Mr. Scoops, handheld flashlight, night windows
- Fixed the gate: gate interactable is disabled when the gate opens (no more orange box blocking the doorway).
- Ambience loops (plant / hunt / hunt steps / feast) crossfaded by state and distance; hunt light flicker on all ceiling lights.
- New FEAST state after a kill (22 s); sight range x0.55 with the flashlight off.
- Mr. Scoops: 2.95 m, slimmer, 13-bone skinned GLB (tools/scoops_v17.py) + procedural rig posing.
- Flashlight viewmodel in one gloved hand; F toggles beam + lens.
- 50 night windows (night_sky.gdshader); hero material upgrade (rim/specular).
- Tests: selftest 70/70, v13test 35/35, perf 177-196 fps.

## v16 - UI/UX pass (HOW TO PLAY, RECORDS, settings page 2, pause CONTROLS, co-op TEAM HUD)
- Profile autoload (user://profile.cfg): runs, co-op runs, best solo/co-op time, deaths, golden best, 6 achievements; recorded on ending; first_run flag.
- Main menu: HOW TO PLAY / RECORDS buttons; loading cover; first-run guide.
- Settings: master_volume (Master bus), mouse_sens, shake_scale (accessibility), reset_defaults; new AUDIO/INPUT/ACCESSIBILITY page.
- Pause: CONTROLS button + controls card overlay (F1 toggles).
- Co-op: team line in the HUD stats (hp + downed bits in state flags, team dict in snapshot).
- Tests: selftest 70/70, v13test 26/26 (4 new checks + 3 page screenshots), introtest OK.

## v15 - story intro video + safe room gate
- 75 s intro cutscene (tools/make_intro.py -> intro_story.mp4 / .ogv) played by scripts/intro_player.gd before the first shift (skippable).
- SAFE ROOM zone (loading dock, 6x3 cells, 3.4 m ceiling) with a two-panel sliding gate, blocker collider, red lamp, sign and 'gate' interactable.
- Before entering: objectives/abilities/sword/noise locked, Mr. Scoops frozen, his BFS excludes the safe room, sight/hearing ignore it.
- After pressing E on the gate: panels slide open, in_safe=false, Mr. Scoops activates (on_progress), HUD switches to the real objectives.
- Co-op: in_safe travels in the snapshot (state[9]); client gate requests are applied by the host.
- Tests: selftest 70/70, v13test 22/22 (8 new safe-room checks), introtest OK (playing, 75.0 s), nettest host 5/5 + client 7/7.

## v14 - co-op polish + game feel (current)
- Game-feel juice: trauma-based screen shake, hit-stop (0.05 s hits / 0.09 s spirit blade), FOV kick on sprint, hit feedback tiers; decays on real time during freeze frames.
- Tests: v13test extended to 14 checks (adds trauma / hit-stop restore / decay checks).

## v13 - old-factory detail, varied rooms, seats, pause, 4-player LAN co-op
- 354 extra props (wall dressing + clutter + chains + downpipes) without shadow casting; perf 189-221 fps.
- Per-room ceiling heights (2.7-6.4 m), raised floors (warehouse +0.6, lab +0.45, generator +0.35) with ramps, bulkhead bands, lights follow room ceilings.
- Crouch-walk, 10 sit-able seats, ESC pause menu (host pauses everyone in co-op).
- LAN co-op: ENet host/join, lobby, snapshots (10 Hz), events, avatars, client interactions routed to host.
- Blender Cycles diorama render (factory_render.png) + render_factory.py.

## v12 - atmosphere pass
- Volumetric fog + light cones, 12 FogVolume ground-mist boxes, rewritten dust motes, lens post-processing shader, POM floor, ripple puddles, clearcoat gold flakes, SSR at High preset.

## v11 and earlier
- Rigged + animated character GLBs, first-person viewmodel, 16 item models, 11 kit environment models, 186 placed props, shaders v2, 50 ceiling spots, HUD, missions, abilities, hunter mode.
