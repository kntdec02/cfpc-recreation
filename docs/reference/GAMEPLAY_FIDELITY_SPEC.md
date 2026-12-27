# Switchyard Gameplay Fidelity Specification (Classic CrossFire PC)

> Branch: `tactical/offline`
> Evidence Database: [crossfire_pc_evidence_db.json](crossfire_pc_evidence_db.json)
> Analysis Tool: [analyze_clip.py](../../tools/ref_analysis/analyze_clip.py)
> Derived Artifacts: `docs/reference/measurements/`

This specification separates **directly observed facts** from the 11 downloaded classic CrossFire PC videos (2009–2016), **estimated measurements**, **hypotheses**, and **implementation decisions** for Switchyard.

> **Important Scope & Honesty Note**
> Exact internal LithTech physics constants and world-space metric scales cannot be uniquely recovered from 30 fps compressed YouTube footage alone. Where exact values are unrecoverable, estimates are explicitly flagged with confidence levels and cross-checked against classic CrossFire community documentation.

---

## 1. Reference Corpus Analyzed

| Ref ID | Video | Era | Resolution / FPS | Primary System Analyzed |
|---|---|---|---|---|
| `REF-MOV-DJ-01` / `JUMP` | `qWKOgiv87To` | 2009 | 480×360 @ 29.97 fps | Crouch-jump, boost, knife pose, jump/hop cycle, sniper scope |
| `REF-MOV-BHOP-01` | `VumvaCkIikk` | 2009 | 480×360 @ 30.0 fps | Crouch-bhop instructions (`Hold Ctrl + Space`) & tunnel hops |
| `REF-WPN-SWITCH-02` | `wSL5vOcxrN8` | 2012 | 640×360 @ 29.97 fps | Fast weapon switching (`1/2/3/4`, `Q` toggle, scroll wheel) |
| `REF-SNP-SCOPE-01` / `02` | `5iZBdm-Wgyw` | 2016 | 640×360 @ 30.0 fps | Sniper zoom sens, no unscoped crosshair, instant scope |
| `REF-MOV-TUT-01` | `6SeR1mqeQd4` | 2021 (classic map) | 640×360 @ 30.0 fps | Box jump, pistol/grenade/rifle positioning |
| `REF-ELIM-ALASKA-01` | `K5KsOUQY0d4` | Classic CF | 640×360 @ 30.0 fps | Alaska Elimination rounds, banners, dropped guns, AK reload, 3P death |
| `REF-ELIM-XROAD-01` | `VErDHqYFUfc` | Classic CF | 640×360 @ 29.97 fps | Crossroads Elimination, sniper→knife quick-switch, death cam |
| `REF-SNP-SWITCH-XROAD` | `VErDHqYFUfc` | Classic CF | 640×360 @ 29.97 fps | Sniper draw/raise frame timing (`0.50–0.65 s`) |
| `REF-WPN-M4A1-01` / `RELOAD` | `KomsNOHnBdQ` | Classic CF | 400×300 @ 30.0 fps | M4A1 fire rate (~600–680 RPM), crosshair bloom, reload (`2.20 s`) |
| `REF-WPN-AK47-01` / `RELOAD` | `LHtxxFQ6xVc` | Classic CF | 640×360 @ 29.97 fps | AK-47 muzzle flash, recoil kick, 4-stage reload (`2.40–2.53 s`) |
| `REF-WPN-DEAGLE-01` / `RELOAD` | `ExHTtmICbtA` | Classic CF | 640×360 @ 29.97 fps | Desert Eagle recoil, reload (`~2.0 s`), pistol draw/aim |
| `REF-WPN-KNIFE-01` | `aL_t8CLE_xU` | Classic CF | 640×360 @ 30.0 fps | Melee heavy swing pose, left-hand stance, 3P movement |

---

## 2. Discrepancy Report & Implementation Plan (Priority 1 → 8)

### P1. Player Movement & Camera (`sim/movement_config.gd`, `data/movement_config.tres`, `sim/player_movement.gd`, `presentation/first_person_view.gd`)
| Parameter / Behavior | Current Switchyard (IONFALL) | Classic CrossFire PC Target | Evidence |
|---|---|---|---|
| Double jump | Enabled (`air_jumps_left = 1`) | **Disabled** (`allow_double_jump = false`) | `CF-MOV-001` |
| Slide | Enabled (`>= 7.0 m/s` + crouch) | **Disabled** (`allow_slide = false`) | `CF-MOV-001` |
| Mantle | Enabled (`AIR + W + JUMP`) | **Disabled** (`allow_mantle = false`) | `CF-MOV-001` |
| Sprint vs Quiet-Walk | `Shift` sprints (`8.5 m/s`) & **blocks firing** | **Default crisp run (`5.8 m/s`) + `Shift` quiet-walk (`3.2 m/s`)**, never blocks firing | `CF-MOV-004` |
| Gravity / Jump velocity | `g = 15.0`, `v0 = 6.0` (airtime `0.80 s`) | `g = 20.0`, `v0 = 6.5` (airtime `0.65 s`) | `CF-MOV-002` |
| Weapon-weight speed | Uniform unscoped speed | Per-weapon `move_speed_multiplier` (sniper `0.78`, rifle `0.90–0.91`, pistol `0.96`, knife `1.0`) | `CF-MOV-004` |
| Camera bob & FOV kicks | `SPRINT_FOV = 6`, `SLIDE_FOV = 9`, walk roll | Calm tactical sight picture: zero FOV kick, minimal bob, zero walk roll, faster crouch eye transition (`22.0`) | `CF-CAM-001` |
| Jump pads | Launch pads on Foundry/Spire | Kept intact on existing maps so original maps don't break, bypassed cleanly if absent | Compat decision |

### P2. First-Person Weapon Positioning & Multi-Stage Reload (`presentation/first_person_view.gd`)
- Current reload uses a **single static downward dip** (`0.7`) for the entire reload duration.
- **Target** (directly measured in `REF-WPN-AK47-RELOAD`, `REF-WPN-M4A1-RELOAD`, `REF-WPN-DEAGLE-RELOAD`):
  - **Stage 1 (`0.00–0.22`)**: tilt weapon down/right, release support hand.
  - **Stage 2 (`0.22–0.55`)**: mag-out/mag-in dip & roll.
  - **Stage 3 (`0.55–0.82`)**: pitch upward-left (`bolt rack / slide pull`).
  - **Stage 4 (`0.82–1.00`)**: snap smoothly back to ready pose.
- Dampen crouch roll (`0.25 → 0.08 rad`) and keep viewmodel steady during movement.

### P3. Weapon Switching & Quick-Switch (`sim/weapon_sim.gd`, `sim/player_sim_state.gd`)
- Track `last_weapon_slot` in `PlayerSimState` so `Q` (`Action.SWITCH`) toggles authentically between the last two equipped weapons (`1 ↔ 3`, `1 ↔ 2`).
- Switching cleanly resets `recoil` and clears `reload`/`burst_left`, keeping classic CF sniper quick-switch responsive (`rail_sniper` `raise_ticks = 35`, `mag_pistol` `raise_ticks = 16`, rifles `raise_ticks = 24`).
- Cancel sniper bolt-action zoom/lock smoothly when quick-switching back from secondary/melee.

### P4. Shooting Feedback, Recoil & Dynamic Spread (`sim/weapon_data.gd`, `sim/weapon_sim.gd`, `ui/hud/hud.gd`)
- Add data-driven dynamic spread parameters to `WeaponData`:
  - `crouch_spread_multiplier` (`0.72`)
  - `move_spread_degrees` (`1.6` scaled by horizontal speed fraction)
  - `air_spread_degrees` (`4.5` while airborne)
  - `bloom_per_shot_degrees` (`0.35`), `bloom_max_degrees`, `bloom_decay_per_second` (`5.5`)
- Track `spread_bloom: float` in `PlayerSimState` (reset at spawn/switch) and decay every tick.
- Expose live effective spread to `HUD._draw_crosshair()` so crosshair gap matches actual simulation accuracy.
- **Sniper rule (`CF-SNP-001`)**:
  - Instant scope snap (`0.02 s` for `scope_overlay` weapons).
  - Hide hip crosshair when holding an unscoped `scope_overlay` weapon (`rail_sniper`).
  - Classic fine black crosshair with range ticks (subtle dark edge, no oversized red dot).

### P5. Reloading, Magazine Counts & Balance (`data/weapons/*.tres`)
| Weapon | Field | Old | New (CF PC) | Evidence |
|---|---|---|---|---|
| `pulse_rifle` (M4A1 archetype) | `mag/reserve/reload_ticks/move_mult` | `36 / 180 / 120 / 1.0` | `30 / 90 / 132 (2.2s) / 0.91` | `CF-WPN-001` |
| `burst_rifle` (AK/heavy archetype) | `mag/reserve/reload_ticks/move_mult` | `36 / 144 / 132 / 1.0` | `30 / 90 / 147 (2.45s) / 0.89` | `CF-WPN-002` |
| `flux_smg` | `move_mult` | `1.0` | `0.95` | `CF-MOV-004` |
| `mag_pistol` (Deagle archetype) | `mag/reserve/reload_ticks/raise_ticks/move_mult` | `12 / 60 / 90 / 24 / 1.0` | `7 / 35 / 120 (2.0s) / 16 / 0.96` | `CF-WPN-003` |
| `scatter_gun` | `move_mult` | `1.0` | `0.88` | `CF-MOV-004` |
| `rail_sniper` (AWM archetype) | `mag/reserve/raise_ticks/move_mult` | `4 / 8 / 36 / 1.0` | `10 / 20 / 35 (0.58s) / 0.78` | `CF-WPN-004` |
| `melee` | `max_range/ticks_between_shots/move_mult` | `2.2 / 54 / 1.0` | `2.2 / 36 (0.60s) / 1.0` | `CF-WPN-KNIFE` |

### P6. Third-Person Character Animation (`presentation/characters/armored_rig.gd`)
- Trigger the already-wired `shoot` `AnimationNodeOneShot` in `ArmoredRig.on_fire()` (previously unused dead node!).
- Ensure crouched/airborne postures match tactical mode cleanly (no phantom slide tilt when slide is disabled).

### P7. Audio Synchronization (`presentation/audio/game_audio.gd`)
- Tighten `STRIDE["walk"]` to `1.65 m` (`quiet_walk` / `crouch` silent!).
- Exclude `Move.MANTLE` and guard `discontinuity_gen` teleports from triggering phantom footstep bursts.
- Keep `reload`, `switch`, and `hit_marker`/`kill_confirm` events cleanly synchronized with tactical state transitions.

### P8. Elimination Gameplay Mode (`modes/game_mode.gd`, `sim/mode_config.gd`, `data/modes.tres`, `modes/elimination_rules.gd`)
- Append `GameMode.ELIMINATION` (preserves all existing wire indices `0..3`!).
- Add data-driven Elimination config to `ModeConfig` / `data/modes.tres`:
  - `elimination_rounds_to_win = 7`
  - `elimination_freeze_ticks = 180` (`3.0 s`)
  - `elimination_round_ticks = 9000` (`150.0 s`)
  - `elimination_round_end_ticks = 210` (`3.5 s`)
- Implement pure, deterministic, unit-testable `modes/elimination_rules.gd` (freeze → active → round_end → match_end, zero mid-round respawn, team-wipe detection, timer expiry tiebreak by living count then HP) so `ServerSession` can host full Elimination matches cleanly without breaking FFA/TDM/CTF/Waves.

---

## 3. Verification Limits on Local Machine
- **Godot 4.7.2-stable is NOT installed locally** on this Windows workstation; therefore:
  - In-engine before/after video recordings and GUT execution will run on **GitHub Actions CI** (and we will update `.github/workflows/ci.yml` so pushes to `tactical/offline` run `check_layers.py`, GUT unit tests, and build + upload the debug Android APK artifact!).
  - Locally we validate: `tools/check_layers.py`, static GDScript syntax/reference checks, deterministic Python physics/timing regression tests mirroring `MovementConfig`/`WeaponData`/`EliminationRules`, and full reference-frame contact sheets/curves.
