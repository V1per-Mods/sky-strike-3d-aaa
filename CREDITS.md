# Credits, Attribution & Third-Party Licenses

**Sky Strike 3D — 2.0** is released as free, open-source software under the **GNU General Public License v3.0 (GPL-3.0)** — see [LICENSE](./LICENSE).

Because this project includes third-party open-source 3D models, textures, and the Godot runtime in distributed binary releases, full credit and licensing information is listed below.

---

## 1. Original Project Work
* **Author:** [V1per-Mods](https://github.com/V1per-Mods) (with AI-assisted engineering & procedural asset generation).
* **License:** GNU GPL v3.0 (code, shaders, UI, procedural audio, procedural textures, Windows launcher, and SFX GUI installer).
* **Includes:**
  * All GDScript gameplay & simulation modules (`project/scripts/*.gd`): 6-DOF aerodynamics, manual Pugachev's Cobra with post-stall vortex buffet, War Thunder-style Mouse Aim (Bank-to-Turn), 3-stage Proportional Navigation & SACLOS missile guidance, cold-launch VLS/slant ejection physics, swept-segment cannon ballistics, full 84×84 km desert world builder with exact barycentric terrain & 2,793 spatial-hash 3D colliders, 16 playable 1:1 air-defense systems, localized mesh-snapped aircraft damage & wing/tail rip-off, pilot ejection, ENet UDP online multiplayer (`1v1` Duel & `6×6` Squadron Battle) with automatic UPnP port mapping, `FrustumStreamer` FOV streaming, persistent settings (`user://settings_v2.cfg`) & 29-key rebinding, HUD/RWR canvas, and menu UI.
  * All custom Godot Forward+ shaders (`project/shaders/*.gdshader`): multi-zone aircraft PBR liveries with localized damage/tear-cut shaders, transparent tinted canopy glass, Mach-diamond afterburner plumes, weathered missiles, multi-zone ground armor PBR, desert terrain & heat/dust atmosphere, city buildings, foliage, concrete hangars, runway asphalt, animated river water, and soft volumetric-style smoke/clouds.
  * Procedurally generated aircraft, ground armor & v2 environment PBR maps (`project/assets/textures/{aircraft,ground,v2}/*.png`), synthesized WAV sound effects (`project/assets/audio/*.wav`), game icon & splash key art (`project/assets/branding/`), calibrated `mesh_rig.json` / `ground_rig.json`, native Windows launcher (`tools/SkyStrikeLauncher.cs`), and single-file SFX GUI installer (`tools/SkyStrikeSetup.cs`).

---

## 2. Game Engine — Godot Engine 4.7.2
* **Project:** [Godot Engine](https://godotengine.org/) (`v4.7.2-stable`, Forward+ Vulkan renderer)
* **Copyright:** Copyright © 2014–present Godot Engine contributors; Copyright © 2007–2014 Juan Linietsky, Ariel Manzur.
* **License:** **MIT License** ([godotengine.org/license](https://godotengine.org/license))
* **Usage:** Included in binary releases (`SkyStrike3D_Setup.exe`) to run the game out-of-the-box on Windows x64.

```text
Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT.
```

---

## 3. 3D Aircraft, Ordnance & Ground Vehicle Models
* **Aircraft & legacy ground base meshes:** Open-source `.ac` (AC3D) community repositories from the [FlightGear Flight Simulator](https://www.flightgear.org/) ecosystem (converted, welded/sealed against open edges, smoothed, UV-remapped, centered, and split for articulated parts into `.obj` under `project/assets/models/`).
  * **License:** **GNU General Public License v2.0 / v3.0 (GPL)**.
  * **12 active aircraft airframes (+ swing wings):** `t50.obj` (Su-57), `su37.obj` (Su-35S), `su27.obj` (Su-27SM), `mig29.obj` (MiG-29SMT), `mig21.obj` (MiG-21bis), `su25.obj` (Su-25SM), `f22.obj` (F-22A), `f35.obj` (F-35A), `f15.obj` (F-15EX), `f16.obj` (F-16C), `f14.obj` (+ `f14_wing_l.obj`, `f14_wing_r.obj`), `a10.obj` (A-10C).
  * **Ordnance & base ground assets:** `pylon.obj`, `msl_ir.obj`, `msl_arh.obj`, `bomb_kab.obj`, `bomb_fab.obj`, `ground_tank.obj`, `aa_*.obj`, `sam_*.obj`.
* **1:1 3D Cockpits, Fighter Pilots, Ejection Seats & Avionics (`project/assets/models/cockpits/*.res`):** Converted from open-source `.ac` (AC3D) models in the [FlightGear](https://www.flightgear.org/) / FGMEMBERS community repositories (`Sky4Viper/Su-25SM3`, `FGMEMBERS/MiG-29_9-12`, `FGMEMBERS/f16` / `NikolaiVChr/f16`, `FGMEMBERS/F-35B`, and companion aircraft repos for Su-57, Su-35S, Su-27SM, MiG-21bis, F-22A, F-15EX, F-14D, A-10C) into multi-surface PBR Godot `.res` meshes (12 cockpit interiors, 4 fighter pilot models, `K-36DM` & `ACES II` ejection seats, control sticks, throttles, and HUD combiner frames).
  * **License:** **GNU General Public License v2.0 / v3.0 (GPL)**.
* **1:1 SAM & road traffic meshes (`project/assets/models/sam_real/`):** Converted, re-oriented, split into hull/turret assemblies, and hole-sealed from open-source community repositories including **OPRF / FlightGear Assets** (`buk_*`, `s300_hull`, `patriot_hull`, `road_stryker`, `road_humvee`, `road_pickup`) under **GNU GPL** and public community 3D vehicle models (`pantsir_*`, `tor_*`, `osa_full`, `tunguska_full`, `hawk_launcher`, `adats_*`, `gepard_*`, `road_kamaz`).

---

## 4. Environment PBR Textures & HDRI Sky
* **Files:** `project/assets/textures/{asphalt,metal,terrain}_*_4k.jpg` and `project/assets/hdri/clear_4k.hdr`
* **Source:** Public-domain CC0 PBR texture & HDRI libraries (e.g., [Poly Haven](https://polyhaven.com/) / [ambientCG](https://ambientcg.com/)).
* **License:** **CC0 1.0 Universal (Public Domain Dedication)**.

---

## 5. Trademarks & Disclaimer
All real-world military aircraft, missile, and air-defense designations, names, and insignias are used strictly for historical, educational, and non-commercial open-source simulation purposes. This project is not affiliated with, endorsed by, or sponsored by any defense manufacturer or military organization.

If you are the original author of any included asset and believe an attribution entry should be updated or corrected, please open a GitHub Issue or Pull Request and it will be addressed promptly.


### Architectural & Urban PBR Textures (CC0 1.0 — Public Domain, v3.0.0)
- **Poly Haven** (https://polyhaven.com/textures) — `sandstone_blocks_04` (2K), `clay_plaster` (2K), `worn_corrugated_iron` (1K), `red_sandstone_pavement` (1K) — License: **CC0 1.0 Universal**.

### Naval Warship Models, SAM Chassis & Marine/Armor PBR Textures (v3.0.0 Stage 2)
- **FlightGear Base Package (`fgdata`, `Models/Maritime/Military`)** — https://gitlab.com/flightgear/fgdata — `CG57.ac` + `CG-57-texture.png` (Ticonderoga-class Aegis cruiser), `CG47.ac` (guided-missile cruiser), `OliverPerryFFG.ac` + `OliverPerryFFG.png` (Alexis Bory, FFG-7 frigate), `LPD17.ac` + `lpd17_1.png` (San Antonio-class stealth warship), `PSC9.ac` (patrol corvette), converted & keel-sealed to `.obj` under `project/assets/models/naval/` — License: **GNU GPL v2.0 / v3.0**.
- **OPRF / FlightGear Assets (`l0k1/oprf_assets`)** — https://github.com/l0k1/oprf_assets — `FlapLid_tractor.ac` (`sam_tractor8_hull.obj` 8×8 carrier for SAMP/T) & `MLRS.ac` (`sam_mlrs_hull.obj` tracked carrier for NASAMS-3) — License: **GNU GPL**.
- **Poly Haven** (https://polyhaven.com/textures) — `metal_plate` (1K), `blue_metal_plate` (1K), `rusty_metal_02` (1K), `green_metal_rust` (1K) — License: **CC0 1.0 Universal**.

### Aircraft Models Added in v3.0.0 Stage 3
- **FlightGear Mirage-2000 (`5H1N0B11/flightgear-mirage2000` / Emmanuel Baranger)** — https://github.com/5H1N0B11/flightgear-mirage2000 — `m2000-5.ac` converted & stripped to single-seat watertight `project/assets/models/mirage2000.obj` — License: **GNU GPL v2.0**.
- **FGMEMBERS / FlightGear Aircraft (`JAS39-Gripen`, `mig31-foxhound`, `Tornado`, `Yak-130`, `SU-37`)** — https://github.com/FGMEMBERS — `gripen.ac` (`gripen.obj`), `mig31-foxhound.ac` (`mig31.obj`), `Tornado-IDS.ac` (`su24m.obj` derivative), `Yak-130.ac` (`yak130.obj`), `su37.obj` (`su34.obj` derivative) — License: **GNU GPL v2.0 / v3.0**.

## Stage 4 Urban Combat Models & Textures (CC-BY-NC-SA / GPL-2.0)
- **M4/M16 Carbine, AKM/AK-47 Assault Rifle & RPG-7** (`rifle_m4.obj`, `rifle_akm.obj`, `launcher_rpg.obj` + textures): AssaultCube Reloaded (`acreloaded/acr`) & Markus "makkE" Bekel (CC-BY-NC-SA).
- **Tactical Soldier 3D Model & Base Skins** (`soldier_tactical.obj`, `soldier_ua_base.jpg`, `soldier_ru_base.jpg`): AssaultCube (`assaultcube/AC`) SAS playermodel by Darren Pattenden & Markus Bekel (CC-BY-NC-SA).
- **NATO MBT Mesh** (`tank_nato_hull.obj`, `tank_nato_turret.obj`): FlightGear OPRF Assets (`NikolaiVChr/oprf_assets`, `m1a.ac`, GPL-2.0).
