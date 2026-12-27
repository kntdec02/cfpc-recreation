extends Control
## Classic channel selector (inspired by REF-03 hierarchy).
## Displays channels owned by the chosen server with derived population bars,
## persistent player summary card, provisional community-preference tags (bot
## behavior only — never blocks entry), Training shortcut, Refresh, Join, Back.

const SERVER_SELECT := "res://ui/startup/server_select.tscn"
const CHANNEL_LOBBY := "res://ui/startup/channel_lobby.tscn"
const TRAINING_CAMP := "res://ui/startup/training_camp.tscn"

var _server: Dictionary = {}
var _channel_list: VBoxContainer
var _selected_channel_id: String = ""
var _join_btn: Button
var _status_label: Label
var _activity_log: Label
var _settings: SettingsMenu


func _ready() -> void:
	Settings.set_menu_mode(true)
	WorldService.current()
	_server = WorldCatalog.find_server(WorldService.active_server_id)
	if _server.is_empty():
		var servers := WorldCatalog.servers()
		if servers.is_empty():
			get_tree().change_scene_to_file.call_deferred(SERVER_SELECT)
			return
		_server = servers[0]
		WorldService.active_server_id = str(_server.id)
	var channels: Array = _server.channels
	if WorldCatalog.find_channel(str(_server.id), WorldService.active_channel_id).is_empty() and not channels.is_empty():
		_selected_channel_id = str(channels[0].id)
	else:
		_selected_channel_id = WorldService.active_channel_id
	_build_ui()
	_populate_channels()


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
		"%s  /  Select Channel" % str(_server.label),
		_go_back,
		_open_training,
		func() -> void: _settings.open(),
		get_tree().quit,
		true
	))

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	root.add_child(body)

	# Left column (~31%): Server header, player card, provisional rules note, local log.
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 0.46
	left.add_theme_constant_override("separation", 10)
	body.add_child(left)

	var srv_card := PanelContainer.new()
	srv_card.add_theme_stylebox_override("panel", ClassicTheme.frame_box(ClassicTheme.HEADER_BG, ClassicTheme.BORDER_ACCENT, 1, 10, 8))
	left.add_child(srv_card)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 2)
	srv_card.add_child(sv)
	var sn := Label.new()
	sn.text = str(_server.label).to_upper()
	sn.add_theme_font_override("font", UiStyle.font_display_bold)
	sn.add_theme_font_size_override("font_size", 20)
	sn.add_theme_color_override("font_color", ClassicTheme.BORDER_ACCENT)
	sv.add_child(sn)
	var sm := Label.new()
	sm.text = "%s · %s · %s" % [WorldCatalog.purpose_label(str(_server.purpose)), WorldCatalog.format_rank_range(_server.min_rank, _server.max_rank), WorldCatalog.format_bonuses(_server)]
	sm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sm.add_theme_font_size_override("font_size", 12)
	sm.add_theme_color_override("font_color", ClassicTheme.TEXT_DIM)
	sv.add_child(sm)

	left.add_child(ClassicTheme.profile_card())

	var info_card := PanelContainer.new()
	info_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info_card.add_theme_stylebox_override("panel", ClassicTheme.frame_box(ClassicTheme.FRAME_BG, ClassicTheme.BORDER, 1, 10, 8))
	left.add_child(info_card)
	var iv := VBoxContainer.new()
	iv.add_theme_constant_override("separation", 6)
	info_card.add_child(iv)
	iv.add_child(ClassicTheme.section_bar("CHANNEL INFO"))
	var note := Label.new()
	note.text = "Channel tags (e.g., Depot Preferred, 4v4 Preferred) influence simulated bot rooms only. They do NOT restrict player entry."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 12)
	note.add_theme_color_override("font_color", ClassicTheme.TEXT_DIM)
	iv.add_child(note)
	var sep := HSeparator.new()
	iv.add_child(sep)
	_activity_log = Label.new()
	_activity_log.text = "[System] Entered %s.\n[System] Simulated populations active locally." % str(_server.label)
	_activity_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_activity_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_activity_log.add_theme_font_size_override("font_size", 12)
	_activity_log.add_theme_color_override("font_color", Color("8cc2e8"))
	iv.add_child(_activity_log)

	# Right column (~69%): Channel list + Refresh / Join.
	var right := PanelContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_stylebox_override("panel", ClassicTheme.frame_box(ClassicTheme.FRAME_BG, ClassicTheme.BORDER, 1, 10, 10))
	body.add_child(right)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 8)
	right.add_child(rv)

	var hdr := PanelContainer.new()
	hdr.add_theme_stylebox_override("panel", ClassicTheme.frame_box(ClassicTheme.HEADER_BG, ClassicTheme.BORDER, 1, 10, 6))
	rv.add_child(hdr)
	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 10)
	hdr.add_child(hrow)
	for spec: Array in [["Channel", 1.3], ["Community Tag (Bots)", 1.1], ["Rooms", 0.5], ["# Players", 1.2]]:
		var lbl := Label.new()
		lbl.text = str(spec[0])
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.size_flags_stretch_ratio = float(spec[1])
		lbl.add_theme_font_override("font", UiStyle.font_display_bold)
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", ClassicTheme.BORDER_ACCENT)
		hrow.add_child(lbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rv.add_child(scroll)

	_channel_list = VBoxContainer.new()
	_channel_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_channel_list.add_theme_constant_override("separation", 4)
	scroll.add_child(_channel_list)

	_status_label = Label.new()
	_status_label.add_theme_font_size_override("font_size", 13)
	_status_label.add_theme_color_override("font_color", ClassicTheme.TEXT_DIM)
	rv.add_child(_status_label)

	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_END
	actions.add_theme_constant_override("separation", 12)
	rv.add_child(actions)
	var back_btn := ClassicTheme.action_button("Back to Servers", false, 150)
	back_btn.pressed.connect(_go_back)
	actions.add_child(back_btn)
	var refresh := ClassicTheme.action_button("Refresh", false, 124)
	refresh.pressed.connect(func() -> void:
		WorldService.refresh(8.0)
		_populate_channels()
		_activity_log.text = "[System] %s channels refreshed (simulated)." % str(_server.label))
	actions.add_child(refresh)
	_join_btn = ClassicTheme.action_button("Join", true, 140)
	_join_btn.pressed.connect(_enter_selected_channel)
	actions.add_child(_join_btn)

	_settings = SettingsMenu.new()
	add_child(_settings)


func _populate_channels() -> void:
	for child in _channel_list.get_children():
		child.queue_free()
	var sim := WorldService.current()
	var my_rank := Profile.data.rank_number()
	var channels: Array = _server.channels
	for i in channels.size():
		var ch: Dictionary = channels[i]
		var ch_id: String = ch.id
		var pop := sim.channel_population(ch_id)
		var cap := int(ch.capacity)
		var access := WorldCatalog.check_access(ch, my_rank, pop)
		var room_count := sim.rooms_in_channel(ch_id).size()
		var selected := ch_id == _selected_channel_id

		var row_btn := Button.new()
		row_btn.custom_minimum_size.y = 50
		row_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var bg_col := ClassicTheme.ROW_SELECTED if selected else (ClassicTheme.ROW_BG if i % 2 == 0 else ClassicTheme.ROW_ALT)
		var border_col := ClassicTheme.BORDER_ACCENT if selected else ClassicTheme.BORDER
		row_btn.add_theme_stylebox_override("normal", ClassicTheme.frame_box(bg_col, border_col, 2 if selected else 1, 10, 4))
		row_btn.add_theme_stylebox_override("hover", ClassicTheme.frame_box(ClassicTheme.ROW_SELECTED, ClassicTheme.BORDER_ACCENT, 1, 10, 4))
		row_btn.add_theme_stylebox_override("pressed", ClassicTheme.frame_box(ClassicTheme.ROW_SELECTED, ClassicTheme.BORDER_ACCENT, 2, 10, 4))
		row_btn.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.double_click and ev.button_index == MOUSE_BUTTON_LEFT:
				_selected_channel_id = ch_id
				_enter_selected_channel())
		row_btn.pressed.connect(func() -> void:
			_selected_channel_id = ch_id
			_populate_channels())
		_channel_list.add_child(row_btn)

		var hbox := HBoxContainer.new()
		hbox.set_anchors_preset(Control.PRESET_FULL_RECT)
		hbox.add_theme_constant_override("separation", 10)
		hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row_btn.add_child(hbox)

		var pad := Control.new()
		pad.custom_minimum_size.x = 6
		pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hbox.add_child(pad)

		var cname := Label.new()
		cname.text = "%s — %s" % [str(_server.label), str(ch.label)]
		cname.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cname.size_flags_stretch_ratio = 1.3
		cname.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cname.add_theme_font_override("font", UiStyle.font_display_bold)
		cname.add_theme_font_size_override("font_size", 16)
		cname.add_theme_color_override("font_color", ClassicTheme.TEXT if access.allowed else ClassicTheme.TEXT_DIM)
		cname.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hbox.add_child(cname)

		var pref := Label.new()
		pref.text = WorldCatalog.community_pref_label(ch.community_preference)
		pref.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pref.size_flags_stretch_ratio = 1.1
		pref.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		pref.add_theme_font_size_override("font_size", 13)
		pref.add_theme_color_override("font_color", Color("8cc2e8"))
		pref.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hbox.add_child(pref)

		var rcount := Label.new()
		rcount.text = str(room_count)
		rcount.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rcount.size_flags_stretch_ratio = 0.5
		rcount.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		rcount.add_theme_font_size_override("font_size", 13)
		rcount.add_theme_color_override("font_color", ClassicTheme.TEXT_DIM)
		rcount.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hbox.add_child(rcount)

		var pop_wrap := CenterContainer.new()
		pop_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pop_wrap.size_flags_stretch_ratio = 1.2
		pop_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var bar := ClassicTheme.population_bar(pop, cap, 115.0)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pop_wrap.add_child(bar)
		hbox.add_child(pop_wrap)

	_update_join_button()


func _update_join_button() -> void:
	var ch := WorldCatalog.find_channel(str(_server.id), _selected_channel_id)
	if ch.is_empty():
		_join_btn.disabled = true
		return
	var pop := WorldService.current().channel_population(_selected_channel_id)
	var access := WorldCatalog.check_access(ch, Profile.data.rank_number(), pop)
	_join_btn.disabled = not access.allowed
	if access.allowed:
		_status_label.text = "Selected: %s (%d / %d simulated players, %d idle in lobby)" % [
			str(ch.label), pop, int(ch.capacity), WorldService.current().channel_idle_population(_selected_channel_id)]
		_status_label.add_theme_color_override("font_color", ClassicTheme.TEXT_DIM)
	else:
		_status_label.text = "Cannot enter %s: %s" % [str(ch.label), str(access.reason)]
		_status_label.add_theme_color_override("font_color", ClassicTheme.DANGER)


func _enter_selected_channel() -> void:
	var ch := WorldCatalog.find_channel(str(_server.id), _selected_channel_id)
	if ch.is_empty():
		return
	var pop := WorldService.current().channel_population(_selected_channel_id)
	var access := WorldCatalog.check_access(ch, Profile.data.rank_number(), pop)
	if not access.allowed:
		_status_label.text = "Blocked: %s" % str(access.reason)
		_status_label.add_theme_color_override("font_color", ClassicTheme.DANGER)
		return
	WorldService.active_channel_id = _selected_channel_id
	Profile.remember_location(str(_server.id), _selected_channel_id)
	get_tree().change_scene_to_file.call_deferred(CHANNEL_LOBBY)


func _open_training() -> void:
	WorldService.training_return_scene = "res://ui/startup/channel_select.tscn"
	get_tree().change_scene_to_file.call_deferred(TRAINING_CAMP)


func _go_back() -> void:
	get_tree().change_scene_to_file.call_deferred(SERVER_SELECT)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not _settings.visible:
		get_viewport().set_input_as_handled()
		_go_back()
