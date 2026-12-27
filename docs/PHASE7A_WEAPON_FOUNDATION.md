# Switchyard — Phase 7A Weapon Foundation Summary

> Branch: `feat/cf-weapon-foundation` (branched from `62aed72`)
> Tools used: Blender `5.3.1` (`D:\ProgramFiles\Blender\blender.exe`), Godot `4.7.2-stable` (`D:\dloads\godo\godot.exe`, OpenGL3 / `gl_compatibility`)
> Research doc: [PHASE7A_WEAPON_RESEARCH.md](docs/reference/PHASE7A_WEAPON_RESEARCH.md)

## 1. Original Weapons Built & Integrated

Every weapon is an **original, nonfunctional digital game model** generated deterministically by Blender Python scripts under `tools/blender/`. Editable `.blend` sources live in `art/weapons/src/` (`.gdignore` + excluded from Android APK exports). Runtime `.glb` meshes + `_far.res` LOD proxies live in `art/weapons/tactical/` and share **one single `StandardMaterial3D` (`tactical_atlas_mat.tres`)** referencing a shared 1024×1024 4×4 PBR texture atlas (`albedo`, `metallic-roughness`, `normal`) plus vertex-color baked AO (`COLOR_0`).

| Asset ID | Switchyard Slot | Classic Archetype | Tris (FP) | Verts | GLB Size | `_far.res` | Status |
|---|---|---|---:|---:|---:|---:|---|
| `m4a1_std` | `pulse_rifle` | M4A1-style carbine | 5,092 | 7,732 | 425.2 KB | 19.5 KB | **Integrated & Verified** |
| `ak47_std` | `burst_rifle` | AK-47-style rifle | 2,188 | 3,472 | 188.0 KB | 17.0 KB | **Integrated & Verified** |
| `awm_std` | `rail_sniper` | AWM-style bolt-action sniper | 3,340 | 4,870 | 274.5 KB | 12.5 KB | **Integrated & Verified** |
| `deagle_std` | `mag_pistol` | Desert Eagle-style heavy pistol | 1,168 | 2,140 | 104.3 KB | 17.6 KB | **Integrated & Verified** |
| `mp5_std` | `flux_smg` | MP5-style compact SMG | 1,628 | 2,488 | 138.4 KB | 12.9 KB | **Integrated & Verified** |
| `spas12_std` | `scatter_gun` | SPAS-12-style combat shotgun | 1,996 | 2,620 | 167.3 KB | 14.9 KB | **Integrated & Verified** |
| `knife_std` | *(standalone melee)* | Classic combat knife | 1,180 | 1,424 | 98.8 KB | n/a | **Generated & Imported** |

All GLBs embed named attachment empties for future variants and animations: `Muzzle`, `Grip`, `Support`, `MagPivot`, `BoltPivot`, `ScopeMount`, `SilencerMount`, and `EjectPort`.

## 2. Mobile Performance & Size Impact (Measured in Godot 4.7.2 OpenGL3 @ 1280×720)

| Metric | Before (Meshy sci-fi) | After (Phase 7A Blender) | Delta |
|---|---:|---:|---:|
| Replaced weapon source assets (6 GLB + tex + far) | 28.31 MB | 5.27 MB (7 GLBs + 6 far + shared atlas) | **−23.03 MB raw** |
| `fp_pulse_rifle` triangles | 13,849 | 11,370 | **−2,479 tris (−17.9%)** |
| `fp_mag_pistol` triangles | 12,279 | 7,446 | **−4,833 tris (−39.4%)** |
| `fp_rail_sniper` triangles | 14,049 | 9,618 | **−4,431 tris (−31.5%)** |
| Draw calls per FP weapon frame | 94 | 94 | **0 added (1 shared material)** |
| `fp_pulse_rifle` frame time (i3-10110U UHD) | 16.63 ms | 16.54 ms | Locked 60 fps cap |

## 3. Root-Cause Fixes Discovered During Visual Inspection
1. **`bmesh.ops.bevel()` UV loss:** Blender's `bevel()` replaces original cap faces without returning them in `res["faces"]`, causing flat faces to stay at UV `(0,0)` (dark muddy brown). Fixed in `tools/blender/weapon_common.py` via `prev_faces` set diffing.
2. **Anchored per-face planar UVs:** Replaced modulo-wrapped UVs with per-face clamped swatch projection to eliminate seam streaks across elongated faces.
3. **Floorplate tilt signs & knife sawback seating:** Fixed flipped Euler Y rotations on M4A1/AK-47/MP5 magazine floorplates and lowered knife sawback teeth flush onto the spine.
4. **Embedded GLB bloat:** Switched GLBs to `export_materials="NONE"` + `export_vertex_color="ACTIVE"` with one shared Godot `StandardMaterial3D` (`tactical_atlas_mat.tres`), shrinking `m4a1_std.glb` from **5.26 MB → 425 KB**.
5. **Smoothed procedural PBR micro-noise:** Lowered metal/polymer grain amplitude and `normal_scale` (`0.65 → 0.28`) for cleaner classic CrossFire PC readability under `gl_compatibility` lighting.
6. **Godot import hygiene:** Added `.gdignore` to `art/weapons/src/` and `build/` and excluded `art/weapons/src/*` and replaced `ionfall/*` weapons from `export_presets.cfg` `[preset.5]`.

## 4. Next Steps (Phase 7B)
- Wire standalone `knife_std.glb` into a dedicated melee view/slot when active melee weapon switching is enabled.
- Add articulated `MagPivot` / `BoltPivot` child-node motion driven by `FirstPersonView` reload progress curve (`ru`).
- Expand standard roster (`aug_std`, `famas_std`, `dragunov_std`, `p90_std`, `m9_std`, `xm1014_std`, `m60_std`, `he_grenade_std`) and optional attachment kits (`SilencerMount`, `ScopeMount`).
- Brighten slightly / add subtle rim contrast to `tactical_atlas_mat.tres` in dark shadowed interiors (e.g., `fp_flux_smg` / `fp_scatter_gun` in Depot spawn shadow).
- Fix Git LFS working-tree filter mismatch before pushing large binary assets.
