class_name TouchControls
extends Control
## On-screen controls: a virtual stick on the left, buttons on the right.
## Feeds the same input actions as keyboard and gamepad, so gameplay code never
## knows which method is in use. Layout sits inside the safe area (ScreenFit).
## Shown on touch devices, and on desktop after the first touch or click on the screen.

const STICK_RADIUS := 26.0
const KNOB_RADIUS := 10.0
const DEADZONE := 0.3

var opacity := 0.6
var buttons := [
	{"action": "jump", "label": "TOUCH_JUMP", "radius": 20.0, "plate": "btn_big"},
	{"action": "action", "label": "TOUCH_ACT", "radius": 16.0, "plate": "btn_mid"},
	# shown once Christian has the sword and shield (stage 5)
	{"action": "attack", "label": "TOUCH_ATTACK", "radius": 14.0, "needs": "has_sword", "plate": "btn_small"},
	{"action": "block", "label": "TOUCH_BLOCK", "radius": 14.0, "needs": "has_shield", "plate": "btn_small"},
]
## Brass-and-oak sprites from the UI kit (UiKit), 2 art px per view px; drawn shapes if missing.
var _tex := {}
var _stick_finger := -1
var _stick_origin := Vector2.ZERO
var _stick_vec := Vector2.ZERO
var _button_fingers := {}   # finger index -> action


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = DisplayServer.is_touchscreen_available()
	InputSetup.device_changed.connect(func(d: String) -> void: visible = d == "touch" or DisplayServer.is_touchscreen_available())
	get_viewport().size_changed.connect(queue_redraw)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for n in ["btn_big", "btn_big_on", "btn_mid", "btn_mid_on", "btn_small", "btn_small_on", "ring", "knob",
			"glyph_jump", "glyph_action", "glyph_attack", "glyph_block"]:
		var t := UiKit.tex(n)
		if t:
			_tex[n] = t


func _active_buttons() -> Array:
	var flags: Dictionary = SaveSystem.data.get("flags", {})
	return buttons.filter(func(b: Dictionary) -> bool: return not b.has("needs") or flags.get(b["needs"], false))


func _layout() -> Dictionary:
	var safe := Rect2(ScreenFit.safe_rect())
	var stick_c := Vector2(safe.position.x + 44, safe.end.y - 44)
	var right := safe.end.x
	var bottom := safe.end.y
	var pos := {
		"jump": Vector2(right - 34, bottom - 36),
		"action": Vector2(right - 78, bottom - 26),
		"attack": Vector2(right - 62, bottom - 68),
		"block": Vector2(right - 104, bottom - 52),
	}
	return {"stick": stick_c, "buttons": pos}


func _input(event: InputEvent) -> void:
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag):
		return
	visible = true
	var p: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
	var lay := _layout()
	if event is InputEventScreenTouch:
		if event.pressed:
			for b: Dictionary in _active_buttons():
				if p.distance_to(lay["buttons"][b["action"]]) <= b["radius"] + 8.0:
					_button_fingers[event.index] = b["action"]
					Input.action_press(b["action"])
					queue_redraw()
					return
			if p.x < get_viewport_rect().size.x * 0.5 and _stick_finger == -1:
				_stick_finger = event.index
				_stick_origin = p
				_update_stick(p)
		else:
			if _button_fingers.has(event.index):
				Input.action_release(_button_fingers[event.index])
				_button_fingers.erase(event.index)
			elif event.index == _stick_finger:
				_stick_finger = -1
				_update_stick(_stick_origin)
		queue_redraw()
	elif event is InputEventScreenDrag and event.index == _stick_finger:
		_update_stick(p)
		queue_redraw()


func _update_stick(p: Vector2) -> void:
	_stick_vec = ((p - _stick_origin) / STICK_RADIUS).limit_length(1.0)
	_set_axis("move_left", "move_right", _stick_vec.x)
	_set_axis("move_up", "move_down", _stick_vec.y)


func _set_axis(neg: String, pos: String, v: float) -> void:
	Input.action_release(neg)
	Input.action_release(pos)
	if v <= -DEADZONE:
		Input.action_press(neg, absf(v))
	elif v >= DEADZONE:
		Input.action_press(pos, v)


func _sprite(name: String, c: Vector2, alpha: float, lift := 0.0) -> void:
	## Draws a kit sprite centred on c at half scale (whole view px, so no half-pixel blur).
	var t: Texture2D = _tex[name]
	var sz := t.get_size() * 0.5
	draw_texture_rect(t, Rect2((c - sz / 2.0 + Vector2(0, lift)).round(), sz), false, Color(1, 1, 1, alpha))


func _draw() -> void:
	if _tex.size() < 12:
		_draw_shapes()
		return
	var lay := _layout()
	var stick_c: Vector2 = _stick_origin if _stick_finger != -1 else lay["stick"]
	var held := _stick_finger != -1
	_sprite("ring", stick_c, opacity * (1.0 if held else 0.8))
	_sprite("knob", stick_c + _stick_vec * STICK_RADIUS, minf(1.0, opacity + 0.25))
	for b: Dictionary in _active_buttons():
		var c: Vector2 = lay["buttons"][b["action"]]
		var down: bool = b["action"] in _button_fingers.values()
		var plate: String = b["plate"] + ("_on" if down else "")
		# a pressed button sinks one pixel and lights up gold
		_sprite(plate, c, 1.0 if down else opacity, 1.0 if down else 0.0)
		_sprite("glyph_" + str(b["action"]), c, 1.0 if down else minf(1.0, opacity + 0.2), 1.0 if down else 0.0)


func _draw_shapes() -> void:
	var lay := _layout()
	var ink := Color("241a38", opacity)
	var parch := Color("f4ead5", opacity)
	var gold := Color("f0b94d", opacity)
	var stick_c: Vector2 = _stick_origin if _stick_finger != -1 else lay["stick"]
	draw_circle(stick_c, STICK_RADIUS, Color(ink, opacity * 0.6))
	draw_arc(stick_c, STICK_RADIUS, 0, TAU, 32, parch, 1.0)
	draw_circle(stick_c + _stick_vec * STICK_RADIUS, KNOB_RADIUS, parch)
	var font := get_theme_default_font()
	for b: Dictionary in _active_buttons():
		var c: Vector2 = lay["buttons"][b["action"]]
		var down: bool = b["action"] in _button_fingers.values()
		draw_circle(c, b["radius"], gold if down else Color(ink, opacity * 0.6))
		draw_arc(c, b["radius"], 0, TAU, 32, parch, 1.0)
		var label := tr(b["label"])
		var size := font.get_string_size(label, HORIZONTAL_ALIGNMENT_CENTER, -1, 8)
		draw_string(font, c + Vector2(-size.x / 2.0, 3), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, ink if down else parch)
