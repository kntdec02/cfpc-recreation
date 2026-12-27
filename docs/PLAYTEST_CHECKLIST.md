# Switchyard Playtesting Checklist (`tactical/offline` & `feat/cf-av-fidelity`)

## 1. Movement & Jumping
- [ ] Normal movement speed feels crisp and responsive without holding Sprint.
- [ ] Weapon weight noticeably changes movement speed (`Knife > Pistol > SMG > M4/Pulse > AK/Burst > Shotgun > Sniper`).
- [ ] Holding **Shift** triggers silent quiet walk (`~3.2 m/s`) and **does not** lock out firing.
- [ ] No mid-air double jump, no tactical slide, and no auto-mantle occur during gameplay.
- [ ] Jump arc feels crisp (`~0.65 s` airtime), not floaty.
- [ ] Crouch-jumping (`Space` then `Ctrl`) tucks legs cleanly to clear crates/ledges.
- [ ] Crouch eye transition snaps briskly with no sluggish float.

## 2. Weapon Switching, Firing & Reloading
- [ ] **Q** toggles cleanly between the last two equipped weapons (`last_weapon_slot`).
- [ ] Switching mid-reload cancels the reload cleanly with no stuck state or phantom ammo.
- [ ] Firing while standing, crouching, moving, and jumping reflects real dynamic spread (crouched tightest, airborne widest).
- [ ] Crosshair gap expands accurately with movement, jumping, and sustained fire.
- [ ] Reload times match expected feel (`Pulse ~2.2 s`, `Burst ~2.45 s`, `Pistol ~2.0 s`) and multi-stage reload pose plays smoothly.
- [ ] Magazine sizes match tactical tuning (`Pulse 30`, `Burst 30`, `Pistol 7`, `Sniper 10`).

## 3. Sniper Scope Behavior
- [ ] Unscoped sniper hides the hip crosshair completely.
- [ ] Right-click / Touch **Scope** snaps instantaneously into the circular black scope mask (no slow fade).
- [ ] Zoomed sensitivity feels controllable and accurate when stationary.
- [ ] Quick-switching away and back after a sniper shot cancels bolt cooldown cleanly.

## 4. Elimination Rounds & Weapon Pickups
- [ ] Classic Elimination config loads (`first to 7`, `3 s` freeze time, `150 s` round timer).
- [ ] Ground weapon pickups respond cleanly via Interact button and drop the previous weapon with remaining ammo.
- [ ] No mid-round respawns occur during Elimination logic tests.

## 5. Bot Behavior
- [ ] Bots navigate maps cleanly, engage at realistic reaction speeds, and don't freeze in spawn.
- [ ] Bots use cover, strafe during firefights, and fetch weapons/grenades reliably.
- [ ] No excessive stuck-teleport loops occur during multi-minute matches.

## 6. Android Controls, Audio & Stability
- [ ] Touch joystick, look drag, Fire, Jump, Crouch, Scope, Grenade, and Interact respond without dropped touches or conflicts.
- [ ] Quiet walk and crouch-walking emit zero footstep audio; running footsteps play clearly at `~1.65 m` stride.
- [ ] Match stays stable at playable FPS with no shader stalls, memory spikes, crashes, or audio clipping.
- [ ] Pause menu, scoreboard, Settings, and end-of-match flow all work cleanly offline.
- [ ] *(Phase 4 `feat/cf-av-fidelity` only)* Warm 4-point muzzle flashes, yellow ballistic tracers, ejected brass casings, concrete/flesh impacts, death collapse poses, TP reload tilt, and ballistic gunfire SFX feel distinctly like classic CrossFire PC.
