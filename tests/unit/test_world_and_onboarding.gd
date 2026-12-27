extends GutTest
## Tests for Milestone 1: Profile v2 onboarding/idempotency, StarterRoster,
## WorldCatalog rank/capacity rules, WorldSim population invariants, and
## snapshot persistence/corruption recovery.


func test_nickname_validation() -> void:
	assert_false(ProfileData.validate_nickname("ab").ok, "too short")
	assert_false(ProfileData.validate_nickname("abcdefghijklm").ok, "too long (>12)")
	assert_false(ProfileData.validate_nickname("bad name!").ok, "spaces/symbols rejected")
	var ok := ProfileData.validate_nickname("  [Ghost]_1*  ")
	assert_true(ok.ok)
	assert_eq(ok.cleaned, "[Ghost]_1*")


func test_interrupted_onboarding_and_idempotent_grants() -> void:
	var p := ProfileData.fresh()
	assert_eq(p.onboarding_stage(), "nickname")
	assert_false(p.is_onboarding_complete())
	assert_true(p.set_nickname("Switch01").ok)
	assert_eq(p.onboarding_stage(), "character")
	# Simulate restart mid-onboarding: serialize and reload.
	var reloaded := ProfileData.from_text(p.to_text()).profile as ProfileData
	assert_eq(reloaded.nickname(), "Switch01")
	assert_eq(reloaded.onboarding_stage(), "character")
	assert_true(reloaded.select_starter_character("vanguard"))
	assert_eq(reloaded.onboarding_stage(), "starter_grant")
	# First grant succeeds; second grant is a no-op (no duplicate GP/items).
	assert_true(reloaded.grant_starter_kit_once())
	var gp_after := reloaded.gp()
	assert_gt(gp_after, 0)
	assert_false(reloaded.grant_starter_kit_once(), "starter grant is idempotent")
	assert_eq(reloaded.gp(), gp_after, "no duplicate GP")
	assert_eq(reloaded.onboarding_stage(), "training")
	# Completing training twice awards XP only once.
	var xp1 := reloaded.finish_training(true)
	assert_gt(xp1, 0)
	var xp_after := reloaded.xp()
	var xp2 := reloaded.finish_training(true)
	assert_eq(xp2, 0, "training XP awarded at most once")
	assert_eq(reloaded.xp(), xp_after)
	assert_true(reloaded.is_onboarding_complete())
	assert_eq(reloaded.tutorial_state(), "completed")


func test_skipping_training_completes_onboarding_without_xp() -> void:
	var p := ProfileData.fresh()
	p.set_nickname("Runner01")
	p.select_starter_character("sentinel")
	p.grant_starter_kit_once()
	var gained := p.finish_training(false)
	assert_eq(gained, 0)
	assert_eq(p.tutorial_state(), "skipped")
	assert_true(p.is_onboarding_complete())


func test_starter_roster_uses_available_characters() -> void:
	var starters := StarterRoster.available()
	assert_gte(starters.size(), 1)
	assert_true(StarterRoster.is_valid_starter("sentinel"))
	assert_true(StarterRoster.is_valid_starter("vanguard"))
	assert_false(StarterRoster.is_valid_starter("nonexistent_char"))


func test_rank_and_capacity_gates_enforced() -> void:
	var cadet := WorldCatalog.find_server("cadet_yard")
	var frontier := WorldCatalog.find_server("frontier")
	assert_false(cadet.is_empty())
	assert_false(frontier.is_empty())
	# Inclusive [min_rank, max_rank] bounds.
	assert_true(WorldCatalog.check_access(cadet, 1, 10).allowed)
	assert_true(WorldCatalog.check_access(cadet, 3, 10).allowed)
	assert_false(WorldCatalog.check_access(cadet, 4, 10).allowed)
	assert_false(WorldCatalog.check_access(cadet, 1, int(cadet.capacity)).allowed, "full server blocked")
	assert_false(WorldCatalog.check_access(frontier, 3, 10).allowed)
	assert_true(WorldCatalog.check_access(frontier, 4, 10).allowed)


func test_world_invariants_and_population_agreement() -> void:
	var cat := WorldCatalog.load_catalog(true)
	var sim := WorldSim.new(cat, 1337)
	sim.seed_world()
	assert_eq(sim.validate_invariants(), PackedStringArray(), "initial world satisfies all invariants")
	for s: Dictionary in cat.servers:
		var ch_sum := 0
		for ch: Dictionary in s.channels:
			var room_sum := 0
			for r: Dictionary in sim.rooms_in_channel(ch.id):
				room_sum += sim.room_population(r.id)
				assert_true(WorldCatalog.is_room_supported(r), "all rooms use supported offline mode/maps")
				if int(r.participant_ids.size()) >= int(r.max_slots) or r.state == "playing":
					assert_false(r.can_join, "full or active room cannot be joined")
			assert_eq(sim.channel_population(ch.id), room_sum + sim.channel_idle_population(ch.id))
			ch_sum += sim.channel_population(ch.id)
		assert_eq(sim.server_population(s.id), ch_sum)
	# Advance multiple refreshes and re-check invariants & ID continuity.
	var initial_room_ids := sim.rooms.keys()
	for i in 10:
		sim.advance(20.0)
		assert_eq(sim.validate_invariants(), PackedStringArray(), "invariants hold after refresh %d" % i)
	assert_eq(sim.rooms.keys(), initial_room_ids, "room IDs persist across refreshes")


func test_world_snapshot_roundtrip_and_corrupt_rejection() -> void:
	var cat := WorldCatalog.load_catalog(true)
	var sim := WorldSim.new(cat, 4242)
	sim.seed_world()
	var text := sim.to_text()
	var restored := WorldSim.from_text(text, cat)
	assert_not_null(restored)
	assert_eq(restored.bots.size(), sim.bots.size())
	assert_eq(restored.rooms.size(), sim.rooms.size())
	assert_null(WorldSim.from_text("{not valid json", cat))
	assert_null(WorldSim.from_text('{"version": 999, "bots": {}, "rooms": {}}', cat))


func test_community_preference_never_blocks_entry() -> void:
	var ch := WorldCatalog.find_channel("harbor", "harbor-4")
	assert_eq(str(ch.community_preference), "tactical_4v4")
	assert_true(WorldCatalog.check_access(ch, 1, 0).allowed, "community preference is advisory only")
