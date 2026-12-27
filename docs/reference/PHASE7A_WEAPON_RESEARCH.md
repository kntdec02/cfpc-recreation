# Switchyard Phase 7A — Classic CrossFire PC Weapon Research (Mandatory Phase 0)

> **Primary reference:** Classic CrossFire PC, prioritizing the **Philippine era (~2009–2015)** GP/starter roster.
> **Secondary reference:** CrossFire Mobile (for broad archetype familiarity only; modern glossy mobile styling must **not** override classic PC fidelity).
> **Evidence base:** Local corpus in [crossfire_pc_evidence_db.json](crossfire_pc_evidence_db.json), [GAMEPLAY_FIDELITY_SPEC.md](GAMEPLAY_FIDELITY_SPEC.md), contact sheets/metrics in `docs/reference/measurements/`, plus public CrossFire documentation (CrossFire Fandom Wiki, CrossFire Stars stats references, community LithTech documentation).
> **IP boundary:** Original digital game models only. No proprietary `.REZ`/`.LTB`/`.DTX` or `cfstuff` assets are extracted, referenced geometrically, or redistributed.

---

## 1. Verified Classic Weapon Roster (Starter & Standard GP, ~2009–2015)

Status legend:
- **Verified (Starter):** Automatically granted on classic account creation.
- **Verified (GP):** Confirmed standard Game Points shop weapon in the classic PH/Global 2009–2015 era.
- **Verified (Special/Event):** Present in classic era but often ZP/crate/event-adjacent rather than pure default GP.
- **Regional/Era Note:** Exact PH patch release dates varied vs. CF NA/CN; listed families reflect the widely documented 2009–2015 standard pool.

| Category | Weapon (Archetype) | Era Status | Classic Role & Notes |
|---|---|---|---|
| **Assault Rifles** | M16 | Verified (Starter) | Free starter rifle; moderate damage, low recoil, default Bag 1 primary |
| | M4A1 | Verified (GP) | Flagship precision rifle; steady recoil, fast burst/tap, carry-handle silhouette |
| | AK-47 | Verified (GP) | Flagship high-damage, high-recoil rifle; one-tap headshot staple |
| | AUG A1 | Verified (GP) | Bullpup rifle with integrated optic silhouette |
| | SG552 | Verified (GP) | High-ROF tactical carbine with mounted optic |
| | FAMAS | Verified (GP) | Bullpup high-ROF / burst-capable rifle |
| | QBZ-95 | Verified (GP) | Lightweight bullpup rifle with carry-handle optic |
| | QBZ-03 | Verified (GP, later classic) | Balanced conventional-layout rifle |
| | SCAR Light | Verified (GP) | High-damage, low-recoil public-room meta staple |
| | XM8 | Verified (GP) | Beginner-friendly low-recoil rifle with integrated scope body |
| | AN-94 | Verified (GP, later classic) | Tight 2-round burst / steady rifle |
| | Galil / Micro Galil | Verified (GP) | Budget early-game rifle |
| **Sniper Rifles** | M700 | Verified (Starter) | Free starter light bolt-action sniper; 2-shot body / headshot kill |
| | AWM | Verified (GP) | Iconic heavy bolt-action 1-hit upper-body/head kill; green/OD chassis |
| | Dragunov (SVD) | Verified (GP) | Semi-auto wood/polymer DMR-style sniper |
| | PSG-1 | Verified (GP) | Semi-auto tactical sniper with pistol grip & scope |
| | Scout (Steyr) | Verified (GP) | Lightweight fast-moving bolt-action sniper |
| | DSR-1 | Verified (GP, later classic) | Fast bolt-action bullpup sniper |
| | Barrett M82A1 / M200 | Verified (Special/ZP) | Anti-materiel / heavy-tier (out of scope for initial standard set) |
| **SMGs** | MP5 | Verified (GP) | Balanced classic SMG, fast mobility, predictable spray |
| | P90 | Verified (GP) | High-capacity (50-rd) bullpup SMG with top horizontal magazine |
| | K1A | Verified (GP) | Lightweight high-ROF carbine/SMG hybrid |
| | Micro Uzi / Dual Uzi | Verified (GP) | Compact high-ROF rush SMG |
| | Thompson | Verified (GP/Crate) | High-cap drum SMG |
| | Kriss Super V | Verified (Special/GP-ext) | Extreme close-range ROF |
| **Pistols** | M9 | Verified (Starter) | Free default sidearm |
| | USP | Verified (GP) | Standard reliable sidearm |
| | Desert Eagle (D.E.) | Verified (GP) | Iconic heavy 7-round magnum sidearm; steel-gray/black two-tone boxy profile |
| | Colt 1911 | Verified (GP) | Classic 7-round sidearm |
| | P228 | Verified (GP) | Fast-draw compact pistol |
| | Anaconda | Verified (GP) | Heavy revolver sidearm |
| **Shotguns** | XM1014 | Verified (GP) | Semi-automatic tube-fed combat shotgun |
| | SPAS-12 | Verified (GP) | Pump-action tactical shotgun with distinctive perforated heat shield |
| | Winchester | Verified (GP) | Lever-action classic shotgun |
| | Double Barrel | Verified (GP/Special) | Break-action close-range burst |
| **Machine Guns** | M60 | Verified (GP) | Default heavy LMG (100-rd belt box) |
| | RPK | Verified (GP) | Lighter AK-family LMG with extended barrel/mag |
| | M249 | Verified (Special/GP-ext) | High-cap squad support LMG |
| **Melee** | Combat Knife | Verified (Starter) | Permanently equipped in every bag; slash (LMB) + heavy stab (RMB) |
| | Combat Axe / Shovel / Kukri | Verified (Special/Temp GP) | Extended-reach / heavy-swing melee upgrades |
| **Throwables** | HE Grenade | Verified (Starter/GP) | Standard fragmentation grenade |
| | Flashbang | Verified (Starter/GP) | Optical/audio stun grenade |
| | Smoke Grenade | Verified (Starter/GP) | Line-of-sight smoke screen |

### Classic Bag & Equipment System (Verified)
- Default accounts received **Bags 1 & 2** (expandable via shop up to 7 bags).
- Each bag held **1 Primary + 1 Secondary + 1 Melee (default Knife locked) + 1 Throwable** (expanded to HE + Flash + Smoke via a *Grenade Bag* item).
- Dropped weapons appear in the world as compact world models and can be picked up/swapped directly (`REF-ELIM-ALASKA-01`, f1704–f1836).
- Shop/inventory icons use clean side-profile silhouettes rendered with directional studio lighting.

---

## 2. Weapon Family & Variation Classification

CrossFire PC achieved enormous roster variety on low-end hardware by **reusing base weapon families** (skeletal proportions, pivot anchors, and animation timing):

| Family | Base Standard Model | Common Classic Variants | Variation Type | Shared Components | Unique Attachments / Surface |
|---|---|---|---|---|---|
| `AR_M4` | M4A1 | M4A1-S, M4A1-Custom, M4A1-Camo, M4A1-Adv | Functional (silencer/optic) & Cosmetic (camo/finish) | Upper/lower receiver, ribbed handguard, pistol grip, buffer tube, stock, front sight, 30-rd mag | Suppressor (`SilencerMount`), red-dot/scope (`ScopeMount`), carry handle vs. flat-top rail, camo albedo |
| `AR_AK` | AK-47 | AK-47-Scope, AK-47-Knife, AK-47-Camo | Functional & Cosmetic | Receiver, curved steel mag, barrel/gas tube, wood/polymer handguard & stock | Receiver rail + scope (`ScopeMount`), bayonet lug (`Muzzle`), texture swap |
| `AR_BULLPUP` | AUG / FAMAS | Camo / Scoped variants | Mostly Cosmetic | Bullpup chassis, rear mag well, integrated handle/optic | Optic housing, barrel length, material skin |
| `SNP_BOLT` | AWM (M700 starter) | AWM-Camo, AWM-Red Dragon | Functional (mag 5→10) & Cosmetic | Chassis/stock, barrel, bolt handle, scope rings & optic | Chassis camo, muzzle brake, mag size |
| `SNP_SEMI` | Dragunov / PSG-1 | Camo / Gold variants | Cosmetic | Long receiver, heavy barrel, scope, thumbhole/fixed stock | Furniture material (wood vs. polymer), finish |
| `SMG_COMPACT` | MP5 | MP5-Adv, MP5-Silencer | Functional & Cosmetic | Compact receiver, curved mag, collapsible stock, front sight ring | Suppressor, red dot, stock state |
| `SMG_BULLPUP` | P90 | P90-Camo | Cosmetic | Ergonomic shell, top translucent mag, optic rail | Shell finish |
| `PISTOL_HEAVY` | Desert Eagle | D.E.-Camo, D.E.-Scope | Cosmetic / minor capacity | Heavy beveled slide, frame, vertical grip, 7-rd mag | Finish (matte/silver/camo), top rail optic |
| `PISTOL_STD` | M9 / Glock-style | Dual / Silenced variants | Functional & Cosmetic | Compact slide, polymer/alloy frame, trigger guard, grip | Threaded barrel/suppressor, frame color |
| `SG_TUBE` | SPAS-12 / XM1014 | Camo / Adv variants | Cosmetic | Receiver, tube mag, barrel, stock/heat shield | Pump vs. semi handle, folding stock |
| `MELEE_BLADE` | Combat Knife | Skin variants | Cosmetic | Guard, ribbed grip, clip-point/tanto blade | Blade finish, serration profile |

**Architectural implication:** Every generated Blender weapon should separate its mesh into clean **functional/visual sub-parts** (or preserve exact named attachment empties: `Muzzle`, `Grip`, `Support`, `MagPivot`, `BoltPivot`, `ScopeMount`, `SilencerMount`, `EjectPort`) while baking into **1 material / 1 draw call** for mobile runtime.

---

## 3. Visual Presentation Specification (Classic CF PC 2009–2015)

Directly measured from [cf_weapon_framing_grid.png](measurements/cf_weapon_framing_grid.png) and [cf_weapon_framing_metrics.json](measurements/cf_weapon_framing_metrics.json):

| Weapon Archetype | Reference Frame | Screen ROI `[x0, y0, x1, y1]` | Key Visual Signature |
|---|---|---|---|
| **M4A1** | `KomsNOHnBdQ.mp4` @ 7.0 s | `[0.48, 0.55, 1.00, 1.00]` | Bold lower-right carbine canted inward toward center crosshair; carry handle + triangular front sight + cylindrical ribbed handguard clearly readable; charcoal-black receiver with bright metallic edge highlights on ridges/dust cover/rails. |
| **AK-47** | `LHtxxFQ6xVc.mp4` @ 3.6 s | `[0.48, 0.52, 1.00, 1.00]` | High-contrast warm wood handguard against dark gunmetal receiver/barrel and visible front sight hood; tighter lower profile. |
| **Desert Eagle** | `ExHTtmICbtA.mp4` @ 24.0 s | `[0.48, 0.58, 1.00, 1.00]` | Chunky, wide-slide steel/black boxy handgun angled cleanly upward toward crosshair. |
| **AWM** | `VErDHqYFUfc.mp4` @ 35.4 s | `[0.48, 0.52, 1.00, 1.00]` | Olive-drab chassis + matte black barrel & large black scope with crisp specular ocular lens gleam; right-side bias leaves center sightline wide open. |
| **Combat Knife** | `VErDHqYFUfc.mp4` @ 28.8 s | `[0.05, 0.45, 0.98, 1.00]` | Gloved left hand raised slightly left-of-center; right hand grips vertical metallic blade tilted slightly upward-right with gleaming spine/edge bevel. |

### Why Classic CrossFire Looks Classic (vs. Modern Realistic or Sci-Fi)
1. **Exaggerated, high-readability silhouettes:** Slightly chunkier barrels, carry handles, front sight towers, handguard ribs, and scope bells read clearly even at 400×300–1280×720.
2. **Painted/directional satin-matte metals (not muddy photoreal PBR):** Anodized charcoal gunmetal (`#22262C`–`#3A4048`), brushed steel highlights (`#6E757E`–`#9DA5AE`), olive drab polymer (`#4A533D`), warm lacquered wood (`#8A451F`–`#B5652E`), dark rubberized grip (`#181A1D`). **Zero emissive neon strips.**
3. **Strong upper-left/edge value contrast:** Crevice darkening + brighter top bevels/edges give depth even under simple OpenGL ES 3 / `gl_compatibility` mobile lighting (LithTech DX9-style readability).
4. **Low-to-medium clean bevelled geometry:** Crisp planar faces with intentional chamfered edges rather than blobby AI-remeshed triangles or noisy normal maps.
5. **Viewmodel separation:** Tighter apparent weapon FOV (`~50–58°` equivalent) and near-plane clearance prevent wall clipping and keep the gun prominent on screen.
6. **FP vs. TP/World models:** First-person models prioritize receiver rear, carry handle, dust cover, ribs, and optic details facing the eye; third-person / dropped models use clean simplified proxies (`~600–1,200 tris`) since guns occupy only ~25–50 px across at mid-range.

---

## 4. Animation Behavior Specification

Verified from `REF-WPN-M4A1-RELOAD`, `REF-WPN-AK47-RELOAD`, `REF-WPN-DEAGLE-RELOAD`, `REF-SNP-SWITCH-XROAD`, and `REF-MOV-DJ-JUMP`:

| Action | Observed Classic CF PC Behavior | Switchyard Recommendation |
|---|---|---|
| **Idle** | Very calm breathing micro-sway; minimal drift relative to crosshair. | **Procedural** (existing `_idle_phase`, zero extra memory). |
| **Walk / Run** | Weapon remains remarkably screen-locked (`CF-CAM-001`); subtle figure-8 bob, zero camera roll, zero sprint FOV kick. | **Procedural** (already aligned). |
| **Jump / Land** | Crisp hop (`~0.65 s`), subtle landing dip proportional to fall speed. | **Procedural** (already aligned). |
| **Draw / Switch** | Snappy bottom-to-ready raise with slight settle overshoot (`AWM ~0.58 s`, `Rifle ~0.40 s`, `Deagle ~0.27 s`). Cancels bolt/reload cleanly. | **Procedural** (data-driven `raise_ticks`). |
| **Fire / Recoil** | Instant backward kick + upward pitch snap + fast spring settle; 4-point warm muzzle flash + brass casing ejection. | **Procedural** (already aligned); optional **bolt reciprocation** via `BoltPivot` later. |
| **Reload** | Classic 4-stage motion ending with a **forced bolt rack / slide pull even on tactical reloads**: tilt (`0–0.22`) → mag drop/insert (`0.22–0.55`) → upright-left bolt rack (`0.55–0.82`) → snap ready (`0.82–1.00`). M4A1 `~2.20 s`, AK-47 `~2.45 s`, Deagle `~2.00 s`. | **Hybrid (Recommended):** keep reliable procedural root motion synchronized to `reload_ticks` (so quick-switch cancels cleanly at any tick!) + add articulated `MagPivot` / `BoltPivot` sub-node motion driven by the same `ru` progress curve. |
| **Scope** | Hard instant snap (`0.02 s`) into black circular reticle mask for snipers; hidden hip crosshair when unscoped (`CF-SNP-001`). | **Existing** (verified). |
| **Melee** | Fast wind-up + diagonal slash/heavy stab. | **Procedural** (`_melee_curve`, already aligned). |
| **Drop / Pickup** | Weapon spawns/rests cleanly at ground level using compact world proxy. | **Existing** `_far.res` proxy mesh system. |

---

## 5. Technical Findings (Confirmed Facts vs. Observations vs. Hypotheses)

| Topic | Finding | Status | Source |
|---|---|---|---|
| **Engine** | CrossFire PC runs on modified **LithTech Jupiter EX** (DirectX 9.0c). | **Confirmed Fact** | Public engine documentation & modding community docs |
| **Asset formats** | Assets packed in `.REZ`; compiled meshes/skeletons/anims in `.LTB` (LithTech Binary, sometimes LZMA-wrapped); textures in `.DTX`. | **Confirmed Fact** | Public LithTech/CrossFire modding documentation |
| **2008–2012 hardware** | Target: Pentium 4 1.5 GHz / Athlon XP, 512 MB–1 GB RAM, GeForce FX 5200 / Radeon 9600 (Shader Model 2.0). | **Confirmed Fact** | Historical system requirements |
| **Poly/texture budgets** | Classic FP viewmodels ~3,000–7,000 tris (arms + gun), TP/world ~500–1,500 tris; textures predominantly 512×512 or 1024×1024 diffuse+spec. | **Estimated / Industry Standard** | Public 2008–2012 tactical FPS specs & modding analyses |
| **Reload animation reuse** | Base GP weapons and ZP/Black Market variants share rigs and frame timings within each weapon family (e.g., M4A1/M4A1-S/Custom). | **Observed / Corroborated** | CrossFire Wiki & side-by-side video comparisons |
| **Screen-space weapon lock** | Viewmodel tracks camera firmly during movement with minimal horizon bounce. | **Directly Observed** | `REF-MOV-DJ-JUMP_curves.png` |

---

## 6. Gap Analysis Against Current Switchyard

| Area | Current Switchyard (`62aed72`) | Target (Phase 7A) | Priority |
|---|---|---|---|
| **Weapon silhouettes** | Sci-fi Meshy `.glb`s (`pulse_rifle` with glowing cyan rails, futuristic `rail_sniper`, `mag_pistol`, `flux_smg`, `scatter_gun`, `burst_rifle`). | Authentic classic military silhouettes inspired by M4A1, AK-47, AWM, Desert Eagle, MP5, SPAS-12, Combat Knife. | **Critical** |
| **Mesh topology** | Meshy triangle soup (~2 verts/tri, ~8k tris per weapon, non-manifold UV seams requiring weld+simplify proxy baking). | Clean Blender-authored manifold meshes (~2.2–4.5k tris FP, clean ~600–1.2k tris `_far.res` proxy directly from Blender). | **High** |
| **Materials & draw calls** | 1024px–2048px AI textures + sci-fi emissives (`2.1–2.7 MB` per `.glb`!). | Compact procedural/baked 512–1024px tactical PBR textures (`albedo` + `metallic/roughness` + optional `normal`), **1 material = 1 draw call**, **~150–450 KB per `.glb`**, zero emissives. | **High** |
| **Attachment pivots** | Only computed `Muzzle`, `Grip`, `Support` points from `(fraction, height)` math in `WeaponModels`. | Real embedded GLB empties/pivots (`Muzzle`, `Grip`, `Support`, `MagPivot`, `BoltPivot`, `ScopeMount`, `SilencerMount`, `EjectPort`) compatible with `WeaponModels` and future variant kits. | **Medium** |
| **Melee model** | No dedicated 3D knife mesh (reuses procedural bash on held gun). | Dedicated classic Combat Knife GLB (`combat_knife.glb`) ready for melee weapon integration. | **Medium** |
| **Animation modularity** | Single rigid weapon mesh under `_viewmodel`. | Support optional child-mesh articulation (`Mag`, `Bolt`) driven by existing `FirstPersonView` reload progress curve (`ru`). | **Low–Medium** |
| **Provenance & APK size** | 8 Meshy GLBs = ~20.6 MB raw in `art/weapons/ionfall/`. | Original Blender Python scripts (`.py`) + editable `.blend` sources excluded from APK; lightweight runtime `.glb`s = **~2–4 MB total** for entire Phase 7A set! | **High** |

---

## 7. Recommended Blender-to-Godot Asset Architecture

```
tools/blender/                     # Source scripts (excluded from Android APK)
  weapon_common.py                 # Shared builders: bevels, cylinders, picatinny rails, grips, mags,
                                   #   UV smart-pack, procedural tactical materials, bake-to-atlas,
                                   #   pivot placement, preview studio render, GLB + far-proxy export
  gen_m4a1.py                      # Proof-of-concept M4-style carbine (+ reusable AR parts)
  gen_ak47.py                      # Classic AK-style rifle
  gen_awm.py                       # Classic OD bolt-action sniper
  gen_deagle.py                    # Classic heavy semi-auto pistol
  gen_mp5.py                       # Classic compact SMG
  gen_spas12.py                    # Classic pump shotgun
  gen_knife.py                     # Classic combat knife
  build_all.py                     # Batch driver + metrics JSON report

art/weapons/src/                   # Editable .blend source files + contact sheets (excluded from APK)
art/weapons/tactical/              # Optimized runtime assets ONLY (included in Android APK)
  <id>.glb                         # Normalized ±0.95 along X, muzzle -X, top +Y (matches WeaponModels!)
  <id>_far.res (or <id>_far.glb)   # Clean ~700-1100 tri world/pickup proxy
```

Key design invariants:
- **100% compatible with `WeaponModels.gd`:** Exported `.glb` normalized to `SOURCE_HALF = 0.95` along `X`, muzzle at `-X`, top `+Y`, so existing `FirstPersonView`, two-bone arm IK, and third-person `ArmoredRig` keep working with minimal/zero code churn.
- **Data-driven swap:** Add `MODEL_PATHS` / per-id directory support (or opt-in `tactical` set) in `WeaponModels.gd` so existing sci-fi IONFALL modes remain intact while Switchyard tactical offline uses the new original weapons.
- **1 Material / 1 Draw Call per weapon** via clean baked albedo + metallic/roughness (+ normal) 512px/1024px maps — optimal for `gl_compatibility` OpenGL ES 3 low-end Android.
- **Automated Quality Gate:** Every script emits triangle count, material count, bounding box, file size, AND renders a **4-view contact sheet** (`side`, `3/4 hero`, `top/rear`, and **actual first-person camera perspective matching Switchyard FOV & hip cant**) for mandatory visual inspection before integration.

---

## 8. Prioritized Implementation Roadmap

1. **PoC — `m4a1_std` (maps to `pulse_rifle` slot):** Build `weapon_common.py` + `gen_m4a1.py`, render 4-view + FP preview, visually compare against `cf_weapon_framing_grid.png` and baseline Switchyard capture, iterate until silhouettes/proportions/materials genuinely outperform `ionfall/pulse_rifle.glb`.
2. **Core 4 Classic Weapons:** Expand to `ak47_std` (`burst_rifle`), `awm_std` (`rail_sniper`), `deagle_std` (`mag_pistol`) — establishing our full AR/Heavy/Sniper/Sidearm silhouette diversity.
3. **Classic Secondary Set:** Add `mp5_std` (`flux_smg`), `spas12_std` (`scatter_gun`), and `knife_std` (standalone melee visual) — matching every active Switchyard weapon class.
4. **Future Expansion (Phase 7B, after 7A verified):** `aug_std`, `famas_std`, `dragunov_std`, `p90_std`, `glock_std` / `m9_std`, `xm1014_std`, `m60_std`, `he_grenade_std`, plus variant attachment kits (`SilencerMount` / `ScopeMount`).
5. **Godot Integration & Verification:** Branch `feat/cf-weapon-foundation`, integrate validated assets via `WeaponModels`, capture before/after Godot screenshots in Depot & Junction, bake `_far.res` proxies, log provenance in `art/ASSETS.csv`, run full GUT regression suite, commit cleanly, and trigger CI Android APK build when remote/credentials permit.
