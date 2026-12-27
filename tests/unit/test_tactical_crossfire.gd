extends GutTest
## Regression tests for Switchyard's classic CrossFire PC gameplay refinements
## (see docs/reference/crossfire_pc_evidence_db.json and GAMEPLAY_FIDELITY_SPEC.md).

const Held := PlayerCommand.Held
const Action := PlayerCommand.Action
const Move := PlayerSimState.Move

var world: SimWorld
var p: SimPlayer
var input: SimHarness.CommandScript


func before_each() -> void:
	add_child_autofree(SimHarness.make_arena())
	world = SimHarness.make_world()
	add_child_autofree(world)
	await wait_physics_frames(2)
	p = world.add_player(1, SimHarness.loadout(), "tactical", false)
	input = SimHarness.CommandScript.new()
	input.yaw = 0.0
	SimHarness.place(p, Vector3(0, 0.05, 16.5), 0.0)
	_run(10)


func _run(ticks: int, move: Vector2 = Vector2.ZERO, held: int = 0, press_first: Array = []) -> void:
	for i in ticks:
		var press: Array = press_first if i == 0 else []
		world.step({1: input.cmd(world.tick, move, held, press)})


func test_tactical_config_disables_arena_abilities() -> void:
	assert_false(p.config.allow_double_jump, "CF-MOV-001: no mid-air double jump")
	assert_false(p.config.allow_slide, "CF-MOV-001: no tactical slide")
	assert_false(p.config.allow_mantle, "CF-MOV-001: no auto-mantle")
	assert_false(p.config.allow_sprint, "CF-MOV-004: no firing-locked sprint")
	assert_true(p.config.quiet_walk_enabled, "CF-MOV-004: Shift activates quiet walk")
	assert_true(p.config.use_weapon_move_speed, "CF-MOV-004: weapon weight affects speed")


func test_no_double_jump_and_crisp_airtime() -> void:
	_run(1, Vector2.ZERO, 0, [Action.JUMP])
	assert_eq(p.state.move_state, Move.AIR)
	var vy_after_jump := p.state.velocity.y
	assert_almost_eq(vy_after_jump, p.config.jump_velocity - p.config.gravity * Sim.TICK_DT, 0.05)
	_run(8)
	var vy_before := p.state.velocity.y
	_run(1, Vector2.ZERO, 0, [Action.JUMP])
	assert_lt(p.state.velocity.y, vy_before, "air jump press does nothing")
	var air_ticks := 9
	while p.state.move_state == Move.AIR and air_ticks < 90:
		_run(1)
		air_ticks += 1
	assert_true(air_ticks >= 35 and air_ticks <= 45, "crisp CF jump arc (~0.65s, got %d ticks)" % air_ticks)


func test_quiet_walk_and_firing_while_moving() -> void:
	_run(30, Vector2(0, 1))
	var run_speed := Vector2(p.state.velocity.x, p.state.velocity.z).length()
	var expected_run := p.config.walk_speed * Weapons.at(Weapons.PULSE).move_speed_multiplier
	assert_almost_eq(run_speed, expected_run, 0.15)
	_run(30, Vector2(0, 1), Held.SPRINT)
	var quiet_speed := Vector2(p.state.velocity.x, p.state.velocity.z).length()
	var expected_quiet := p.config.quiet_walk_speed * Weapons.at(Weapons.PULSE).move_speed_multiplier
	assert_almost_eq(quiet_speed, expected_quiet, 0.15)
	var shots := WeaponSim.step(p, input.cmd(world.tick, Vector2(0, 1), Held.SPRINT | Held.FIRE), 1 << Action.FIRE, 7)
	assert_eq(shots.size(), 1, "quiet-walk/running never blocks firing")


func test_weapon_weight_speed_ordering() -> void:
	var sniper := Weapons.at(Weapons.RAIL).move_speed_multiplier
	var ak := Weapons.at(Weapons.BURST).move_speed_multiplier
	var m4 := Weapons.at(Weapons.PULSE).move_speed_multiplier
	var pistol := Weapons.at(Weapons.PISTOL).move_speed_multiplier
	var knife := Weapons.at(Weapons.MELEE).move_speed_multiplier
	assert_lt(sniper, ak)
	assert_lt(ak, m4)
	assert_lt(m4, pistol)
	assert_lte(pistol, knife)
	assert_almost_eq(knife, 1.0, 0.001)


func test_dynamic_spread_ordering() -> void:
	var rifle := Weapons.at(Weapons.PULSE)
	var s := p.state
	s.stance = PlayerSimState.Stance.CROUCH
	s.move_state = Move.GROUND
	s.velocity = Vector3.ZERO
	var crouched := WeaponSim.effective_spread_degrees(s, rifle, false, p.config.walk_speed)
	s.stance = PlayerSimState.Stance.STAND
	var standing := WeaponSim.effective_spread_degrees(s, rifle, false, p.config.walk_speed)
	s.velocity = Vector3(p.config.walk_speed, 0, 0)
	var moving := WeaponSim.effective_spread_degrees(s, rifle, false, p.config.walk_speed)
	s.move_state = Move.AIR
	var airborne := WeaponSim.effective_spread_degrees(s, rifle, false, p.config.walk_speed)
	assert_lt(crouched, standing)
	assert_lt(standing, moving)
	assert_lt(moving, airborne)


func test_quick_switch_and_sniper_bolt_cancel() -> void:
	var loadout: Array[WeaponData] = [Weapons.at(Weapons.RAIL), Weapons.at(Weapons.PISTOL)]
	p.state.init_weapons(loadout)
	p.state.cooldown[0] = 60
	p.state.recoil = Vector2(0.02, 0.05)
	WeaponSim.step(p, input.cmd(world.tick), 1 << Action.SWITCH, 7)
	assert_eq(p.state.weapon_slot, 1, "switched to pistol")
	assert_eq(p.state.last_weapon_slot, 0, "remembered sniper")
	assert_eq(p.state.cooldown[0], 0, "sniper quick-switch cancels bolt cooldown")
	assert_eq(p.state.recoil, Vector2.ZERO, "switch resets recoil")
	WeaponSim.step(p, input.cmd(world.tick), 1 << Action.SWITCH, 7)
	assert_eq(p.state.weapon_slot, 0, "Q toggles back to sniper")


func test_elimination_round_state_machine() -> void:
	var er := EliminationRules.new()
	var cfg := Balance.MODES
	er.reset(0, cfg)
	assert_true(er.is_frozen())
	assert_false(er.allows_damage())
	assert_eq(er.step(cfg.elimination_freeze_ticks, PackedInt32Array([4, 4]), PackedFloat32Array([400, 400])), "round_start")
	assert_true(er.allows_damage())
	assert_eq(er.step(cfg.elimination_freeze_ticks + 100, PackedInt32Array([2, 0]), PackedFloat32Array([150, 0])), "round_end")
	assert_eq(er.team_rounds[0], 1)
	assert_eq(er.last_winner, 0)
	# Timer expiry tiebreak by living count
	er.step(er.phase_ends_tick, PackedInt32Array([4, 4]), PackedFloat32Array([400, 400]))
	er.step(er.phase_ends_tick, PackedInt32Array([4, 4]), PackedFloat32Array([400, 400]))
	assert_eq(er.step(er.phase_ends_tick, PackedInt32Array([2, 3]), PackedFloat32Array([120, 120])), "round_end")
	assert_eq(er.team_rounds[1], 1)
	assert_eq(er.last_winner, 1)
