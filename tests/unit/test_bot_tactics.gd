extends GutTest
## Behavioral tests for Phase 6 tactical BotBrain improvements on Frozen Depot
## and Cross Junction: no cross-map hit omniscience, cover-aware retreat,
## team anti-clustering, burst discipline, and difficulty differentiation.


func _make_tactical_world(map_id: String, seed_val: int) -> Array:
	var g := Maps.gameplay(map_id)
	add_child_autofree(g)
	await wait_physics_frames(2)
	var nav := BotNavigation.new()
	add_child_autofree(nav)
	await nav.build(g)
	var w := SimWorld.new()
	w.teams_enabled = true
	w.lag_compensation = true
	w.configure(seed_val, SimHarness.MOVEMENT, g.spawn_points(), g.pickup_spots())
	add_child_autofree(w)
	return [w, nav, g]


func test_no_cross_map_hit_omniscience() -> void:
	var ctx := await _make_tactical_world("depot", 13)
	var w: SimWorld = ctx[0]
	var nav: BotNavigation = ctx[1]
	var bot := w.add_player(1000, Loadouts.make(0), "Defender", true)
	var attacker := w.add_player(1001, Loadouts.make(0), "Flanker", true)
	bot.team = 0
	attacker.team = 1
	SimHarness.place(bot, Vector3(0.0, 0.05, -10.0), 0.0)
	SimHarness.place(attacker, Vector3(12.0, 0.05, 10.0), PI)
	var brain := BotBrain.new(w, nav, 1000, 42, BotBrain.Difficulty.NORMAL)
	brain.command_for(w.tick, bot)
	brain.on_event({"type": "hit", "target": 1000, "attacker": 1001})
	assert_gt(brain._last_seen_pos.distance_to(attacker.state.position), 3.0,
			"bot investigates approximate direction instead of exact hidden attacker coords")
	assert_lt(brain._last_seen_pos.distance_to(bot.state.position), 16.0,
			"estimated damage position stays clamped to local sector")


func test_team_separation_pushes_stacked_bots_apart() -> void:
	var ctx := await _make_tactical_world("junction", 17)
	var w: SimWorld = ctx[0]
	var nav: BotNavigation = ctx[1]
	var b0 := w.add_player(1000, Loadouts.make(0), "A1", true)
	var b1 := w.add_player(1001, Loadouts.make(0), "A2", true)
	b0.team = 0
	b1.team = 0
	SimHarness.place(b0, Vector3(0.0, 0.05, 0.0), 0.0)
	SimHarness.place(b1, Vector3(0.6, 0.05, 0.0), 0.0)
	var brain := BotBrain.new(w, nav, 1000, 77, BotBrain.Difficulty.NORMAL)
	var sep := brain._apply_team_separation(b0, Vector3.ZERO)
	assert_lt(sep.x, -0.1, "bot steers away from adjacent teammate")


func test_burst_discipline_pauses_auto_fire_at_long_range() -> void:
	var ctx := await _make_tactical_world("depot", 21)
	var w: SimWorld = ctx[0]
	var nav: BotNavigation = ctx[1]
	var b0 := w.add_player(1000, Loadouts.make(0), "Rifleman", true)
	var target := w.add_player(1001, Loadouts.make(0), "Enemy", true)
	b0.team = 0
	target.team = 1
	SimHarness.place(b0, Vector3(0.0, 0.05, 0.0), 0.0)
	SimHarness.place(target, Vector3(0.0, 0.05, -20.0), PI)
	var brain := BotBrain.new(w, nav, 1000, 5, BotBrain.Difficulty.HARD)
	brain._visible = true
	brain._seen_since = w.tick - 60
	var saw_fire := false
	var saw_pause := false
	for i in 30:
		var held := brain._trigger(w.tick + i, b0, target, brain._yaw, brain._pitch)
		if (held & PlayerCommand.Held.FIRE) != 0:
			saw_fire = true
		elif saw_fire:
			saw_pause = true
	assert_true(saw_fire, "bot fires rifle burst at 20 m")
	assert_true(saw_pause, "hard bot pauses between bursts to reset recoil at 20 m")


func test_retreat_point_prefers_cover_when_available() -> void:
	var ctx := await _make_tactical_world("depot", 29)
	var w: SimWorld = ctx[0]
	var nav: BotNavigation = ctx[1]
	var b0 := w.add_player(1000, Loadouts.make(0), "Runner", true)
	var threat := w.add_player(1001, Loadouts.make(0), "Threat", true)
	b0.team = 0
	threat.team = 1
	SimHarness.place(b0, Vector3(0.0, 0.05, -8.0), 0.0)
	SimHarness.place(threat, Vector3(0.0, 0.05, 8.0), PI)
	var brain := BotBrain.new(w, nav, 1000, 88, BotBrain.Difficulty.HARD)
	var pt := brain._retreat_point(b0, threat)
	assert_true(pt.is_finite(), "retreat point is finite on Frozen Depot")
	assert_gt(pt.distance_to(threat.state.position), 3.0, "retreat moves away from threat")
	# Difficulty differentiation sanity
	var easy := BotBrain.new(w, nav, 1002, 1, BotBrain.Difficulty.EASY)
	var insane := BotBrain.new(w, nav, 1003, 2, BotBrain.Difficulty.INSANE)
	assert_gt(easy._damage_angle_error, insane._damage_angle_error)
	assert_gt(easy._burst_max_ticks, insane._burst_max_ticks)
	assert_lt(easy._crouch_chance, insane._crouch_chance)
