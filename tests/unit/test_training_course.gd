extends GutTest
## Headless tests for TrainingCourse stage progression & reward idempotency.


func test_full_training_sequence_and_single_reward() -> void:
	var c := TrainingCourse.new()
	assert_eq(c.stage, TrainingCourse.Stage.LOOK_MOVE)
	# Look + walk into gate
	c.update_player(Vector3(0, 0, 2.0), 0.0, PlayerSimState.Stance.STAND, false, 0.1)
	c.update_player(Vector3(0, 0, -6.0), 1.4, PlayerSimState.Stance.STAND, true, 0.1)
	assert_true(c.quiet_walk_seen)
	assert_eq(c.stage, TrainingCourse.Stage.OBSTACLES)
	# Jump crate -> crouch barrier -> exit window
	c.update_player(Vector3(0, 0.95, -9.5), 1.4, PlayerSimState.Stance.STAND, false, 0.1)
	assert_true(c.crate_jumped)
	c.update_player(Vector3(0, 0.05, -15.5), 1.4, PlayerSimState.Stance.CROUCH, false, 0.1)
	assert_true(c.crouch_passed)
	c.update_player(Vector3(0, 0.95, -22.0), 1.4, PlayerSimState.Stance.STAND, false, 0.1)
	assert_eq(c.stage, TrainingCourse.Stage.WEAPONS)
	# Melee hit + 2 rifle hits
	c.record_melee_hit()
	assert_eq(c.stage, TrainingCourse.Stage.WEAPONS, "still need rifle hits")
	c.record_rifle_hit()
	c.record_rifle_hit()
	assert_eq(c.stage, TrainingCourse.Stage.GRENADE)
	# Grenade clears house -> complete
	c.record_grenade_hit()
	assert_true(c.is_complete())
	# Profile reward awarded once only
	var p := ProfileData.fresh()
	p.set_nickname("Trainee1")
	p.select_starter_character("sentinel")
	p.grant_starter_kit_once()
	var g1 := p.finish_training(true)
	var g2 := p.finish_training(true)
	assert_gt(g1, 0)
	assert_eq(g2, 0)
