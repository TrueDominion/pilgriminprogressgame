class_name Level
extends Node2D
## Builds and runs a stage from res://data/levels/<id>.json (greybox geometry, NPCs,
## signs, checkpoints, Scrolls, Light, exit). All text is translation keys.
## Saving: SaveSystem holds the active slot; checkpoints and pickups write to it.

const TILE := 16
const PLAYER_SCENE := preload("res://scenes/player.tscn")
const LEVEL_DIR := "res://data/levels/"

@export var level_id := "stage1"
## Set before changing to the stage scene to load another stage (title, stage exits).
static var requested_id := ""
## Set when a stage hands straight on to the next at a checkpoint (def "next_entry"): the next
## stage opens without its title card, as one journey.
static var _handed_on := false

var def: Dictionary
var player: Player
var light_count := 0
var _checkpoint_pos := Vector2.ZERO
var _checkpoint_id := ""
var _fading := false
var _busy := false               # a scripted scene is running
var _hidden := {}                # id -> Array[Node2D]
var _interactables: Array = []   # [{pos, kind, data}]
var _focus: Dictionary = {}      # the interactable in range, if any
var _follower: Node2D
var _playtime_start := 0.0
var _gloom: CanvasModulate
var hazards: Hazards
var _lamps: HopeLamps
var _dust: Polygon2D             # the dusty parlour (stage 4): hides its route until settled
var _permanent := {}             # hidden group id -> true when a reveal never fades
var _targets: Array = []         # sword targets: {id, rect, hp, node} or moving ones {node, offset, size, handler}
var boss: Node2D                 # the stage's boss while the fight is on (Apollyon)
var _barriers: Array = []        # {node, open_when}
var _warm: CanvasModulate        # the arbour's drowsy warmth (stage 5)
var _dark: CanvasModulate        # the Valley of the Shadow (stage 6): near black outside the lamp
var _lamp: PointLight2D          # Christian's lamp, the only light in the dark
var _fill: ColorRect             # the colour behind the backdrop (sits outside the world's canvas)
var _wind_t := 0.0
var _sil := false                # direction A (design/art-bible-v2.md): silhouettes, smooth hi-res rendering
var _layered := false            # direction C (design/style-tests/v2-c/README.md): art at 2x density, layered ground
const EDGE_SHADER := preload("res://scripts/eroded_edge.gdshader")
var _art := 0.5                  # world px per art px for direction C art (def "art_scale")
const INK := Color("07050b")     # the silhouette black
const RIM := Color(1.0, 0.78, 0.48, 0.35)   # warm light along the top edge of silhouettes

@onready var _camera: Camera2D = $Camera
@onready var _world: Node2D = $World
@onready var _hud_stats: Label = %HudStats
@onready var _prompt: Label = %Prompt
@onready var _fade: ColorRect = %Fade
@onready var _card: Label = %StageCard


func _ready() -> void:
	if requested_id != "":
		level_id = requested_id
	def = JSON.parse_string(FileAccess.get_file_as_string(LEVEL_DIR + level_id + ".json"))
	_sil = str(def.get("style", "")) == "silhouette"
	_layered = str(def.get("style", "")) == "layered"
	_art = float(def.get("art_scale", 0.5))
	_set_view(_sil)
	if SaveSystem.data.is_empty():
		SaveSystem.select(0)
	# what a player always brings to this stage (the burden off, the Roll), set the first
	# time it starts so a stage can also be opened on its own; later losses (the arbour) stay
	var flags: Dictionary = SaveSystem.data.get("flags", {})
	if not flags.get(level_id + "_entered", false):
		for f: String in def.get("assumes", []):
			flags[f] = true
		flags[level_id + "_entered"] = true
		SaveSystem.data["flags"] = flags
	_build()
	_spawn_player()
	_update_hud()
	_guide_mode.call_deferred()
	_playtime_start = Time.get_ticks_msec() / 1000.0
	Audio.music(str(def.get("music", level_id)))
	if def.has("intro") and str(SaveSystem.data.get("checkpoint", "")) == "" and not SaveSystem.data.get("flags", {}).get(level_id + "_intro", false):
		_run_intro()
	elif _handed_on:
		_handed_on = false
	else:
		_show_card()


func _guide_mode() -> void:
	## Art tooling (web only): ?guide=1 hides the HUD, touch controls and Christian so the
	## screen can be captured as a layout guide for painted panels; ?guide=2 also hides the
	## distant layers and paints the sky magenta (the near plane alone, ready to key).
	if not OS.has_feature("web"):
		return
	var g := str(JavaScriptBridge.eval("new URLSearchParams(location.search).get('guide') || ''", true))
	if g == "":
		return
	$HUD.visible = false
	player.visible = false
	for c in get_children() + _camera.get_children():
		if c is CPUParticles2D or (g == "2" and c is Parallax2D and c.z_index < 20):
			c.visible = false
	if g == "2" and _fill:
		_fill.color = Color("ff00ff")


func _set_view(smooth: bool) -> void:
	## Pixel stages draw at 480x270 scaled by whole numbers; a silhouette stage draws at the
	## screen's own resolution with smooth filtering (the world keeps the same units).
	var root := get_tree().root
	ScreenFit.smooth = smooth
	root.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR if smooth else Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	root.snap_2d_transforms_to_pixel = not smooth
	root.snap_2d_vertices_to_pixel = not smooth


func _exit_tree() -> void:
	if _sil:
		_set_view(false)   # the title and the pixel stages expect the pixel view


# ------------------------------------------------------------------ building

func _tile_pos(tx: float, h: float) -> Vector2:
	return Vector2(tx * TILE, -h * TILE)


func _rect_poly(r: Rect2, colour: Color, parent: Node = _world) -> Polygon2D:
	var p := Polygon2D.new()
	p.polygon = PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	p.color = colour
	parent.add_child(p)
	return p


func _tex(name: String) -> Texture2D:
	# "env" lets a greybox stage borrow another stage's art until its own exists
	var path := "res://assets/env/%s/%s.png" % [def.get("env", level_id), name]
	return load(path) if ResourceLoader.exists(path) else null


func _tex_poly(r: Rect2, tex: Texture2D, parent: Node = _world, fallback := Color("4a3020")) -> Polygon2D:
	var p := _rect_poly(r, Color.WHITE if tex else fallback, parent)
	if tex:
		p.texture = tex
		p.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		p.uv = p.polygon   # world-aligned, so neighbouring blocks continue the same texture
	return p


func _sprite(name: String, bottom_centre: Vector2, parent: Node = _world) -> Sprite2D:
	var tex := _tex(name)
	if tex == null:
		return null
	var spr := Sprite2D.new()
	spr.texture = tex
	spr.centered = false
	spr.position = (bottom_centre - Vector2(tex.get_width() / 2.0, tex.get_height())).round()
	if _sil:
		spr.self_modulate = INK
	parent.add_child(spr)
	return spr


func _ground_h(x0: float, x1: float) -> float:
	## Height of the plain ground under a prop block (for placing crates and carts on it).
	var best := 0.0
	for s: Array in def["solids"]:
		if s.size() < 4 and s[0] < x1 and s[1] > x0:
			best = maxf(best, s[2])
	return best


func _solid(x0: float, x1: float, h: float, kind := "") -> void:
	var rect := Rect2(x0 * TILE, -h * TILE, (x1 - x0) * TILE, (h + 12) * TILE)
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = rect.size
	shape.shape = rs
	shape.position = rect.get_center()
	body.add_child(shape)
	_world.add_child(body)
	if _layered:
		_layered_solid(x0, x1, h, kind)
		return
	if _sil and kind != "invisible":
		var base := _ground_h(x0, x1) if kind in ["crates", "cart", "hedge", "cover"] else -12.0
		_ink_rect(Rect2(x0 * TILE, -h * TILE, (x1 - x0) * TILE, (h - base) * TILE))
		return
	match kind:
		"invisible":
			return
		"wall":
			_tex_poly(rect, _tex("tex_stone_wall"))
		"crates":
			var base := _ground_h(x0, x1)
			var r := Rect2(x0 * TILE, -h * TILE, (x1 - x0) * TILE, (h - base) * TILE)
			_rect_poly(r, Color("241a38"))
			_tex_poly(r.grow(-1), _tex("tex_planks"))
			_rect_poly(Rect2(r.position + Vector2(1, 1), Vector2(r.size.x - 2, 1)), Color("c9b48a"))
		"cart":
			var base := _ground_h(x0, x1)
			_sprite("prop_cart", Vector2((x0 + x1) * TILE / 2.0, -base * TILE))
		"hedge", "cover":
			# hedges (narrow way) and rocks (cover from arrows); drawn plainly until their art exists
			var base := _ground_h(x0, x1)
			var r := Rect2(x0 * TILE, -h * TILE, (x1 - x0) * TILE, (h - base) * TILE)
			var fill := Color("3f5a34") if kind == "hedge" else Color("6c677d")
			var tex := _tex("tex_hedge" if kind == "hedge" else "tex_rock")
			_rect_poly(r, Color("241a38"))
			if tex:
				_tex_poly(r.grow(-1), tex)
			else:
				_rect_poly(r.grow(-1), fill)
				_rect_poly(Rect2(r.position + Vector2(1, 1), Vector2(r.size.x - 2, 2)), fill.lightened(0.25))
		_:
			var field: bool = x0 >= float(def.get("field_from", 99999))
			_tex_poly(Rect2(rect.position + Vector2(0, 12), rect.size - Vector2(0, 12)), _tex("tex_field" if field else "tex_earth"))
			_tex_poly(Rect2(rect.position, Vector2(rect.size.x, 16)), _tex("tex_grass_top" if field else "tex_street_top"), _world, Color("6c677d"))


func _platform(x0: float, x1: float, h: float, parent: Node = _world, colour := Color("8a5a34")) -> Node2D:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = Vector2((x1 - x0) * TILE, 4)
	shape.shape = rs
	shape.one_way_collision = true
	shape.position = Vector2((x0 + x1) * TILE / 2.0, -h * TILE + 2)
	body.add_child(shape)
	parent.add_child(body)
	if _layered and colour == Color("8a5a34"):
		pass   # drawn by _layered_platform (its look is the platform's 4th element)
	elif _sil and colour == Color("8a5a34"):
		_ink_rect(Rect2(x0 * TILE, -h * TILE, (x1 - x0) * TILE, 4), body)
	else:
		_rect_poly(Rect2(x0 * TILE, -h * TILE, (x1 - x0) * TILE, 4), colour, body)
	return body


func _ink_rect(r: Rect2, parent: Node = _world) -> void:
	## A silhouette block: black, with a thin warm rim of light along its top edge.
	_rect_poly(r, INK, parent)
	_rect_poly(Rect2(r.position, Vector2(r.size.x, 0.75)), RIM, parent)


func _label(text: String, pos: Vector2, colour := Color("c9b48a")) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 8)
	l.add_theme_color_override("font_color", colour)
	l.position = pos
	_world.add_child(l)
	return l


func _area(pos: Vector2, size: Vector2, on_enter: Callable) -> Area2D:
	var a := Area2D.new()
	var s := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = size
	s.shape = rs
	a.add_child(s)
	a.position = pos
	if on_enter.is_valid():
		a.body_entered.connect(func(b: Node) -> void: if b is Player: on_enter.call())
	_world.add_child(a)
	return a


func _build() -> void:
	_build_backdrop()
	for d: Dictionary in def.get("decor", []):
		match str(d["kind"]):
			"house":
				var r := Rect2(d["x"] * TILE, -d["top"] * TILE, (d["x1"] - d["x"]) * TILE, (d["top"] - d["h"]) * TILE)
				var wall := _tex_poly(r, _tex("tex_timber"), _world, Color("352a52"))
				wall.modulate = Color(0.75, 0.7, 0.85)
			"fire", "cross", "sepulchre", "walls", "lion":
				_draw_decor(d)
			_:
				_sprite("prop_" + str(d["kind"]), _tile_pos(d["x"], d["h"]))
	for pr: Dictionary in def.get("props", []):
		_sprite("prop_" + str(pr["prop"]), _tile_pos(pr["x"], pr["h"]))
	# plain ground first, then crates and carts drawn on top of it
	for s: Array in def["solids"]:
		if s.size() < 4 or s[3] == "wall":
			_solid(s[0], s[1], s[2], s[3] if s.size() > 3 else "")
	for s: Array in def["solids"]:
		if s.size() > 3 and s[3] != "wall":
			_solid(s[0], s[1], s[2], s[3])
	for p: Array in def.get("platforms", []):
		var plat := _platform(p[0], p[1], p[2])
		if _layered:
			_layered_platform(p, plat)
		if p.size() > 3 and p[3] == "slab" and _tex("tex_rock"):
			# a stone slab over a rock: the shelter from arrows (stage 3)
			var slab := Rect2(p[0] * TILE, -p[2] * TILE, (p[1] - p[0]) * TILE, 6)
			_rect_poly(slab.grow(1), Color("241a38"), plat)
			_tex_poly(slab, _tex("tex_rock"), plat)
	for t: Dictionary in def.get("terrain", []):
		_terrain(t)
	for m: Array in def.get("mud", []):
		_add_mud(m[0], m[1], m[2])
	for m: Array in def.get("deep_mud", []):
		_mud_surface(m[0], m[1], -0.4, Color("2a1d16"))
	if def.has("gloom"):
		_gloom = CanvasModulate.new()
		add_child(_gloom)
	if def.has("dark"):
		_build_dark()
	for b: Array in def.get("blocks", []):
		_block(b[0], b[1], b[2], b[3])
	for hd: Dictionary in def.get("hidden", []):
		var nodes: Array = []
		for p: Array in hd.get("platforms", []):
			var n := _platform(p[0], p[1], p[2], _world, Color("f0b94d"))
			n.process_mode = Node.PROCESS_MODE_DISABLED
			n.visible = false
			nodes.append(n)
		for s: Array in hd.get("solids", []):
			# a hidden full block (a step that appears): drawn gold like the Book's ledges
			var n := _block(s[0], s[1], s[2], -12.0, Color("c99a3b"))
			if hd.has("prop"):
				_sprite("prop_" + str(hd["prop"]), Vector2((s[0] + s[1]) * TILE / 2.0, -float(s[2]) * TILE), n)
			n.process_mode = Node.PROCESS_MODE_DISABLED
			n.visible = false
			nodes.append(n)
		_hidden[hd["id"]] = nodes
		if hd.get("permanent", false):
			_permanent[hd["id"]] = true
		if SaveSystem.data.get("flags", {}).get("%s_revealed_%s" % [level_id, hd["id"]], false):
			_reveal.call_deferred(hd["id"])
	if def.has("dust"):
		var d: Dictionary = def["dust"]
		_dust = _rect_poly(Rect2(d["x0"] * TILE, -d["top"] * TILE, (d["x1"] - d["x0"]) * TILE, d["top"] * TILE + 4),
			Color(0.55, 0.47, 0.36, 0.78))
		_dust.z_index = 5
		if SaveSystem.data.get("flags", {}).get("%s_revealed_%s" % [level_id, d["group"]], false):
			_dust.visible = false
	for it: Dictionary in def.get("items", []):
		_add_item(it)
	for t: Dictionary in def.get("targets", []):
		_add_target(t)
	for b: Dictionary in def.get("barriers", []):
		_add_barrier(b)
	for r: Dictionary in def.get("rests", []):
		var rp := _tile_pos(r["x"] + 0.5, r["h"])
		_sprite("prop_" + str(r.get("look", "bench")), rp)
		_interactables.append({"pos": rp, "kind": "rest", "data": r})
		var f: Dictionary = SaveSystem.data.get("flags", {})
		if f.get("%s_roll_lost" % level_id, false) and not f.get("has_roll", false):
			_add_item(_roll_item(r))   # left behind before a reload
	var saved_light: Array = SaveSystem.data.get("light", [])
	var saved_scrolls: Array = SaveSystem.data.get("scrolls", [])
	var flags: Dictionary = SaveSystem.data.get("flags", {})
	# Light motes along parabolic arcs
	for arc: Array in def.get("light_arcs", []):
		var n: int = arc[3]
		for i in n:
			# id from the arc's position, not its list index, so inserting a section does not
			# change which motes an existing save remembers
			var id := "%s_l%d_%d_%d" % [level_id, int(arc[0]), int(arc[2]), i]
			if id in saved_light:
				light_count += 1
				continue
			var t := (i + 0.5) / float(n)
			var x: float = lerpf(arc[0], arc[1], t)
			var lift := 1.2 + 1.2 * sin(t * PI)
			_add_light(id, _tile_pos(x, arc[2] + lift))
	for s: Dictionary in def.get("scrolls", []):
		if s["id"] in saved_scrolls:
			continue
		if s.has("requires_flag") and not flags.get(s["requires_flag"], false):
			continue
		_add_scroll(s["id"], _tile_pos(s["x"] + 0.5, s["h"] + 1))
	for c: Dictionary in def.get("checkpoints", []):
		_add_checkpoint(c)
	for npc: Dictionary in def.get("npcs", []):
		_add_npc(npc, flags)
	if _follower and flags.get(level_id + "_obstinate", false):
		_follower.set_meta("following", true)
	for sg: Dictionary in def.get("signs", []):
		_add_sign(sg)
	for ev: Dictionary in def.get("events", []):
		_add_event(ev, flags)
	if def.has("rocks") or def.has("arrows") or def.has("throwers") or def.has("swipes") or def.has("boss"):
		hazards = Hazards.new()
		_world.add_child(hazards)
		hazards.setup(self)
	var ex: Dictionary = def["exit"]
	if not ex.get("knock", false):
		_rect_poly(Rect2(ex["x"] * TILE, -ex["h"] * TILE - 48, 6, 48), Color("f0b94d"))
	if ex.get("knock", false):
		# a gate: the stage ends when Christian knocks (Action), not by walking in
		_interactables.append({"pos": _tile_pos(ex["x"] - 0.5, ex["h"]), "kind": "knock", "data": ex})
	else:
		_area(_tile_pos(ex["x"], ex["h"]) + Vector2(0, -24), Vector2(16, 48), _on_exit)
	var b: Array = def["bounds"]
	_camera.limit_left = int(b[0] * TILE)
	_camera.limit_right = int(b[1] * TILE)
	_camera.limit_bottom = int(def.get("camera_bottom", 6 * TILE))   # lower: less ground on screen


var _town_layers: Array[Parallax2D] = []
var _field_layers: Array[Parallax2D] = []


func _layer(name: String, scroll: Vector2, bottom_y: float) -> Parallax2D:
	var tex := _tex("layer_" + name)
	var px := Parallax2D.new()
	px.scroll_scale = scroll
	if def.get("backdrop_fixed_y", false):
		# a vertical stage (the hill): the backdrop keeps its place on screen as Christian
		# climbs, instead of sliding away below him. A layer that does not scroll is placed
		# from the top of the screen, so add where the screen top is when standing at h 0.
		px.scroll_scale.y = 0.0
		px.scroll_offset.y = 40.0 + get_viewport_rect().size.y / 2.0
	add_child(px)
	move_child(px, 0)
	if tex == null:
		return px
	px.repeat_size = Vector2(tex.get_width(), 0)
	px.repeat_times = 4
	var spr := Sprite2D.new()
	spr.texture = tex
	spr.centered = false
	spr.position = Vector2(0, bottom_y - tex.get_height())
	px.add_child(spr)
	return px


func _build_backdrop() -> void:
	if _sil or _layered:
		_build_backdrop_sil()
		if _layered:
			_build_sprites()
			_build_panels()
		return
	# Parallax: sky, distant city, street houses, near walls (back to front). Layers are
	# mirrored copies, so they repeat without a seam. The town layers fade out past the gate.
	var sky := CanvasLayer.new()
	sky.layer = -10
	add_child(sky)
	var fill := ColorRect.new()
	_fill = fill
	fill.set_anchors_preset(Control.PRESET_FULL_RECT)
	fill.color = Color(str(def.get("fill", "1d1530")))   # behind every layer; a hillside green on the climb
	sky.add_child(fill)
	# added back to front with move_child(0), so add the nearest first. A stage can move
	# each layer's bottom edge and tint it: "backdrop": {"near": [bottom_y, brightness], ...}
	var bd: Dictionary = def.get("backdrop", {})
	var near := _layer("near", Vector2(0.75, 1.0), _bd_y(bd, "near", 6))
	_town_layers.append(near)
	_town_layers.append(_layer("mid", Vector2(0.45, 1.0), _bd_y(bd, "mid", 2)))
	_field_layers.append(_layer("fields", Vector2(0.45, 1.0), _bd_y(bd, "fields", 4)))
	var far := _layer("far", Vector2(0.2, 0.7), _bd_y(bd, "far", -60))
	for pair in [["near", near], ["far", far]]:
		if bd.has(pair[0]) and (bd[pair[0]] as Array).size() > 1:
			var v: float = bd[pair[0]][1]
			(pair[1] as Parallax2D).modulate = Color(v, v, v * 1.05)   # town fade sets only alpha
	var light := Parallax2D.new()
	light.scroll_scale = Vector2(0.05, 0.5)
	add_child(light)
	move_child(light, 0)
	var glow := Polygon2D.new()
	glow.polygon = PackedVector2Array([Vector2(0, -4), Vector2(4, 0), Vector2(0, 4), Vector2(-4, 0)])
	glow.color = Color("fff2c2")
	glow.position = Vector2(520, -120)
	light.add_child(glow)
	_layer("sky", Vector2(0.05, 0.5), _bd_y(bd, "sky", -40))


func _build_backdrop_sil() -> void:
	## def "layers", back to front: {"name", "scroll": [x, y], "bottom": world y of the
	## layer's bottom edge, "scale": texture px to world px, "tint": colour (fog: farther is
	## lighter), "glow": window light strength, "base": height in world px of a solid band behind the
	## layer's lower part, "front": true to draw over the world}.
	## Textures: assets/env/<env>_v2/layer_<name>.png (tools/build_v2_layers.py).
	var sky := CanvasLayer.new()
	sky.layer = -10
	add_child(sky)
	_fill = ColorRect.new()
	_fill.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fill.color = Color(str(def.get("fill", "1d1530")))
	sky.add_child(_fill)
	var dir := "res://assets/env/%s_v2/" % def.get("env", level_id)
	if _layered:
		dir = "res://assets/env/%s/" % def.get("env", level_id)   # direction C: layers sit with the other art
	var order := 0
	for l: Dictionary in def.get("layers", []):
		var path: String = dir + ("%s.png" if _layered else "layer_%s.png") % l["name"]
		if not ResourceLoader.exists(path):
			continue
		var tex: Texture2D = load(path)
		var sc := float(l.get("scale", 0.25))
		var px := Parallax2D.new()
		px.scroll_scale = Vector2(l["scroll"][0], l["scroll"][1])
		px.repeat_size = Vector2(tex.get_width() * sc, 0)
		px.repeat_times = maxi(3, ceili(float(ScreenFit.max_view.x) / px.repeat_size.x) + 2)   # narrow layers still cover the widest view
		if l.get("front", false):
			px.z_index = 20
			add_child(px)
		else:
			add_child(px)
			move_child(px, order)
			order += 1
		if l.has("base"):
			# a solid band behind the layer's lower part, so no sky shows between buildings
			var band := Polygon2D.new()
			var top := float(l["bottom"]) - float(l["base"])
			band.polygon = PackedVector2Array([Vector2(0, top), Vector2(px.repeat_size.x, top),
				Vector2(px.repeat_size.x, top + 400), Vector2(0, top + 400)])
			band.color = Color(str(l.get("base_colour", l.get("tint", "000000"))))
			px.add_child(band)
		var spr := Sprite2D.new()
		spr.texture = tex
		spr.centered = false
		spr.scale = Vector2(sc, sc)
		if str(l.get("filter", "")) == "linear":
			spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR   # a soft painted sky behind the pixels
		spr.position = Vector2(0, float(l["bottom"]) - tex.get_height() * sc)
		if l.has("tint"):
			spr.modulate = Color(str(l["tint"]))
		px.add_child(spr)
		var glow_path: String = dir + "layer_%s_glow.png" % l["name"]
		if l.get("glow", 0.0) > 0.0 and ResourceLoader.exists(glow_path):
			var g := Sprite2D.new()
			g.texture = load(glow_path)
			g.centered = false
			g.scale = spr.scale
			g.position = spr.position
			g.modulate = Color(1, 1, 1, float(l["glow"]))
			var mat := CanvasItemMaterial.new()
			mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			g.material = mat
			px.add_child(g)
			var t := create_tween().set_loops()   # candlelight: a slow, uneven breathing
			t.tween_property(g, "modulate:a", float(l["glow"]) * 0.8, 1.7).set_trans(Tween.TRANS_SINE)
			t.tween_property(g, "modulate:a", float(l["glow"]), 2.3).set_trans(Tween.TRANS_SINE)
	if def.has("embers"):
		_add_embers(def["embers"])


func _add_embers(e: Dictionary) -> void:
	## Drifting embers and ash across the screen, carried by the camera.
	var p := CPUParticles2D.new()
	p.amount = int(e.get("amount", 40))
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(300, 170)
	p.direction = Vector2(0.4, -1)
	p.spread = 35.0
	p.gravity = Vector2(6, -4)
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 12.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.4
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.7, 0.35, 0.0))
	ramp.add_point(0.2, Color(1.0, 0.72, 0.38, 0.9))
	ramp.set_color(ramp.get_point_count() - 1, Color(1.0, 0.5, 0.25, 0.0))
	p.color_ramp = ramp
	p.z_index = 15
	_camera.add_child(p)


# ------------------------------------------------------------------ direction C: layered ground

func _env_tex(name: String) -> Texture2D:
	var path := "res://assets/env/%s/%s.png" % [def.get("env", level_id), name]
	return load(path) if ResourceLoader.exists(path) else null


func _art_sprite(name: String, pos: Vector2, parent: Node = _world, flip := false, anchor := Vector2(0.5, 1.0)) -> Sprite2D:
	## A direction C sprite at art scale; pos is where its anchor sits (default: bottom centre).
	var tex := _env_tex(name)
	if tex == null:
		return null
	var spr := Sprite2D.new()
	spr.texture = tex
	spr.centered = false
	spr.scale = Vector2(_art, _art)
	spr.flip_h = flip
	spr.position = pos - Vector2(tex.get_width(), tex.get_height()) * _art * anchor
	parent.add_child(spr)
	return spr


func _strip(name: String, x0: float, x1: float, top: float, parent: Node = _world) -> Sprite2D:
	## A texture repeated across [x0, x1] (world px), anchored to the world so it never slides.
	var tex := _env_tex(name)
	if tex == null:
		return null
	var spr := Sprite2D.new()
	spr.texture = tex
	spr.centered = false
	spr.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	spr.region_enabled = true
	spr.region_rect = Rect2(x0 / _art, 0, (x1 - x0) / _art, tex.get_height())
	spr.scale = Vector2(_art, _art)
	spr.position = Vector2(x0, top)
	parent.add_child(spr)
	return spr


func _ground_mat(spr: Sprite2D, opts: Dictionary) -> void:
	## scripts/eroded_edge.gdshader on a direction C ground piece: crumbled ends, dithered seams.
	if spr == null:
		return
	var mat := ShaderMaterial.new()
	mat.shader = EDGE_SHADER
	var size := spr.region_rect.size if spr.region_enabled else spr.texture.get_size()
	mat.set_shader_parameter("len_px", size.x)
	mat.set_shader_parameter("height_px", size.y)
	for k: String in opts:
		mat.set_shader_parameter(k, opts[k])
	spr.material = mat


func _plain(s: Array) -> bool:
	return s.size() < 4 or str(s[3]) == ""


func _layered_solid(x0: float, x1: float, h: float, kind: String) -> void:
	## Plain ground: the street in cross-section (cobbles over earth and brick), dark fill
	## below, and a crumbling end with roots wherever the ground stops. Other kinds are
	## props standing on the ground (their texture has the kind's name).
	if kind == "invisible" or kind == "wall":
		return
	var gd: Dictionary = def.get("ground", {})
	if kind != "":
		_art_sprite(kind, Vector2((x0 + x1) * TILE / 2.0, -_ground_h(x0, x1) * TILE + 1.0))
		return
	var top := -h * TILE
	var right := true
	var left := true
	var lower_left := false   # a step down to more street on the left, not a drop
	var higher_right := false # the next street up is on the right: run the earth on under it
	for o: Array in def["solids"]:
		if not _plain(o):
			continue
		if is_equal_approx(float(o[0]), x1) and float(o[2]) >= h:
			right = false
			higher_right = float(o[2]) > h
		if is_equal_approx(float(o[1]), x0):
			lower_left = float(o[2]) < h
			left = lower_left
	_strip(str(gd.get("tex", "ground")), x0 * TILE, x1 * TILE + (16.0 if higher_right else 0.0), top)
	var gtex := _env_tex(str(gd.get("tex", "ground")))
	var depth := gtex.get_height() * _art if gtex else 0.0
	var bottom := top + depth
	if gd.has("under"):
		# what lies under the street: foundations, roots, stones, a lower dirt floor. Raised
		# street gets a second strip at the floor's own level so the floor runs through.
		var own := top + depth - float(gd.get("under_overlap", 2))
		var floor_top := float(gd.get("under_floor", own))
		var parts := []   # [texture name, top], drawn in order
		var fade := float(gd.get("under_fade", 6))
		if own < floor_top - 1.0 and gd.has("under_fill"):
			# raised street: the shared floor runs level, and earth is stacked above it up to
			# this street, each piece dissolving into the one below
			# fill pieces stacked upward from just below the floor's top until the street's own
			# strip covers the rest; then the floor, whose dithered top lands on fill
			var fh := _env_tex(str(gd["under_fill"])).get_height() * _art
			var ground_bottom := own + float(gd.get("under_overlap", 2))
			var skip := float(gd.get("under_floor_skip", 0))   # art rows of the floor strip's top left out
			var y := floor_top + skip * _art + fade * _art + 2.0 - fh
			var fills := []
			while true:
				fills.push_front([str(gd["under_fill"]), y])
				if y <= ground_bottom:
					break
				y -= fh - fade * _art
			parts.append_array(fills)
			parts.append([str(gd["under"]), floor_top + skip * _art, skip])
		else:
			parts.append([str(gd["under"]), own])
		for part: Array in parts:
			var u := _strip(part[0], x0 * TILE, x1 * TILE + (16.0 if higher_right else 0.0), part[1])
			if u == null:
				continue
			if part.size() > 2 and float(part[2]) > 0.0:
				u.region_rect.position.y = float(part[2])
				u.region_rect.size.y -= float(part[2])
			bottom = maxf(bottom, part[1] + u.region_rect.size.y * _art)
			var cut_left: bool = left and not lower_left
			var opts := {"fade_top": fade}
			if lower_left:
				opts["fade_left"] = float(gd.get("under_side_fade", 10))   # melt into the lower street's earth
			if (right or cut_left) and gd.has("under_mask"):
				opts.merge({"use_mask": true, "mask": _env_tex(str(gd["under_mask"])), "cut_left": cut_left, "cut_right": right})
			_ground_mat(u, opts)
	_rect_poly(Rect2(x0 * TILE, bottom - 1, (x1 - x0) * TILE, 600), Color(str(gd.get("fill", "1a1214"))))
	var cap := str(gd.get("end", "end_right"))
	var over := float(gd.get("end_overhang", 6))
	if right:
		_ground_mat(_art_sprite(cap, Vector2(x1 * TILE + over, top), _world, false, Vector2(1.0, 0.0)), _cap_fade(gd, true))
	var step := false
	for o: Array in def["solids"]:
		if _plain(o) and is_equal_approx(float(o[1]), x0) and float(o[2]) < h:
			step = true
	if step and gd.has("step"):
		_ground_mat(_art_sprite(str(gd["step"]), Vector2(x0 * TILE + float(gd.get("step_overlap", 20)), top), _world, false, Vector2(1.0, 0.0)),
			{"fade_right": float(gd.get("end_fade", 12)), "fade_bottom": float(gd.get("end_fade_bottom", 18))})
	elif left:
		_ground_mat(_art_sprite(cap, Vector2(x0 * TILE - over, top), _world, true, Vector2(0.0, 0.0)), _cap_fade(gd, false))


func _cap_fade(gd: Dictionary, right_end: bool) -> Dictionary:
	## A street end dissolves into the street strip on its inner side and into the earth below.
	var w := float(gd.get("end_fade", 12))
	var o := {"fade_bottom": float(gd.get("end_fade_bottom", 18))}
	o["fade_left" if right_end else "fade_right"] = w
	return o


func _layered_platform(p: Array, body: Node) -> void:
	## A ledge's look: "plank" (default) repeats across it; any other name is one sprite
	## whose top edge is the ledge (a balcony, a cart's awning).
	var look := str(p[3]) if p.size() > 3 else "plank"
	var top := -float(p[2]) * TILE
	if look == "plank":
		_strip("plank", float(p[0]) * TILE, float(p[1]) * TILE, top - 1.0, body)
	elif look != "none":
		_art_sprite(look, Vector2((float(p[0]) + float(p[1])) * TILE / 2.0, top - 1.0), body, false, Vector2(0.5, 0.0))


func _build_panels() -> void:
	## def "panels": [{"tex", "x", "y"}]: painted near-plane panels (houses, street and the
	## ground under it as one piece of art), top-left at world px x, y. Painted from a capture
	## of the level's own layout, so the street in the art sits on the street's collision.
	## They draw over the tiled street art; Christian and the props he touches draw over them.
	for d: Dictionary in def.get("panels", []):
		var tex := _env_tex(str(d["tex"]))
		if tex == null:
			continue
		var spr := Sprite2D.new()
		spr.texture = tex
		spr.centered = false
		spr.scale = Vector2(_art, _art)
		spr.position = Vector2(float(d["x"]), float(d["y"]))
		spr.z_index = int(d.get("z", 0))   # built first, so NPCs, signs and motes draw over it
		_world.add_child(spr)


func _terrain(t: Dictionary) -> void:
	## def "terrain": [{"points": [[x, y], ...], "one_way": false}]: walkable surfaces traced
	## from a painted panel, in world px, left to right. Any shape: slopes, steps, banks. A
	## solid surface is closed down to "bottom" (world px, default 400); a one-way surface (a
	## plank) is a thin strip Christian can jump up through.
	var pts := PackedVector2Array()
	for p: Array in t["points"]:
		pts.append(Vector2(float(p[0]), float(p[1])))
	if pts.size() < 2:
		return
	var body := StaticBody2D.new()
	var poly := CollisionPolygon2D.new()
	if t.get("one_way", false):
		var under := PackedVector2Array()
		for i in range(pts.size() - 1, -1, -1):
			under.append(pts[i] + Vector2(0, 4))
		poly.polygon = pts + under
		poly.one_way_collision = true
	else:
		var bottom := float(t.get("bottom", 400))
		poly.polygon = pts + PackedVector2Array([Vector2(pts[-1].x, bottom), Vector2(pts[0].x, bottom)])
	body.add_child(poly)
	_world.add_child(body)


func _build_sprites() -> void:
	## def "sprites": [{"tex", "x" (tiles, centre), "h" (tiles, bottom), "z", "flip",
	## "top": true to anchor by the top edge instead}]: house fronts, lamps, drains, roots.
	var gd: Dictionary = def.get("ground", {})
	if gd.has("pit"):
		# the dark inside each drop between two runs of street, so a gap reads as a drop
		var runs := []
		for o: Array in def["solids"]:
			if _plain(o) and float(o[2]) < 10.0:
				runs.append(o)
		runs.sort_custom(func(p: Array, q: Array) -> bool: return float(p[0]) < float(q[0]))
		for i in range(runs.size() - 1):
			var a: Array = runs[i]
			var b: Array = runs[i + 1]
			if float(b[0]) > float(a[1]) + 0.01:
				var y := -maxf(float(a[2]), float(b[2])) * TILE + 4.0
				_rect_poly(Rect2(float(a[1]) * TILE - 8, y, (float(b[0]) - float(a[1])) * TILE + 16, 800), Color(str(gd["pit"])))
	for d: Dictionary in def.get("sprites", []):
		var anchor := Vector2(0.5, 0.0 if d.get("top", false) else 1.0)
		var spr := _art_sprite(str(d["tex"]), _tile_pos(float(d["x"]), float(d.get("h", 0))), _world, d.get("flip", false), anchor)
		if spr:
			spr.z_index = int(d.get("z", 0))


func _bd_y(bd: Dictionary, name: String, fallback: float) -> float:
	return float(bd[name][0]) if bd.has(name) else fallback


func _update_town_fade() -> void:
	var gate_x := float(def.get("field_from", 99999)) * TILE
	var t := clampf((_camera.global_position.x - (gate_x - 400.0)) / 400.0, 0.0, 1.0)
	for l in _town_layers:
		l.modulate.a = 1.0 - t
	for l in _field_layers:
		l.modulate.a = t


func _add_light(id: String, pos: Vector2) -> void:
	var holder := Node2D.new()
	holder.position = pos
	_world.add_child(holder)
	var gem := Polygon2D.new()
	gem.polygon = PackedVector2Array([Vector2(0, -3), Vector2(3, 0), Vector2(0, 3), Vector2(-3, 0)])
	gem.color = Color("f0b94d")
	holder.add_child(gem)
	var a := _area(pos, Vector2(10, 10), func() -> void:
		if not is_instance_valid(holder):
			return
		holder.queue_free()
		light_count += 1
		Audio.sfx("light", -4.0, 0.06)
		SaveSystem.data["light"].append(id)
		_update_hud())
	holder.tree_exited.connect(func() -> void: if is_instance_valid(a): a.queue_free())


func _add_scroll(id: String, pos: Vector2) -> void:
	var holder := Node2D.new()
	holder.position = pos
	_world.add_child(holder)
	_rect_poly(Rect2(-4, -5, 8, 10), Color("f4ead5"), holder)
	_rect_poly(Rect2(-5, -5, 10, 2), Color("a8691e"), holder)
	_rect_poly(Rect2(-5, 3, 10, 2), Color("a8691e"), holder)
	var a := _area(pos, Vector2(14, 14), func() -> void:
		if not is_instance_valid(holder):
			return
		holder.queue_free()
		SaveSystem.data["scrolls"].append(id)
		Audio.sfx("scroll")
		SaveSystem.save()
		_update_hud()
		_toast(tr("HUD_SCROLL_FOUND")))
	holder.tree_exited.connect(func() -> void: if is_instance_valid(a): a.queue_free())


func _add_checkpoint(c: Dictionary) -> void:
	var pos := _tile_pos(c["x"] + 0.5, c["h"])
	var lantern := _sprite("prop_lantern", pos)
	var lamp := Polygon2D.new()   # the glow, shown once the waystation is lit
	var pts := PackedVector2Array()
	for i in 12:
		pts.append(Vector2(cos(i * TAU / 12), sin(i * TAU / 12)) * 9)
	lamp.polygon = pts
	lamp.color = Color(0.94, 0.73, 0.3, 0.35)
	lamp.position = pos + Vector2(-2, -31)
	lamp.visible = false
	_world.add_child(lamp)
	if str(SaveSystem.data.get("checkpoint", "")) == c["id"]:
		lamp.visible = true
		if lantern:
			lantern.modulate = Color(1.25, 1.1, 0.8)
	_area(pos + Vector2(0, -16), Vector2(16, 32), func() -> void:
		if _checkpoint_id == c["id"]:
			return
		_checkpoint_id = c["id"]
		_checkpoint_pos = pos
		lamp.visible = true
		if lantern:
			lantern.modulate = Color(1.25, 1.1, 0.8)
		SaveSystem.data["checkpoint"] = c["id"]
		Audio.sfx("checkpoint")
		_save_progress()
		_toast(tr("CHECKPOINT")))
	if lantern:
		lantern.name = "Checkpoint_" + str(c["id"])


func _add_npc(npc: Dictionary, flags: Dictionary) -> void:
	var pos := _tile_pos(npc["x"] + 0.5, npc["h"])
	var body := Node2D.new()
	body.position = pos
	body.name = str(npc["id"])
	_world.add_child(body)
	var sprite_path: String = npc.get("sprite", "res://assets/sprites/npc/%s.png" % npc["id"])
	if ResourceLoader.exists(sprite_path):
		var spr := Sprite2D.new()
		spr.texture = load(sprite_path)
		spr.centered = false
		# every NPC turns to face Christian, who arrives from the left
		spr.flip_h = str(npc.get("faces", "left")) == "right"
		spr.position = Vector2(-spr.texture.get_width() / 2.0, -spr.texture.get_height())
		spr.name = "Sprite"
		if _sil:
			spr.self_modulate = INK
		spr.set_meta("faces", str(npc.get("faces", "left")))
		body.add_child(spr)
		# gentle idle: a 1 px bob, offset per character so they do not move in step
		var t := create_tween().set_loops()
		t.tween_interval(0.6 + fmod(float(npc["x"]) * 0.37, 0.8))
		t.tween_property(spr, "position:y", spr.position.y + 1, 0.0)
		t.tween_interval(0.9)
		t.tween_property(spr, "position:y", spr.position.y, 0.0)
	else:
		var c := Color(str(npc["colour"]))
		_rect_poly(Rect2(-7, -44, 14, 44), Color("241a38"), body)
		_rect_poly(Rect2(-6, -43, 12, 42), c, body)
		_rect_poly(Rect2(-4, -42, 8, 8), Color("e3d3b0"), body)
	var name_key := "NPC_" + str(npc["id"]).to_upper()
	var tag := Label.new()
	tag.text = tr(name_key) if tr(name_key) != name_key else ""
	tag.add_theme_font_size_override("font_size", 8)
	tag.add_theme_color_override("font_color", Color("c9b48a"))
	tag.position = Vector2(-20, -60)
	body.add_child(tag)
	if npc.get("follows", false):
		_follower = body
		if npc.get("following", false) and not flags.get("%s_%s_left" % [level_id, npc["id"]], false):
			body.set_meta("following", true)
		elif flags.get("%s_%s_left" % [level_id, npc["id"]], false):
			body.visible = false
	if npc.has("appears_on") and not flags.get("%s_%s" % [level_id, npc["appears_on"]], false):
		body.visible = false
	if npc.has("lines") and npc.has("trigger_x"):
		var flag := "%s_%s" % [level_id, npc["id"]]
		if flags.get(flag, false):
			if npc.get("follows", false):
				body.set_meta("following", true)
			return
		_area(_tile_pos(npc["trigger_x"], npc["h"]) + Vector2(0, -48), Vector2(16, 128), func() -> void:
			if SaveSystem.data["flags"].get(flag, false) or _busy:
				return
			SaveSystem.data["flags"][flag] = true
			_play_lines(npc["lines"])
			if npc["id"] == "obstinate":
				_follower.set_meta("following", true))


func _add_sign(sg: Dictionary) -> void:
	var pos := _tile_pos(sg["x"] + 0.5, sg["h"])
	if _sprite("prop_signpost", pos) == null:
		_rect_poly(Rect2(pos.x - 1, pos.y - 20, 2, 20), Color("85704f"))
		_rect_poly(Rect2(pos.x - 8, pos.y - 26, 16, 9), Color("c9b48a"))
	_interactables.append({"pos": pos, "kind": "read", "data": sg})



func _add_mud(x0: float, x1: float, h: float) -> void:
	## Sinking mud on top of ground of height h (gdd.md 4.4): the Area tells the player.
	var area := _area(Vector2((x0 + x1) * TILE / 2.0, -h * TILE - 4), Vector2((x1 - x0) * TILE, 12), Callable())
	area.body_entered.connect(func(b: Node) -> void:
		if b is Player:
			b.enter_mud())
	area.body_exited.connect(func(b: Node) -> void:
		if b is Player:
			b.exit_mud())
	_mud_surface(x0, x1, h, Color("4a3320"))


func _mud_surface(x0: float, x1: float, h: float, colour: Color) -> void:
	## Shallow mud is a dark band over the ground top; deep mire (h < 0) fills the pit.
	var top := -h * TILE - 3
	var depth := 12.0 * TILE if h < 0 else 9.0
	var tex := _tex("tex_water" if h < 0 else "tex_mud")
	if tex:
		_tex_poly(Rect2(x0 * TILE, top, (x1 - x0) * TILE, depth), tex, _world, colour)
		_rect_poly(Rect2(x0 * TILE, top, (x1 - x0) * TILE, 1), colour.lightened(0.3))
		return
	_rect_poly(Rect2(x0 * TILE, top, (x1 - x0) * TILE, depth), colour)
	_rect_poly(Rect2(x0 * TILE, top, (x1 - x0) * TILE, 1), colour.lightened(0.3))
	# a few bubbles so it reads as mire, not a shadow
	for i in int((x1 - x0) / 3.0):
		var bx := (x0 + 1.0 + i * 3.0 + fmod(i * 1.7, 1.5)) * TILE
		_rect_poly(Rect2(bx, top + 3 + (i % 2) * 2, 2, 2), colour.lightened(0.18))


func _add_event(ev: Dictionary, flags: Dictionary) -> void:
	## A one-time scripted moment, triggered by walking past tile x.
	var flag := "%s_%s" % [level_id, ev["id"]]
	if str(ev.get("action", "")) == "boss" and not flags.get(level_id + "_boss_done", false):
		flags.erase(flag)   # left mid-fight: the fight starts again when he walks back in
	if flags.get(flag, false):
		return
	_area(_tile_pos(ev["x"], ev.get("h", 0)) + Vector2(0, -48), Vector2(16, 160), func() -> void:
		if SaveSystem.data["flags"].get(flag, false) or _busy:
			return
		# an event can wait for a flag, or be skipped while a flag is set (it stays armed)
		for need: String in ev.get("if_flags", []):
			if not SaveSystem.data["flags"].get(need, false):
				return
		for bar: String in ev.get("unless_flags", []):
			if SaveSystem.data["flags"].get(bar, false):
				return
		SaveSystem.data["flags"][flag] = true
		_run_event(ev))


func _run_event(ev: Dictionary) -> void:
	_busy = true
	player.no_fail = true   # Christian is frozen in place; standing in mud must not fail him
	if str(ev.get("action", "")) == "burden_off":
		await _burden_falls(ev)
	for h: String in ev.get("helpers", []):
		var hn := _world.get_node_or_null(h) as Node2D
		if hn:
			hn.visible = true
	match str(ev.get("action", "")):
		"boss":
			# he arrives before the lines and holds still while they play (he waits while the
			# level is busy); the stage's last checkpoint is where a lost phase restarts
			boss = load("res://scripts/boss_apollyon.gd").new()
			_world.add_child(boss)
			boss.setup(self, def["boss"])
			boss.defeated.connect(_boss_defeated)
			await get_tree().create_timer(0.9).timeout
		"rescue":
			# Christian sinks whatever the player does; a helper appears and pulls him out
			player.no_fail = true
			await get_tree().create_timer(float(ev.get("sink_s", 2.2))).timeout
			var helper := _world.get_node_or_null(str(ev["helper"])) as Node2D
			if helper:
				helper.visible = true
	await Dialogue.say(ev.get("lines", []))
	if ev.has("choice"):
		# a fork in the road: each option may send Christian somewhere ("goto": [[x, h] or null])
		var ch: Dictionary = ev["choice"]
		var pick: int = await Dialogue.choose(ch["prompt"], ch["options"])
		var dest: Variant = ch["goto"][pick]
		if dest is Array:
			await _teleport(_tile_pos(dest[0], dest[1]))
	match str(ev.get("action", "")):
		"follower_leaves":
			if _follower:
				_follower.set_meta("following", false)
				SaveSystem.data["flags"]["%s_%s_left" % [level_id, _follower.name]] = true
				var spr := _follower.get_node_or_null("Sprite") as Sprite2D
				if spr:
					spr.flip_h = spr.get_meta("faces", "left") == "right"
				var t := create_tween()
				t.tween_property(_follower, "position:x", _follower.position.x - 220.0, 2.4)
				t.parallel().tween_property(_follower, "modulate:a", 0.0, 2.4)
				t.tween_callback(func() -> void: _follower.visible = false)
		"reveal":
			_reveal(str(ev["reveals"]))
		"return":
			# turned back: to the last waystation
			await _teleport(_checkpoint_pos)
		"rescue":
			var to: Array = ev["to"]
			var t := create_tween()
			t.tween_property(_fade, "color:a", 1.0, 0.4)
			await t.finished
			player.no_fail = false
			Audio.sfx("mud_pull", -2.0)
			player.respawn_at(_tile_pos(to[0], to[1]))
			_camera.global_position = player.global_position + Vector2(0, -40)
			_camera.reset_smoothing()
			t = create_tween()
			t.tween_property(_fade, "color:a", 0.0, 0.4)
	# Scrolls that wait for this moment (for example, behind where a companion turned back)
	var flags: Dictionary = SaveSystem.data["flags"]
	for sc: Dictionary in def.get("scrolls", []):
		if sc.get("requires_flag", "") == "%s_%s" % [level_id, ev["id"]] and not sc["id"] in SaveSystem.data.get("scrolls", []):
			_add_scroll(sc["id"], _tile_pos(sc["x"] + 0.5, sc["h"] + 1))
	if ev.has("after_lines"):
		await Dialogue.say(ev["after_lines"])
	player.no_fail = false
	_busy = false
	_save_progress()


func _teleport(pos: Vector2) -> void:
	var t := create_tween()
	t.tween_property(_fade, "color:a", 1.0, 0.4)
	await t.finished
	player.respawn_at(pos)
	_camera.global_position = player.global_position + Vector2(0, -40)
	_camera.reset_smoothing()
	t = create_tween()
	t.tween_property(_fade, "color:a", 0.0, 0.4)


func _block(x0: float, x1: float, top_h: float, bottom_h: float, colour := Color.TRANSPARENT) -> StaticBody2D:
	## A solid rectangle between two heights: walls that hang from above (a passage runs
	## under them) or, with bottom_h -12, an ordinary block.
	var rect := Rect2(x0 * TILE, -top_h * TILE, (x1 - x0) * TILE, (top_h - bottom_h) * TILE)
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = rect.size
	shape.shape = rs
	shape.position = rect.get_center()
	body.add_child(shape)
	_world.add_child(body)
	if colour.a > 0.0:
		_rect_poly(rect, Color("241a38"), body)
		_rect_poly(rect.grow(-1), colour, body)
	else:
		_rect_poly(rect, Color("241a38"), body)
		var tex := _tex("tex_stone_wall")
		if tex:
			_tex_poly(rect.grow(-1), tex, body)
		else:
			_rect_poly(rect.grow(-1), Color("4a3f5c"), body)
	return body


func _add_item(it: Dictionary) -> void:
	## Something to take or use with Action (stage 4 puzzles): "gives" puts it in the
	## satchel, "needs" requires one first, "reveals" settles a hidden group for good.
	var flags: Dictionary = SaveSystem.data.get("flags", {})
	if flags.get("%s_used_%s" % [level_id, it["id"]], false):
		return
	var pos := _tile_pos(it["x"] + 0.5, it["h"])
	var holder := Node2D.new()
	holder.position = pos
	holder.name = "Item_" + str(it["id"])
	_world.add_child(holder)
	if _sprite("prop_" + str(it.get("look", it["id"])), Vector2.ZERO, holder) == null:
		var c := Color(str(it.get("colour", "c9b48a")))
		_rect_poly(Rect2(-5, -12, 10, 12), Color("241a38"), holder)
		_rect_poly(Rect2(-4, -11, 8, 10), c, holder)
	_interactables.append({"pos": pos, "kind": "item", "data": it, "node": holder})


func _use_item(entry: Dictionary) -> void:
	var it: Dictionary = entry["data"]
	var flags: Dictionary = SaveSystem.data["flags"]
	_busy = true
	if it.has("needs") and not flags.get("item_" + str(it["needs"]), false):
		await Dialogue.say(it.get("lines_without", []))
		_busy = false
		return
	Audio.sfx("menu_select", -2.0)
	await player.play_action("interact")
	await Dialogue.say(it.get("lines", []))
	if it.get("stirs_dust", false) and _dust and _dust.visible:
		# the broom: sweeping only raises the dust (the Law stirs sin up)
		var t := create_tween()
		t.tween_property(_dust, "color:a", 0.95, 0.4)
		t.tween_property(_dust, "color:a", 0.78, 2.0)
	if it.has("gives"):
		flags["item_" + str(it["gives"])] = true
	if it.has("sets_flag"):
		flags[str(it["sets_flag"])] = true
		_sync_armour()
	if it.has("reveals"):
		_reveal(str(it["reveals"]))
	if it.get("once", true):
		flags["%s_used_%s" % [level_id, it["id"]]] = true
		_interactables.erase(entry)
		if it.has("gives"):
			(entry["node"] as Node2D).queue_free()
	_busy = false
	_save_progress()


func _draw_decor(d: Dictionary) -> void:
	## Shapes for scenery that has no art yet; replaced by sprites when it exists.
	var base := _tile_pos(d["x"], d["h"])
	if str(d["kind"]) != "walls" and _sprite("prop_" + str(d["kind"]), base):
		return   # the art exists; the shapes below are only stand-ins
	match str(d["kind"]):
		"fire":
			var flame := Polygon2D.new()
			flame.polygon = PackedVector2Array([Vector2(-10, 0), Vector2(-6, -14), Vector2(-2, -8), Vector2(1, -20),
				Vector2(4, -9), Vector2(8, -15), Vector2(10, 0)])
			flame.color = Color("e3765a")
			flame.position = base
			_world.add_child(flame)
			var t := create_tween().set_loops()
			t.tween_property(flame, "scale", Vector2(1.0, 1.15), 0.3)
			t.tween_property(flame, "scale", Vector2(1.0, 0.9), 0.3)
			_rect_poly(Rect2(base + Vector2(-14, -2), Vector2(28, 4)), Color("241a38"))
		"cross":
			_rect_poly(Rect2(base + Vector2(-4, -72), Vector2(8, 72)), Color("85704f"))
			_rect_poly(Rect2(base + Vector2(-20, -58), Vector2(40, 8)), Color("85704f"))
			_rect_poly(Rect2(base + Vector2(-4, -72), Vector2(2, 72)), Color("c9b48a"))
		"sepulchre":
			_rect_poly(Rect2(base + Vector2(-28, -40), Vector2(56, 40)), Color("6c677d"))
			_rect_poly(Rect2(base + Vector2(-12, -26), Vector2(24, 26)), Color("1d1530"))
		"lion":
			# a chained lion beside the path (stage 5): body, mane, and the chain to its stake
			var flip := -1.0 if d.get("faces", "right") == "left" else 1.0
			var lion := Node2D.new()
			lion.position = base
			lion.scale.x = flip
			_world.add_child(lion)
			_rect_poly(Rect2(-14, -16, 24, 12), Color("a8906a"), lion)
			_rect_poly(Rect2(6, -24, 12, 14), Color("85704f"), lion)
			_rect_poly(Rect2(10, -20, 6, 6), Color("c9b48a"), lion)
			_rect_poly(Rect2(-12, -4, 4, 4), Color("85704f"), lion)
			_rect_poly(Rect2(4, -4, 4, 4), Color("85704f"), lion)
			_rect_poly(Rect2(-30, -10, 18, 1), Color("6c677d"), lion)
			_rect_poly(Rect2(-31, -14, 2, 14), Color("241a38"), lion)
		"walls":
			# the walled way (Isaiah 26:1): a high wall behind the climb
			var r := Rect2(d["x"] * TILE, -float(d["top"]) * TILE, (float(d["x1"]) - d["x"]) * TILE, (float(d["top"]) - d["h"]) * TILE)
			var w := _tex_poly(r, _tex("tex_stone_wall"), _world, Color("352a52"))
			w.modulate = Color(0.55, 0.52, 0.65)
			w.z_index = -1


func _burden_falls(ev: Dictionary) -> void:
	## The Cross (stage 4): the burden comes off without the player doing anything. It rolls
	## down the slope into the sepulchre, and Christian moves with the free set from now on.
	await get_tree().create_timer(0.8).timeout
	Audio.sting("cross")
	var sack := Polygon2D.new()
	sack.polygon = PackedVector2Array([Vector2(-8, -16), Vector2(8, -16), Vector2(10, -4), Vector2(6, 0),
		Vector2(-6, 0), Vector2(-10, -4)])
	sack.color = Color("6c677d")
	sack.position = player.global_position + Vector2(-10 * player.facing, -18)
	_world.add_child(sack)
	player.burdened = false
	Audio.sfx("land_heavy", -2.0)
	var to: Array = ev["sepulchre"]
	var dest := _tile_pos(to[0], to[1])
	var t := create_tween()
	t.tween_property(sack, "position:y", player.global_position.y, 0.35)
	t.tween_property(sack, "position", dest, 2.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(sack, "rotation", 9.0, 2.2)
	t.tween_property(sack, "modulate:a", 0.0, 0.5)
	await t.finished
	sack.queue_free()
	SaveSystem.data["flags"]["burden_off"] = true
	SaveSystem.data["flags"]["has_roll"] = true


func _roll_item(r: Dictionary) -> Dictionary:
	return {"id": "roll", "x": r["x"] - 1, "h": r["h"], "hint": "HINT_TAKE", "sets_flag": "has_roll",
		"lines": r.get("find_lines", []), "colour": "f4ead5", "look": "roll"}


func _sync_armour() -> void:
	## The armour of Palace Beautiful comes from the save: sword, shield, helmet (Hope 4).
	var f: Dictionary = SaveSystem.data.get("flags", {})
	player.has_sword = f.get("has_sword", false)
	player.has_shield = f.get("has_shield", false)
	var had := player.max_hope
	player.max_hope = 4 if f.get("has_helmet", false) else 3
	if player.max_hope > had:
		player.hope += player.max_hope - had
	player.refresh_look()


func _add_target(t: Dictionary) -> void:
	## Something the sword can strike (training dummies now, Apollyon later).
	var flag := "%s_target_%s" % [level_id, t["id"]]
	if SaveSystem.data.get("flags", {}).get(flag, false):
		return
	var pos := _tile_pos(t["x"] + 0.5, t["h"])
	var holder := Node2D.new()
	holder.position = pos
	_world.add_child(holder)
	if _sprite("prop_" + str(t.get("look", "dummy")), Vector2.ZERO, holder) == null:
		_rect_poly(Rect2(-1, -30, 2, 30), Color("85704f"), holder)
		_rect_poly(Rect2(-7, -26, 14, 14), Color("241a38"), holder)
		_rect_poly(Rect2(-6, -25, 12, 12), Color("c9b48a"), holder)
		_rect_poly(Rect2(-4, -34, 8, 8), Color("c9b48a"), holder)
	_targets.append({"id": t["id"], "rect": Rect2(pos + Vector2(-8, -34), Vector2(16, 34)), "hp": int(t.get("hp", 2)), "node": holder})


func target_rect(t: Dictionary) -> Rect2:
	if t.has("handler"):
		return Rect2((t["node"] as Node2D).global_position + t["offset"], t["size"])
	return t["rect"]


## Lets a moving target (a boss) take sword strikes and deflected projectiles.
func add_moving_target(node: Node2D, offset: Vector2, size: Vector2, handler: Callable) -> Dictionary:
	var t := {"id": node.name, "node": node, "offset": offset, "size": size, "handler": handler}
	_targets.append(t)
	return t


## Called by Hazards for a projectile Christian sent back: true if it struck a target.
func projectile_hits_target(pos: Vector2) -> bool:
	for t: Dictionary in _targets:
		if t.has("handler") and target_rect(t).has_point(pos):
			(t["handler"] as Callable).call("deflect")
			return true
	return false


func _on_attack(hitbox: Rect2) -> void:
	for t: Dictionary in _targets.duplicate():
		if not hitbox.intersects(target_rect(t)):
			continue
		if t.has("handler"):
			(t["handler"] as Callable).call("sword")
			continue
		t["hp"] -= 1
		var node: Node2D = t["node"]
		var tw := create_tween()
		tw.tween_property(node, "position:x", node.position.x + 2.0 * player.facing, 0.05)
		tw.tween_property(node, "position:x", node.position.x, 0.08)
		Audio.sfx("land", -2.0, 0.1, 1.4)
		if t["hp"] <= 0:
			_targets.erase(t)
			SaveSystem.data["flags"]["%s_target_%s" % [level_id, t["id"]]] = true
			var fade := create_tween()
			fade.tween_property(node, "modulate:a", 0.0, 0.4)
			fade.tween_callback(node.queue_free)


func _add_barrier(b: Dictionary) -> void:
	## A wall that is open while every flag in open_when is set, and closes again if one is
	## cleared (the summit gate shuts when the Roll is lost in the arbour; the armoury hatch).
	var nodes: Array = []
	for r: Array in b["blocks"]:
		nodes.append(_block(r[0], r[1], r[2], r[3], Color(str(b.get("colour", "6c677d")))))
	var entry := {"nodes": nodes, "open_when": b["open_when"], "open": false}
	_barriers.append(entry)
	if _flags_all(b["open_when"]):
		_set_barrier(entry, true, false)


func _flags_all(names: Array) -> bool:
	var f: Dictionary = SaveSystem.data.get("flags", {})
	for n: String in names:
		if not f.get(n, false):
			return false
	return true


func _update_barriers() -> void:
	for b: Dictionary in _barriers:
		var want := _flags_all(b["open_when"])
		if want != b["open"]:
			_set_barrier(b, want, true)


func _set_barrier(b: Dictionary, open: bool, animate: bool) -> void:
	b["open"] = open
	if animate and open:
		Audio.sfx("checkpoint", -4.0)
	for n: Node2D in b["nodes"]:
		n.process_mode = Node.PROCESS_MODE_DISABLED if open else Node.PROCESS_MODE_INHERIT
		if animate:
			var t := create_tween()
			t.tween_property(n, "modulate:a", 0.0 if open else 1.0, 0.6)
		else:
			n.modulate.a = 0.0 if open else 1.0


func _update_wind(delta: float) -> void:
	## Gusts near the top of the climb (stage 5): "wind": [{x0, x1, h0, h1, force, every, gust}].
	_wind_t += delta
	for w: Dictionary in def.get("wind", []):
		var tx := player.global_position.x / TILE
		var th := -player.global_position.y / TILE
		if tx < w["x0"] or tx > w["x1"] or th < w["h0"] or th > w["h1"]:
			continue
		if fmod(_wind_t, float(w["every"])) < float(w["gust"]) and not player.frozen:
			player.velocity.x += float(w["force"]) * delta


func _rest(r: Dictionary) -> void:
	## The arbour (stage 5): sitting restores Hope; staying too long dozes, and the Roll
	## is left behind. The world warms from warn_s, the doze comes at doze_s (gdd: 2 s, 4 s).
	_busy = true
	player.hope = player.max_hope
	Audio.sfx("checkpoint", -4.0)
	await Dialogue.say(r.get("lines", []))
	if _warm == null:
		_warm = CanvasModulate.new()
		add_child(_warm)
	var t := 0.0
	var dozed := false
	while true:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		var warmth := clampf((t - float(r.get("warn_s", 2.0))) / (float(r.get("doze_s", 4.0)) - float(r.get("warn_s", 2.0))), 0.0, 1.0)
		_warm.color = Color.WHITE.lerp(Color(1.0, 0.82, 0.6), warmth)
		if Input.is_action_pressed("move_left") or Input.is_action_pressed("move_right") or Input.is_action_pressed("jump"):
			break
		if t >= float(r.get("doze_s", 4.0)):
			dozed = true
			break
	_warm.color = Color.WHITE
	if dozed and SaveSystem.data["flags"].get("has_roll", false):
		SaveSystem.data["flags"]["has_roll"] = false
		SaveSystem.data["flags"]["%s_roll_lost" % level_id] = true
		await Dialogue.say(r.get("doze_lines", []))
		# the Roll stays where he slept (again, if he dozes a second time)
		SaveSystem.data["flags"].erase("%s_used_roll" % level_id)
		_add_item(_roll_item(r))
	_busy = false
	_save_progress()

# ------------------------------------------------------------------ play

func _spawn_player() -> void:
	player = PLAYER_SCENE.instantiate()
	# the burden comes off at the Cross (stage 4) and stays off
	player.burdened = not SaveSystem.data.get("flags", {}).get("burden_off", false)
	player.silhouette = _sil
	if def.has("panels"):
		player.z_index = 5   # in front of the painted panels
	if def.has("terrain"):
		player.floor_snap_length = 8.0   # keep his feet on painted slopes going down
	if def.has("player_set"):
		player.use_set(str(def["player_set"]), float(def.get("art_scale", 0.5)))
	_world.add_child(player)
	var sp: Array = def["spawn"]
	_checkpoint_pos = _tile_pos(sp[0], sp[1])
	var saved_cp := str(SaveSystem.data.get("checkpoint", ""))
	for c: Dictionary in def.get("checkpoints", []):
		if c["id"] == saved_cp:
			_checkpoint_pos = _tile_pos(c["x"] + 0.5, c["h"])
			_checkpoint_id = saved_cp
	player.respawn_at(_checkpoint_pos)
	player.failed.connect(func(_r: String) -> void: _respawn())
	player.make_shield()
	player.attacked.connect(_on_attack)
	_sync_armour()
	_lamps = HopeLamps.new()
	_lamps.player = player
	_lamps.stats = _hud_stats
	_lamps.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	$HUD.add_child(_lamps)
	_camera.global_position = player.global_position + Vector2(0, -40)
	_camera.reset_smoothing()


func _physics_process(delta: float) -> void:
	if player == null:
		return
	player.frozen = _busy or Dialogue.active or _fading
	if player.global_position.y > def.get("fall_limit", 10) * TILE and not _fading:
		_respawn()
	var cam := player.global_position + Vector2(0, -40)
	var d := float(ScreenFit.art_density)
	_camera.global_position = cam if _sil else (cam * d).round() / d   # whole art pixels
	for r: Array in def.get("camera_regions", []):
		# separate areas (an optional detour) keep the camera inside their own walls
		var tx := player.global_position.x / TILE
		if tx >= r[0] and tx <= r[1]:
			_camera.limit_left = int(r[0] * TILE)
			_camera.limit_right = int(r[1] * TILE)
	_update_follower(delta)
	if def.has("surface"):
		player.surface = str(def["surface"])
	else:
		player.surface = "grass" if player.global_position.x >= float(def.get("field_from", 99999)) * TILE else "stone"
	_update_town_fade()
	_update_gloom()
	_update_dark()
	_update_barriers()
	_update_wind(delta)
	if def.has("walk_only"):
		var wo: Array = def["walk_only"]
		var wx := player.global_position.x / TILE
		player.no_jump = wx >= wo[0] and wx <= wo[1] and player.burdened
	_update_focus()
	if not _focus.is_empty() and not player.frozen and Input.is_action_just_pressed("action"):
		_interact(_focus)


func _build_dark() -> void:
	## def "dark": [x0, x1, ambient]. Outside the lamp the world falls to the ambient (8%
	## by default: never pitch black, so a bright screen in sunlight stays playable).
	_dark = CanvasModulate.new()
	add_child(_dark)
	_lamp = PointLight2D.new()   # carried by Christian once he exists (see _update_dark)
	_lamp.texture = _light_texture()
	_lamp.color = Color(1.0, 0.86, 0.6)
	_lamp.energy = 0.0
	_lamp.position = Vector2(0, -24)


func _light_texture() -> Texture2D:
	## A soft disc 128 px across: the 64 px radius of design/levels/stage6.md.
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.add_point(0.55, Color(1, 1, 1, 0.8))
	g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 128
	t.height = 128
	return t


func _update_dark() -> void:
	if _dark == null:
		return
	if _lamp.get_parent() == null:
		player.add_child(_lamp)
	var d: Array = def["dark"]
	var x := player.global_position.x / TILE
	var ramp := 10.0
	var t := clampf(minf((x - d[0]) / ramp, (d[1] - x) / ramp), 0.0, 1.0)
	var amb := float(d[2]) if d.size() > 2 else 0.08
	_dark.color = Color.WHITE.lerp(Color(amb, amb, amb * 1.2), t)
	if _fill:
		_fill.modulate = _dark.color   # the fill is on its own layer, so it is darkened by hand
	_lamp.energy = 1.4 * t


func _light_path(span: Array) -> void:
	## A signpost read by the Book lights the way ahead for a while (span: [x0, x1, seconds]).
	var secs := float(span[2]) if span.size() > 2 else 6.0
	var x := float(span[0])
	while x <= float(span[1]):
		var l := PointLight2D.new()
		l.texture = _light_texture()
		l.color = Color(0.95, 0.85, 0.55)
		l.energy = 0.0
		l.position = _tile_pos(x, span[3] if span.size() > 3 else 0) + Vector2(0, -20)
		_world.add_child(l)
		var tw := create_tween()
		tw.tween_property(l, "energy", 0.9, 0.5)
		tw.tween_interval(secs)
		tw.tween_property(l, "energy", 0.0, 1.5)
		tw.tween_callback(l.queue_free)
		x += 4.0


func _boss_defeated() -> void:
	## He flies away. Lines, then a healing leaf restores Hope, and the Scroll he drops is
	## always collected (def boss: "defeat_lines", "scroll").
	var cfg: Dictionary = def["boss"]
	_busy = true
	player.no_fail = true
	SaveSystem.data["flags"][level_id + "_boss_done"] = true
	await Dialogue.say(cfg.get("defeat_lines", []))
	var tw := create_tween()
	tw.tween_property(boss, "position", boss.position + Vector2(260, -220), 1.6).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(boss, "modulate:a", 0.0, 1.6)
	await tw.finished
	_targets = _targets.filter(func(t: Dictionary) -> bool: return t.get("node") != boss)
	boss.queue_free()
	boss = null
	await Dialogue.say(cfg.get("after_lines", []))
	player.hope = player.max_hope
	Audio.sfx("checkpoint")
	var sid := str(cfg.get("scroll", ""))
	if sid != "" and not sid in SaveSystem.data.get("scrolls", []):
		SaveSystem.data["scrolls"].append(sid)
		Audio.sfx("scroll")
		_toast(tr("HUD_SCROLL_FOUND"))
	_update_hud()
	player.no_fail = false
	_busy = false
	_save_progress()


func _update_gloom() -> void:
	## Darkens the world through a stretch of the stage (def "gloom": [x0, x1, strength]).
	if _gloom == null:
		return
	var g: Array = def["gloom"]
	var x := player.global_position.x / TILE
	var ramp := 12.0
	var t := clampf(minf((x - g[0]) / ramp, (g[1] - x) / ramp), 0.0, 1.0)
	_gloom.color = Color.WHITE.lerp(Color(0.55, 0.55, 0.68), t * float(g[2]))


func _update_follower(delta: float) -> void:
	if _follower == null or not _follower.get_meta("following", false):
		return
	var target := player.global_position + Vector2(-22 * player.facing, 0)
	var before := _follower.global_position.x
	_follower.global_position.x = move_toward(_follower.global_position.x, target.x, 140.0 * delta)
	var spr := _follower.get_node_or_null("Sprite") as Sprite2D
	if spr and absf(_follower.global_position.x - before) > 0.1:
		var moving_right := _follower.global_position.x > before
		var drawn_right: bool = spr.get_meta("faces", "left") == "right"
		spr.flip_h = moving_right != drawn_right
	if player.is_on_floor():
		_follower.global_position.y = move_toward(_follower.global_position.y, target.y, 200.0 * delta)


func _update_focus() -> void:
	_focus = {}
	for it: Dictionary in _interactables:
		if player.global_position.distance_to(it["pos"]) < 22.0:
			_focus = it
			break
	_prompt.visible = not _focus.is_empty() and not Dialogue.active
	if _prompt.visible:
		var key: String = {"read": "HINT_READ", "knock": "HINT_KNOCK", "rest": "HINT_REST", "item": str(_focus["data"].get("hint", "HINT_USE"))}.get(_focus["kind"], "HINT_TALK")
		var btn: String = {"keys": "E", "pad": "X", "touch": tr("TOUCH_ACT")}[InputSetup.last_device]
		_prompt.text = "%s  [%s]" % [tr(key), btn]


func _interact(it: Dictionary) -> void:
	var sg: Dictionary = it["data"]
	if it["kind"] == "item":
		_use_item(it)
		return
	if it["kind"] == "rest":
		_rest(it["data"])
		return
	if it["kind"] == "knock":
		_busy = true
		_interactables.erase(it)
		Audio.sfx("knock")
		var helper := _world.get_node_or_null(str(sg.get("helper", ""))) as Node2D
		if helper:
			helper.visible = true
		await Dialogue.say(sg.get("knock_lines", []))
		_busy = false
		_on_exit()
		return
	if it["kind"] == "read":
		_busy = true
		Audio.sfx("book")
		await player.play_action("read")
		await Dialogue.say(sg["lines"])
		_busy = false
		if sg.has("reveals"):
			_reveal(sg["reveals"])
		if sg.has("lights"):
			_light_path(sg["lights"])


func _reveal(id: String) -> void:
	for n: Node2D in _hidden.get(id, []):
		n.visible = true
		n.process_mode = Node.PROCESS_MODE_INHERIT
	if _permanent.has(id):
		# a puzzle answer: stays revealed, and the save remembers it
		SaveSystem.data["flags"]["%s_revealed_%s" % [level_id, id]] = true
		if _dust and def["dust"]["group"] == id and _dust.visible:
			var t := create_tween()
			t.tween_property(_dust, "modulate:a", 0.0, 1.5)
			t.tween_callback(func() -> void: _dust.visible = false)
		return
	await get_tree().create_timer(float(def.get("reveal_seconds", 8))).timeout
	for n: Node2D in _hidden.get(id, []):
		var t := create_tween()
		t.tween_property(n, "modulate:a", 0.2, 0.15).set_trans(Tween.TRANS_LINEAR)
		t.tween_property(n, "modulate:a", 1.0, 0.15)
		t.set_loops(3)
	await get_tree().create_timer(0.9).timeout
	for n: Node2D in _hidden.get(id, []):
		n.visible = false
		n.process_mode = Node.PROCESS_MODE_DISABLED


func _play_lines(lines: Array) -> void:
	_busy = true
	await Dialogue.say(lines)
	_busy = false
	_save_progress()


func _run_intro() -> void:
	_busy = true
	await get_tree().create_timer(0.4).timeout
	await Dialogue.say(def["intro"])
	var ch: Dictionary = def.get("intro_choice", {})
	while not ch.is_empty():
		var pick: int = await Dialogue.choose(ch["prompt"], ch["options"])
		if pick == 1:
			break
		await Dialogue.say(ch["stay_lines"])
	SaveSystem.data["flags"][level_id + "_intro"] = true
	_save_progress()
	_busy = false
	_show_card()


func _on_exit() -> void:
	if _busy:
		return
	_busy = true
	await Dialogue.say(def["exit"]["lines"])
	SaveSystem.data["flags"][level_id + "_complete"] = true
	SaveSystem.data["checkpoint"] = ""
	_save_progress()
	var next := str(def.get("next", ""))
	if next != "":
		SaveSystem.data["stage"] = next
		var entry: Dictionary = def.get("next_entry", {})
		if not entry.is_empty():
			# open the next stage part way in, with what has already happened marked done
			SaveSystem.data["checkpoint"] = str(entry.get("checkpoint", ""))
			for f: String in entry.get("flags", []):
				SaveSystem.data["flags"][f] = true
			_handed_on = true
		SaveSystem.save()
	var t := create_tween()
	t.tween_property(_fade, "color:a", 1.0, 0.8)
	await t.finished
	if next != "":
		requested_id = next
		get_tree().change_scene_to_file("res://scenes/stage.tscn")
	else:
		get_tree().change_scene_to_file("res://scenes/title.tscn")


func _respawn() -> void:
	if _fading:
		return
	_fading = true
	Audio.sfx("respawn", -2.0)
	var t := create_tween()
	t.tween_property(_fade, "color:a", 1.0, 0.3)
	t.tween_callback(func() -> void:
		player.respawn_at(_checkpoint_pos)
		if boss and boss.has_method("restart_phase"):
			boss.restart_phase())
	t.tween_property(_fade, "color:a", 0.0, 0.3)
	t.tween_callback(func() -> void: _fading = false)


func _save_progress() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	SaveSystem.data["playtime_s"] = float(SaveSystem.data.get("playtime_s", 0.0)) + now - _playtime_start
	_playtime_start = now
	SaveSystem.data["stage"] = level_id
	SaveSystem.save()


# ------------------------------------------------------------------ HUD

func _update_hud() -> void:
	var total_scrolls: int = def.get("scrolls", []).size()
	var got := 0
	for s: Dictionary in def.get("scrolls", []):
		if s["id"] in SaveSystem.data.get("scrolls", []):
			got += 1
	_hud_stats.text = "%s %d   %s %d/%d" % [tr("HUD_LIGHT"), light_count, tr("HUD_SCROLLS"), got, total_scrolls]
	if _lamps:
		_lamps.set_counts(light_count, got, total_scrolls)


## The HUD (gdd.md 5), top left of the safe area: an oak plaque with the lantern (light
## gathered) and the sealed scroll (scrolls found), and Hope as a row of candles under it.
## Art from assets/ui/kit_c (UiKit). Without the kit the old text label and lamps show.
class HopeLamps extends Control:
	var player: Player
	var stats: Label             # the scene's text label, used when the kit is missing
	var _kit := false
	var _light: Label
	var _scrolls: Label
	var _lantern: TextureRect
	var _plaque: PanelContainer
	var _lit: Texture2D
	var _out: Texture2D
	var _last_light := -1

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := UiKit.nine("plaque", Vector4(6, 6, 6, 6), Vector4(6, 3, 8, 3))
		_lit = UiKit.tex("candle_lit")
		_out = UiKit.tex("candle_out")
		_kit = sb != null and _lit != null and _out != null
		if not _kit:
			return
		stats.visible = false
		_plaque = PanelContainer.new()
		_plaque.add_theme_stylebox_override("panel", sb)
		_plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_plaque)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 3)
		_plaque.add_child(row)
		_lantern = UiKit.sprite("lantern")
		_lantern.pivot_offset = _lantern.custom_minimum_size / 2.0
		row.add_child(_lantern)
		_light = _count()
		row.add_child(_light)
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(4, 0)
		row.add_child(gap)
		var scroll := UiKit.sprite("scroll")
		scroll.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(scroll)
		_scrolls = _count()
		row.add_child(_scrolls)

	func _count() -> Label:
		var l := Label.new()
		l.add_theme_font_size_override("font_size", 8)
		l.add_theme_color_override("font_color", UiKit.PARCHMENT)
		l.add_theme_color_override("font_outline_color", Color("1a1214"))
		l.add_theme_constant_override("outline_size", 2)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		return l

	func set_counts(light: int, got: int, total: int) -> void:
		if not _kit:
			return
		_light.text = str(light)
		_scrolls.text = "%d/%d" % [got, total]
		if _last_light >= 0 and light > _last_light:
			# the lantern swells as light is gathered
			_lantern.scale = Vector2(1.35, 1.35)
			create_tween().tween_property(_lantern, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)
		_last_light = light

	func _process(_d: float) -> void:
		var safe := Rect2(ScreenFit.safe_rect())
		if _kit:
			position = Vector2(maxf(10.0, safe.position.x + 8.0), safe.position.y + 6.0)
		else:
			position = Vector2(maxf(34.0, safe.position.x + 12.0), safe.position.y + 26.0)
		queue_redraw()

	func _draw() -> void:
		if player == null:
			return
		if _kit:
			# candles stand on a line under the plaque; a spent one is shorter, its wick smoking
			var base := _plaque.size.y + 2.0 + _lit.get_height() * 0.5
			for i in player.max_hope:
				var t := _lit if i < player.hope else _out
				var sz := t.get_size() * 0.5
				draw_texture_rect(t, Rect2(Vector2(4.0 + i * 9.0, base - sz.y), sz), false)
			return
		for i in player.max_hope:
			var lit := i < player.hope
			var c := Vector2(i * 12.0, 0)
			draw_rect(Rect2(c + Vector2(-3, -4), Vector2(7, 9)), Color("241a38"))
			draw_rect(Rect2(c + Vector2(-2, -3), Vector2(5, 7)), Color("f0b94d") if lit else Color("4a3f5c"))
			if lit:
				draw_rect(Rect2(c + Vector2(-1, -2), Vector2(2, 2)), Color("fff2c2"))


func _toast(text: String) -> void:
	_card.text = text
	_card.modulate.a = 1.0
	var t := create_tween()
	t.tween_interval(1.2)
	t.tween_property(_card, "modulate:a", 0.0, 0.5)


func _show_card() -> void:
	_toast(tr(def["title_key"]))
