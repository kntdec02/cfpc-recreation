extends Node3D
## Gameplay half of Cross Junction (collision + spawn points only).


func _ready() -> void:
	var body := StaticBody3D.new()
	body.name = "World"
	body.collision_layer = Sim.LAYER_WORLD
	body.collision_mask = 0
	add_child(body)
	for b in JunctionLayout.boxes():
		var shape := BoxShape3D.new()
		shape.size = b[2]
		var cs := CollisionShape3D.new()
		cs.shape = shape
		cs.transform = Transform3D(Basis.from_euler((b[3] as Vector3) * (PI / 180.0)), b[1])
		body.add_child(cs)


func spawn_points() -> Array[Transform3D]:
	return JunctionLayout.spawn_points()


func pickup_spots() -> Array:
	return JunctionLayout.pickup_spots()


func flag_bases() -> Array:
	return JunctionLayout.flag_bases()


func jump_pads() -> Array:
	return JunctionLayout.jump_pads()
