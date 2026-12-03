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
var _art_holder: Control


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


const KEY_ART := "res://assets/ui/title_c/keyart_2x.png"
const LOGO := "res://assets/ui/title_c/logo.png"
const LOGO_SCALE := 1.5
const PAN := 12.0   # px the scene drifts left and back


func _build_key_art() -> void:
	## Direction C title (design/style-tests/v2-c/README.md): Christian, hooded and burdened,
	## reading the Book on the road outside the City gate, with the wicket-gate light far off
	## on the left. He stands in the right half; the logo and menu sit over the sky and fields
	## on the left. Without the art the plain title stays.
	if not ResourceLoader.exists(KEY_ART):
		return
	$Background.visible = false
	$Ground.visible = false
	var holder := Control.new()
	_art_holder = holder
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
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(art)
	var tex_size := art.texture.get_size()
	var drift: Tween
	var place := func() -> void:
		# cover the view (with room to drift), right-aligned so Christian stays in frame
		var k := maxf(holder.size.y / tex_size.y, (holder.size.x + PAN) / tex_size.x)
		art.size = (tex_size * k).round()
		# Christian (about 70% across the art) stands about 76% across the view; the drift
		# moves left by PAN and back, so the art never shows an edge
		var x := clampf(holder.size.x * 0.76 - art.size.x * 0.70, holder.size.x - art.size.x + PAN, 0.0)
		art.position = Vector2(x, (holder.size.y - art.size.y) / 2.0).round()
		if drift:
			drift.kill()
		# a slow drift across the scene
		drift = create_tween().set_loops()
		drift.tween_property(art, "position:x", -PAN, 9.0).as_relative().set_trans(Tween.TRANS_SINE)
		drift.tween_property(art, "position:x", PAN, 9.0).as_relative().set_trans(Tween.TRANS_SINE)
	holder.resized.connect(place)
	place.call_deferred()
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
	logo.custom_minimum_size = logo.texture.get_size() * LOGO_SCALE
	logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	%Main.add_child(logo)
	%Main.move_child(logo, 0)
	%Sub.add_theme_color_override("font_outline_color", Color("1a1214"))
	%Sub.add_theme_constant_override("outline_size", 4)
	$Center/Stack/Main/Spacer.custom_minimum_size.y = 6
	# the menu moves to the left, over the sky and the road to the light
	$Center.anchor_right = 0.56
	UiKit.style_button(_primary)
	UiKit.style_button(_range)
	_primary.custom_minimum_size = Vector2(150, 30)
	_range.custom_minimum_size = Vector2(120, 22)


func _menu_width(full: bool) -> void:
	## The slot list needs the whole width; the main menu keeps to the left of Christian.
	if _art_holder:
		$Center.anchor_right = 1.0 if full else 0.56
		# the scene dims behind the slot list so the plates read
		create_tween().tween_property(_art_holder, "modulate", Color(0.5, 0.45, 0.5) if full else Color.WHITE, 0.25)


func _show_slots() -> void:
	_main.visible = false
	_slots.visible = true
	_menu_width(true)
	for c in _slots.get_children():
		c.queue_free()
	var head := Label.new()
	head.text = tr("TITLE_CHOOSE")
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_theme_font_size_override("font_size", 16)
	head.add_theme_color_override("font_color", Color("ffd98a"))
	head.add_theme_color_override("font_outline_color", Color("1a1214"))
	head.add_theme_constant_override("outline_size", 4)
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
		UiKit.style_button(b)
		b.pressed.connect(func() -> void: _start(slot))
		row.add_child(b)
		if not d.is_empty():
			var e := Button.new()
			e.text = tr("TITLE_ERASE")
			e.add_theme_font_size_override("font_size", 8)
			e.custom_minimum_size = Vector2(80, 28)
			UiKit.style_button(e)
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
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.custom_minimum_size = Vector2(100, 22)
	UiKit.style_button(back)
	back.pressed.connect(func() -> void:
		_slots.visible = false
		_main.visible = true
		_menu_width(false)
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
		_menu_width(false)
		_primary.grab_focus()
