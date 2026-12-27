# Switchyard Classic Startup, Onboarding, Training & Mobile Controls

Branch: `feat/switchyard-classic-startup` (branched from `c52a6ed` on `feat/cf-weapon-foundation`)  
Date: 2026-12-27

## 1. Historical Fidelity vs. Provisional Decisions

### Verified / Corroborated from `cf_startup_research`
- **Two-level server → channel → public room browser hierarchy** (`I01`/`S03`, `I03`/`S14`, `S05`).
- **First-time nickname modal** overlaying server selection (`I01`/`S03`, `S04`: local validation rule `3–12` chars, allowed `_ - * [ ]`).
- **Starter character choice modal** with live preview, starter grant once, and currency readout (`S01`, `I02`/`S06`).
- **Channel selector** with persistent player summary card, population bars, Refresh/Join, Back (`I03`/`S14`).
- **Public room browser** core fields (No., title, mode, map, occupancy, waiting/playing status) and selected-room detail card (`S05`, `S07`, `S08`, comparative `I06`/`S16`).
- **Classic Training Camp 4-stage flow** (corroborated via `S01`, `I05`/`S15`, and retrospective footage lead `YkT4NxFHpUY`):
  1. Look-around & basic movement (mouse/touch drag + WASD/joystick + quiet walk).
  2. Navigation obstacle course (jump onto crate, crouch under low barrier, stepped window exit).
  3. Weapon range (melee strike + rifle targets + reload).
  4. Grenade throw zone (toss into target house opening).
- **Training HUD hierarchy** (`I05`): upper-left circular radar with objective blip, top-center goal/timer badge, top-right quit notice, center objective prompt, bottom hint bar.
- **CrossFire Legends mobile control concepts** (`2game.vn` comparative guide + supplementary search): dedicated Quiet Walk button (`hold`/`tap`), Crouch (`tap`/`hold`), Jump, Fire, Scope, Reload, Quick Switch, Grenade, Melee, optional Left Fire (claw), fixed vs. floating joystick, left-handed mirroring, safe-area insets, customizable button positions/sizes/opacity.

### Original Provisional Decisions (NOT Historical PH Claims)
- **Server roster** (`data/world_servers.json`): *Harbor* (Public, Recruit+, Standard), *Foundry* (Public, Recruit+, +5% XP), *Cadet Yard* (Newcomer, Recruit–Corporal, +10% GP / +15% XP), *Frontier* (Veteran, Sergeant+, +10% GP / +10% XP), *Brigade* (Squad, Private+, +5% GP / +5% XP).
- **Ranks**: 10 provisional ranks (`Recruit` through `Commander`) mapped from existing `ProfileData.level_for(xp)`.
- **Starter characters**: Uses the 2 original characters actually exported in `Android Offline` (`sentinel`, `vanguard`) via data-driven `StarterRoster` (`core/starter_roster.gd`) so more starters plug in later without redesigning UI.
- **Starter grant / Training XP**: Provisional `+4000 GP` one-time starter grant and `+250 XP` one-time training completion bonus (idempotent guards prevent duplicates).
- **Branding**: Gunmetal-slate + tactical amber Switchyard UI (`ClassicTheme`), discreet `OFFLINE · SIMULATED` badge. No copied logos, sprites, textures, maps, or models.

### Remaining Historical Uncertainties
- Exact pre-2.0 Gameclub PH server names, counts, ordering, rank boundaries, and GP/XP bonuses (`Firebolt` in `I04` is the only confirmed PH label).
- Exact PH channel counts, capacities, and any emergent community conventions.
- Uncropped 2011–2012 PH public room browser screenshot (only a clan-room screen `I04` is confirmed).
- Exact PH starter balance, character prices, starter kit contents, and tutorial XP amount.
- Classic movement physics constants (speed, acceleration, jump height, ladder climb physics/timings — **ladder physics intentionally not fabricated**; stepped crate/window exit used in Training Camp until verified).
- Original `Frozen Depot` / `Cross Junction` map thumbnails still temporarily reuse `spire.png` / `foundry.png` in `maps/maps.gd`.

## 2. Movement Allowlist & Repository Safety
- **Active tactical allowlist** (`data/movement_config.tres`): WASD/joystick move, normal run, quiet walk (Shift / dedicated Walk button), jump (Space), crouch (Ctrl), look (mouse/touch drag).
- **Disabled in tactical mode**: double jump, slide, automatic mantle, firing-locked sprint.
- **Fixed joystick bug**: `TouchControls` previously mapped pushing the movement joystick upward (`SPRINT_THRESHOLD = 0.9`) to `Held.SPRINT`, which triggered quiet walk in tactical mode! Now suppressed when `tactical_mode == true`; full forward runs normally and quiet walk has its own dedicated button.
- **Bot traversal allowlist**: `BotNavigation.build(gameplay, movement_cfg)` skips `JUMP_MANTLE` and `DOUBLE_JUMP_MANTLE` links when disabled; `BotBrain._traversal_inputs` double-checks active `MovementConfig`.
- **Uncommitted repo diffs preserved (not staged)**: 350+ hydrated Git LFS binaries, 7 `.blend1` backups, and pre-existing `data/bots.tres` / `project.godot` diffs were left untouched so no intentional changes or LFS pointers are overwritten.

## 3. Architecture Summary
- `data/world_servers.json` — configurable provisional servers, channels, ranks, announcements.
- `core/starter_roster.gd` — extensible starter character catalog filtered by actually exported rigs.
- `core/world/world_catalog.gd` — rank/capacity enforcement, bonus formatting, supported mode/map allowlist.
- `core/world/world_sim.gd` — deterministic local server/channel/room/bot simulation with strict invariants (single occupancy, derived counts, ID continuity).
- `core/world/world_service.gd` — separate atomic snapshot persistence (`user://world_snapshot.json`) + session navigation state.
- `core/profile_data.gd` & `core/profile.gd` — Schema v2 + v1→v2 migration (`tests/fixtures/profile_v2.json`), nickname validation, resumable onboarding stage, idempotent starter grant & training reward.
- `core/training_course.gd` — pure-logic 4-stage Training Camp state machine.
- `ui/startup/` — `classic_theme.gd`, `boot_screen`, `server_select`, `onboarding_modals`, `channel_select`, `channel_lobby`, `training_camp`.
- `presentation/input/touch_controls.gd` — v4 layout with dedicated Walk, Reload, Quick Switch, Melee, optional Left Fire (claw), fixed/floating stick, left-handed mirror, safe-area insets.
- `core/boot.gd` — routes Switchyard offline launches into `boot_screen.tscn` (retaining legacy CLI flags `--play`, `--legacy-menu`, etc.).

## 4. Boundary & Verification
- **End of milestone boundary**: Fresh players complete `Boot → Server Select (Nickname) → Select Server → Starter Character & Grant → Training Decision → [Training Camp] → Channel Select → Channel Lobby`. Returning players run `Boot → Server Select → Channel Select → Channel Lobby`.
- **Deferred (preserved internally, not expanded)**: individual room lobbies, Bomb Mode, TDM expansion, new combat maps, shop/lotto/storage UI, social/clans, character proportions.
- **Screenshots**: `docs/media/switchyard_startup/01_boot_loading.png` through `09_training_camp_mobile_touch.png` captured via `tools/look_capture/startup_capture.tscn`.
- **Android Offline APK**: Local Windows environment lacks Android SDK (`ANDROID_HOME`/`ANDROID_SDK_ROOT` unset) and Godot 4.7.2 export templates under `%APPDATA%\Godot\export_templates\`. `.github/workflows/ci.yml` has been updated to run `build-android-offline` (with asset inclusion checks for `world_servers.json` and all `ui/startup/` screens) on push to `feat/switchyard-classic-startup`.
