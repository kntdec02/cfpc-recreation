extends Control
## Real local startup/loading screen: initializes settings, loads/migrates the
## versioned profile, loads the data-driven server catalog, and loads/seeds the
## offline world snapshot. No artificial delays; offers Retry / Exit on failure.

const SERVER_SELECT := "res://ui/startup/server_select.tscn"

var _status: Label
var _progress: ProgressBar
var _error_box: HBoxContainer
var _error_label: Label
var _running: bool = false


func _ready() -> void:
	Settings.set_menu_mode(true)
	_build_ui()
	_run_boot.call_deferred()


func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = ClassicTheme.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(560, 0)
	panel.add_theme_stylebox_override("panel", ClassicTheme.frame_box(ClassicTheme.FRAME_BG, ClassicTheme.BORDER, 2, 28, 24))
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)

	var title := Label.new()
	title.text = "SWITCHYARD"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", UiStyle.font_display_bold)
	title.add_theme_font_size_override("font_size", 48)
	title.add_theme_color_override("font_color", ClassicTheme.BORDER_ACCENT)
	box.add_child(title)

	var sub := Label.new()
	sub.text = "Offline Tactical Client · Local Initialization"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 15)
	sub.add_theme_color_override("font_color", ClassicTheme.TEXT_DIM)
	box.add_child(sub)

	_progress = ProgressBar.new()
	_progress.min_value = 0.0
	_progress.max_value = 100.0
	_progress.value = 0.0
	_progress.show_percentage = false
	_progress.custom_minimum_size.y = 14
	var pbg := StyleBoxFlat.new()
	pbg.bg_color = Color("0b0e12")
	pbg.border_color = ClassicTheme.BORDER
	pbg.set_border_width_all(1)
	var pfill := StyleBoxFlat.new()
	pfill.bg_color = ClassicTheme.BORDER_ACCENT
	_progress.add_theme_stylebox_override("background", pbg)
	_progress.add_theme_stylebox_override("fill", pfill)
	box.add_child(_progress)

	_status = Label.new()
	_status.text = "Starting local systems…"
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.add_theme_font_size_override("font_size", 14)
	_status.add_theme_color_override("font_color", ClassicTheme.TEXT)
	box.add_child(_status)

	_error_label = Label.new()
	_error_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_error_label.add_theme_color_override("font_color", ClassicTheme.DANGER)
	_error_label.visible = false
	box.add_child(_error_label)

	_error_box = HBoxContainer.new()
	_error_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_error_box.add_theme_constant_override("separation", 14)
	_error_box.visible = false
	box.add_child(_error_box)
	var retry := ClassicTheme.action_button("Retry", true, 140)
	retry.pressed.connect(_run_boot)
	_error_box.add_child(retry)
	var exit_btn := ClassicTheme.action_button("Exit", false, 120)
	exit_btn.pressed.connect(get_tree().quit)
	_error_box.add_child(exit_btn)


func _run_boot() -> void:
	if _running:
		return
	_running = true
	_error_label.visible = false
	_error_box.visible = false

	_step(20.0, "Loading local settings…")
	await get_tree().process_frame
	Settings.apply_audio()
	Settings.apply_video()

	_step(45.0, "Verifying local profile…")
	await get_tree().process_frame
	if Profile.data == null:
		Profile.load_profile()
	if Profile.data == null:
		_fail("Failed to initialize local profile storage.")
		return

	_step(72.0, "Loading server and channel definitions…")
	await get_tree().process_frame
	var cat := WorldCatalog.load_catalog()
	if (cat.get("servers", []) as Array).is_empty():
		_fail("Server catalog is empty or unreadable.")
		return

	_step(92.0, "Restoring simulated offline world…")
	await get_tree().process_frame
	var sim := WorldService.current()
	if sim == null or not sim.validate_invariants().is_empty():
		WorldService.load_or_seed(true)

	_step(100.0, "Ready.")
	_running = false
	get_tree().change_scene_to_file.call_deferred(SERVER_SELECT)


func _step(pct: float, text: String) -> void:
	_progress.value = pct
	_status.text = text


func _fail(msg: String) -> void:
	_running = false
	_status.text = "Initialization failed"
	_error_label.text = msg
	_error_label.visible = true
	_error_box.visible = true
