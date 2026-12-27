# Classic CrossFire PC Audiovisual Asset Investigation

Short inventory of what the existing assets achieve and legally reusable CC0/open-licensed options for future upgrades (no proprietary assets).

## Current Assets Audit
- **Characters:** Meshy rigs (`sentinel`, `vanguard`, `operative`, `spacer`, owned output, 20k tris w/ reduced LODs) + Quaternius UAL (`CC0 1.0`, `art/characters/ual/UAL1_Standard.glb`). Solid skeletal animation base; previously lacked TP reload pose, TP shoot trigger, and death collapse pose (now addressed procedurally on `ArmoredRig` / `PlayerVisual` with zero extra runtime memory).
- **Weapons:** 8 Meshy sci-fi weapon `.glb`s (`art/weapons/ionfall/`, owned output, ~8k tris + ~1k `_far.res` proxies). High triangle efficiency on mobile, **but silhouettes read as sci-fi rather than 2009–2014 tactical firearms**. Framing, inward cant, recoil snap, 4-stage reload, and draw overshoot now match classic CF PC proportions.
- **Audio:** `audio/generated/*.wav` (procedural `tools/gen_sounds.gd`, Git LFS). Previously used falling sine-wave energy blaster tones. Replaced in CI by deterministic ballistic/mechanical synthesis ([tools/gen_tactical_sounds.py](../../tools/gen_tactical_sounds.py)) without consuming Git LFS quota.

## Recommended Legal Replacement Candidates (Future Asset Swap)
| Category | Source | License | Format | Notes |
|---|---|---|---|---|
| Tactical Rifles / Pistols / Sniper / Knife | **Poly Pizza** (search Kenney / Quaternius low-poly weapons) | CC0 1.0 | `.glb` / `.gltf` | Tiny mobile footprint (1–4k tris), easy drop-in via `WeaponModels` marker points |
| Tactical Soldier Rigs | **Quaternius Universal Base Characters + UAL** (already vendored!) | CC0 1.0 | `.glb` / `.gltf` | Already integrated with `ArmoredRig`; re-texture vest/helmet/camo to military palette |
| Realistic Firearm Foley & Reloads | **Signature Sounds – Bullet & Gun SFX** | CC0 1.0 | `.wav` | Clean mechanical clicks, dry fires, casing drops |
| Surface Footsteps & Impacts | **Freesound.org** (filter strictly to `CC0`) | CC0 1.0 | `.wav` | Verify each clip license before adding to `audio/ASSETS.csv` |
| High-end Firearm Layers | **Sonniss GDC Game Audio Bundles** | Royalty-free commercial | `.wav` | Huge archives; cherry-pick single short mono 22kHz clips only to keep APK lean |
