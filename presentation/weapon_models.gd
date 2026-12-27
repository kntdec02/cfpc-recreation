@tool
class_name WeaponModels
extends RefCounted
## Weapon meshes (generated for IONFALL with Meshy, packed by
## tools/pack_meshy_glb.py) and how each sits in the first-person view.
## Presentation only.
##
## Meshy models come normalised to ±0.95 along their length (x), muzzle at
## -x, top +y. instantiate() turns them to point down -Z, scales them to
## LENGTH and moves them so every handle sits at REFERENCE_GRIP: the rigs and
## the first-person view hold all weapons the same way.

const DIR := "res://art/weapons/ionfall/"
const TACTICAL_DIR := "res://art/weapons/tactical/"
const TACTICAL_MAT_PATH := "res://art/weapons/tactical/tactical_atlas_mat.tres"
const USE_TACTICAL_MODELS := true
## Original Blender-authored classic tactical weapon meshes mapped onto existing
## weapon IDs (keeps IONFALL sci-fi models untouched as fallback).
const TACTICAL_MAP := {
	&"pulse_rifle": "m4a1_std",
	&"burst_rifle": "ak47_std",
	&"rail_sniper": "awm_std",
	&"mag_pistol": "deagle_std",
	&"flux_smg": "mp5_std",
	&"scatter_gun": "spas12_std",
}
const KNIFE := "knife_std"
const SOURCE_HALF := 0.95  ## half the source models' length
## Where every model's handle sits, in its root's space (the old Kenney pulse
## rifle's, which the rigs' grips were tuned on).
const REFERENCE_GRIP := Vector3(0.0, -0.048, 0.023)
## id -> [length, hip offset from the camera, muzzle, handle, support];
## muzzle, handle and support (where the other hand's wrist goes: under the
## handguard or pump, on a front grip, or by the gun hand for the pistol) are
## (fraction of the length from the muzzle end, height) in the source
## model's units.
## Tuned against classic CrossFire PC framing grid (docs/reference/measurements/cf_weapon_framing_grid.png):
## receiver tucked lower-right, barrel angled slightly inward toward screen center.
const MODELS := {
	&"pulse_rifle": [0.42, Vector3(0.18, -0.140, -0.405), Vector2(0.001, 0.032), Vector2(0.690, -0.180), Vector2(0.319, -0.041)],
	&"mag_pistol": [0.165, Vector3(0.155, -0.118, -0.305), Vector2(0.011, 0.223), Vector2(0.845, -0.433), Vector2(0.819, -0.663)],
	&"arc_launcher": [0.42, Vector3(0.19, -0.16, -0.405), Vector2(0.0, 0.17), Vector2(0.69, -0.19), Vector2(0.27, -0.22)],
	&"burst_rifle": [0.42, Vector3(0.185, -0.148, -0.40), Vector2(0.002, 0.013), Vector2(0.675, -0.173), Vector2(0.318, -0.031)],
	&"rail_sniper": [0.60, Vector3(0.17, -0.148, -0.405), Vector2(0.003, 0.034), Vector2(0.691, -0.142), Vector2(0.405, -0.067)],
	&"scatter_gun": [0.43, Vector3(0.185, -0.148, -0.395), Vector2(0.004, 0.023), Vector2(0.673, -0.173), Vector2(0.231, -0.055)],
	&"flux_smg": [0.33, Vector3(0.18, -0.150, -0.395), Vector2(0.003, 0.018), Vector2(0.636, -0.219), Vector2(0.236, -0.059)],
}
const GRENADE := "frag_grenade"
## Past this distance (metres) a model shows its stand-in (far_path, built
## by tools/bake_weapon_proxies.gd: ~1k triangles instead of 6-8k), for
## other players' weapons and pickups; a held rifle is ~40 px across there
## on a phone. Only one of the two draws at a time.
const FAR_RANGE := 5.0
const FAR_MARGIN := 0.5


## Path to the .glb for `id` (tactical Blender model when enabled & present).
static func model_path(id_str: String) -> String:
	var key := StringName(id_str)
	if USE_TACTICAL_MODELS and TACTICAL_MAP.has(key):
		var tp := TACTICAL_DIR + String(TACTICAL_MAP[key]) + ".glb"
		if ResourceLoader.exists(tp):
			return tp
	return DIR + id_str + ".glb"


## Every model file, for loading ahead of a match.
static func paths() -> PackedStringArray:
	var out := PackedStringArray()
	for id: StringName in MODELS:
		out.append(model_path(String(id)))
	out.append(DIR + GRENADE + ".glb")
	for p in out.duplicate():
		out.append(far_path(p))
	return out


## The low-detail stand-in of the model at `model_path`.
static func far_path(model_path: String) -> String:
	return model_path.get_basename() + "_far.res"


static func has(id: StringName) -> bool:
	return MODELS.has(id)


## A ready-to-add model for `id` (markers as children "Muzzle", "Grip", the
## middle of the handle, and "Support", for the other hand), or null.
static func instantiate(id: StringName) -> Node3D:
	if not MODELS.has(id):
		return null
	var def: Array = MODELS[id]
	return instantiate_with(id, def[2], def[3], def[4])


## instantiate() with the muzzle, handle and support points given (as in
## MODELS) rather than taken from MODELS: tools/hold_preview tries them out.
static func instantiate_with(id: StringName, p_muzzle: Vector2, p_handle: Vector2, p_support: Vector2) -> Node3D:
	var s: float = float(MODELS[id][0]) / (SOURCE_HALF * 2.0)
	var root := Node3D.new()
	var model := _load(String(id))
	model.rotation.y = -PI * 0.5  # source -x (muzzle) to -Z
	model.scale = Vector3.ONE * s
	model.position = REFERENCE_GRIP - model.basis * _source_point(p_handle)
	root.add_child(model)
	var muzzle := Node3D.new()
	muzzle.name = "Muzzle"
	muzzle.position = model.transform * _source_point(p_muzzle)
	root.add_child(muzzle)
	var grip := Node3D.new()
	grip.name = "Grip"
	grip.position = REFERENCE_GRIP
	root.add_child(grip)
	var support := Node3D.new()
	support.name = "Support"
	support.position = model.transform * _source_point(p_support)
	root.add_child(support)
	RenderLayers.mark_dynamic(root)
	return root


## The frag grenade, `height` metres tall, standing on its origin.
static func grenade(height: float) -> Node3D:
	var root := Node3D.new()
	var model := _load(GRENADE)
	model.scale = Vector3.ONE * height / (SOURCE_HALF * 2.0)
	model.position.y = height * 0.5
	root.add_child(model)
	RenderLayers.mark_dynamic(root)
	return root


static func _load(name: String) -> Node3D:
	var path := model_path(name)
	var is_tactical := path.begins_with(TACTICAL_DIR)
	var model: Node3D = (load(path) as PackedScene).instantiate()
	var shared_mat: Material = load(TACTICAL_MAT_PATH) if is_tactical and ResourceLoader.exists(TACTICAL_MAT_PATH) else null
	var far_mesh: Mesh = load(far_path(path)) if ResourceLoader.exists(far_path(path)) else null
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if shared_mat != null:
			mi.set_surface_override_material(0, shared_mat)
		if far_mesh == null:
			continue
		var far := MeshInstance3D.new()
		far.name = String(mi.name) + "Far"
		far.mesh = far_mesh
		far.transform = mi.transform
		far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		far.set_surface_override_material(0, shared_mat if shared_mat != null else mi.get_active_material(0))
		far.visibility_range_begin = FAR_RANGE
		far.visibility_range_begin_margin = FAR_MARGIN
		mi.visibility_range_end = FAR_RANGE
		mi.visibility_range_end_margin = FAR_MARGIN
		mi.add_sibling(far)
	return model


## (fraction from the muzzle end, height) -> source model space.
static func _source_point(p: Vector2) -> Vector3:
	return Vector3(-SOURCE_HALF + p.x * SOURCE_HALF * 2.0, p.y, 0.0)


## How far to move model `w` (from instantiate) so its handle sits where the
## pulse rifle's does. Every model is built that way, so this is zero; the
## rigs that hold a weapon by its origin still ask.
static func grip_shift(w: Node3D) -> Vector3:
	return reference_grip() - (w.get_node("Grip") as Node3D).position


## The pulse rifle's Grip in its model root's space.
static func reference_grip() -> Vector3:
	return REFERENCE_GRIP


static func hip_offset(id: StringName) -> Vector3:
	return MODELS[id][1] if MODELS.has(id) else Vector3(0.17, -0.16, -0.5)
