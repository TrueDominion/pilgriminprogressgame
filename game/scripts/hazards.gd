class_name Hazards
extends Node2D
## Timed hazards for a stage, read from the level file (gdd.md 5, design/levels/stage3.md).
##   "rocks":  [{"x0", "x1", "h", "every", "warn"}]  a shadow grows under Christian for `warn`
##             seconds, then a rock falls on that spot. Active while he is between x0 and x1.
##   "arrows": [{"x0", "x1", "h", "every", "warn"}]  a glint (and a high chime) gives `warn`
##             seconds' notice, then a volley of arrows comes down from the upper right.
##             Any solid stops an arrow, so rocks and hedges are cover.
##   "throwers": [{"id", "x", "h", "zone": [x0, x1], "every", "needed"}]  someone throws fruit
##             straight at Christian while he is in the zone (the shield tutorial). Blocking
##             sends it back; after `needed` blocks the flag "<level>_<id>_done" is set.
##   "swipes": [{"x0", "x1", "every", "warn", "active", "offset"}]  a chained lion's paw sweeps
##             the zone: a roar and a crouch give `warn` seconds, then the zone hurts for
##             `active` seconds. Outside every zone is always safe (the middle of the path).
## The shield (Player.blocks_from) sends any projectile back the way it came.
## Hits cost 1 Hope through Player.hurt (none with Pilgrim's Aid). Units are tiles and seconds.

const TILE := 16.0
const ARROW_SPEED := 260.0          # px/s; slow on purpose, the burdened jump is slow
const ROCK_FALL_S := 0.22           # a rock's drop after its shadow's warning ends
const ARROW_OFFSETS := [-56.0, -24.0, 0.0, 24.0, 56.0]   # px around Christian

var level: Level
var _rock_t: Array[float] = []
var _arrow_t: Array[float] = []
var _arrows: Array[Node2D] = []
var _glint: Polygon2D
var hits := 0                       # for the bot test's report
var _thud_ready := true              # one arrow thud per volley, not five at once
var _throw_t := {}                   # thrower id -> seconds to the next throw
var _swipe_nodes := []               # per swipe: the warning paw drawn over the zone
var deflected := 0                   # projectiles sent back with the shield (bot test report)
var _clock := 0.0                    # game time for the lions' rhythm (pauses with the game)


func setup(lvl: Level) -> void:
	level = lvl
	for z: Dictionary in level.def.get("rocks", []):
		_rock_t.append(float(z["every"]))
	for z: Dictionary in level.def.get("arrows", []):
		_arrow_t.append(float(z["every"]))
	for z: Dictionary in level.def.get("swipes", []):
		var paw := Polygon2D.new()
		var w: float = (float(z["x1"]) - float(z["x0"])) * TILE
		paw.polygon = PackedVector2Array([Vector2(0, -30), Vector2(w, -30), Vector2(w, 0), Vector2(0, 0)])
		paw.color = Color(0.89, 0.46, 0.35, 0.0)
		paw.position = Vector2(float(z["x0"]) * TILE, 0)
		level.get_node("World").add_child(paw)
		_swipe_nodes.append(paw)
	var hud := CanvasLayer.new()
	hud.layer = 5
	add_child(hud)
	_glint = Polygon2D.new()
	_glint.polygon = PackedVector2Array([Vector2(0, -7), Vector2(3, -2), Vector2(8, 0), Vector2(3, 2),
		Vector2(0, 7), Vector2(-3, 2), Vector2(-8, 0), Vector2(-3, -2)])
	_glint.color = Color("fff2c2")
	_glint.visible = false
	hud.add_child(_glint)


func _physics_process(delta: float) -> void:
	var p := level.player
	if p == null or p.frozen:
		return
	var tx := p.global_position.x / TILE
	var rocks: Array = level.def.get("rocks", [])
	for i in rocks.size():
		var z: Dictionary = rocks[i]
		if tx < z["x0"] or tx > z["x1"]:
			_rock_t[i] = float(z["every"])
			continue
		_rock_t[i] -= delta
		if _rock_t[i] <= 0.0:
			_rock_t[i] = float(z["every"])
			# aim where he will be when it lands (warning plus fall), so walking on is answered
			# as surely as standing still; stopping or stepping back is the way out
			_drop_rock(p.global_position.x + p.velocity.x * (float(z["warn"]) + ROCK_FALL_S) + randf_range(-6, 6),
				-float(z.get("h", 0)) * TILE, float(z["warn"]))
	var fields: Array = level.def.get("arrows", [])
	var warning := false
	for i in fields.size():
		var z: Dictionary = fields[i]
		if tx < z["x0"] or tx > z["x1"]:
			_arrow_t[i] = float(z["every"])
			continue
		var before := _arrow_t[i]
		_arrow_t[i] -= delta
		var warn := float(z["warn"])
		if before > warn and _arrow_t[i] <= warn:
			Audio.sfx("light", -4.0, 0.0, 1.8)   # the glint has a sound, so it is not sight-only
		if _arrow_t[i] <= warn:
			warning = true
		if _arrow_t[i] <= 0.0:
			_arrow_t[i] = float(z["every"])
			_volley(p.global_position.x, -float(z.get("h", 0)) * TILE)
	_clock += delta
	_update_throwers(delta, tx)
	_update_swipes(tx)
	_glint.visible = warning and fmod(Time.get_ticks_msec() / 1000.0, 0.3) < 0.2
	if _glint.visible:
		var safe := Rect2(ScreenFit.safe_rect())
		_glint.position = Vector2(safe.end.x - 60, safe.position.y + 40)
	_move_arrows(delta)


# ------------------------------------------------------------------ throwers and swipes

func _update_throwers(delta: float, tx: float) -> void:
	for th: Dictionary in level.def.get("throwers", []):
		var flag := "%s_%s_done" % [level.level_id, th["id"]]
		if SaveSystem.data["flags"].get(flag, false):
			continue
		var zone: Array = th["zone"]
		if tx < zone[0] or tx > zone[1]:
			_throw_t[th["id"]] = 1.5
			continue
		_throw_t[th["id"]] = float(_throw_t.get(th["id"], 1.5)) - delta
		if _throw_t[th["id"]] <= 0.0:
			_throw_t[th["id"]] = float(th["every"])
			var from := Vector2((float(th["x"])) * TILE, -float(th["h"]) * TILE - 22)
			var p := level.player
			var dir := (p.global_position + Vector2(0, -22) - from).normalized()
			_spawn_projectile(from, Vector2(signf(dir.x), 0), 120.0, "fruit", th["id"])


func _update_swipes(tx: float) -> void:
	var swipes: Array = level.def.get("swipes", [])
	var now := _clock
	for i in swipes.size():
		var z: Dictionary = swipes[i]
		var t := fmod(now + float(z.get("offset", 0.0)), float(z["every"]))
		var warn_start := float(z["every"]) - float(z["warn"]) - float(z["active"])
		var paw: Polygon2D = _swipe_nodes[i]
		if t >= warn_start and t < warn_start + float(z["warn"]):
			# the roar: a faint, growing tint over the reach of the paw
			paw.color.a = 0.1 + 0.25 * (t - warn_start) / float(z["warn"])
			if t - warn_start < 0.05:
				Audio.sfx("rockfall", -6.0, 0.0, 0.6)
		elif t >= warn_start + float(z["warn"]):
			paw.color.a = 0.6
			var p := level.player
			if tx >= z["x0"] and tx <= z["x1"] and p.global_position.y > -float(z.get("h", 0)) * TILE - 40.0:
				if p.hurt((float(z["x0"]) + float(z["x1"])) * TILE / 2.0):
					hits += 1
		else:
			paw.color.a = 0.0


# ------------------------------------------------------------------ rocks

func _drop_rock(x: float, ground_y: float, warn: float) -> void:
	var shadow := Polygon2D.new()
	var pts := PackedVector2Array()
	for k in 10:
		var a := TAU * k / 10.0
		pts.append(Vector2(cos(a) * 9.0, sin(a) * 2.5))
	shadow.polygon = pts
	shadow.color = Color(0.08, 0.05, 0.12, 0.55)
	shadow.position = Vector2(x, ground_y - 1)
	shadow.scale = Vector2(0.3, 0.3)
	level.get_node("World").add_child(shadow)
	var t := create_tween()
	t.tween_property(shadow, "scale", Vector2.ONE, warn)
	t.tween_callback(func() -> void: _rock_falls(x, ground_y, shadow))


func _rock_falls(x: float, ground_y: float, shadow: Polygon2D) -> void:
	var rock := Polygon2D.new()
	rock.polygon = PackedVector2Array([Vector2(-7, -12), Vector2(5, -14), Vector2(8, -4), Vector2(3, 0),
		Vector2(-6, 0), Vector2(-9, -6)])
	rock.color = Color("6c677d")
	rock.position = Vector2(x, ground_y - 240)
	level.get_node("World").add_child(rock)
	var t := create_tween()
	t.tween_property(rock, "position:y", ground_y, ROCK_FALL_S).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void:
		var p := level.player
		if p and absf(p.global_position.x - x) < 14.0 and p.global_position.y > ground_y - 44.0:
			if p.hurt(x):
				hits += 1
		Audio.sfx("rockfall", -3.0, 0.1)
		shadow.queue_free())
	t.tween_property(rock, "modulate:a", 0.0, 0.6)
	t.tween_callback(rock.queue_free)


# ------------------------------------------------------------------ arrows

func spawn_projectile(from: Vector2, dir: Vector2, speed: float, kind: String, source: String) -> void:
	_spawn_projectile(from, dir, speed, kind, source)


func _spawn_projectile(from: Vector2, dir: Vector2, speed: float, kind: String, source: String) -> void:
	var node := Node2D.new()
	var shape := Polygon2D.new()
	if kind == "fruit":
		var pts := PackedVector2Array()
		for k in 8:
			pts.append(Vector2(cos(TAU * k / 8.0), sin(TAU * k / 8.0)) * 3.0)
		shape.polygon = pts
		shape.color = Color("c4513a")
	elif kind == "dart":
		# a fiery dart (Ephesians 6:16): a flame-coloured shaft with a bright head
		shape.polygon = PackedVector2Array([Vector2(-8, -1), Vector2(5, -1), Vector2(9, 0), Vector2(5, 1), Vector2(-8, 1)])
		shape.color = Color("e3765a")
		node.rotation = dir.angle()   # the node turns, so a deflect can turn it back
		var head := Polygon2D.new()
		head.polygon = PackedVector2Array([Vector2(4, -2), Vector2(10, 0), Vector2(4, 2)])
		head.color = Color("f9d77e")
		shape.add_child(head)
	node.add_child(shape)
	node.position = from
	node.set_meta("dir", dir)
	node.set_meta("speed", speed)
	node.set_meta("source", source)
	level.get_node("World").add_child(node)
	_arrows.append(node)


func _volley(px: float, ground_y: float) -> void:
	_thud_ready = true
	for o: float in ARROW_OFFSETS:
		var target := Vector2(px + o + randf_range(-6, 6), ground_y)
		var arrow := Node2D.new()
		var shaft := Polygon2D.new()
		shaft.polygon = PackedVector2Array([Vector2(-9, -0.5), Vector2(6, -0.5), Vector2(9, 0), Vector2(6, 0.5), Vector2(-9, 0.5)])
		shaft.color = Color("241a38")
		arrow.add_child(shaft)
		var dir := Vector2(-1, 1).normalized()
		arrow.position = target - dir * 300.0
		arrow.rotation = dir.angle()
		arrow.set_meta("dir", dir)
		level.get_node("World").add_child(arrow)
		_arrows.append(arrow)


func _move_arrows(delta: float) -> void:
	var space := get_world_2d().direct_space_state
	for arrow: Node2D in _arrows.duplicate():
		if not is_instance_valid(arrow):
			_arrows.erase(arrow)
			continue
		var dir: Vector2 = arrow.get_meta("dir")
		var from: Vector2 = arrow.position
		var to: Vector2 = from + dir * float(arrow.get_meta("speed", ARROW_SPEED)) * delta
		var q := PhysicsRayQueryParameters2D.create(arrow.get_parent().to_global(from), arrow.get_parent().to_global(to))
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			arrow.position = to
			if arrow.get_meta("deflected", false) and level.projectile_hits_target(arrow.global_position):
				_arrows.erase(arrow)
				arrow.queue_free()
			continue
		if hit["collider"] is Player and (hit["collider"] as Player).blocks_from(dir) and not arrow.get_meta("deflected", false):
			# the shield: back the way it came
			arrow.set_meta("dir", -dir)
			arrow.set_meta("deflected", true)
			arrow.rotation = (-dir).angle()
			arrow.position = from - dir * 4.0
			deflected += 1
			Audio.sfx("menu_select", -2.0, 0.05, 1.3)
			_count_block(str(arrow.get_meta("source", "")))
			continue
		_arrows.erase(arrow)
		if hit["collider"] is Player:
			if (hit["collider"] as Player).hurt(arrow.global_position.x + 40.0):
				hits += 1
			arrow.queue_free()
		else:
			# stuck in the ground or in cover; fades out
			if _thud_ready:
				_thud_ready = false
				Audio.sfx("arrow", -4.0, 0.08)
			arrow.global_position = hit["position"]
			var t := create_tween()
			t.tween_interval(0.8)
			t.tween_property(arrow, "modulate:a", 0.0, 0.4)
			t.tween_callback(arrow.queue_free)


func _count_block(source: String) -> void:
	for th: Dictionary in level.def.get("throwers", []):
		if th["id"] != source:
			continue
		var key := "%s_%s_blocks" % [level.level_id, source]
		var n := int(SaveSystem.data["flags"].get(key, 0)) + 1
		SaveSystem.data["flags"][key] = n
		if n >= int(th["needed"]):
			SaveSystem.data["flags"]["%s_%s_done" % [level.level_id, source]] = true
