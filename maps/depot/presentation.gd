extends Node3D
## Visual half of Frozen Depot: crisp overcast Arctic daylight, weathered
## concrete warehouses, packed snow yard, timber & olive shipping crates.

const Kind := DepotLayout.Kind


func _ready() -> void:
	var conc := TacticalMaterials.concrete_texture(101)
	var wood := TacticalMaterials.crate_texture(202)
	var snow := TacticalMaterials.ground_texture(303, true)
	var mats := {
		Kind.SNOW: TacticalMaterials.standard(Color(0.84, 0.87, 0.90), snow, 0.35, 0.94, 0.0),
		Kind.CONCRETE: TacticalMaterials.standard(Color(0.56, 0.57, 0.58), conc, 0.30, 0.90, 0.03),
		Kind.WALL: TacticalMaterials.standard(Color(0.66, 0.67, 0.65), conc, 0.25, 0.90, 0.02),
		Kind.CRATE: TacticalMaterials.standard(Color(0.64, 0.50, 0.34), wood, 0.60, 0.88, 0.02),
		Kind.METAL_CRATE: TacticalMaterials.standard(Color(0.32, 0.37, 0.30), wood, 0.55, 0.68, 0.28),
		Kind.DOCK: TacticalMaterials.standard(Color(0.46, 0.47, 0.49), conc, 0.35, 0.86, 0.06),
		Kind.RAMP: TacticalMaterials.standard(Color(0.43, 0.44, 0.45), conc, 0.40, 0.88, 0.04),
		Kind.STEEL: TacticalMaterials.standard(Color(0.28, 0.31, 0.34), conc, 0.45, 0.60, 0.45),
	}
	for b in DepotLayout.boxes():
		var kind: int = b[0]
		if kind == Kind.BOUND:
			continue
		var mesh := BoxMesh.new()
		mesh.size = b[2]
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mats[kind]
		mi.transform = Transform3D(Basis.from_euler((b[3] as Vector3) * (PI / 180.0)), b[1])
		add_child(mi)
	var env_nodes := TacticalMaterials.daylight_environment(
		Color(0.46, 0.54, 0.64),
		Color(0.76, 0.80, 0.85),
		Color(0.55, 0.58, 0.62),
		Color(0.76, 0.80, 0.84),
		0.0045,
		Vector3(-0.55, -0.78, -0.30),
		Color(0.95, 0.96, 1.0),
		1.15
	)
	for n: Node in env_nodes:
		add_child(n)
