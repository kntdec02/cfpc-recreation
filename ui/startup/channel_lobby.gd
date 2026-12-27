extends Control
## Classic Main Lobby — public room browser inside a chosen channel.
## Hierarchy inspired by REF-04 / REF-06 (left selected-room detail + player
## card, right scrollable room table with live occupancy and status).
## STOP boundary for this milestone: no individual room lobby or shop/lotto.

const SERVER_SELECT := "res://ui/startup/server_select.tscn"
const CHANNEL_SELECT := "res://ui/startup/channel_select.tscn"
const TRAINING_CAMP := "res://ui/startup/training_camp.tscn"

var _server: Dictionary = {}
var _channel: Dictionary = {}
var _filter: String = "all"
var _selected_room_id: String = ""
var _room_list: VBoxContainer
var _detail_thumb: TextureRect
var _detail_title: Label
var _detail_meta: Label
var _detail_summary: Label
var _footer_counts: Label
var _filter_buttons: Dictionary = {}
var _settings: SettingsMenu


func _ready() -> void:
	Settings.set_menu_mode(true)
	WorldService.current()
	_server = WorldCatalog.find_server(WorldService.active_server_id)
	_channel = WorldCatalog.find_channel(WorldService.active_server_id, WorldService.active_channel_id)
	if _server.is_empty() or _channel.is_empty():
		get_tree().change_scene_to_file.call_deferred(SERVER_SELECT)
		return
	var ch_rooms := WorldService.current().rooms_in_channel(str(_channel.id))
	if not ch_rooms.is_empty():
		_selected_room_id = str(ch_rooms[0].id)
	_build_ui()
	_populate_rooms()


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
		"%s  /  %s  /  Room Lobby" % [str(_server.label), str(_channel.label)],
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

	# Left column (~32%): Player summary + Selected Room Details (REF-04 / REF-06).
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 0.48
	left.add_theme_constant_override("separation", 10)
	body.add_child(left)

	left.add_child(ClassicTheme.profile_card())

	var detail_card := PanelContainer.new()
	detail_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_card.add_theme_stylebox_override("panel", ClassicTheme.frame_box(ClassicTheme.FRAME_BG, ClassicTheme.BORDER, 1, 10, 10))
	left.add_child(detail_card)

	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 8)
	detail_card.add_child(dv)
	dv.add_child(ClassicTheme.section_bar("ROOM INFO", "PREVIEW"))

	_detail_thumb = TextureRect.new()
	_detail_thumb.custom_minimum_size = Vector2(0, 130)
	_detail_thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_detail_thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	dv.add_child(_detail_thumb)

	_detail_title = Label.new()
	_detail_title.add_theme_font_override("font", UiStyle.font_display_bold)
	_detail_title.add_theme_font_size_override("font_size", 20)
	_detail_title.add_theme_color_override("font_color", ClassicTheme.BORDER_ACCENT)
	_detail_title.clip_text = true
	dv.add_child(_detail_title)

	_detail_meta = Label.new()
	_detail_meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_meta.add_theme_font_size_override("font_size", 13)
	_detail_meta.add_theme_color_override("font_color", ClassicTheme.TEXT)
	dv.add_child(_detail_meta)

	_detail_summary = Label.new()
	_detail_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_summary.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_summary.add_theme_font_size_override("font_size", 12)
	_detail_summary.add_theme_color_override("font_color", ClassicTheme.TEXT_DIM)
	dv.add_child(_detail_summary)

	var boundary := PanelContainer.new()
	boundary.add_theme_stylebox_override("panel", ClassicTheme.frame_box(Color("1c2026"), ClassicTheme.BORDER, 1, 8, 6))
	dv.add_child(boundary)
	var btxt := Label.new()
	btxt.text = "End of milestone boundary: individual room entry, room setup, shop, and Bomb Mode are deferred to the next phase."
	btxt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btxt.add_theme_font_size_override("font_size", 11)
	btxt.add_theme_color_override("font_color", ClassicTheme.TEXT_DIM)
	boundary.add_child(btxt)

	# Right column (~68%): Filter bar + Room Browser Table + Totals + Controls.
	var right := PanelContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_stylebox_override("panel", ClassicTheme.frame_box(ClassicTheme.FRAME_BG, ClassicTheme.BORDER, 1, 10, 10))
	body.add_child(right)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 8)
	right.add_child(rv)

	var filter_row := HBoxContainer.new()
	filter_row.add_theme_constant_override("separation", 6)
	rv.add_child(filter_row)
	for fspec: Array in [["all", "All"], ["waiting", "Waiting"], ["playing", "Playing"], ["depot", "Frozen Depot"], ["junction", "Cross Junction"]]:
		var fid := str(fspec[0])
		var fb := ClassicTheme.action_button(str(fspec[1]), false, 0)
		fb.custom_minimum_size.y = 32
		fb.add_theme_font_size_override("font_size", 13)
		fb.pressed.connect(func() -> void:
			_filter = fid
			_populate_rooms())
		filter_row.add_child(fb)
		_filter_buttons[fid] = fb

	var hdr := PanelContainer.new()
	hdr.add_theme_stylebox_override("panel", ClassicTheme.frame_box(ClassicTheme.HEADER_BG, ClassicTheme.BORDER, 1, 10, 6))
	rv.add_child(hdr)
	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 8)
	hdr.add_child(hrow)
	for spec: Array in [["No.", 0.35], ["Room Title", 1.5], ["Mode", 0.7], ["Map", 0.95], ["Players", 0.55], ["State", 0.65]]:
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

	_room_list = VBoxContainer.new()
	_room_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_room_list.add_theme_constant_override("separation", 4)
	scroll.add_child(_room_list)

	_footer_counts = Label.new()
	_footer_counts.add_theme_font_size_override("font_size", 12)
	_footer_counts.add_theme_color_override("font_color", Color("8cc2e8"))
	rv.add_child(_footer_counts)

	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_END
	actions.add_theme_constant_override("separation", 12)
	rv.add_child(actions)
	var back_btn := ClassicTheme.action_button("Back to Channels", false, 155)
	back_btn.pressed.connect(_go_back)
	actions.add_child(back_btn)
	var refresh := ClassicTheme.action_button("Refresh", true, 124)
	refresh.pressed.connect(func() -> void:
		WorldService.refresh(8.0)
		_populate_rooms())
	actions.add_child(refresh)

	_settings = SettingsMenu.new()
	add_child(_settings)


func _populate_rooms() -> void:
	for fid: String in _filter_buttons:
		var fb: Button = _filter_buttons[fid]
		var on := fid == _filter
		fb.add_theme_stylebox_override("normal", ClassicTheme.frame_box(
				ClassicTheme.ROW_SELECTED if on else Color("232a34"),
				ClassicTheme.BORDER_ACCENT if on else ClassicTheme.BORDER,
				1, 10, 4))
		fb.add_theme_color_override("font_color", ClassicTheme.BORDER_ACCENT if on else ClassicTheme.TEXT)

	for child in _room_list.get_children():
		child.queue_free()

	var sim := WorldService.current()
	var ch_id := str(_channel.id)
	var all_rooms := sim.rooms_in_channel(ch_id)
	var visible_rooms: Array[Dictionary] = []
	for r: Dictionary in all_rooms:
		match _filter:
			"waiting":
				if str(r.state) != "waiting": continue
			"playing":
				if str(r.state) != "playing": continue
			"depot", "junction":
				if str(r.map_id) != _filter: continue
		visible_rooms.append(r)

	var in_rooms_total := 0
	for r: Dictionary in all_rooms:
		in_rooms_total += sim.room_population(str(r.id))
	var idle := sim.channel_idle_population(ch_id)
	var ch_pop := sim.channel_population(ch_id)
	_footer_counts.text = "Rooms: %d (showing %d)  ·  In rooms: %d  ·  In lobby: %d  ·  Channel Total: %d / %d" % [
		all_rooms.size(), visible_rooms.size(), in_rooms_total, idle, ch_pop, int(_channel.capacity)]

	var selected_room: Dictionary = {}
	for i in visible_rooms.size():
		var r: Dictionary = visible_rooms[i]
		var rid := str(r.id)
		if rid == _selected_room_id:
			selected_room = r
		var occ := sim.room_population(rid)
		var max_s := int(r.max_slots)
		var is_waiting := str(r.state) == "waiting"
		var is_full := occ >= max_s
		var selected := rid == _selected_room_id

		var btn := Button.new()
		btn.custom_minimum_size.y = 48
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var bg := ClassicTheme.ROW_SELECTED if selected else (ClassicTheme.ROW_BG if i % 2 == 0 else ClassicTheme.ROW_ALT)
		btn.add_theme_stylebox_override("normal", ClassicTheme.frame_box(bg, ClassicTheme.BORDER_ACCENT if selected else ClassicTheme.BORDER, 2 if selected else 1, 10, 4))
		btn.add_theme_stylebox_override("hover", ClassicTheme.frame_box(ClassicTheme.ROW_SELECTED, ClassicTheme.BORDER_ACCENT, 1, 10, 4))
		btn.pressed.connect(func() -> void:
			_selected_room_id = rid
			_populate_rooms())
		_room_list.add_child(btn)

		var row := HBoxContainer.new()
		row.set_anchors_preset(Control.PRESET_FULL_RECT)
		row.add_theme_constant_override("separation", 8)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(row)

		var pad := Control.new()
		pad.custom_minimum_size.x = 6
		pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(pad)

		var fg := ClassicTheme.TEXT if (is_waiting and not is_full) else ClassicTheme.TEXT_DIM
		_cell(row, "%02d" % int(r.number), 0.35, fg)
		_cell(row, str(r.title), 1.5, fg, true)
		_cell(row, "Elimination", 0.7, fg)
		_cell(row, str(Maps.LIST.get(str(r.map_id), {}).get("name", str(r.map_id))), 0.95, fg)
		_cell(row, "%d / %d" % [occ, max_s], 0.55, ClassicTheme.DANGER if is_full else fg)
		var state_lbl := "Full" if is_full else ("Waiting" if is_waiting else "Playing")
		var state_col := ClassicTheme.DANGER if is_full else (ClassicTheme.GOOD if is_waiting else ClassicTheme.WARN)
		_cell(row, state_lbl, 0.65, state_col)

	if selected_room.is_empty() and not visible_rooms.is_empty():
		selected_room = visible_rooms[0]
		_selected_room_id = str(selected_room.id)
	_update_detail(selected_room)


func _cell(parent: HBoxContainer, text: String, ratio: float, color: Color, bold: bool = false) -> void:
	var l := Label.new()
	l.text = text
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_stretch_ratio = ratio
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.clip_text = true
	if bold:
		l.add_theme_font_override("font", UiStyle.font_display_bold)
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)


func _update_detail(room: Dictionary) -> void:
	if room.is_empty():
		_detail_thumb.texture = null
		_detail_title.text = "No matching rooms"
		_detail_meta.text = "Try switching filters or press Refresh."
		_detail_summary.text = ""
		return
	var map_id := str(room.map_id)
	var thumb_path := str(Maps.LIST.get(map_id, {}).get("thumb", ""))
	if not thumb_path.is_empty() and ResourceLoader.exists(thumb_path):
		_detail_thumb.texture = load(thumb_path)
	var map_name := str(Maps.LIST.get(map_id, {}).get("name", map_id))
	var sim := WorldService.current()
	var occ := sim.room_population(str(room.id))
	var max_s := int(room.max_slots)
	_detail_title.text = "#%02d · %s" % [int(room.number), str(room.title)]
	_detail_meta.text = "ID: %s\nMode: Elimination (First to %d rounds)\nMap: %s\nOccupancy: %d / %d\nStatus: %s\nHost (Bot): %s" % [
		str(room.id),
		int(room.target_rounds),
		map_name,
		occ, max_s,
		"Joinable (Waiting)" if bool(room.can_join) else ("In Progress" if str(room.state) == "playing" else "Full"),
		sim.bot_callsign(str(room.host_bot_id)),
	]
	_detail_summary.text = "Summary: %s\nSimulated bots in room: %s" % [
		str(room.match_summary),
		_participant_preview(room),
	]


func _participant_preview(room: Dictionary) -> String:
	var sim := WorldService.current()
	var names := PackedStringArray()
	for pid_v: Variant in room.participant_ids:
		names.append(sim.bot_callsign(str(pid_v)))
		if names.size() >= 6:
			break
	if (room.participant_ids as Array).size() > 6:
		names.append("+%d more" % ((room.participant_ids as Array).size() - 6))
	return ", ".join(names)


func _open_training() -> void:
	WorldService.training_return_scene = "res://ui/startup/channel_lobby.tscn"
	get_tree().change_scene_to_file.call_deferred(TRAINING_CAMP)


func _go_back() -> void:
	get_tree().change_scene_to_file.call_deferred(CHANNEL_SELECT)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not _settings.visible:
		get_viewport().set_input_as_handled()
		_go_back()
