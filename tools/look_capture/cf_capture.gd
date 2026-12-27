extends Node3D
## Lightweight CI visual verification capture for classic CrossFire PC maps,
## first-person weapon viewmodels, and third-person characters.
## Writes PNG screenshots + timings.txt to --out (default user://cf_captures).
##
##   xvfb-run -a godot --rendering-method gl_compatibility --rendering-driver opengl3 \
##     --resolution 1280x720 tools/look_capture/cf_capture.tscn -- --out build/visual

const WARM_FRAMES := 12
const MEASURE_FRAMES := 15

var _out := ""
var _time := 0.0


func _ready() -> void:
	_out = Platform.get_user_arg("--out")
	if _out.is_empty():
		_out = ProjectSettings.globalize_path("user://cf_captures")
	DirAccess.make_dir_recursive_absolute(_out)
	var log := FileAccess.open(_out.path_join("timings.txt"), FileAccess.WRITE)
	await _capture_maps(log)
	await _capture_fp_weapons(log)
	await _capture_fp_actions(log)
	log.close()
	print("cf_capture: done -> %s" % _out)
	get_tree().quit()


func _process(delta: float) -> void:
	_time += delta


func _capture_maps(log: FileAccess) -> void:
	var cam := Camera3D.new()
	cam.fov = 68.0
	cam.current = true
	add_child(cam)
	for map_id: String in ["depot", "junction"]:
		var g := Maps.gameplay(map_id)
		var p := Maps.presentation(map_id)
		add_child(g)
		add_child(p)
		await get_tree().physics_frame
		# Elevated overview shot
		cam.look_at_from_position(Vector3(-18, 13, 18), Vector3(0, 1.5, 0), Vector3.UP)
		await _snap(log, "%s_overview" % map_id)
		# First-person spawn sightline shot (open doorway / alley sightline)
		var sp_idx := 4 if map_id == "depot" else 0
		var sp: Transform3D = g.spawn_points()[sp_idx]
		var fwd := -sp.basis.z
		fwd.y = 0.0
		var eye := sp.origin + Vector3.UP * 1.6
		cam.look_at_from_position(eye, eye + fwd.normalized() * 12.0, Vector3.UP)
		await _snap(log, "%s_spawn_fp" % map_id)
		# Character lineup in open yard lane (~6 m away, clear of center crates)
		var lane_z := 8.2 if map_id == "depot" else 4.0
		var cam_z := 2.4 if map_id == "depot" else -1.6
		var visuals: Array[PlayerVisual] = []
		var states: Array[PlayerSimState] = []
		for i in 2:
			var v := PlayerVisual.new()
			add_child(v)
			v.setup(CharacterRig.SELECTABLE[i].capitalize(), false, GameMode.team_color(i), 0, CharacterRig.SELECTABLE[i])
			var s := PlayerSimState.new()
			s.alive = true
			s.move_state = PlayerSimState.Move.GROUND
			s.position = Vector3(-1.3 + i * 2.6, 0.0, lane_z)
			s.yaw = 0.0
			s.init_weapons(Loadouts.make(i))
			v.update_from(null, s, 1.0, _time)
			visuals.append(v)
			states.append(s)
		cam.look_at_from_position(Vector3(0, 1.6, cam_z), Vector3(0, 1.15, lane_z), Vector3.UP)
		for f in 6:
			for i in visuals.size():
				visuals[i].update_from(null, states[i], 1.0, _time)
			await get_tree().process_frame
		await _snap(log, "%s_characters" % map_id)
		for v in visuals:
			v.queue_free()
		p.queue_free()
		g.queue_free()
		await get_tree().process_frame
	cam.queue_free()


func _capture_fp_weapons(log: FileAccess) -> void:
	var g := Maps.gameplay("depot")
	var p := Maps.presentation("depot")
	add_child(g)
	add_child(p)
	var fpv := FirstPersonView.new()
	add_child(fpv)
	fpv.set_character(CharacterRig.SELECTABLE[0], Color(0.35, 0.55, 0.40))
	fpv.camera.current = true
	var sp: Transform3D = g.spawn_points()[4]
	var yaw := atan2(-(-sp.basis.z).x, -(-sp.basis.z).z)
	for w_idx: int in [Weapons.PULSE, Weapons.BURST, Weapons.RAIL, Weapons.PISTOL, Weapons.SMG, Weapons.SCATTER]:
		var w: WeaponData = Weapons.at(w_idx)
		var s := PlayerSimState.new()
		s.alive = true
		s.move_state = PlayerSimState.Move.GROUND
		s.position = sp.origin
		s.yaw = yaw
		s.init_weapons([w, Weapons.at(Weapons.PISTOL)])
		fpv.set_scope(null)
		for f in 6:
			fpv.update_view(sp.origin, 1.6, yaw, 0.0, s, w, 1.0 / 60.0)
			await get_tree().process_frame
		await _snap(log, "fp_%s" % String(w.id))
	fpv.queue_free()
	p.queue_free()
	g.queue_free()


func _capture_fp_actions(log: FileAccess) -> void:
	var g := Maps.gameplay("junction")
	var p := Maps.presentation("junction")
	add_child(g)
	add_child(p)
	var fpv := FirstPersonView.new()
	add_child(fpv)
	fpv.set_character(CharacterRig.SELECTABLE[0], Color(0.35, 0.55, 0.40))
	fpv.camera.current = true
	var sp: Transform3D = g.spawn_points()[0]
	var yaw := atan2(-(-sp.basis.z).x, -(-sp.basis.z).z)
	var w: WeaponData = Weapons.at(Weapons.PULSE)
	var s := PlayerSimState.new()
	s.alive = true
	s.move_state = PlayerSimState.Move.GROUND
	s.position = sp.origin
	s.yaw = yaw
	s.init_weapons([w, Weapons.at(Weapons.PISTOL)])
	fpv.set_scope(null)
	# Prime viewmodel
	for f in 6:
		fpv.update_view(sp.origin, 1.6, yaw, 0.0, s, w, 1.0 / 60.0)
		await get_tree().process_frame
	# Firing / muzzle flash frame
	fpv.kick(1.0)
	fpv.update_view(sp.origin, 1.6, yaw, 0.0, s, w, 1.0 / 120.0)
	await _snap(log, "fp_pulse_fire", 1, 1)
	# Reload mid-motion (mag drop / cant)
	s.reload[0] = int(w.reload_ticks * 0.62)
	for f in 6:
		fpv.update_view(sp.origin, 1.6, yaw, 0.0, s, w, 1.0 / 60.0)
		await get_tree().process_frame
	await _snap(log, "fp_pulse_reload", 2, 2)
	# Weapon switch mid-dip
	s.reload[0] = 0
	s.switch_ticks = int(w.raise_ticks * 0.5)
	for f in 4:
		fpv.update_view(sp.origin, 1.6, yaw, 0.0, s, w, 1.0 / 60.0)
		await get_tree().process_frame
	await _snap(log, "fp_pulse_switch", 2, 2)
	fpv.queue_free()
	p.queue_free()
	g.queue_free()


func _snap(log: FileAccess, label: String, warm: int = WARM_FRAMES, measure: int = MEASURE_FRAMES) -> void:
	for i in warm:
		await get_tree().process_frame
	var t0 := Time.get_ticks_usec()
	for i in measure:
		await get_tree().process_frame
	var avg_ms := (Time.get_ticks_usec() - t0) / 1000.0 / float(MEASURE_FRAMES)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(_out.path_join("%s.png" % label))
	var tris := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var draws := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var line := "%s frame_ms=%.2f tris=%d draws=%d" % [label, avg_ms, tris, draws]
	print(line)
	log.store_line(line)
