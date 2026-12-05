# Credits, Attribution & Third-Party Licenses

**Sky Strike 3D — AAA** is released as free, open-source software under the **GNU General Public License v3.0 (GPL-3.0)** — see [LICENSE](./LICENSE).

Because this project includes third-party open-source 3D models, textures, and the Godot runtime in distributed builds, full credit and licensing information is listed below.

---

## 1. Original Project Work
* **Author:** [V1per-Mods](https://github.com/V1per-Mods) (with AI-assisted engineering & procedural asset generation).
* **License:** GNU GPL v3.0 (code, shaders, UI, procedural audio, procedural textures, Windows launcher, and SFX GUI installer).
* **Includes:**
  * All GDScript gameplay & simulation modules (`project/scripts/*.gd`): 6-DOF aerodynamics, manual Pugachev's Cobra mode, War Thunder-style Mouse Aim (Bank-to-Turn), 3-stage Proportional Navigation missile physics, swept-segment cannon ballistics, active ground air defense (ZSU-23-4 / BUK-M2 / Patriot), ENet UDP online multiplayer (`1v1` Duel & `7v7` Squadron Battle) with automatic UPnP port mapping, persistent settings & 28-key rebinding system, HUD/RWR canvas, and menu/settings UI.
  * All custom GLSL-style Godot shaders (`project/shaders/*.gdshader`): multi-zone aircraft PBR liveries, pure transparent tinted canopy glass, Mach-diamond afterburner plume, multi-zone ground armor PBR, terrain blending, animated ocean water, and soft clouds.
  * Procedurally generated aircraft & ground armor PBR maps (`project/assets/textures/aircraft/*.png`, `project/assets/textures/ground/*.png`), synthesized WAV sound effects (`project/assets/audio/*.wav`), game icon, splash art (`project/assets/branding/`), calibrated `mesh_rig.json` / `ground_rig.json`, native launcher (`tools/SkyStrikeLauncher.cs`), and single-file GUI installer (`tools/SkyStrikeSetup.cs`).

---

## 2. Game Engine — Godot Engine 4.3
* **Project:** [Godot Engine](https://godotengine.org/) (v4.3-stable, Forward+ Vulkan renderer)
* **Copyright:** Copyright © 2014–present Godot Engine contributors; Copyright © 2007–2014 Juan Linietsky, Ariel Manzur.
* **License:** **MIT License** ([godotengine.org/license](https://godotengine.org/license))
* **Usage:** Included in binary releases (`SkyStrike3D_Setup.exe` and Portable ZIP) to run the game out-of-the-box on Windows x64.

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
* **Source:** Open-source `.ac` (AC3D) community aircraft & scenery repositories from the [FlightGear Flight Simulator](https://www.flightgear.org/) ecosystem (converted, smoothed, UV-remapped, centered, and split for articulated turrets/swing-wings into `.obj` under `project/assets/models/`).
* **Authors:** Respective FlightGear community contributors and modelers.
* **License:** **GNU General Public License v2.0 / v3.0 (GPL)** (compatible with this repository's GPL-3.0 license).
* **Aircraft meshes (`16` unique airframes + swing wings):**
  * `su37.obj`, `t50.obj`, `su27.obj`, `mig29.obj`, `mig21.obj`, `mig15.obj`, `su25.obj`
  * `b1b.obj` (+ `b1b_wing_l.obj`, `b1b_wing_r.obj`)
  * `f22.obj`, `f35.obj`, `f15.obj`, `f16.obj`, `f14.obj` (+ `f14_wing_l.obj`, `f14_wing_r.obj`), `a10.obj`, `f117.obj`, `sr71.obj`
* **Ground air defense & ordnance meshes:**
  * Split ZSU-23-4 (`aa_*.obj`) and BUK-M2 / SAM (`sam_*.obj`)
  * Pylons, missiles & bombs (`pylon.obj`, `msl_ir.obj`, `msl_arh.obj`, `bomb_kab.obj`, `bomb_fab.obj`)

---

## 4. Environment PBR Textures & HDRI Skies
* **Files:** `project/assets/textures/{asphalt,metal,terrain}_*_4k.jpg` and `project/assets/hdri/{clear,sunset,storm}_4k.hdr`
* **Source:** Public-domain CC0 PBR texture & HDRI libraries (e.g., [Poly Haven](https://polyhaven.com/) / [ambientCG](https://ambientcg.com/)).
* **License:** **CC0 1.0 Universal (Public Domain Dedication)**.

---

## 5. Trademarks & Disclaimer
All real-world military aircraft designations, names, and insignias (e.g., Sukhoi, Mikoyan, Tupolev, Lockheed Martin, Boeing, Grumman, Northrop, Fairchild Republic) are used strictly for historical, educational, and non-commercial open-source simulation purposes. This project is not affiliated with, endorsed by, or sponsored by any aircraft manufacturer or military organization.

If you are the original author of any included asset and believe an attribution entry should be updated or corrected, please open a GitHub Issue or Pull Request and it will be addressed promptly.
