class_name TouchControls
extends Control
## On-screen touch controls with finger ownership classes (PLAN §3.11) and
## CrossFire Legends-inspired tactical controls:
## 1. move finger: floating or fixed joystick on the left (NEVER maps forward
##    push to quiet-walk in tactical mode — quiet walk has its own button!)
## 2. look fingers: started on empty space on the look half
## 3. fire finger: combined fire + look; dragging it also turns the camera
## 4. button fingers: all other buttons, exclusive, never become look fingers
##
## Supports dedicated Quiet Walk (hold/tap), Crouch (tap/hold), Jump, Scope,
## Reload, Quick Switch, Grenade, Melee, optional Left Fire (claw), contextual
## Interact, handedness mirroring, safe areas, and customizable button
## position / scale / opacity via TouchLayoutEditor.

signal selection_changed(id: String)

enum Kind { MOVE, LOOK, FIRE, BUTTON }

const LOOK_RADIANS_PER_PIXEL := 0.0045
const JOYSTICK_RADIUS := 110.0
const SPRINT_THRESHOLD := 0.9

var input: InputAdapter
## Tactical allowlist mode: disables joystick-top sprint/quiet-walk trigger.
var tactical_mode: bool = true
## Aim assist slowdown on look fingers (AimAssist.slowdown).
var assist_scale: float = 1.0
## The scope button's toggle: holds aim until tapped again.
var scope_on: bool = false:
	set(v):
		if v != scope_on:
			scope_on = v
			if input != null:
				if v:
					input.touch_held |= PlayerCommand.Held.AIM
				else:
					input.touch_held &= ~PlayerCommand.Held.AIM
			queue_redraw()
## Tap-mode toggles for dedicated quiet walk and crouch buttons.
var walk_on: bool = false:
	set(v):
		if v != walk_on:
			walk_on = v
			if input != null:
				if v:
					input.touch_held |= PlayerCommand.Held.SPRINT
				else:
					input.touch_held &= ~PlayerCommand.Held.SPRINT
			queue_redraw()
var crouch_on: bool = false:
	set(v):
		if v != crouch_on:
			crouch_on = v
			if input != null:
				if v:
					input.touch_held |= PlayerCommand.Held.CROUCH
				else:
					input.touch_held &= ~PlayerCommand.Held.CROUCH
			queue_redraw()
## Taps that miss every button go here first (Hud.touch_target): returns
## "slot:N", "reload" or "".
var hud_target: Callable
## The interact button shows only while something can be picked up.
var show_interact: bool = false:
	set(v):
		if v != show_interact:
			show_interact = v
			queue_redraw()

## Buttons: `pos` is offset from the bottom-right (or bottom-left if `side == "left"`)
## corner in screen heights; `radius` is in screen heights.
const DEFAULT_BUTTONS := [
	{"id": "fire", "label": "TOUCH_FIRE", "pos": Vector2(0.24, 0.30), "radius": 0.095, "kind": Kind.FIRE},
	{"id": "jump", "label": "TOUCH_JUMP", "pos": Vector2(0.09, 0.13), "radius": 0.068, "press": PlayerCommand.Action.JUMP, "held": PlayerCommand.Held.JUMP},
	{"id": "crouch", "label": "TOUCH_CROUCH", "pos": Vector2(0.27, 0.11), "radius": 0.055, "crouch_btn": true},
	{"id": "scope", "label": "TOUCH_SCOPE", "pos": Vector2(0.45, 0.27), "radius": 0.058, "toggle": PlayerCommand.Held.AIM},
	{"id": "reload", "label": "TOUCH_RELOAD", "pos": Vector2(0.42, 0.45), "radius": 0.052, "press": PlayerCommand.Action.RELOAD},
	{"id": "switch", "label": "TOUCH_SWAP", "pos": Vector2(0.24, 0.50), "radius": 0.052, "press": PlayerCommand.Action.SWITCH, "setting_flag": "quick_switch_button"},
	{"id": "grenade", "label": "TOUCH_GRENADE", "pos": Vector2(0.08, 0.37), "radius": 0.050, "press": PlayerCommand.Action.GRENADE},
	{"id": "melee", "label": "TOUCH_MELEE", "pos": Vector2(0.08, 0.54), "radius": 0.048, "press": PlayerCommand.Action.MELEE},
	{"id": "interact", "label": "TOUCH_INTERACT", "pos": Vector2(0.58, 0.48), "radius": 0.055, "press": PlayerCommand.Action.INTERACT, "contextual": true},
	{"id": "walk", "label": "TOUCH_WALK", "pos": Vector2(0.13, 0.54), "radius": 0.050, "side": "left", "walk_btn": true},
	{"id": "fire_left", "label": "TOUCH_FIRE", "pos": Vector2(0.14, 0.72), "radius": 0.068, "side": "left", "kind": Kind.FIRE, "setting_flag": "left_fire_button"},
]
## Saved layouts older than this reset cleanly to the v4 tactical defaults.
const LAYOUT_VERSION := 4
## Resting joystick offset from bottom-left (or bottom-right when mirrored).
const STICK_HINT := Vector2(0.26, 0.27)
const MIN_SCALE := 0.6
const MAX_SCALE := 1.8
const ICONS := {
	"fire": preload("res://art/ui/touch/fire.png"),
	"fire_left": preload("res://art/ui/touch/fire.png"),
	"scope": preload("res://art/ui/touch/scope.png"),
	"jump": preload("res://art/ui/touch/jump.png"),
	"crouch": preload("res://art/ui/touch/crouch.png"),
	"grenade": preload("res://art/ui/touch/grenade.png"),
	"interact": preload("res://art/ui/touch/interact.png"),
}

var editing: bool = false
var selected: String = ""
var _buttons: Array = []  ## DEFAULT_BUTTONS with the layout applied
var _drag_offset := Vector2.ZERO
var _fingers: Dictionary = {}  ## index -> {kind, origin, pos, button}


func _ready() -> void:
	tactical_mode = Platform.is_offline_product()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	visible = DisplayServer.is_touchscreen_available()
	apply_layout(Settings.get_value("input", "touch_layout"))
	modulate.a = float(Settings.get_value("input", "touch_opacity"))
	Events.settings_changed.connect(func(section: String, key: String, value: Variant) -> void:
		if section == "input":
			if key == "touch_layout":
				apply_layout(value)
			elif key == "touch_opacity":
				modulate.a = float(value)
			else:
				queue_redraw())
	get_viewport().size_changed.connect(queue_redraw)
	queue_redraw.call_deferred()


func _screen() -> Vector2:
	return get_viewport_rect().size


## Insets inside device cutouts / gesture bars in viewport pixels.
func _safe_insets() -> Rect2:
	var screen := _screen()
	if DisplayServer.get_name() == "headless" or not Platform.is_mobile():
		return Rect2(Vector2.ZERO, screen)
	var win := Vector2(DisplayServer.window_get_size())
	if win.x <= 1.0 or win.y <= 1.0:
		return Rect2(Vector2.ZERO, screen)
	var sa := DisplayServer.get_display_safe_area()
	if sa.size.x <= 0 or sa.size.y <= 0:
		return Rect2(Vector2.ZERO, screen)
	var sx := screen.x / win.x
	var sy := screen.y / win.y
	return Rect2(Vector2(sa.position.x * sx, sa.position.y * sy), Vector2(sa.size.x * sx, sa.size.y * sy))


func _left_handed() -> bool:
	return bool(Settings.get_value("input", "left_hand_layout"))


func _button_visible(b: Dictionary) -> bool:
	if b.get("contextual", false) and not show_interact and not editing:
		return false
	if b.has("setting_flag") and not editing:
		return bool(Settings.get_value("input", str(b.setting_flag)))
	return true


func apply_layout(layout: Variant) -> void:
	_buttons = []
	var valid: bool = layout is Dictionary and int(layout.get("v", 1)) == LAYOUT_VERSION
	for d: Dictionary in DEFAULT_BUTTONS:
		var b := d.duplicate()
		b["base_radius"] = d.radius
		b["scale"] = 1.0
		if valid and layout.has(d.id) and layout[d.id] is Array and (layout[d.id] as Array).size() == 3:
			var o: Array = layout[d.id]
			b.pos = _clamp_offset(Vector2(o[0], o[1]))
			b.scale = clampf(o[2], MIN_SCALE, MAX_SCALE)
			b.radius = d.radius * b.scale
		_buttons.append(b)
	queue_redraw()


static func _clamp_offset(o: Vector2) -> Vector2:
	return Vector2(clampf(o.x, 0.04, 1.7), clampf(o.y, 0.04, 0.96))


func layout() -> Dictionary:
	var out := {"v": LAYOUT_VERSION}
	for b: Dictionary in _buttons:
		out[b.id] = [b.pos.x, b.pos.y, b.scale]
	return out


## A button's centre on screen respecting safe-area insets and handedness.
func _center(b: Dictionary) -> Vector2:
	var safe := _safe_insets()
	var h := safe.size.y
	var side: String = str(b.get("side", "right"))
	if _left_handed():
		side = "right" if side == "left" else "left"
	var offset: Vector2 = b.pos * h
	var x := (safe.position.x + offset.x) if side == "left" else (safe.end.x - offset.x)
	var y := safe.end.y - offset.y
	return Vector2(x, y)


func _stick_center() -> Vector2:
	var safe := _safe_insets()
	var h := safe.size.y
	var x := (safe.end.x - STICK_HINT.x * h) if _left_handed() else (safe.position.x + STICK_HINT.x * h)
	var y := safe.end.y - STICK_HINT.y * h
	return Vector2(x, y)


func set_scale_of(id: String, value: float) -> void:
	for b: Dictionary in _buttons:
		if b.id == id:
			b.scale = clampf(value, MIN_SCALE, MAX_SCALE)
			b.radius = b.base_radius * b.scale
	queue_redraw()


func scale_of(id: String) -> float:
	for b: Dictionary in _buttons:
		if b.id == id:
			return b.scale
	return 1.0


func _edit_input(event: InputEvent) -> void:
	var down: bool = (event is InputEventScreenTouch and event.pressed) or \
			(event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed)
	var up: bool = (event is InputEventScreenTouch and not event.pressed) or \
			(event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed)
	var drag: bool = event is InputEventScreenDrag or (event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT)
	if down:
		var b := _button_at(event.position)
		if not b.is_empty():
			selected = b.id
			_drag_offset = _center(b) - event.position
			selection_changed.emit(selected)
			get_viewport().set_input_as_handled()
		else:
			selected = ""
	elif drag and not selected.is_empty():
		var safe := _safe_insets()
		var h := maxf(safe.size.y, 1.0)
		for b: Dictionary in _buttons:
			if b.id == selected:
				var p: Vector2 = event.position + _drag_offset
				var side: String = str(b.get("side", "right"))
				if _left_handed():
					side = "right" if side == "left" else "left"
				var ox := ((p.x - safe.position.x) / h) if side == "left" else ((safe.end.x - p.x) / h)
				var oy := (safe.end.y - p.y) / h
				b.pos = _clamp_offset(Vector2(ox, oy))
		get_viewport().set_input_as_handled()
	elif up:
		_drag_offset = Vector2.ZERO
	queue_redraw()


func _input(event: InputEvent) -> void:
	if editing:
		_edit_input(event)
		return
	if not visible or input == null or not input.enabled:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_on_down(event.index, event.position)
		else:
			_on_up(event.index)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		_on_drag(event.index, event.position, event.relative)
		get_viewport().set_input_as_handled()


func release_all() -> void:
	for index in _fingers.keys():
		_on_up(index)
	scope_on = false
	walk_on = false
	crouch_on = false


func _on_down(index: int, pos: Vector2) -> void:
	var target: String = hud_target.call(pos) if hud_target.is_valid() else ""
	if target.begins_with("slot:") and _hud_tap(pos):
		_fingers[index] = {"kind": Kind.BUTTON, "origin": pos, "pos": pos, "button": {"id": "hud"}}
		queue_redraw()
		return
	var button := _button_at(pos)
	if not button.is_empty():
		var kind: int = button.get("kind", Kind.BUTTON)
		_fingers[index] = {"kind": kind, "origin": pos, "pos": pos, "button": button}
		if kind == Kind.FIRE:
			input.press(PlayerCommand.Action.FIRE)
			input.touch_held |= PlayerCommand.Held.FIRE
		elif button.has("toggle"):
			scope_on = not scope_on
		elif button.get("walk_btn", false):
			if str(Settings.get_value("input", "walk_mode")) == "tap":
				walk_on = not walk_on
			else:
				input.touch_held |= PlayerCommand.Held.SPRINT
		elif button.get("crouch_btn", false):
			if str(Settings.get_value("input", "crouch_mode")) == "tap":
				crouch_on = not crouch_on
			else:
				input.touch_held |= PlayerCommand.Held.CROUCH
		else:
			if button.has("press"):
				input.press(button.press)
			if button.has("held"):
				input.touch_held |= button.held
	elif _hud_tap(pos):
		_fingers[index] = {"kind": Kind.BUTTON, "origin": pos, "pos": pos, "button": {"id": "hud"}}
	elif _in_move_zone(pos) and not _has_kind(Kind.MOVE):
		var origin := _stick_center() if bool(Settings.get_value("input", "joystick_fixed")) else pos
		_fingers[index] = {"kind": Kind.MOVE, "origin": origin, "pos": pos}
		if bool(Settings.get_value("input", "joystick_fixed")):
			_apply_move_drag(origin, pos)
	else:
		_fingers[index] = {"kind": Kind.LOOK, "origin": pos, "pos": pos}
	queue_redraw()


func _in_move_zone(pos: Vector2) -> bool:
	var half := _screen().x * 0.45
	return pos.x > (_screen().x - half) if _left_handed() else pos.x < half


func _hud_tap(pos: Vector2) -> bool:
	var target: String = hud_target.call(pos) if hud_target.is_valid() else ""
	if target == "reload":
		input.press(PlayerCommand.Action.RELOAD)
	elif target.begins_with("slot:"):
		input.select_slot(target.get_slice(":", 1).to_int())
	return not target.is_empty()


func _apply_move_drag(origin: Vector2, pos: Vector2) -> void:
	var v: Vector2 = ((pos - origin) / JOYSTICK_RADIUS).limit_length(1.0)
	input.touch_move = Vector2(v.x, -v.y)
	# Tactical mode (CrossFire allowlist): pushing the stick all the way forward
	# is NORMAL RUN — NEVER silent quiet-walk! Dedicated walk button handles it.
	if not tactical_mode:
		if v.length() >= SPRINT_THRESHOLD and -v.y > 0.7:
			input.touch_held |= PlayerCommand.Held.SPRINT
		else:
			input.touch_held &= ~PlayerCommand.Held.SPRINT


func _on_drag(index: int, pos: Vector2, relative: Vector2) -> void:
	if not _fingers.has(index):
		return
	var f: Dictionary = _fingers[index]
	f.pos = pos
	match f.kind:
		Kind.MOVE:
			_apply_move_drag(f.origin, pos)
		Kind.LOOK, Kind.FIRE:
			var sens: float = Settings.get_value("input", "touch_sensitivity") * assist_scale * input.look_scale
			input.add_look(-relative.x * LOOK_RADIANS_PER_PIXEL * sens,
					-relative.y * LOOK_RADIANS_PER_PIXEL * sens)
	queue_redraw()


func _on_up(index: int) -> void:
	if not _fingers.has(index):
		return
	var f: Dictionary = _fingers[index]
	_fingers.erase(index)
	match f.kind:
		Kind.MOVE:
			input.touch_move = Vector2.ZERO
			if not tactical_mode:
				input.touch_held &= ~PlayerCommand.Held.SPRINT
		Kind.FIRE:
			if not _has_kind(Kind.FIRE):
				input.touch_held &= ~PlayerCommand.Held.FIRE
		Kind.BUTTON:
			if f.button.get("walk_btn", false) and str(Settings.get_value("input", "walk_mode")) != "tap":
				input.touch_held &= ~PlayerCommand.Held.SPRINT
			elif f.button.get("crouch_btn", false) and str(Settings.get_value("input", "crouch_mode")) != "tap":
				input.touch_held &= ~PlayerCommand.Held.CROUCH
			elif f.button.has("held"):
				input.touch_held &= ~int(f.button.held)
	queue_redraw()


func _button_at(pos: Vector2) -> Dictionary:
	var screen := _safe_insets().size
	for b in _buttons:
		if not _button_visible(b):
			continue
		if pos.distance_to(_center(b)) <= b.radius * screen.y * 1.15:
			return b
	return {}


func _has_kind(kind: int) -> bool:
	for f in _fingers.values():
		if f.kind == kind:
			return true
	return false


func _is_pressed(button: Dictionary) -> bool:
	for f in _fingers.values():
		if f.has("button") and f.button.id == button.id:
			return true
	return false


func _draw() -> void:
	var h := _safe_insets().size.y
	for b in _buttons:
		if not _button_visible(b):
			continue
		var center := _center(b)
		var r: float = b.radius * h
		var pressed: bool = _is_pressed(b) \
				or (b.has("toggle") and scope_on) \
				or (b.get("walk_btn", false) and walk_on) \
				or (b.get("crouch_btn", false) and crouch_on)
		var accent: Color = UiStyle.WARN if b.id in ["fire", "fire_left"] else UiStyle.ACCENT
		if b.get("contextual", false):
			accent = UiStyle.GOOD
		elif b.id == "walk":
			accent = UiStyle.SHIELD
		if pressed:
			r *= 0.94
		draw_circle(center, r, Color(accent, 0.4) if pressed else Color(0.02, 0.04, 0.07, 0.45))
		draw_arc(center, r, 0.0, TAU, 48, Color(accent, 0.95 if pressed else 0.6), 3.0 if b.id in ["fire", "fire_left"] else 2.0)
		if b.id in ["fire", "fire_left"]:
			draw_arc(center, r * 0.82, 0.0, TAU, 48, Color(accent, 0.25), 1.5)
		_icon(b.id, center, r * (0.5 if b.id in ["fire", "fire_left"] else 0.62), Color(1, 1, 1, 0.95 if pressed else 0.88))
		if editing and b.id == selected:
			draw_arc(center, r + 8.0, 0.0, TAU, 48, UiStyle.WARN, 3.0)
	var moving := false
	for f in _fingers.values():
		if f.kind == Kind.MOVE:
			moving = true
			var offset: Vector2 = (f.pos - f.origin).limit_length(JOYSTICK_RADIUS)
			draw_circle(f.origin, JOYSTICK_RADIUS, Color(0.02, 0.04, 0.07, 0.3))
			draw_arc(f.origin, JOYSTICK_RADIUS, 0.0, TAU, 64, Color(UiStyle.ACCENT, 0.5), 2.0)
			if not tactical_mode:
				var sprint := -offset.y / JOYSTICK_RADIUS >= SPRINT_THRESHOLD
				draw_arc(f.origin + Vector2.ZERO, JOYSTICK_RADIUS + 8.0, -PI * 0.5 - 0.35, -PI * 0.5 + 0.35, 16,
						Color(UiStyle.WARN, 0.95 if sprint else 0.35), 4.0)
			draw_circle(f.origin + offset, 36.0, Color(UiStyle.ACCENT, 0.35))
			draw_arc(f.origin + offset, 36.0, 0.0, TAU, 40, Color(1, 1, 1, 0.5), 2.0)
	if not moving:
		var hint := _stick_center()
		draw_circle(hint, JOYSTICK_RADIUS * 0.8, Color(0.02, 0.04, 0.07, 0.22))
		draw_arc(hint, JOYSTICK_RADIUS * 0.8, 0.0, TAU, 48, Color(UiStyle.ACCENT, 0.35), 2.0)
		if not tactical_mode:
			draw_arc(hint, JOYSTICK_RADIUS * 0.8 + 7.0, -PI * 0.5 - 0.3, -PI * 0.5 + 0.3, 12, Color(UiStyle.WARN, 0.45), 3.0)
		draw_circle(hint, 30.0, Color(UiStyle.ACCENT, 0.18))
		draw_arc(hint, 30.0, 0.0, TAU, 32, Color(1, 1, 1, 0.35), 1.5)


func _icon(id: String, c: Vector2, s: float, col: Color) -> void:
	var tex: Texture2D = ICONS.get(id)
	if tex != null:
		draw_texture_rect(tex, Rect2(c - Vector2(s, s), Vector2(s, s) * 2.0), false, col)
		return
	var w := maxf(s * 0.14, 2.0)
	match id:
		"walk":
			# Original minimalist walking/stealth chevron badge ("WALK").
			draw_arc(c + Vector2(0, -s * 0.48), s * 0.22, 0.0, TAU, 20, col, w)
			draw_line(c + Vector2(0, -s * 0.22), c + Vector2(0, s * 0.22), col, w)
			draw_line(c + Vector2(0, s * 0.22), c + Vector2(-s * 0.28, s * 0.62), col, w)
			draw_line(c + Vector2(0, s * 0.22), c + Vector2(s * 0.28, s * 0.62), col, w)
			draw_line(c + Vector2(-s * 0.34, 0), c + Vector2(s * 0.34, -s * 0.10), col, w)
		"reload":
			draw_arc(c, s * 0.56, -PI * 0.3, PI * 1.35, 28, col, w)
			var tip := c + Vector2.from_angle(-PI * 0.3) * s * 0.56
			draw_polyline(PackedVector2Array([tip + Vector2(-s * 0.26, -s * 0.06), tip, tip + Vector2(-s * 0.02, s * 0.28)]), col, w)
		"switch":
			draw_line(c + Vector2(-s * 0.52, -s * 0.24), c + Vector2(s * 0.52, -s * 0.24), col, w)
			draw_polyline(PackedVector2Array([c + Vector2(s * 0.24, -s * 0.48), c + Vector2(s * 0.52, -s * 0.24), c + Vector2(s * 0.24, 0)]), col, w)
			draw_line(c + Vector2(s * 0.52, s * 0.24), c + Vector2(-s * 0.52, s * 0.24), col, w)
			draw_polyline(PackedVector2Array([c + Vector2(-s * 0.24, 0), c + Vector2(-s * 0.52, s * 0.24), c + Vector2(-s * 0.24, s * 0.48)]), col, w)
		"melee":
			draw_line(c + Vector2(-s * 0.52, s * 0.52), c + Vector2(s * 0.52, -s * 0.52), col, w * 1.5)
			draw_line(c + Vector2(-s * 0.32, s * 0.05), c + Vector2(-s * 0.05, s * 0.32), col, w * 1.3)
		_:
			draw_circle(c, s * 0.3, col)
