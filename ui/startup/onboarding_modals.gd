class_name OnboardingModals
extends Control
## Classic-density first-time onboarding overlays attached inside ServerSelect:
## 1. Nickname modal (REF-01 hierarchy) — overlays server list on fresh profile.
## 2. Starter operative modal (REF-02 hierarchy) — data-driven from StarterRoster
##    so additional original characters plug in without UI redesign.
## 3. Training decision modal — Enter Training Camp or Skip for Now.
##
## Every step commits atomically to ProfileData so interrupted sessions resume
## cleanly at the exact incomplete step with zero duplicate grants.

signal stage_completed(new_stage: String)
signal enter_training_requested
signal cancelled_exit

var _backdrop: ColorRect
var _nickname_panel: Control
var _nick_edit: LineEdit
var _nick_error: Label
var _char_panel: Control
var _char_cards: Array[Button] = []
var _selected_char_id: String = ""
var _char_info_label: Label
var _preview_stage: Node3D
var _preview_rig: CharacterRig
var _preview_idle := PlayerSimState.new()
var _training_panel: Control


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop = ColorRect.new()
	_backdrop.color = Color(0.03, 0.04, 0.06, 0.72)
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_backdrop)
	_preview_idle.alive = true
	_preview_idle.move_state = PlayerSimState.Move.GROUND
	_build_nickname_modal()
	_build_character_modal()
	_build_training_modal()
	visible = false


func show_for_stage(stage: String) -> void:
	_nickname_panel.visible = stage == "nickname"
	_char_panel.visible = stage in ["character", "starter_grant"]
	_training_panel.visible = stage == "training"
	visible = stage != "complete"
	set_process(_char_panel.visible)
	if _nickname_panel.visible:
		_nick_error.text = ""
		_nick_edit.text = Profile.data.nickname()
		_nick_edit.grab_focus.call_deferred()
	elif _char_panel.visible:
		_selected_char_id = Profile.data.starter_character_id()
		if not StarterRoster.is_valid_starter(_selected_char_id):
			_selected_char_id = StarterRoster.default_id()
		_refresh_character_selection()


func _build_nickname_modal() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_nickname_panel = center

	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(520, 0)
	frame.add_theme_stylebox_override("panel", ClassicTheme.frame_box(Color("161a20"), ClassicTheme.BORDER_ACCENT, 2, 22, 18))
	center.add_child(frame)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	frame.add_child(box)

	box.add_child(ClassicTheme.section_bar("WELCOME TO SWITCHYARD", "NEW OPERATIVE"))

	var desc := Label.new()
	desc.text = "Create your local callsign before entering the server list. No account or login is required."
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 14)
	desc.add_theme_color_override("font_color", ClassicTheme.TEXT_DIM)
	box.add_child(desc)

	var input_row := HBoxContainer.new()
	input_row.add_theme_constant_override("separation", 10)
	box.add_child(input_row)
	var lbl := Label.new()
	lbl.text = "Callsign"
	lbl.custom_minimum_size.x = 76
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", UiStyle.font_display_bold)
	lbl.add_theme_font_size_override("font_size", 18)
	input_row.add_child(lbl)

	_nick_edit = LineEdit.new()
	_nick_edit.max_length = ProfileData.NICKNAME_MAX_LEN
	_nick_edit.placeholder_text = "3–12 characters"
	_nick_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_nick_edit.custom_minimum_size.y = 44
	_nick_edit.text_submitted.connect(func(_t: String) -> void: _confirm_nickname())
	input_row.add_child(_nick_edit)

	var check_btn := ClassicTheme.action_button("Check", false, 84)
	check_btn.pressed.connect(_check_nickname_only)
	input_row.add_child(check_btn)

	var rule := Label.new()
	rule.text = "Local rule: %d–%d characters. Allowed symbols: _ - * [ ]" % [ProfileData.NICKNAME_MIN_LEN, ProfileData.NICKNAME_MAX_LEN]
	rule.add_theme_font_size_override("font_size", 12)
	rule.add_theme_color_override("font_color", ClassicTheme.TEXT_DIM)
	box.add_child(rule)

	_nick_error = Label.new()
	_nick_error.add_theme_font_size_override("font_size", 13)
	_nick_error.add_theme_color_override("font_color", ClassicTheme.DANGER)
	box.add_child(_nick_error)

	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 16)
	box.add_child(btns)
	var ok := ClassicTheme.action_button("OK", true, 140)
	ok.pressed.connect(_confirm_nickname)
	btns.add_child(ok)
	var cancel := ClassicTheme.action_button("Cancel", false, 140)
	cancel.pressed.connect(cancelled_exit.emit)
	btns.add_child(cancel)


func _check_nickname_only() -> void:
	var v := ProfileData.validate_nickname(_nick_edit.text)
	if v.ok:
		_nick_error.add_theme_color_override("font_color", ClassicTheme.GOOD)
		_nick_error.text = "Callsign '%s' is valid." % v.cleaned
	else:
		_nick_error.add_theme_color_override("font_color", ClassicTheme.DANGER)
		_nick_error.text = str(v.error)


func _confirm_nickname() -> void:
	var v := Profile.set_nickname(_nick_edit.text)
	if not v.ok:
		_nick_error.add_theme_color_override("font_color", ClassicTheme.DANGER)
		_nick_error.text = str(v.error)
		return
	stage_completed.emit(Profile.data.onboarding_stage())


func _build_character_modal() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_char_panel = center

	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(820, 480)
	frame.add_theme_stylebox_override("panel", ClassicTheme.frame_box(Color("161a20"), ClassicTheme.BORDER_ACCENT, 2, 20, 16))
	center.add_child(frame)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	frame.add_child(box)

	box.add_child(ClassicTheme.section_bar("SELECT STARTER OPERATIVE", "ONE-TIME GRANT"))

	var content := HBoxContainer.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 16)
	box.add_child(content)

	# Left: data-driven starter roster cards (supports adding more characters later).
	var left_col := VBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.add_theme_constant_override("separation", 10)
	content.add_child(left_col)

	var note := Label.new()
	note.text = "Currently available original Switchyard operatives. Additional starters can be added later without changing this flow."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 13)
	note.add_theme_color_override("font_color", ClassicTheme.TEXT_DIM)
	left_col.add_child(note)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_col.add_child(scroll)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)

	_char_cards.clear()
	for entry: Dictionary in StarterRoster.available():
		var card := Button.new()
		card.toggle_mode = true
		card.custom_minimum_size = Vector2(180, 126)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.set_meta("char_id", str(entry.id))
		card.text = "%s\n%s\nStarter Grant: Free" % [str(entry.label).to_upper(), str(entry.role)]
		card.add_theme_font_override("font", UiStyle.font_display_bold)
		card.add_theme_font_size_override("font_size", 17)
		var cid: String = entry.id
		card.pressed.connect(func() -> void:
			_selected_char_id = cid
			_refresh_character_selection())
		grid.add_child(card)
		_char_cards.append(card)

	_char_info_label = Label.new()
	_char_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_char_info_label.add_theme_font_size_override("font_size", 13)
	_char_info_label.add_theme_color_override("font_color", ClassicTheme.TEXT)
	left_col.add_child(_char_info_label)

	# Right: live 3D operative preview using existing CharacterRig.
	var vp_frame := PanelContainer.new()
	vp_frame.custom_minimum_size = Vector2(280, 300)
	vp_frame.add_theme_stylebox_override("panel", ClassicTheme.frame_box(Color("101318"), ClassicTheme.BORDER, 1, 4, 4))
	content.add_child(vp_frame)
	var container := SubViewportContainer.new()
	container.stretch = true
	container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vp_frame.add_child(container)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = false
	vp.msaa_3d = Viewport.MSAA_DISABLED
	container.add_child(vp)
	_preview_stage = Node3D.new()
	vp.add_child(_preview_stage)
	_build_preview_stage()

	# Bottom bar: GP summary + Confirm (matches REF-02 hierarchy).
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 14)
	box.add_child(bottom)
	var gp_box := Label.new()
	gp_box.text = "Provisional Starter Grant: +%d GP  ·  Rifle + Sidearm + Grenade + Knife" % ProfileData.PROVISIONAL_STARTER_GP
	gp_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gp_box.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	gp_box.add_theme_font_size_override("font_size", 13)
	gp_box.add_theme_color_override("font_color", ClassicTheme.BORDER_ACCENT)
	bottom.add_child(gp_box)
	var confirm := ClassicTheme.action_button("Confirm Operative", true, 190)
	confirm.pressed.connect(_confirm_character)
	bottom.add_child(confirm)


func _build_preview_stage() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("101318")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.55, 0.60, 0.66)
	env.environment.ambient_light_energy = 0.9
	_preview_stage.add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-30, 35, 0)
	key.light_energy = 1.25
	_preview_stage.add_child(key)
	var cam := Camera3D.new()
	cam.fov = 34.0
	cam.transform = Transform3D.IDENTITY.looking_at(Vector3(0, -0.15, -3.5)).translated(Vector3(0, 1.05, 3.5))
	cam.current = true
	_preview_stage.add_child(cam)


func _refresh_character_selection() -> void:
	for b in _char_cards:
		var cid := str(b.get_meta("char_id"))
		var selected := cid == _selected_char_id
		b.set_pressed_no_signal(selected)
		b.add_theme_stylebox_override("normal", ClassicTheme.frame_box(
				ClassicTheme.ROW_SELECTED if selected else ClassicTheme.ROW_BG,
				ClassicTheme.BORDER_ACCENT if selected else ClassicTheme.BORDER,
				2 if selected else 1, 12, 10))
		b.add_theme_stylebox_override("pressed", ClassicTheme.frame_box(ClassicTheme.ROW_SELECTED, ClassicTheme.BORDER_ACCENT, 2, 12, 10))
	var entry := StarterRoster.find(_selected_char_id)
	if not entry.is_empty():
		_char_info_label.text = "%s\nStarter Kit: %s" % [str(entry.blurb), ", ".join(PackedStringArray(entry.starter_items)).replace("_", " ").capitalize()]
	if _preview_rig != null:
		_preview_rig.queue_free()
		_preview_rig = null
	if _preview_stage != null and not _selected_char_id.is_empty():
		_preview_rig = CharacterRig.create(_selected_char_id)
		_preview_stage.add_child(_preview_rig)
		var color_idx := int(entry.get("default_color", 1))
		_preview_rig.setup(PlayerVisual.PALETTE[clampi(color_idx, 0, PlayerVisual.PALETTE.size() - 1)])
		_preview_rig.set_weapon(&"pulse_rifle")
		_preview_rig.rotation.y = PI + 0.35


func _confirm_character() -> void:
	if _selected_char_id.is_empty():
		_selected_char_id = StarterRoster.default_id()
	if Profile.claim_starter_character(_selected_char_id):
		stage_completed.emit(Profile.data.onboarding_stage())


func _build_training_modal() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_training_panel = center

	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(560, 0)
	frame.add_theme_stylebox_override("panel", ClassicTheme.frame_box(Color("161a20"), ClassicTheme.BORDER_ACCENT, 2, 22, 18))
	center.add_child(frame)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	frame.add_child(box)

	box.add_child(ClassicTheme.section_bar("TRAINING CAMP", "FIRST-TIME ORIENTATION"))

	var desc := Label.new()
	desc.text = "Complete the 4-stage Switchyard Training Camp using the standard tactical movement controller:\n  1. Camera Look & Movement (WASD / Joystick + Quiet Walk)\n  2. Obstacle Course (Jump, Crouch & Window Exit)\n  3. Weapon Range (Knife Melee & Rifle Targets)\n  4. Grenade Throw Zone (Toss into Target House)"
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 14)
	desc.add_theme_color_override("font_color", ClassicTheme.TEXT)
	box.add_child(desc)

	var reward := Label.new()
	reward.text = "One-time completion bonus: +%d XP (provisional local reward)." % ProfileData.PROVISIONAL_TRAINING_XP
	reward.add_theme_font_size_override("font_size", 13)
	reward.add_theme_color_override("font_color", ClassicTheme.GOOD)
	box.add_child(reward)

	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 16)
	box.add_child(btns)
	var enter := ClassicTheme.action_button("Enter Training", true, 180)
	enter.pressed.connect(enter_training_requested.emit)
	btns.add_child(enter)
	var skip := ClassicTheme.action_button("Skip to Channels", false, 180)
	skip.pressed.connect(func() -> void:
		Profile.complete_training(false)
		stage_completed.emit("complete"))
	btns.add_child(skip)


func _process(delta: float) -> void:
	if _preview_rig != null and _char_panel.visible:
		_preview_rig.rotation.y += delta * 0.45
		_preview_rig.animate(_preview_idle, delta, 1.8)
