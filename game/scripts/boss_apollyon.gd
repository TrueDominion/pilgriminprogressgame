extends Node2D
## Apollyon (stage 6, design/levels/stage6.md, gdd.md 9). Three phases of 4 hits:
##   1. He hovers and throws fiery darts in volleys after a glow. Only darts sent back with
##      the shield hurt him.
##   2. He lands and swipes after a wind-up. After each swipe he recovers, and the sword can
##      strike him then.
##   3. Both, faster, and short-lived patches of fire on the floor. A sword strike soon after
##      a deflected dart counts twice.
## Losing Christian's Hope restarts the current phase, not the fight. When he falls,
## Apollyon flies away (he is never killed on screen), a healing leaf restores Hope and the
## Scroll he drops is collected. Tuning comes from the level file ("boss").

signal defeated

const TILE := 16.0
const HITS := 4

var level: Node
var cfg: Dictionary
var phase := 0
var hp := HITS
var state := "idle"       # idle, hover, windup, swipe, recover, fleeing
var vulnerable := false   # the sword can strike (recovering after a swipe)
var _t := 0.0
var _combo := 0.0         # seconds left in which a sword strike counts twice (phase 3)
var _home: Vector2        # ground position at the arena's far side
var _body: Node2D
var _glow: Polygon2D
var _fires: Array = []
var _bar: Node2D


func setup(lvl: Node, c: Dictionary) -> void:
	level = lvl
	cfg = c
	name = "Apollyon"
	_home = Vector2(float(c["x"]) * TILE, -float(c["h"]) * TILE)
	position = _home + Vector2(0, -float(c.get("hover", 5)) * TILE)
	_build_body()
	level.add_moving_target(self, Vector2(-20, -52), Vector2(40, 52), take_hit)
	_build_bar()
	_start_phase(1)


func _build_body() -> void:
	_body = Node2D.new()
	add_child(_body)
	var tex_path := "res://assets/sprites/boss/apollyon.png"
	if ResourceLoader.exists(tex_path):
		var spr := Sprite2D.new()
		spr.texture = load(tex_path)
		spr.centered = false
		spr.position = Vector2(-spr.texture.get_width() / 2.0, -spr.texture.get_height())
		_body.add_child(spr)
	else:
		# a stand-in: dark scaled body, two wings, ember eyes (dramatic, not grotesque)
		for w in [-1.0, 1.0]:
			var wing := Polygon2D.new()
			wing.polygon = PackedVector2Array([Vector2(0, -40), Vector2(34 * w, -64), Vector2(40 * w, -30), Vector2(10 * w, -24)])
			wing.color = Color("352a52")
			_body.add_child(wing)
		var torso := Polygon2D.new()
		torso.polygon = PackedVector2Array([Vector2(-12, -52), Vector2(12, -52), Vector2(16, -10), Vector2(8, 0), Vector2(-8, 0), Vector2(-16, -10)])
		torso.color = Color("4a3f5c")
		_body.add_child(torso)
		var head := Polygon2D.new()
		head.polygon = PackedVector2Array([Vector2(-8, -64), Vector2(8, -64), Vector2(10, -52), Vector2(-10, -52)])
		head.color = Color("6c677d")
		_body.add_child(head)
		for ex in [-4.0, 3.0]:
			var eye := Polygon2D.new()
			eye.polygon = PackedVector2Array([Vector2(ex, -60), Vector2(ex + 2, -60), Vector2(ex + 2, -58), Vector2(ex, -58)])
			eye.color = Color("e3765a")
			_body.add_child(eye)
	_glow = Polygon2D.new()
	var pts := PackedVector2Array()
	for k in 12:
		pts.append(Vector2(cos(TAU * k / 12.0) * 30.0, sin(TAU * k / 12.0) * 34.0 - 30.0))
	_glow.polygon = pts
	_glow.color = Color(0.89, 0.46, 0.35, 0.0)
	add_child(_glow)
	move_child(_glow, 0)


func _build_bar() -> void:
	## Phase and hits shown as pips above him: readable without numbers.
	_bar = Node2D.new()
	_bar.position = Vector2(-18, -76)
	add_child(_bar)


func _update_bar() -> void:
	for c in _bar.get_children():
		c.queue_free()
	for i in HITS:
		var pip := Polygon2D.new()
		pip.polygon = PackedVector2Array([Vector2(i * 10, 0), Vector2(i * 10 + 7, 0), Vector2(i * 10 + 7, 4), Vector2(i * 10, 4)])
		pip.color = Color("e3765a") if i < hp else Color("352a52")
		_bar.add_child(pip)


func _start_phase(n: int) -> void:
	phase = n
	hp = HITS
	vulnerable = false
	_t = 0.0
	_clear_fires()
	_update_bar()
	if n == 1:
		state = "hover"
		_fly_to(_home + Vector2(0, -float(cfg.get("hover", 5)) * TILE))
	else:
		state = "idle"
		_fly_to(_home)


## Called by the level after Christian loses all Hope: the phase starts again.
func restart_phase() -> void:
	if state != "fleeing":
		_start_phase(phase)


func _fly_to(p: Vector2) -> void:
	var t := create_tween()
	t.tween_property(self, "position", p, 0.8).set_trans(Tween.TRANS_SINE)


func _tune(key: String) -> float:
	return float(cfg["phases"][phase - 1][key])


func _physics_process(delta: float) -> void:
	if state == "fleeing" or level.player == null:
		return
	if level._busy or level.player.frozen:
		return
	_t += delta
	_combo = maxf(_combo - delta, 0.0)
	_body.scale.x = -1.0 if level.player.global_position.x < global_position.x else 1.0
	match phase:
		1:
			_darts_cycle()
		2:
			_melee_cycle(delta)
		3:
			if fmod(floorf(_t / 3.2), 2.0) == 0.0:
				_darts_cycle()
			else:
				_melee_cycle(delta)
			_fire_cycle(delta)
	_glow.color.a = move_toward(_glow.color.a, 0.0, delta * 1.5)


func _darts_cycle() -> void:
	## Glow for the telegraph, then a volley of three darts at Christian.
	var every := _tune("every")
	var warn := _tune("warn")
	var c := fmod(_t, every)
	if c > every - warn:
		_glow.color.a = 0.25 + 0.35 * (c - (every - warn)) / warn
	if c < get_physics_process_delta_time():
		var target: Vector2 = level.player.global_position + Vector2(0, -22)
		var from := global_position + Vector2(0, -36)
		for spread in [-0.12, 0.0, 0.12]:
			var dir := (target - from).normalized().rotated(spread)
			level.hazards.spawn_projectile(from, dir, _tune("dart_speed"), "dart", "apollyon")
		Audio.sfx("arrow", -2.0, 0.05, 0.7)


func _melee_cycle(delta: float) -> void:
	## Step toward Christian, wind up (a glow), swipe the ground in front, then recover.
	var p: Vector2 = level.player.global_position
	match state:
		"idle", "hover":
			state = "approach"
			_t = 0.0
		"approach":
			var to := p.x + (34.0 if p.x > global_position.x else -34.0) * -1.0
			position.x = move_toward(position.x, clampf(to, float(cfg["x0"]) * TILE, float(cfg["x1"]) * TILE), 60.0 * delta)
			position.y = move_toward(position.y, _home.y, 200.0 * delta)
			# he stalks a moment before winding up ("stalk" seconds), so the swing can be read
			if (absf(p.x - global_position.x) < 56.0 and _t > _tune("stalk")) or _t > 2.5 + _tune("stalk"):
				state = "windup"
				_t = 0.0
		"windup":
			_glow.color.a = 0.6
			if _t >= _tune("warn"):
				state = "swipe"
				_t = 0.0
				Audio.sfx("rockfall", -2.0, 0.05, 1.4)
				var side := -1.0 if p.x < global_position.x else 1.0
				var reach := Rect2(global_position + Vector2(-8 if side > 0 else -52, -40), Vector2(60, 40))
				if reach.has_point(p + Vector2(0, -18)):
					level.player.hurt(global_position.x)
		"swipe":
			if _t >= 0.2:
				state = "recover"
				vulnerable = true
				_t = 0.0
				_body.modulate = Color(0.75, 0.75, 0.85)
		"recover":
			if _t >= _tune("recover"):
				state = "approach"
				vulnerable = false
				_body.modulate = Color.WHITE
				_t = 0.0


func _fire_cycle(delta: float) -> void:
	## Phase 3: short-lived fire on the floor, shown as embers first.
	var every := 2.6
	if fmod(_t + 1.0, every) < delta:
		var x := randf_range(float(cfg["x0"]) + 1.0, float(cfg["x1"]) - 1.0) * TILE
		var patch := Polygon2D.new()
		patch.polygon = PackedVector2Array([Vector2(-16, 0), Vector2(-12, -6), Vector2(-4, -2), Vector2(2, -9), Vector2(8, -3), Vector2(14, -7), Vector2(16, 0)])
		patch.color = Color(0.89, 0.46, 0.35, 0.3)
		patch.position = Vector2(x, _home.y)
		level.get_node("World").add_child(patch)
		_fires.append({"node": patch, "age": 0.0})
	for f in _fires.duplicate():
		f["age"] += delta
		var n: Polygon2D = f["node"]
		if f["age"] > 0.5:
			n.color.a = 0.85
			var p: Vector2 = level.player.global_position
			if absf(p.x - n.position.x) < 14.0 and p.y > _home.y - 20.0:
				level.player.hurt(n.position.x)
		if f["age"] > 2.5:
			n.queue_free()
			_fires.erase(f)


func _clear_fires() -> void:
	for f in _fires:
		(f["node"] as Node2D).queue_free()
	_fires.clear()


## Struck by the sword ("sword") or by a dart sent back with the shield ("deflect").
func take_hit(kind: String) -> void:
	if state == "fleeing":
		return
	var dmg := 0
	if kind == "deflect" and phase != 2:
		dmg = 1
		if phase == 3:
			_combo = 1.5
	elif kind == "sword" and vulnerable:
		dmg = 2 if _combo > 0.0 else 1
		_combo = 0.0
		# one strike per opening: he shakes it off and comes again
		vulnerable = false
		state = "approach"
		_t = 0.0
	if dmg == 0:
		Audio.sfx("menu_select", -6.0, 0.0, 0.6)   # a dull clang: not now
		return
	hp -= dmg
	Audio.sfx("land_heavy", 0.0, 0.05, 0.8)
	var t := create_tween()
	t.tween_property(_body, "modulate", Color(1.6, 1.3, 1.3), 0.05)
	t.tween_property(_body, "modulate", Color.WHITE, 0.15)
	_update_bar()
	if hp <= 0:
		if phase < 3:
			_start_phase(phase + 1)
		else:
			_flee()


func _flee() -> void:
	state = "fleeing"
	vulnerable = false
	_clear_fires()
	_bar.visible = false
	defeated.emit()
