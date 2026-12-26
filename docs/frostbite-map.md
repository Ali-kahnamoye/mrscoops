# FROSTBITE map - how the design drawings map into the game (v20)

Source: FROSTBITE complete design kit (4 floor plans: Production Hall 32x20 m, Industrial Freezer 22x16 m at -28 C, Manager's Office mezzanine 16x12 m, Basement & Secret Recipe Room 22x18 m) - see `docs/frostbite-design/maps/*.svg`.

The game engine is single-level, so the four floors are laid out as four connected zones on one 2.5 m grid (36 x 26 cells = 90 x 65 m):

| Zone | cells | size | notes |
|---|---|---|---|
| SAFE ROOM | x 4-7, z 10-12 | 10 x 7.5 m | loading dock + sealed gate |
| ENTRY CORRIDOR | x 8-9, z 11 | 2.5 m wide | gate -> hall |
| FILLING HALL | x 10-21, z 8-15 | 30 x 20 m, 9 m ceilings | Line 1 / Line 2, reject bin, hopper (18,12), lever (17,15), bell (20,15) |
| MIXING BAY | x 12-17, z 8-9 | sub-zone | MV-01 / MV-02 vats, overhead pipes |
| CATWALK | x 18-20, z 8-9 | sub-zone | raised steel platform |
| QC LAB | x 18-20, z 14-15 | sub-zone | bench, sample tubs, glass partition |
| BRANDED TUB STACKS | x 10-11, z 13-14 | sub-zone | tub pyramids |
| STAFF ENTRY | x 10-11, z 15 | sub-zone | lockers, bench, vending machine, checklist |
| STAIRS CORRIDOR | x 11-12, z 7 | 2.5 m wide | hall -> office, ramp to +0.8 m |
| OFFICE (mezzanine) | x 9-14, z 2-6 | 15 x 12.5 m, floor +0.8 m | desks, filing cabinets A-E, safe, monitors, posters, kitchenette, fuse + main power |
| C1 CORRIDOR | x 22-24, z 10-11 | 2.5 m wide | hall -> freezer |
| FREEZER | x 25-33, z 9-14 | 22.5 x 15 m, 7 m ceilings | frost racks A-B, mascot row + 3 statues, return trough, ice sheen, milk (29,12) |
| BLAST CELL B-01 | x 30-33, z 9-10 | sub-zone | cooling core (32,9) |
| COLD LOCKERS | x 25-27, z 13-14 | sub-zone | lockers, golden scoop |
| MASCOT ROW | x 25-29, z 10-12 | sub-zone | rack C + statues |
| RACK D COMPRESSOR | cell (31,12) | prop | cooling unit (32,13) |
| B1 CORRIDOR | x 15-16, z 16 | 2.5 m wide | hall -> basement |
| D2 CORRIDOR | x 23-24, z 14-16 | 2.5 m wide | freezer -> basement |
| BASEMENT | x 14-23, z 17-23 | 25 x 17.5 m, 5.8 m ceilings | machine graveyard, pipes |
| BOILER | x 21-23, z 17-19 | sub-zone | boiler, transfer pipes (21,19) |
| MASCOT ARCHIVE | x 14-17, z 21-23 | sub-zone | 1950s costume cases |
| RECIPE ROOM | x 19-23, z 21-23 | sub-zone | perpetual churn, recipe book (20,21), crank, golden scoop |

Objectives were re-seated in the new rooms: formula -> RECIPE ROOM, checklist -> STAFF ENTRY, chocolate -> MIXING BAY, fuse + main power -> OFFICE, milk -> FREEZER, core -> BLAST CELL, cooler -> FREEZER rack D, pipes -> BOILER, STANDBY / HATCH / LEVER / BELL -> FILLING HALL. Every v15-v19 system (safe room gate, music modes, save/profile UI, co-op, jump scare, hunter-mode pacing, flashlight, night windows, fog/shadows presets) works unchanged on the new map.
