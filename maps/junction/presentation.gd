extends Node3D
## Visual half of Cross Junction: warm late-afternoon industrial daylight,
## weathered asphalt & concrete slabs, steel truss overpass, wooden crates.

const Kind := JunctionLayout.Kind


func _ready() -> void:
	var conc := TacticalMaterials.concrete_texture(404)
	var wood := TacticalMaterials.crate_texture(505)
	var asph := TacticalMaterials.ground_texture(606, false)
	var mats := {
		Kind.ASPHALT: TacticalMaterials.standard(Color(0.32, 0.32, 0.31), asph, 0.35, 0.94, 0.02),
		Kind.CONCRETE: TacticalMaterials.standard(Color(0.58, 0.56, 0.53), conc, 0.30, 0.90, 0.02),
		Kind.WALL: TacticalMaterials.standard(Color(0.64, 0.61, 0.56), conc, 0.25, 0.91, 0.02),
		Kind.CRATE: TacticalMaterials.standard(Color(0.62, 0.46, 0.29), wood, 0.60, 0.89, 0.02),
		Kind.METAL_CRATE: TacticalMaterials.standard(Color(0.34, 0.38, 0.32), wood, 0.55, 0.65, 0.30),
		Kind.BRIDGE: TacticalMaterials.standard(Color(0.45, 0.45, 0.44), conc, 0.35, 0.82, 0.14),
		Kind.RAMP: TacticalMaterials.standard(Color(0.42, 0.42, 0.41), conc, 0.40, 0.86, 0.10),
		Kind.STEEL: TacticalMaterials.standard(Color(0.28, 0.30, 0.33), conc, 0.45, 0.58, 0.50),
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
		Color(0.36, 0.50, 0.68),
		Color(0.84, 0.78, 0.68),
		Color(0.40, 0.38, 0.35),
		Color(0.80, 0.76, 0.70),
		0.0035,
		Vector3(0.62, -0.68, -0.38),
		Color(1.0, 0.92, 0.80),
		1.25
	)
	for n: Node in env_nodes:
		add_child(n)
