# Changelog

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
