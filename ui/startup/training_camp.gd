extends Node3D
## Switchyard Training Camp — original layout built around the verified 4-stage
## classic sequence using the EXACT SAME SimWorld, MovementConfig, PlayerMovement,
## WeaponSim, InputAdapter, TouchControls, FirstPersonView, and GameAudio as matches.
##
## HUD follows the REF-05 functional hierarchy (upper-left circular radar,
## top-center goal/timer, top-right quit notice, center prompt, bottom hint)
## with original Switchyard styling.

const MOVEMENT := preload("res://data/movement_config.tres")
const PLAYER_ID := 1

var course := TrainingCourse.new()
var world: SimWorld
var player: SimPlayer
var input := InputAdapter.new()
var view := FirstPersonView.new()
var audio := GameAudio.new()
var touch := TouchControls.new()
var _targets: Array[Dictionary] = []  ## {node: Node3D, kind: "melee"|"rifle"|"grenade", pos: Vector3, alive: bool}
var _overlay: Control
var _done_panel: Control
var _done_text: Label
var _paused: bool = false
var _pause_panel: Control
var _settings_menu: SettingsMenu
var _completion_handled: bool = false


func _ready() -> void:
	Settings.set_menu_mode(false)
	_build_environment()
	_build_course_geometry()
	_setup_sim()
	_setup_player_view_and_input()
	_build_hud_overlay()
	_build_pause_and_done_panels()
	if not Platform.is_mobile() and DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _build_environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("242b33")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.65, 0.70, 0.76)
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_energy = 1.2
	sun.shadow_enabled = Settings.video("shadows") == true
	add_child(sun)


func _make_mat(col: Color, roughness: float = 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = roughness
	return m


func _add_box(pos: Vector3, sz: Vector3, col: Color, label_name: String = "") -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = Sim.LAYER_WORLD
	body.collision_mask = 0
	body.position = pos
	if not label_name.is_empty():
		body.name = label_name
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = sz
	cs.shape = shape
	body.add_child(cs)
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = sz
	mi.mesh = mesh
	mi.material_override = _make_mat(col)
	body.add_child(mi)
	add_child(body)
	return body


func _build_course_geometry() -> void:
	var floor_col := Color("3b424c")
	var wall_col := Color("2b313a")
	var accent := Color("d49a35")
	var crate_col := Color("6e5536")
	var hazard := Color("a84336")

	# Continuous floor & outer walls: X in [-10, 10], Z in [6, -54].
	_add_box(Vector3(0, -0.5, -24), Vector3(22, 1.0, 62), floor_col, "Floor")
	_add_box(Vector3(-10.5, 2.5, -24), Vector3(1, 6, 62), wall_col, "WallWest")
	_add_box(Vector3(10.5, 2.5, -24), Vector3(1, 6, 62), wall_col, "WallEast")
	_add_box(Vector3(0, 2.5, 6.5), Vector3(22, 6, 1), wall_col, "WallSouth")
	_add_box(Vector3(0, 2.5, -54.5), Vector3(22, 6, 1), wall_col, "WallNorth")

	# Stage 0: Start courtyard markers (orientation targets + Navigation Gate stripe).
	_add_box(Vector3(-4.5, 1.3, -1.5), Vector3(0.4, 2.6, 0.4), accent)
	_add_box(Vector3(4.5, 1.3, -1.5), Vector3(0.4, 2.6, 0.4), accent)
	_add_box(Vector3(0, 0.03, -6.0), Vector3(16, 0.06, 0.45), accent, "StartGateLine")

	# Stage 1: Obstacle course — jump crate, crouch barrier, stepped platform + window wall.
	_add_box(Vector3(0, 0.45, -9.5), Vector3(4.2, 0.9, 2.6), crate_col, "JumpCrate")
	_add_box(Vector3(0, 0.91, -9.5), Vector3(4.2, 0.04, 0.35), accent)
	# Overhead crouch beam leaving 1.32 m clearance (stand = 1.8 m, crouch = 1.2 m).
	_add_box(Vector3(0, 2.22, -15.5), Vector3(18, 1.8, 1.8), wall_col, "CrouchBeam")
	_add_box(Vector3(0, 1.33, -14.6), Vector3(18, 0.08, 0.12), hazard)
	# Stepped exit ramp/boxes up to window sill at 0.9 m inside dividing wall at z = -20.5.
	_add_box(Vector3(0, 0.25, -18.5), Vector3(3.6, 0.5, 1.4), crate_col, "ExitStep1")
	_add_box(Vector3(0, 0.45, -20.5), Vector3(3.6, 0.9, 1.2), crate_col, "WindowSill")
	_add_box(Vector3(-5.9, 2.5, -20.5), Vector3(8.2, 5.0, 0.8), wall_col, "WindowWallW")
	_add_box(Vector3(5.9, 2.5, -20.5), Vector3(8.2, 5.0, 0.8), wall_col, "WindowWallE")
	_add_box(Vector3(0, 3.85, -20.5), Vector3(3.6, 2.3, 0.8), wall_col, "WindowHeader")

	# Stage 2: Weapon Range (melee dummy on left, 2 rifle targets downrange).
	_spawn_target("melee", Vector3(-3.0, 0.0, -25.5), Color("d97a36"))
	_spawn_target("rifle", Vector3(2.5, 0.0, -32.0), Color("46a0d9"))
	_spawn_target("rifle", Vector3(-2.5, 0.0, -34.5), Color("46a0d9"))
	# Low range divider waist wall.
	_add_box(Vector3(0, 0.55, -29.0), Vector3(8.0, 1.1, 0.5), wall_col, "RangeCover")

	# Stage 3: Grenade Target House (low walls with window opening facing south).
	_add_box(Vector3(-4.0, 1.1, -41.0), Vector3(4.8, 2.2, 0.5), wall_col, "HouseSouthW")
	_add_box(Vector3(4.0, 1.1, -41.0), Vector3(4.8, 2.2, 0.5), wall_col, "HouseSouthE")
	_add_box(Vector3(0, 0.48, -41.0), Vector3(3.2, 0.96, 0.5), hazard, "HouseWindowSill")
	_add_box(Vector3(-6.15, 1.1, -45.5), Vector3(0.5, 2.2, 9.0), wall_col, "HouseW")
	_add_box(Vector3(6.15, 1.1, -45.5), Vector3(0.5, 2.2, 9.0), wall_col, "HouseE")
	_add_box(Vector3(0, 1.1, -50.0), Vector3(12.8, 2.2, 0.5), wall_col, "HouseN")
	_spawn_target("grenade", Vector3(0.0, 0.0, -45.5), Color("d94a42"))


func _spawn_target(kind: String, base_pos: Vector3, col: Color) -> void:
	var root := Node3D.new()
	root.position = base_pos
	var pole := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.08
	pm.bottom_radius = 0.12
	pm.height = 1.6
	pole.mesh = pm
	pole.position = Vector3(0, 0.8, 0)
	pole.material_override = _make_mat(Color("22262c"))
	root.add_child(pole)
	var plate := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.75, 1.1, 0.16)
	plate.mesh = bm
	plate.position = Vector3(0, 1.25, 0)
	plate.material_override = _make_mat(col, 0.55)
	root.add_child(plate)
	add_child(root)
	_targets.append({"node": root, "kind": kind, "pos": base_pos + Vector3(0, 1.25, 0), "alive": true})


func _setup_sim() -> void:
	world = SimWorld.new()
	world.name = "TrainingSimWorld"
	var spawns: Array[Transform3D] = [Transform3D(Basis.IDENTITY, Vector3(0, 0.05, 2.5))]
	world.configure(20261227, MOVEMENT, spawns, [])
	world.respawn_ticks = 60
	world.damage_enabled = true
	add_child(world)
	player = world.add_player(PLAYER_ID, Loadouts.make(0), Profile.data.nickname(), false)
	player.state.position = Vector3(0, 0.05, 2.5)
	player.global_position = player.state.position
	player.state.yaw = 0.0
	player.state.pitch = 0.0
	player.state.grenades = 5


func _setup_player_view_and_input() -> void:
	input.tactical_mode = true
	add_child(input)
	add_child(view)
	view.camera.current = true
	add_child(audio)


func _build_hud_overlay() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)

	_overlay = Control.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.draw.connect(_draw_training_hud)
	layer.add_child(_overlay)

	touch.tactical_mode = true
	touch.input = input
	if Platform.user_args.has("--show-touch"):
		touch.visible = true
	layer.add_child(touch)

	_settings_menu = SettingsMenu.new()
	_settings_menu.closed.connect(func() -> void:
		_paused = false
		input.enabled = true
		if not Platform.is_mobile() and DisplayServer.get_name() != "headless":
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED)
	layer.add_child(_settings_menu)


func _build_pause_and_done_panels() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)

	var p_parts := UiStyle.menu_overlay(420.0)
	_pause_panel = p_parts[0]
	_pause_panel.visible = false
	var pb: VBoxContainer = p_parts[1]
	pb.add_child(UiStyle.label("TRAINING PAUSED", &"HeaderLabel"))
	var resume := ClassicTheme.action_button("Resume", true, 200)
	resume.pressed.connect(_resume)
	pb.add_child(resume)
	var settings_btn := ClassicTheme.action_button("Settings", false, 200)
	settings_btn.pressed.connect(func() -> void:
		_pause_panel.visible = false
		_settings_menu.open())
	pb.add_child(settings_btn)
	var quit_btn := ClassicTheme.action_button("Quit Training", false, 200)
	quit_btn.pressed.connect(_leave_training)
	pb.add_child(quit_btn)
	layer.add_child(_pause_panel)

	var d_parts := UiStyle.menu_overlay(480.0)
	_done_panel = d_parts[0]
	_done_panel.visible = false
	var db: VBoxContainer = d_parts[1]
	db.add_child(UiStyle.label("TRAINING COMPLETE", &"HeaderLabel"))
	_done_text = UiStyle.label("", &"DimLabel")
	_done_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	db.add_child(_done_text)
	var cont := ClassicTheme.action_button("Continue", true, 220)
	cont.pressed.connect(_leave_training)
	db.add_child(cont)
	layer.add_child(_done_panel)


func _physics_process(delta: float) -> void:
	if player == null or _paused:
		return
	var cmd := input.build_command(world.tick)
	# Keep player topped up on grenades during Stage 3 practice.
	if course.stage == TrainingCourse.Stage.GRENADE and player.state.grenades < 2:
		player.state.grenades = 5
	world.step({PLAYER_ID: cmd})
	for ev: Dictionary in world.drain_events():
		var ev_type := str(ev.get("type", ""))
		if ev_type == "fire":
			var wid: StringName = ev.get("weapon", &"pulse_rifle")
			_on_shot_fired(int(ev.get("shooter", 0)), wid, ev.get("origin", Vector3.ZERO), ev.get("direction", Vector3.FORWARD), 0)
			if wid != &"frag_grenade":
				audio.play_at(str(wid), ev.get("origin", Vector3.ZERO), "Weapons", 3, -4.0)
		elif ev_type == "explosion":
			var epos: Vector3 = ev.get("position", Vector3.ZERO)
			var ew: WeaponData = Weapons.at(Weapons.index_of(ev.get("weapon", &"frag_grenade")))
			var rad: float = ew.splash_radius if ew != null else 6.0
			_on_explosion(int(ev.get("owner", 0)), epos, rad, ev.get("weapon", &"frag_grenade"))
			audio.play_at("explosion", epos, "World", 4, -2.0)
	audio.update_player(PLAYER_ID, player.state, true, true)
	var quiet := cmd.is_held(PlayerCommand.Held.SPRINT) and not MOVEMENT.allow_sprint and MOVEMENT.quiet_walk_enabled
	course.update_player(player.state.position, player.state.yaw, player.state.stance, quiet, delta)
	if course.is_complete() and not _completion_handled:
		_on_course_completed()


func _process(delta: float) -> void:
	if player == null:
		return
	var w := player.state.weapon()
	var cmd := input.build_command(world.tick)
	view.set_scope(w if WeaponSim.is_scoped(player.state, cmd) else null)
	view.update_view(player.state.position, MOVEMENT.eye_for(player.state.stance), player.state.aim_yaw(), player.state.aim_pitch(), player.state, w, delta)
	_overlay.queue_redraw()


func _on_shot_fired(shooter_id: int, weapon_id: StringName, origin: Vector3, dir: Vector3, _action_seq: int) -> void:
	if shooter_id != PLAYER_ID:
		return
	var max_dist := 3.2 if weapon_id == &"melee" else 60.0
	for t: Dictionary in _targets:
		if not bool(t.alive):
			continue
		var kind := str(t.kind)
		if kind == "grenade":
			continue
		var tpos: Vector3 = t.pos
		var to_t := tpos - origin
		var along := to_t.dot(dir)
		if along < 0.0 or along > max_dist:
			continue
		var perp := (origin + dir * along).distance_to(tpos)
		var radius := 1.05 if kind == "melee" else 0.72
		if perp <= radius:
			t.alive = false
			(t.node as Node3D).visible = false
			if weapon_id == &"melee" and kind == "melee":
				course.record_melee_hit()
			elif kind == "rifle":
				course.record_rifle_hit()
			elif kind == "melee" and weapon_id != &"melee":
				# Allow re-spawning melee target so player actually learns melee.
				t.alive = true
				(t.node as Node3D).visible = true
			if course.is_complete() and not _completion_handled:
				_on_course_completed()
			return


func _on_explosion(_owner_id: int, pos: Vector3, radius: float, _weapon_id: StringName) -> void:
	for t: Dictionary in _targets:
		if bool(t.alive) and str(t.kind) == "grenade":
			if pos.distance_to(t.pos) <= radius + 2.5:
				t.alive = false
				(t.node as Node3D).visible = false
				course.record_grenade_hit()
				if course.is_complete() and not _completion_handled:
					_on_course_completed()


func _on_course_completed() -> void:
	_completion_handled = true
	course.reward_xp_awarded = Profile.complete_training(true)
	_paused = true
	input.enabled = false
	touch.release_all()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var reward_line := ("Awarded +%d XP (one-time completion bonus)." % course.reward_xp_awarded) if course.reward_xp_awarded > 0 \
			else "Training already completed previously (no duplicate XP awarded)."
	_done_text.text = "Time: %d:%02d\n%s\nYou can now enter the Channel Lobby." % [
		int(course.elapsed_seconds) / 60, int(course.elapsed_seconds) % 60, reward_line]
	_done_panel.visible = true


func _draw_training_hud() -> void:
	var sz := _overlay.get_viewport_rect().size
	var f := UiStyle.font_display_bold
	var fb := UiStyle.font_body

	# Upper-left circular radar (REF-05 functional hierarchy, original Switchyard styling).
	var r_center := Vector2(78, 78)
	var r_rad := 56.0
	_overlay.draw_circle(r_center, r_rad, Color(0.06, 0.08, 0.10, 0.78))
	_overlay.draw_arc(r_center, r_rad, 0.0, TAU, 48, ClassicTheme.BORDER_ACCENT, 2.0)
	_overlay.draw_arc(r_center, r_rad * 0.5, 0.0, TAU, 36, Color(1, 1, 1, 0.12), 1.0)
	if player != null:
		var wp := course.waypoint_for()
		var rel := wp - player.state.position
		var fwd := Vector2(-sin(player.state.yaw), -cos(player.state.yaw))
		var right := Vector2(cos(player.state.yaw), -sin(player.state.yaw))
		var local_x := Vector2(rel.x, rel.z).dot(right)
		var local_y := Vector2(rel.x, rel.z).dot(fwd)
		var blip := Vector2(local_x, -local_y) * 2.4
		blip = blip.limit_length(r_rad - 8.0)
		_overlay.draw_circle(r_center + blip, 5.0, ClassicTheme.BORDER_ACCENT)
	_overlay.draw_colored_polygon(PackedVector2Array([
		r_center + Vector2(0, -8), r_center + Vector2(-5, 6), r_center + Vector2(5, 6)]), Color.WHITE)

	# Top-center Goal / Stage / Timer badge.
	var cx := sz.x * 0.5
	_overlay.draw_rect(Rect2(cx - 120, 12, 240, 44), Color(0.06, 0.08, 0.10, 0.80))
	_overlay.draw_rect(Rect2(cx - 120, 54, 240, 2), ClassicTheme.BORDER_ACCENT)
	var secs := int(course.elapsed_seconds)
	var goal_txt := "GOAL %s   ·   %02d:%02d" % [course.goal_counter(), secs / 60, secs % 60]
	_overlay.draw_string(f, Vector2(cx - 110, 38), goal_txt, HORIZONTAL_ALIGNMENT_CENTER, 220, 18, ClassicTheme.TEXT)

	# Top-right quit notice.
	_overlay.draw_rect(Rect2(sz.x - 246, 14, 230, 34), Color(0.06, 0.08, 0.10, 0.78))
	_overlay.draw_string(fb, Vector2(sz.x - 238, 36), "ESC / Back: Quit training", HORIZONTAL_ALIGNMENT_LEFT, 216, 14, ClassicTheme.BORDER_ACCENT)

	# Center-top objective prompt.
	var prompt := course.prompt_text()
	_overlay.draw_rect(Rect2(cx - 260, 74, 520, 54), Color(0.05, 0.06, 0.08, 0.74))
	_overlay.draw_string(f, Vector2(cx - 250, 99), course.stage_title().to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 500, 15, ClassicTheme.BORDER_ACCENT)
	_overlay.draw_string(fb, Vector2(cx - 250, 120), prompt, HORIZONTAL_ALIGNMENT_CENTER, 500, 16, ClassicTheme.TEXT)

	# Crosshair.
	var mid := sz * 0.5
	for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		_overlay.draw_line(mid + d * 6, mid + d * 14, Color.WHITE, 2.0)

	# Bottom hint & weapon readout (keep desktop ammo inside viewport margin).
	var hint_w := 620.0
	var hint_x := maxf(16.0, cx - hint_w * 0.5) if touch.visible else 24.0
	_overlay.draw_rect(Rect2(hint_x, sz.y - 46, hint_w, 32), Color(0.05, 0.06, 0.08, 0.72))
	_overlay.draw_string(fb, Vector2(hint_x + 10, sz.y - 25), course.hint_text(), HORIZONTAL_ALIGNMENT_CENTER if touch.visible else HORIZONTAL_ALIGNMENT_LEFT, hint_w - 20, 14, ClassicTheme.TEXT_DIM)

	if player != null and player.state.weapon() != null:
		var w := player.state.weapon()
		var ws := player.state.weapon_slot
		var ammo := "%s   %d / %d   ·   Grenades: %d" % [w.display_name, player.state.mag[ws], player.state.reserve[ws], player.state.grenades]
		# Keep ammo readout clear of the right-hand mobile thumb cluster when touch UI is active.
		var ammo_pos := Vector2(cx - 160, 146) if touch.visible else Vector2(sz.x - 360, sz.y - 25)
		var ammo_align := HORIZONTAL_ALIGNMENT_CENTER if touch.visible else HORIZONTAL_ALIGNMENT_RIGHT
		_overlay.draw_string(f, ammo_pos, ammo, ammo_align, 320, 16, ClassicTheme.BORDER_ACCENT)


func _resume() -> void:
	_paused = false
	_pause_panel.visible = false
	input.enabled = true
	if not Platform.is_mobile() and DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _leave_training() -> void:
	var target := WorldService.training_return_scene
	if target.is_empty():
		target = "res://ui/startup/channel_select.tscn"
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file.call_deferred(target)


func _unhandled_input(event: InputEvent) -> void:
	if _completion_handled or _settings_menu.visible:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _paused:
			_resume()
		else:
			_paused = true
			input.enabled = false
			touch.release_all()
			_pause_panel.visible = true
			if DisplayServer.get_name() != "headless":
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
