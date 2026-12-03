extends Control
## Title and save-slot screen (wireframes: design/ui/wireframes.html).
## Continue resumes the most recent slot; otherwise the slot list opens.
## Every control works with touch, gamepad (focus) and keyboard.

const STAGE_SCENE := "res://scenes/stage.tscn"
const RANGE_SCENE := "res://scenes/test_range.tscn"

@onready var _main: VBoxContainer = %Main
@onready var _slots: VBoxContainer = %Slots
@onready var _primary: Button = %Primary
@onready var _range: Button = %Range
@onready var _info: Label = %Info
var _hold := {}   # slot -> seconds held on erase


func _ready() -> void:
	Audio.music("title")
	get_viewport().gui_focus_changed.connect(func(_c: Control) -> void: Audio.sfx("menu_move", -6.0))
	%Name.text = tr("TITLE_NAME")
	_build_key_art()
	%Sub.text = tr("TITLE_SUB")
	_info.text = Build.label()
	_range.text = tr("TITLE_TEST_RANGE")
	var recent := SaveSystem.most_recent_slot()
	_primary.text = tr("TITLE_CONTINUE") if recent >= 0 else tr("TITLE_BEGIN")
	_primary.pressed.connect(func() -> void:
		if recent >= 0:
			_start(recent)
		else:
			_show_slots())
	_range.pressed.connect(func() -> void: get_tree().change_scene_to_file(RANGE_SCENE))
	_slots.visible = false
	_primary.grab_focus.call_deferred()


const KEY_ART := "res://assets/ui/title_c/keyart.png"
const LOGO := "res://assets/ui/title_c/logo.png"
const ART_SCALE := 1.5   # 3 art pixels per key art pixel: fills a 294 px tall view, pixels stay square


func _build_key_art() -> void:
	## Direction C title (design/style-tests/v2-c/README.md): the pilgrim on the ridge above
	## the City, the Celestial City far off, the logo over the sunrise. Without the art the
	## plain title stays.
	if not ResourceLoader.exists(KEY_ART):
		return
	$Background.visible = false
	$Ground.visible = false
	var holder := Control.new()
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.clip_contents = true
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	move_child(holder, 0)
	var art := TextureRect.new()
	art.texture = load(KEY_ART)
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_SCALE
	art.size = art.texture.get_size() * ART_SCALE
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(art)
	var place := func() -> void:
		art.position = ((holder.size - art.size) / 2.0).round()
	holder.resized.connect(place)
	place.call_deferred()
	# a slow drift across the scene, a few pixels either way
	var t := create_tween().set_loops()
	t.tween_property(art, "position:x", 12.0, 9.0).as_relative().set_trans(Tween.TRANS_SINE)
	t.tween_property(art, "position:x", -12.0, 9.0).as_relative().set_trans(Tween.TRANS_SINE)
	# warm motes rising in the sunrise
	var motes := CPUParticles2D.new()
	motes.amount = 28
	motes.lifetime = 9.0
	motes.preprocess = 9.0
	motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	motes.emission_rect_extents = Vector2(380, 10)
	motes.direction = Vector2(0.2, -1)
	motes.spread = 25.0
	motes.gravity = Vector2.ZERO
	motes.initial_velocity_min = 4.0
	motes.initial_velocity_max = 10.0
	motes.scale_amount_min = 1.0
	motes.scale_amount_max = 1.0
	motes.color = Color("ffd98a")
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.add_point(0.3, Color(1, 1, 1, 0.8))
	fade.set_color(fade.get_point_count() - 1, Color(1, 1, 1, 0))
	motes.color_ramp = fade
	holder.add_child(motes)
	holder.resized.connect(func() -> void: motes.position = Vector2(holder.size.x / 2.0, holder.size.y + 4))
	# the logo in place of the text title
	%Name.visible = false
	var logo := TextureRect.new()
	logo.texture = load(LOGO)
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_SCALE
	logo.custom_minimum_size = logo.texture.get_size() * ART_SCALE
	logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	%Main.add_child(logo)
	%Main.move_child(logo, 0)
	%Sub.add_theme_color_override("font_outline_color", Color("1a1214"))
	%Sub.add_theme_constant_override("outline_size", 4)
	$Center/Stack/Main/Spacer.custom_minimum_size.y = 6


func _show_slots() -> void:
	_main.visible = false
	_slots.visible = true
	for c in _slots.get_children():
		c.queue_free()
	var head := Label.new()
	head.text = tr("TITLE_CHOOSE")
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_theme_font_size_override("font_size", 16)
	_slots.add_child(head)
	var first: Button
	for slot in SaveSystem.SLOTS:
		var d := SaveSystem.peek(slot)
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 6)
		var b := Button.new()
		b.custom_minimum_size = Vector2(240, 28)
		b.add_theme_font_size_override("font_size", 8)
		if d.is_empty():
			b.text = "%s · %s" % [tr("TITLE_SLOT") % (slot + 1), tr("TITLE_EMPTY")]
		else:
			var stage := str(d.get("stage", "stage1"))
			var where := tr(stage.to_upper() + "_TITLE")
			if d.get("flags", {}).get(stage + "_complete", false):
				where = tr("TITLE_SLOT_DONE") % where
			b.text = "%s · %s" % [tr("TITLE_SLOT") % (slot + 1), tr("TITLE_SLOT_INFO") % [where, d.get("light", []).size(), d.get("scrolls", []).size()]]
		b.pressed.connect(func() -> void: _start(slot))
		row.add_child(b)
		if not d.is_empty():
			var e := Button.new()
			e.text = tr("TITLE_ERASE")
			e.add_theme_font_size_override("font_size", 8)
			e.custom_minimum_size = Vector2(80, 28)
			e.button_down.connect(func() -> void: _hold[slot] = 0.0)
			e.button_up.connect(func() -> void: _hold.erase(slot))
			e.set_meta("slot", slot)
			row.add_child(e)
		_slots.add_child(row)
		if first == null:
			first = b
	var back := Button.new()
	back.text = tr("TITLE_BACK")
	back.add_theme_font_size_override("font_size", 8)
	back.pressed.connect(func() -> void:
		_slots.visible = false
		_main.visible = true
		_primary.grab_focus())
	_slots.add_child(back)
	first.grab_focus.call_deferred()


func _process(delta: float) -> void:
	# Erase needs a 1.5 s hold so a child cannot wipe a game with one tap.
	for slot: int in _hold.keys():
		_hold[slot] += delta
		if _hold[slot] >= 1.5:
			_hold.erase(slot)
			SaveSystem.erase(slot)
			_show_slots()
			return


func _start(slot: int) -> void:
	Audio.sfx("menu_select")
	SaveSystem.select(slot)
	var stage := str(SaveSystem.data.get("stage", "stage1"))
	if SaveSystem.data.get("flags", {}).get(stage + "_complete", false):
		# The last stage built so far is finished: replay it from its start.
		SaveSystem.data["checkpoint"] = ""
		SaveSystem.data["flags"].erase(stage + "_complete")
	Level.requested_id = _test_level() if _test_level() != "" else stage
	get_tree().change_scene_to_file(STAGE_SCENE)


func _test_level() -> String:
	## A web build opened as index.html?level=proto_a starts that level instead (style tests).
	if not OS.has_feature("web"):
		return ""
	var id := str(JavaScriptBridge.eval("new URLSearchParams(location.search).get('level') || ''", true))
	return id if id.is_valid_identifier() and FileAccess.file_exists("res://data/levels/%s.json" % id) else ""


func _unhandled_input(event: InputEvent) -> void:
	if _slots.visible and event.is_action_pressed("pause"):
		_slots.visible = false
		_main.visible = true
		_primary.grab_focus()
