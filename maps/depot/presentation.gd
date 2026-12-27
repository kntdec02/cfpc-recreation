extends Node3D
## Visual half of Frozen Depot: crisp overcast Arctic daylight, weathered
## concrete warehouses, packed snow yard, timber & olive shipping crates.

const Kind := DepotLayout.Kind


func _ready() -> void:
	var conc := TacticalMaterials.concrete_texture(101)
	var wood := TacticalMaterials.crate_texture(202)
	var snow := TacticalMaterials.ground_texture(303, true)
	var mats := {
		Kind.SNOW: TacticalMaterials.standard(Color(0.68, 0.72, 0.77), snow, 0.28, 0.95, 0.0),
		Kind.CONCRETE: TacticalMaterials.standard(Color(0.42, 0.44, 0.46), conc, 0.20, 0.92, 0.03),
		Kind.WALL: TacticalMaterials.standard(Color(0.48, 0.50, 0.52), conc, 0.16, 0.92, 0.02),
		Kind.CRATE: TacticalMaterials.standard(Color(0.50, 0.39, 0.26), wood, 0.55, 0.90, 0.02),
		Kind.METAL_CRATE: TacticalMaterials.standard(Color(0.24, 0.29, 0.23), wood, 0.50, 0.70, 0.30),
		Kind.DOCK: TacticalMaterials.standard(Color(0.36, 0.38, 0.40), conc, 0.22, 0.88, 0.06),
		Kind.RAMP: TacticalMaterials.standard(Color(0.34, 0.36, 0.38), conc, 0.25, 0.90, 0.04),
		Kind.STEEL: TacticalMaterials.standard(Color(0.22, 0.25, 0.28), conc, 0.32, 0.62, 0.45),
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
		Color(0.34, 0.43, 0.54),
		Color(0.60, 0.66, 0.73),
		Color(0.38, 0.41, 0.45),
		Color(0.60, 0.65, 0.71),
		0.0040,
		Vector3(-0.55, -0.78, -0.30),
		Color(0.92, 0.94, 0.98),
		0.88
	)
	for n: Node in env_nodes:
		add_child(n)
