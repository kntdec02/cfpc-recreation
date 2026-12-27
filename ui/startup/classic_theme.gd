class_name ClassicTheme
extends RefCounted
## Original Switchyard classic-density client UI styling helpers.
## Inspired by classic pre-2.0 server/channel/room-browser information density
## and framed hierarchy, using entirely original Switchyard gunmetal-slate and
## tactical amber styling (no copied game sprites, textures, logos or colors).

const BG := Color("0f1216")
const FRAME_BG := Color("171b21")
const HEADER_BG := Color("1e242c")
const ROW_BG := Color("14181e")
const ROW_ALT := Color("191e26")
const ROW_SELECTED := Color("2d2617")
const BORDER := Color("343d48")
const BORDER_ACCENT := Color("d49a35")
const TEXT := Color("ece7dc")
const TEXT_DIM := Color("9aa4b2")
const GOOD := Color("5ccf87")
const WARN := Color("f0a03a")
const DANGER := Color("df534e")
const POP_BLUE := Color("3e98d8")
const POP_HIGH := Color("e6a03c")
const POP_FULL := Color("d9534f")


static func frame_box(bg: Color = FRAME_BG, border: Color = BORDER, width: int = 1, pad_h: float = 12.0, pad_v: float = 10.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(2)
	s.content_margin_left = pad_h
	s.content_margin_right = pad_h
	s.content_margin_top = pad_v
	s.content_margin_bottom = pad_v
	return s


static func section_bar(title: String, subtitle: String = "") -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", frame_box(HEADER_BG, BORDER, 1, 10, 6))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	p.add_child(row)
	var lbl := Label.new()
	lbl.text = title
	lbl.add_theme_font_override("font", UiStyle.font_display_bold)
	lbl.add_theme_font_size_override("font_size", 18)
	lbl.add_theme_color_override("font_color", BORDER_ACCENT)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(lbl)
	if not subtitle.is_empty():
		var sub := Label.new()
		sub.text = subtitle
		sub.add_theme_font_size_override("font_size", 13)
		sub.add_theme_color_override("font_color", TEXT_DIM)
		row.add_child(sub)
	return p


static func action_button(text: String, primary: bool = false, min_w: float = 110.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_w, 42)
	b.add_theme_font_override("font", UiStyle.font_display_bold if primary else UiStyle.font_display)
	b.add_theme_font_size_override("font_size", 18)
	var normal_bg := Color("c78d2c") if primary else Color("232a34")
	var hover_bg := Color("e6aa42") if primary else Color("2f3846")
	var press_bg := Color("9a6a1e") if primary else Color("3c3320")
	var fg := BG if primary else TEXT
	b.add_theme_stylebox_override("normal", frame_box(normal_bg, BORDER_ACCENT if primary else BORDER, 1, 14, 6))
	b.add_theme_stylebox_override("hover", frame_box(hover_bg, BORDER_ACCENT, 1, 14, 6))
	b.add_theme_stylebox_override("pressed", frame_box(press_bg, BORDER_ACCENT, 1, 14, 6))
	b.add_theme_stylebox_override("focus", frame_box(hover_bg, Color.WHITE, 2, 14, 6))
	b.add_theme_stylebox_override("disabled", frame_box(Color("171a1f"), Color("282d35"), 1, 14, 6))
	for c_name: String in ["font_color", "font_hover_color", "font_focus_color"]:
		b.add_theme_color_override(c_name, fg)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(TEXT_DIM, 0.45))
	return b


## Classic top utility bar shared by Server Select, Channel Select, and Channel Lobby.
static func top_bar(breadcrumb: String, on_back: Callable, on_training: Callable, on_settings: Callable, on_exit: Callable, show_back: bool = true) -> PanelContainer:
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", frame_box(Color("11151b"), BORDER, 1, 14, 8))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	bar.add_child(row)

	var brand := HBoxContainer.new()
	brand.add_theme_constant_override("separation", 8)
	row.add_child(brand)
	var logo := Label.new()
	logo.text = "SWITCHYARD"
	logo.add_theme_font_override("font", UiStyle.font_display_bold)
	logo.add_theme_font_size_override("font_size", 26)
	logo.add_theme_color_override("font_color", BORDER_ACCENT)
	brand.add_child(logo)

	var tag := PanelContainer.new()
	tag.add_theme_stylebox_override("panel", frame_box(Color("1c242f"), Color("3a4a5e"), 1, 8, 2))
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var tag_lbl := Label.new()
	tag_lbl.text = "OFFLINE · SIMULATED"
	tag_lbl.add_theme_font_size_override("font_size", 11)
	tag_lbl.add_theme_color_override("font_color", Color("8cc2e8"))
	tag.add_child(tag_lbl)
	brand.add_child(tag)

	var crumb := Label.new()
	crumb.text = "  /  " + breadcrumb
	crumb.add_theme_font_override("font", UiStyle.font_display)
	crumb.add_theme_font_size_override("font_size", 18)
	crumb.add_theme_color_override("font_color", TEXT)
	crumb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	crumb.clip_text = true
	row.add_child(crumb)

	if on_training.is_valid():
		var tr_btn := action_button("Training", false, 96)
		tr_btn.custom_minimum_size.y = 36
		tr_btn.pressed.connect(on_training)
		row.add_child(tr_btn)
	if show_back and on_back.is_valid():
		var back_btn := action_button("Back", false, 80)
		back_btn.custom_minimum_size.y = 36
		back_btn.pressed.connect(on_back)
		row.add_child(back_btn)
	if on_settings.is_valid():
		var set_btn := action_button("Settings", false, 92)
		set_btn.custom_minimum_size.y = 36
		set_btn.pressed.connect(on_settings)
		row.add_child(set_btn)
	if on_exit.is_valid():
		var exit_btn := action_button("Exit", false, 68)
		exit_btn.custom_minimum_size.y = 36
		exit_btn.pressed.connect(on_exit)
		row.add_child(exit_btn)
	return bar


## Classic horizontal population fill bar derived from exact (pop / cap).
static func population_bar(pop: int, cap: int, width: float = 150.0) -> Control:
	var wrap := HBoxContainer.new()
	wrap.add_theme_constant_override("separation", 8)
	var bar := ProgressBar.new()
	bar.min_value = 0
	bar.max_value = maxi(cap, 1)
	bar.value = clampi(pop, 0, maxi(cap, 1))
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(width, 14)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var ratio := float(pop) / maxf(float(cap), 1.0)
	var fill_col := POP_FULL if ratio >= 1.0 else (POP_HIGH if ratio >= 0.8 else POP_BLUE)
	var bg_sb := StyleBoxFlat.new()
	bg_sb.bg_color = Color("0d1014")
	bg_sb.border_color = BORDER
	bg_sb.set_border_width_all(1)
	var fill_sb := StyleBoxFlat.new()
	fill_sb.bg_color = fill_col
	bar.add_theme_stylebox_override("background", bg_sb)
	bar.add_theme_stylebox_override("fill", fill_sb)
	wrap.add_child(bar)
	var count := Label.new()
	count.text = "%d/%d" % [pop, cap]
	count.custom_minimum_size.x = 58
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	count.add_theme_font_size_override("font_size", 13)
	count.add_theme_color_override("font_color", fill_col if ratio >= 0.8 else TEXT_DIM)
	wrap.add_child(count)
	return wrap


## Compact player summary card (callsign, rank, XP progress, GP balance, starter).
static func profile_card() -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", frame_box(FRAME_BG, BORDER, 1, 10, 8))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	card.add_child(box)

	var p := Profile.data
	var lv := ProfileData.level_for(p.xp())
	var rank := WorldCatalog.rank_for_level(lv.level)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	box.add_child(top)
	var badge := Label.new()
	badge.text = "R%d" % int(rank.rank)
	badge.custom_minimum_size = Vector2(44, 34)
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_theme_font_override("font", UiStyle.font_display_bold)
	badge.add_theme_font_size_override("font_size", 16)
	badge.add_theme_color_override("font_color", BG)
	badge.add_theme_stylebox_override("normal", frame_box(BORDER_ACCENT, Color.WHITE, 0, 4, 2))
	top.add_child(badge)

	var name_col := VBoxContainer.new()
	name_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(name_col)
	var nick := Label.new()
	nick.text = p.nickname() if not p.nickname().is_empty() else "New Operative"
	nick.add_theme_font_override("font", UiStyle.font_display_bold)
	nick.add_theme_font_size_override("font_size", 19)
	nick.add_theme_color_override("font_color", TEXT)
	name_col.add_child(nick)
	var rlbl := Label.new()
	rlbl.text = "%s · Lv.%d" % [str(rank.title), lv.level]
	rlbl.add_theme_font_size_override("font_size", 13)
	rlbl.add_theme_color_override("font_color", TEXT_DIM)
	name_col.add_child(rlbl)

	var xp_bar := ProgressBar.new()
	xp_bar.min_value = 0
	xp_bar.max_value = maxi(lv.needed, 1)
	xp_bar.value = lv.into
	xp_bar.show_percentage = false
	xp_bar.custom_minimum_size.y = 8
	var xbg := StyleBoxFlat.new()
	xbg.bg_color = Color("0c0f13")
	xbg.border_color = BORDER
	xbg.set_border_width_all(1)
	var xfill := StyleBoxFlat.new()
	xfill.bg_color = GOOD
	xp_bar.add_theme_stylebox_override("background", xbg)
	xp_bar.add_theme_stylebox_override("fill", xfill)
	box.add_child(xp_bar)

	var meta := HBoxContainer.new()
	box.add_child(meta)
	var xp_txt := Label.new()
	xp_txt.text = "XP %d / %d" % [lv.into, lv.needed]
	xp_txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	xp_txt.add_theme_font_size_override("font_size", 12)
	xp_txt.add_theme_color_override("font_color", TEXT_DIM)
	meta.add_child(xp_txt)
	var gp_txt := Label.new()
	gp_txt.text = "GP: %d" % p.gp()
	gp_txt.add_theme_font_override("font", UiStyle.font_display_bold)
	gp_txt.add_theme_font_size_override("font_size", 14)
	gp_txt.add_theme_color_override("font_color", BORDER_ACCENT)
	meta.add_child(gp_txt)

	if not p.starter_character_id().is_empty():
		var starter_info := StarterRoster.find(p.starter_character_id())
		var op := Label.new()
		op.text = "Operative: %s · Training: %s" % [str(starter_info.get("label", p.starter_character_id())), p.tutorial_state().capitalize()]
		op.add_theme_font_size_override("font_size", 12)
		op.add_theme_color_override("font_color", TEXT_DIM)
		box.add_child(op)
	return card


## Applies safe-area padding around full-rect startup screens on notched phones.
static func apply_safe_margin(margin: MarginContainer, pad: int = 16) -> void:
	var left := pad
	var top := pad
	var right := pad
	var bottom := pad
	if Platform.is_mobile() and DisplayServer.get_name() != "headless":
		var win := Vector2(DisplayServer.window_get_size())
		var vp := margin.get_viewport_rect().size
		if win.x > 1.0 and win.y > 1.0 and vp.x > 1.0 and vp.y > 1.0:
			var sa := DisplayServer.get_display_safe_area()
			var sx := vp.x / win.x
			var sy := vp.y / win.y
			left = maxi(left, int(ceil(sa.position.x * sx)))
			top = maxi(top, int(ceil(sa.position.y * sy)))
			right = maxi(right, int(ceil((win.x - sa.end.x) * sx)))
			bottom = maxi(bottom, int(ceil((win.y - sa.end.y) * sy)))
	margin.add_theme_constant_override("margin_left", left)
	margin.add_theme_constant_override("margin_top", top)
	margin.add_theme_constant_override("margin_right", right)
	margin.add_theme_constant_override("margin_bottom", bottom)
