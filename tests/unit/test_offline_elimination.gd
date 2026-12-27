extends GutTest
## End-to-end offline Elimination round tests inside ServerSession +
## offline product configuration guards (1v1 through 4v4).


func test_elimination_in_server_session_round_loop() -> void:
	var g := Maps.gameplay("depot")
	add_child_autofree(g)
	await wait_physics_frames(2)
	var server := ServerSession.new()
	server.game_mode = GameMode.ELIMINATION
	add_child_autofree(server)
	assert_eq(server.start(-1, SimHarness.MOVEMENT, SimHarness.loadout(), g.spawn_points(), g.pickup_spots()), OK)
	assert_not_null(server.elimination, "ServerSession created EliminationRules")
	assert_eq(server.world.respawn_ticks, 0x7FFFFFFF, "no mid-round respawns in Elimination")
	assert_false(server.world.kills_score_for_team, "team scores track rounds, not kills")
	var p0 := server.add_local_player("Alpha")
	var p1 := server.add_bot("Bravo", TargetDummyDriver.new())
	p0.team = 0
	p1.team = 1
	server.elimination.reset(server.world.tick, Balance.MODES)
	server.phase = MatchPhase.PLAYING
	server.world.damage_enabled = server.elimination.allows_damage()
	server.phase_ends_tick = server.world.tick + 9000
	assert_true(server.elimination.is_frozen(), "round starts frozen")
	assert_false(server.world.damage_enabled, "damage blocked during freeze time")
	# Player moves & tries to fire while frozen: ServerSession neutralizes input
	var start_pos := p0.state.position
	var freeze_cmd := PlayerCommand.new()
	freeze_cmd.tick = server.world.tick
	freeze_cmd.set_move(Vector2(0, 1))
	freeze_cmd.set_look(0.4, 0.1)
	freeze_cmd.held = PlayerCommand.Held.FIRE
	server.local_command = freeze_cmd
	server._physics_process(1.0 / Sim.TICK_RATE)
	var horiz := Vector2(p0.state.position.x - start_pos.x, p0.state.position.z - start_pos.z).length()
	assert_almost_eq(horiz, 0.0, 0.05, "player cannot move horizontally during freeze")
	assert_almost_eq(p0.state.yaw, 0.4, 0.02, "player can still look around during freeze")
	# End freeze -> active
	server.world.tick = server.elimination.phase_ends_tick
	server._update_phase()
	assert_true(server.elimination.allows_damage())
	assert_true(server.world.damage_enabled, "damage enabled once freeze ends")
	# Personal score survives across round_next
	server.world.scores[p0.net_id] = 3
	# Wipe team 1 -> round ends, team 0 gets 1 round
	p1.state.alive = false
	server._update_phase()
	assert_eq(server.world.team_scores[0], 1)
	assert_eq(server.world.team_scores[1], 0)
	assert_false(server.world.damage_enabled, "damage disabled during round end")
	# Advance past round_end -> next round starts and preserves scores
	server.world.tick = server.elimination.phase_ends_tick
	server._update_phase()
	assert_eq(server.elimination.round_number, 2)
	assert_eq(server.world.team_scores[0], 1, "round reset preserves team rounds won")
	assert_eq(server.world.scores[p0.net_id], 3, "round reset preserves personal player scores")
	assert_true(server.elimination.is_frozen(), "round 2 starts in freeze time")
	assert_false(server.world.damage_enabled, "damage blocked during round 2 freeze")


func test_elimination_junction_loop_and_4v4_cap() -> void:
	var g := Maps.gameplay("junction")
	add_child_autofree(g)
	await wait_physics_frames(2)
	assert_gte(g.spawn_points().size(), 8, "junction has enough spawns for 4v4")
	var c := MatchConfig.make(MatchConfig.Mode.OFFLINE, "Player")
	assert_eq(c.max_combatants(), 8, "offline supports 1v1..4v4")
	assert_eq(c.max_bots(), 7)
	assert_true(Platform.is_offline_product(), "Switchyard branch is offline-first")
	assert_false(Updater.supported(), "offline product disables update checks")


func test_bot_does_not_quiet_walk_in_tactical_mode() -> void:
	var g := Maps.gameplay("depot")
	add_child_autofree(g)
	await wait_physics_frames(2)
	var nav := BotNavigation.new()
	add_child_autofree(nav)
	await nav.build(g)
	var world := SimHarness.make_world(11)
	add_child_autofree(world)
	var bot := world.add_player(1000, Loadouts.ffa(), "Bot", true)
	assert_false(world.movement_config.allow_sprint, "tactical mode disables sprint")
	var brain := BotBrain.new(world, nav, 1000, 99)
	brain.go_to(bot.state.position + Vector3(8.0, 0.0, 0.0))
	var cmd := brain.command_for(world.tick, bot)
	assert_eq(cmd.held & PlayerCommand.Held.SPRINT, 0, "bot runs instead of quiet-walking while roaming")
	assert_gt(Vector2(cmd.move_x, cmd.move_y).length(), 10.0, "bot actually produced movement input")
