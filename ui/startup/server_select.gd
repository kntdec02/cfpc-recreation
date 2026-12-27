extends Control
## Classic server-first entry screen (inspired by REF-01 hierarchy).
## Always shown on every launch — even when last_server_id is stored.
## First-time profiles see resumable onboarding modals overlaid here.

const CHANNEL_SELECT := "res://ui/startup/channel_select.tscn"
const TRAINING_CAMP := "res://ui/startup/training_camp.tscn"

var _server_list: VBoxContainer
var _selected_server_id: String = ""
var _join_btn: Button
var _status_label: Label
var _settings: SettingsMenu
var _modals: OnboardingModals
var _quit_panel: Control
var _pending_server_after_onboarding: String = ""


func _ready() -> void:
	Settings.set_menu_mode(true)
	WorldService.current()
	_selected_server_id = Profile.data.last_server_id()
	var servers := WorldCatalog.servers()
	if WorldCatalog.find_server(_selected_server_id).is_empty() and not servers.is_empty():
		_selected_server_id = str(servers[0].id)
	_build_ui()
	_populate_servers()
	_sync_onboarding()


func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = ClassicTheme.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(margin)
	ClassicTheme.apply_safe_margin(margin, 16)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	margin.add_child(root)

	root.add_child(ClassicTheme.top_bar(
		"Select Server",
		Callable(),
		_open_training,
		func() -> void: _settings.open(),
		_show_quit,
		false
	))

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	root.add_child(body)

	# Left column (~33%): Announcements + Profile summary (REF-01 layout).
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 0.48
	left.add_theme_constant_override("separation", 10)
	body.add_child(left)

	left.add_child(ClassicTheme.profile_card())

	var ann_frame := PanelContainer.new()
	ann_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ann_frame.add_theme_stylebox_override("panel", ClassicTheme.frame_box(ClassicTheme.FRAME_BG, ClassicTheme.BORDER, 1, 10, 10))
	left.add_child(ann_frame)
	var ann_box := VBoxContainer.new()
	ann_box.add_theme_constant_override("separation", 8)
	ann_frame.add_child(ann_box)
	ann_box.add_child(ClassicTheme.section_bar("ANNOUNCEMENTS"))

	var ann_scroll := ScrollContainer.new()
	ann_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ann_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ann_box.add_child(ann_scroll)
	var ann_list := VBoxContainer.new()
	ann_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ann_list.add_theme_constant_override("separation", 10)
	ann_scroll.add_child(ann_list)
	for a: Dictionary in WorldCatalog.announcements():
		var item := PanelContainer.new()
		item.add_theme_stylebox_override("panel", ClassicTheme.frame_box(ClassicTheme.ROW_BG, ClassicTheme.BORDER, 1, 10, 8))
		ann_list.add_child(item)
		var iv := VBoxContainer.new()
		iv.add_theme_constant_override("separation", 3)
		item.add_child(iv)
		var t := Label.new()
		t.text = str(a.title)
		t.add_theme_font_override("font", UiStyle.font_display_bold)
		t.add_theme_font_size_override("font_size", 15)
		t.add_theme_color_override("font_color", ClassicTheme.BORDER_ACCENT)
		iv.add_child(t)
		var b := Label.new()
		b.text = str(a.body)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 13)
		b.add_theme_color_override("font_color", ClassicTheme.TEXT_DIM)
		iv.add_child(b)

	# Right column (~67%): Server Table + Refresh / Join.
	var right := PanelContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_stylebox_override("panel", ClassicTheme.frame_box(ClassicTheme.FRAME_BG, ClassicTheme.BORDER, 1, 10, 10))
	body.add_child(right)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 8)
	right.add_child(rv)

	var header := PanelContainer.new()
	header.add_theme_stylebox_override("panel", ClassicTheme.frame_box(ClassicTheme.HEADER_BG, ClassicTheme.BORDER, 1, 10, 6))
	rv.add_child(header)
	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 10)
	header.add_child(hrow)
	for spec: Array in [["Server", 1.5], ["Purpose / Access", 1.5], ["Bonus", 0.65], ["# Players", 1.1]]:
		var col := Label.new()
		col.text = str(spec[0])
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.size_flags_stretch_ratio = float(spec[1])
		col.add_theme_font_override("font", UiStyle.font_display_bold)
		col.add_theme_font_size_override("font_size", 14)
		col.add_theme_color_override("font_color", ClassicTheme.BORDER_ACCENT)
		hrow.add_child(col)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rv.add_child(scroll)

	_server_list = VBoxContainer.new()
	_server_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_server_list.add_theme_constant_override("separation", 4)
	scroll.add_child(_server_list)

	_status_label = Label.new()
	_status_label.text = "Select a server to browse its channels. Provisional Switchyard rules apply."
	_status_label.add_theme_font_size_override("font_size", 13)
	_status_label.add_theme_color_override("font_color", ClassicTheme.TEXT_DIM)
	rv.add_child(_status_label)

	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_END
	actions.add_theme_constant_override("separation", 12)
	rv.add_child(actions)
	var refresh := ClassicTheme.action_button("Refresh", false, 124)
	refresh.pressed.connect(func() -> void:
		WorldService.refresh(8.0)
		_populate_servers()
		_status_label.text = "World population refreshed (simulated).")
	actions.add_child(refresh)
	_join_btn = ClassicTheme.action_button("Join", true, 140)
	_join_btn.pressed.connect(_enter_selected_server)
	actions.add_child(_join_btn)

	_modals = OnboardingModals.new()
	_modals.stage_completed.connect(_on_onboarding_stage_completed)
	_modals.enter_training_requested.connect(_open_training)
	_modals.cancelled_exit.connect(_show_quit)
	add_child(_modals)

	_settings = SettingsMenu.new()
	_settings.closed.connect(func() -> void: _populate_servers())
	add_child(_settings)

	_quit_panel = _make_quit_panel()
	add_child(_quit_panel)


func _populate_servers() -> void:
	for child in _server_list.get_children():
		child.queue_free()
	var sim := WorldService.current()
	var my_rank := Profile.data.rank_number()
	var servers := WorldCatalog.servers()
	for i in servers.size():
		var s: Dictionary = servers[i]
		var sid: String = s.id
		var pop := sim.server_population(sid)
		var cap := int(s.capacity)
		var access := WorldCatalog.check_access(s, my_rank, pop)
		var selected := sid == _selected_server_id

		var row_btn := Button.new()
		row_btn.custom_minimum_size.y = 58
		row_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var bg_col := ClassicTheme.ROW_SELECTED if selected else (ClassicTheme.ROW_BG if i % 2 == 0 else ClassicTheme.ROW_ALT)
		var border_col := ClassicTheme.BORDER_ACCENT if selected else ClassicTheme.BORDER
		row_btn.add_theme_stylebox_override("normal", ClassicTheme.frame_box(bg_col, border_col, 2 if selected else 1, 10, 6))
		row_btn.add_theme_stylebox_override("hover", ClassicTheme.frame_box(ClassicTheme.ROW_SELECTED, ClassicTheme.BORDER_ACCENT, 1, 10, 6))
		row_btn.add_theme_stylebox_override("pressed", ClassicTheme.frame_box(ClassicTheme.ROW_SELECTED, ClassicTheme.BORDER_ACCENT, 2, 10, 6))
		row_btn.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.double_click and ev.button_index == MOUSE_BUTTON_LEFT:
				_selected_server_id = sid
				_enter_selected_server())
		row_btn.pressed.connect(func() -> void:
			_selected_server_id = sid
			_populate_servers())
		_server_list.add_child(row_btn)

		var hbox := HBoxContainer.new()
		hbox.set_anchors_preset(Control.PRESET_FULL_RECT)
		hbox.add_theme_constant_override("separation", 10)
		hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row_btn.add_child(hbox)

		var pad := Control.new()
		pad.custom_minimum_size.x = 6
		pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hbox.add_child(pad)

		# Column 1: Server name & description
		var c1 := VBoxContainer.new()
		c1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c1.size_flags_stretch_ratio = 1.5
		c1.alignment = BoxContainer.ALIGNMENT_CENTER
		c1.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hbox.add_child(c1)
		var sname := Label.new()
		sname.text = str(s.label)
		sname.add_theme_font_override("font", UiStyle.font_display_bold)
		sname.add_theme_font_size_override("font_size", 18)
		sname.add_theme_color_override("font_color", ClassicTheme.TEXT if access.allowed else ClassicTheme.TEXT_DIM)
		sname.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c1.add_child(sname)
		var sdesc := Label.new()
		sdesc.text = str(s.description)
		sdesc.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		sdesc.add_theme_font_size_override("font_size", 11)
		sdesc.add_theme_color_override("font_color", ClassicTheme.TEXT_DIM)
		sdesc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c1.add_child(sdesc)

		# Column 2: Purpose & Rank gate
		var c2 := VBoxContainer.new()
		c2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c2.size_flags_stretch_ratio = 1.5
		c2.alignment = BoxContainer.ALIGNMENT_CENTER
		c2.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hbox.add_child(c2)
		var rule := Label.new()
		rule.text = "%s · %s" % [WorldCatalog.purpose_label(str(s.purpose)), WorldCatalog.format_rank_range(s.min_rank, s.max_rank)]
		rule.add_theme_font_size_override("font_size", 13)
		rule.add_theme_color_override("font_color", ClassicTheme.TEXT if access.allowed else ClassicTheme.DANGER)
		rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c2.add_child(rule)
		if not access.allowed:
			var lock_lbl := Label.new()
			lock_lbl.text = str(access.reason)
			lock_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			lock_lbl.add_theme_font_size_override("font_size", 11)
			lock_lbl.add_theme_color_override("font_color", ClassicTheme.DANGER)
			lock_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			c2.add_child(lock_lbl)

		# Column 3: GP / XP bonus
		var bonus := Label.new()
		bonus.text = WorldCatalog.format_bonuses(s)
		bonus.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bonus.size_flags_stretch_ratio = 0.65
		bonus.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		bonus.add_theme_font_size_override("font_size", 12)
		bonus.add_theme_color_override("font_color", ClassicTheme.BORDER_ACCENT if (int(s.gp_bonus_pct) > 0 or int(s.xp_bonus_pct) > 0) else ClassicTheme.TEXT_DIM)
		bonus.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hbox.add_child(bonus)

		# Column 4: Population bar
		var pop_wrap := CenterContainer.new()
		pop_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pop_wrap.size_flags_stretch_ratio = 1.1
		pop_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var bar := ClassicTheme.population_bar(pop, cap, 110.0)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pop_wrap.add_child(bar)
		hbox.add_child(pop_wrap)

	_update_join_button()


func _update_join_button() -> void:
	var s := WorldCatalog.find_server(_selected_server_id)
	if s.is_empty():
		_join_btn.disabled = true
		return
	var pop := WorldService.current().server_population(_selected_server_id)
	var access := WorldCatalog.check_access(s, Profile.data.rank_number(), pop)
	_join_btn.disabled = not access.allowed
	if not access.allowed:
		_status_label.text = "Cannot enter %s: %s" % [str(s.label), str(access.reason)]
		_status_label.add_theme_color_override("font_color", ClassicTheme.DANGER)
	else:
		_status_label.text = "Selected: %s (%s) — %d / %d simulated players" % [str(s.label), WorldCatalog.format_bonuses(s), pop, int(s.capacity)]
		_status_label.add_theme_color_override("font_color", ClassicTheme.TEXT_DIM)


func _enter_selected_server() -> void:
	var s := WorldCatalog.find_server(_selected_server_id)
	if s.is_empty():
		return
	var pop := WorldService.current().server_population(_selected_server_id)
	var access := WorldCatalog.check_access(s, Profile.data.rank_number(), pop)
	if not access.allowed:
		_status_label.text = "Blocked: %s" % str(access.reason)
		_status_label.add_theme_color_override("font_color", ClassicTheme.DANGER)
		return
	WorldService.active_server_id = _selected_server_id
	Profile.remember_location(_selected_server_id, "")
	# If onboarding is still in progress after server selection, show next modal.
	if not Profile.data.is_onboarding_complete():
		_pending_server_after_onboarding = _selected_server_id
		_modals.show_for_stage(Profile.data.onboarding_stage())
		return
	get_tree().change_scene_to_file.call_deferred(CHANNEL_SELECT)


func _sync_onboarding() -> void:
	var stage := Profile.data.onboarding_stage()
	if stage == "nickname":
		_modals.show_for_stage("nickname")
	elif stage in ["character", "starter_grant", "training"]:
		# Resumed mid-onboarding after selecting a server earlier.
		if not Profile.data.last_server_id().is_empty():
			WorldService.active_server_id = Profile.data.last_server_id()
			_modals.show_for_stage(stage)
		else:
			_modals.visible = false
	else:
		_modals.visible = false


func _on_onboarding_stage_completed(new_stage: String) -> void:
	if new_stage == "character":
		# After nickname confirmation, let the player pick their server first
		# (mirrors REF-01 / FLOW-proposed-switchyard.png).
		_modals.visible = false
		_populate_servers()
		_status_label.text = "Callsign saved. Select a server and press Join to continue onboarding."
		_status_label.add_theme_color_override("font_color", ClassicTheme.GOOD)
		return
	if new_stage == "complete":
		_modals.visible = false
		if not _pending_server_after_onboarding.is_empty():
			WorldService.active_server_id = _pending_server_after_onboarding
		if not WorldService.active_server_id.is_empty():
			get_tree().change_scene_to_file.call_deferred(CHANNEL_SELECT)
		else:
			_populate_servers()
		return
	_modals.show_for_stage(new_stage)


func _open_training() -> void:
	WorldService.training_return_scene = CHANNEL_SELECT if not WorldService.active_server_id.is_empty() else "res://ui/startup/server_select.tscn"
	get_tree().change_scene_to_file.call_deferred(TRAINING_CAMP)


func _show_quit() -> void:
	_quit_panel.visible = true


func _make_quit_panel() -> Control:
	var parts := UiStyle.menu_overlay(400.0)
	var root: Control = parts[0]
	var box: VBoxContainer = parts[1]
	root.visible = false
	box.add_child(UiStyle.label("Exit Switchyard?", &"HeaderLabel"))
	var stay := ClassicTheme.action_button("Stay", true, 180)
	stay.pressed.connect(func() -> void: root.visible = false)
	box.add_child(stay)
	var quit := ClassicTheme.action_button("Exit", false, 180)
	quit.pressed.connect(get_tree().quit)
	box.add_child(quit)
	return root


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel") or _settings.visible:
		return
	get_viewport().set_input_as_handled()
	if _quit_panel.visible:
		_quit_panel.visible = false
	else:
		_quit_panel.visible = true
