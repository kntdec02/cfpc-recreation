extends Node3D
## Visual half of Cross Junction: warm late-afternoon industrial daylight,
## weathered asphalt & concrete slabs, steel truss overpass, wooden crates.

const Kind := JunctionLayout.Kind


func _ready() -> void:
	var conc := TacticalMaterials.concrete_texture(404)
	var wood := TacticalMaterials.crate_texture(505)
	var asph := TacticalMaterials.ground_texture(606, false)
	var mats := {
		Kind.ASPHALT: TacticalMaterials.standard(Color(0.24, 0.25, 0.26), asph, 0.28, 0.95, 0.02),
		Kind.CONCRETE: TacticalMaterials.standard(Color(0.43, 0.43, 0.41), conc, 0.20, 0.92, 0.02),
		Kind.WALL: TacticalMaterials.standard(Color(0.46, 0.45, 0.42), conc, 0.16, 0.92, 0.02),
		Kind.CRATE: TacticalMaterials.standard(Color(0.49, 0.37, 0.24), wood, 0.55, 0.90, 0.02),
		Kind.METAL_CRATE: TacticalMaterials.standard(Color(0.25, 0.29, 0.24), wood, 0.50, 0.68, 0.32),
		Kind.BRIDGE: TacticalMaterials.standard(Color(0.35, 0.36, 0.36), conc, 0.24, 0.84, 0.16),
		Kind.RAMP: TacticalMaterials.standard(Color(0.33, 0.34, 0.34), conc, 0.26, 0.88, 0.12),
		Kind.STEEL: TacticalMaterials.standard(Color(0.22, 0.24, 0.27), conc, 0.32, 0.60, 0.50),
	}
	for b in JunctionLayout.boxes():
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
		Color(0.28, 0.42, 0.58),
		Color(0.66, 0.64, 0.59),
		Color(0.30, 0.29, 0.28),
		Color(0.62, 0.60, 0.56),
		0.0032,
		Vector3(0.62, -0.68, -0.38),
		Color(0.98, 0.91, 0.82),
		0.92
	)
	for n: Node in env_nodes:
		add_child(n)
