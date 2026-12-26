# FROSTBITE: Scoop or Die! — Complete Design Kit

A complete 3D horror-comedy game concept and playable game-design package for **Blender + UPBGE**.

> **One night shift. Four rooms. Ten Golden Scoops. One very bad dessert.**

“Frostbite Creamery” is a fictional 1950s-style ice-cream brand. Its cheerful slogan — *“One Scoop and You’re Ours!”* — is a literal catch rule after midnight, when its living mascot, **The Midnight Scoop**, hunts the new night-shift quality inspector through the factory.

## Start here

**[00_FROSTBITE_Complete_Design_Kit.pdf](00_FROSTBITE_Complete_Design_Kit.pdf)** — the complete 59-page PDF with cover, contents and bookmarks. It merges the five volumes below.

| Book | PDF | Pages | What it answers |
|---|---|---:|---|
| **01 · Game Design Document** | [01_FROSTBITE_Game_Design_Document.pdf](01_FROSTBITE_Game_Design_Document.pdf) | 24 | Story, pillars, brand-as-mechanic, HUD, player kit, four flavor power-ups, decoys & hiding, monster dossier, AI state machine, Rage formulas, comedy guardrails, world topology, four annotated floor-plan maps, 10 Golden Scoops, supply directory, 16 manager notes, adaptive audio, English voice script, UX/accessibility. |
| **02 · Character Sheet** | [02_FROSTBITE_Character_Sheet.pdf](02_FROSTBITE_Character_Sheet.pdf) | 5 | The Midnight Scoop front/side/back turnaround, eight expressions, 34-bone rig plan, material & polygon budgets, 17-clip animation list. |
| **03 · Environment Concept Art** | [03_FROSTBITE_Environment_Concept_Art.pdf](03_FROSTBITE_Environment_Concept_Art.pdf) | 8 | Day-vs-midnight thesis; keyframes and lighting/gameplay notes for Production Hall, Industrial Freezer, Manager’s Office, Basement, Secret Recipe Room; prop stories, material & lighting recipe, art budgets. |
| **04 · Brand Identity Kit** | [04_FROSTBITE_Brand_Identity_Kit.pdf](04_FROSTBITE_Brand_Identity_Kit.pdf) | 7 | Brand foundation, palette & type, logo system, Scoop as mascot, pint packaging, four flavor power-up icons, three campaign posters. |
| **05 · 7-Day Production Plan** | [05_FROSTBITE_7_Day_Production_Plan.pdf](05_FROSTBITE_7_Day_Production_Plan.pdf) | 13 | Scope/crew/67-hour schedule, seven day-by-day plans with exit gates, Blender six-pass asset pipeline, UPBGE module architecture & standalone Windows EXE checklist, QA matrix, performance budgets, risk register, cut ladder. |

The complete kit opens with a two-page cover and contents guide. Individual volumes are also supplied separately for hand-off to artists, UI/audio and production.

## At a glance

| | |
|---|---|
| **Title** | FROSTBITE: Scoop or Die! |
| **Genre** | First-person horror-comedy · collect-and-escape (Devour-style) |
| **Mode** | Single-player · keyboard + mouse · offline Windows x64 |
| **Session** | 15–25 minutes · 24-minute hard night clock on Standard |
| **Player** | New night-shift quality inspector · silent protagonist |
| **Antagonist** | The Midnight Scoop — 3.05 m living Frostbite mascot |
| **Goal** | Collect 10 Golden Scoops to unlock Loading Bay; escape before 6:00 AM |
| **Escalation** | Every scoop makes the mascot faster, sharper and angrier |
| **Tools in the dark** | Throwable branded tubs · 8 hide spots · Mint Freeze / Strawberry Sprint / Chocolate Shield / Lemon Flash |
| **Areas** | Production Hall · Industrial Freezer · Manager’s Office · Basement + Secret Recipe Room |
| **Tone** | Playful horror, zero gore: slips, stuck head, sprinkle sneezes, passive-aggressive manager notes |
| **Engine target** | UPBGE 0.50 stable (Windows x64; bundled Blender for all modelling, rigging, animation and gameplay) |
| **Status** | Design + art-direction kit; **no compiled game, .blend or EXE is included** |

## Browse the kit

- **Kit cover preview** → [previews/00_kit_cover.png](previews/00_kit_cover.png)
- **Standalone vector brand assets** → [brand_assets/README.md](brand_assets/README.md)
  - `brand_assets/logo/` — primary, reverse and stacked lockups (self-contained SVG with embedded fonts) + emblem
  - `brand_assets/icons/` — Mint Freeze, Strawberry Sprint, Chocolate Shield, Lemon Flash (512 px SVG)
  - `brand_assets/brand_assets_preview.png` — overview sheet of the vector exports

## How to use the kit

1. **Read the Game Design Document first.** It is the source of truth for all rules and numbers.
2. Give the **Character Sheet** and **Environment Concept Art** to the artist. Treat the plates as visual-development targets and the turnaround as concept art, not an orthographic blueprint; the numbers on the rig and map sheets govern the build.
3. Give the **Brand Identity Kit** to whoever builds UI, audio identity and in-world dressing. All power-up colors and verbs match the GDD.
4. Pin the **Production Plan** gates on the wall. Build in the daily order, pass each gate, and if the clock wins apply the cut ladder on page 13 — protect the 10-scoop loop, Rage escalation, four flavor effects, hiding/throwing and the clean exported EXE.

## Production snapshot (from Book 05)

- **Schedule:** 67 focused solo hours over seven days: Foundation 9 h · Systems 10 h · AI 10 h · Environment art 10 h · Character/audio/UI 10 h · Hardening 10 h · Export & submission 8 h (incl. buffer).
- **Team option:** the same gates split across 2–3 people (dev / environment artist / audio-UI-brand).
- **Engine baseline:** UPBGE 0.50 stable Windows x64; 1 unit = 1 m, Z up; 30 fps keyframes, 60 Hz logic; CPU skinning baseline (GPU skinning is experimental in 0.50).
- **Art budgets:** 27.2k-triangle hero monster (LODs 14k/6k), 34 deform bones + root, 4 PBR materials, 17 in-place clips; target 60 fps at 1080p on a mid-range GTX 1660 / RX 580 class PC.
- **Jam rules implemented in the design:** no jump, no mid-run save, instant retry under 2 s, all VO and key audio cues subtitled in English.

## Art, fonts and provenance

- The **concept plates** (16:9 keyframes, turnaround, expression grid, mascot ads, packaging, props) were generated as AI-assisted visual-development studies with the Higgsfield Z Image model and then selected, cropped and art-directed for this kit. They are not in-engine screenshots and are not shipped game textures.
- All **floor plans, state diagrams, maps, icons, logos, poster layouts, tables and written copy** in this kit were created for this project as original vector/HTML work.
- Fonts used in the layouts: **Titan One**, **Pacifico**, **Barlow / Barlow Condensed**, **DM Mono** and **Caveat** — all open-licensed via Google Fonts (SIL Open Font License 1.1). Logo SVGs embed OFL font subsets so they render without installation. Check and include upstream licence notices before redistribution.
- UPBGE facts were checked against the project’s public v0.50 release and release notes in December 2026. The 0.50 release notes describe GPU skinning as experimental and list the single-armature / single-child-mesh and 4-weight limits reflected in this kit. Always re-test export on your exact UPBGE build and a clean Windows profile.

## Verification

The PDFs were rendered from fixed 1280 × 720 px (13.33 × 7.5 in) HTML pages with headless Chrome; page sizes, page counts, embedded text and bookmarks were checked after export. Every spread was also checked for layout overflow, clipped text, missing images and — for the four maps — overlapping labels. The master PDF contains 59 pages with six top-level bookmarks:

`00 · Cover & Contents` → `01 · Game Design Document` → `02 · Character Sheet` → `03 · Environment Concept Art` → `04 · Brand Identity Kit` → `05 · 7-Day Production Plan`.

*Frostbite Creamery is fictional. No real ice cream was harmed in the making of this design kit; several tubs were thrown.*
