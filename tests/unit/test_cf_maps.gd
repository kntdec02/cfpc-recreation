extends GutTest
## Validation for original CrossFire-inspired Elimination maps (Frozen Depot
## and Cross Junction): scene loading, collision, spawns, pickups, CTF bases,
## and grounded daylight presentation.


func test_cf_maps_registered_and_load() -> void:
	for id: String in ["depot", "junction"]:
		assert_has(Maps.PLAYABLE, id)
		var g := Maps.gameplay(id)
		var p := Maps.presentation(id)
		add_child_autofree(g)
		add_child_autofree(p)
		await wait_physics_frames(2)
		var spawns: Array[Transform3D] = g.spawn_points()
		assert_gte(spawns.size(), 8, "%s has >= 8 spawns" % id)
		assert_gte(g.pickup_spots().size(), 3, "%s has weapon pickups" % id)
		assert_eq(g.flag_bases().size(), 2, "%s has 2 team bases" % id)
		var body := g.get_node_or_null("World") as StaticBody3D
		assert_not_null(body, "%s has World StaticBody3D" % id)
		assert_gt(body.get_child_count(), 10, "%s has collision boxes" % id)
		var has_env := false
		for n in p.get_children():
			if n is WorldEnvironment:
				has_env = true
		assert_true(has_env, "%s has daylight WorldEnvironment" % id)
