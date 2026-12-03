extends Node
## Bot playthrough of one stage with the burden on (issue #5). Holds right, jumps when
## blocked or at a ledge (and jumps again in the air once free of the burden), reads signs that
## reveal hidden steps, takes and uses items, knocks at gates, lets dialogue
## auto-advance and takes the second option of every choice ("go", "the narrow way"). Passes when the exit is reached. Run headless:
##   godot --headless --fixed-fps 60 --path game res://tests/stage_playthrough.tscn -- --level=stage2
## (no --level means stage1)

const MAX_FRAMES := 60 * 240

var _level: Level
var _level_id := "stage1"
var _last_read := {}   # sign id -> frame it was last read
var _doubled := false
var _wp := 0             # next waypoint on a vertical stage (level "bot_path")
var _wp_jump := 0        # frames the jump button stays held
var _wp_frames := 0      # frames spent on the current waypoint
var _boss_seen := ""


func _ready() -> void:
	Audio.enabled = false
	SaveSystem.current_slot = 2
	SaveSystem.erase(2)
	SaveSystem.data = SaveSystem.empty_state()
	Dialogue.autoplay_choice = 1
	# Pilgrim's Aid: hazards cost no Hope, so the bot always finishes; hits are still counted
	Settings.assist = true
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--level="):
			_level_id = arg.trim_prefix("--level=")
	Level.requested_id = _level_id
	_level = load("res://scenes/stage.tscn").instantiate()
	add_child(_level)
	await get_tree().process_frame
	var p: Player = _level.player
	var stuck := 0
	var last_x := 0.0
	var max_x := 0.0
	var respawns := 0
	var jump_cooldown := 0
	for frame in MAX_FRAMES:
		await get_tree().physics_frame
		if SaveSystem.data.get("flags", {}).get(_level_id + "_complete", false):
			_finish(true, frame, max_x, respawns)
			return
		if p == null or not is_instance_valid(p):
			break
		var path: Array = _level.def.get("bot_path", [])
		if _wp < path.size():
			_follow_path(p, path)
		else:
			Input.action_release("move_left")
			Input.action_press("move_right")
		Input.action_release("action")
		Input.action_release("attack")
		_fight(p)
		# read a sign that reveals hidden steps, again after a respawn if the steps have faded
		var focus: Dictionary = _level._focus
		# one press, then let go: a held button never counts as a fresh press
		if not focus.is_empty() and focus["kind"] in ["knock", "item"] and not p.frozen:
			var key: String = focus["kind"] + str(focus["data"].get("id", ""))
			if frame - int(_last_read.get(key, -100000)) > 60 * 4:
				_last_read[key] = frame
				Input.action_press("action")
		elif not focus.is_empty() and focus["kind"] == "read" and focus["data"].has("reveals") and not p.frozen:
			var sid: String = focus["data"]["id"]
			if frame - int(_last_read.get(sid, -100000)) > 60 * 10:
				_last_read[sid] = frame
				Input.action_press("action")
		max_x = maxf(max_x, p.global_position.x)
		if p.global_position.x < last_x - 32.0:
			respawns += 1
		jump_cooldown -= 1
		var blocked: bool = p.is_on_floor() and absf(p.velocity.x) < 5.0 and not p.frozen
		var ahead := _ground_ahead(p)
		var boss_on: bool = _level.boss != null and is_instance_valid(_level.boss)
		if _wp < path.size() or boss_on:
			pass
		elif jump_cooldown <= 0 and p.is_on_floor() and not p.frozen and (blocked or not ahead):
			Input.action_press("jump")
			jump_cooldown = 20
		elif not p.burdened and not p.is_on_floor() and p.velocity.y > 0.0 and not _ground_below(p) and not _doubled:
			# free set: a second jump when falling with nothing underneath
			Input.action_release("jump")
			await get_tree().physics_frame
			Input.action_press("jump")
			_doubled = true
			jump_cooldown = 20
		if _wp >= path.size():
			if p.is_on_floor():
				_doubled = false
			elif jump_cooldown < 8:
				Input.action_release("jump")
		stuck = stuck + 1 if absf(p.global_position.x - last_x) < 0.1 and not p.frozen and not boss_on else 0
		last_x = p.global_position.x
		if stuck > 60 * 20:
			break
	_finish(false, MAX_FRAMES, max_x, respawns)


func _ground_ahead(p: Player) -> bool:
	var space := p.get_world_2d().direct_space_state
	var q := PhysicsRayQueryParameters2D.create(p.global_position + Vector2(10, -4), p.global_position + Vector2(10, 20))
	return not space.intersect_ray(q).is_empty()


func _follow_path(p: Player, path: Array) -> void:
	## Climb by waypoints: walk to each one, jump when it is above, jump again in the air
	## if still short. Advance when standing on it.
	var wp: Array = path[_wp]
	var tx := float(wp[0]) * 16.0
	var th := float(wp[1])
	var ph := -p.global_position.y / 16.0
	var dx := tx - p.global_position.x
	Input.action_release("move_left")
	Input.action_release("move_right")
	if absf(dx) > 6.0:
		Input.action_press("move_right" if dx > 0 else "move_left")
	_wp_frames += 1
	if p.is_on_floor() and absf(ph - th) < 0.4 and absf(dx) < 20.0:
		_wp += 1
		_wp_frames = 0
		_doubled = false
		return
	if _wp_jump > 0:
		_wp_jump -= 1
		if _wp_jump == 0:
			Input.action_release("jump")
	elif p.is_on_floor() and th > ph + 0.5 and not p.frozen and absf(dx) < 7.0 * 16.0:
		Input.action_press("jump")
		_wp_jump = 14
		_doubled = false
	elif not p.is_on_floor() and p.velocity.y > -40.0 and ph < th - 0.2 and not _doubled and not p.burdened:
		Input.action_release("jump")
		_doubled = true
		await get_tree().physics_frame
		Input.action_press("jump")
		_wp_jump = 12


func _fight(p: Player) -> void:
	## The armoury: strike a target in reach; raise the shield at fruit coming in.
	if _level.boss and is_instance_valid(_level.boss):
		_fight_boss(p)
		return
	for t: Dictionary in _level._targets:
		if t.has("handler"):
			continue
		var r: Rect2 = t["rect"]
		if absf(r.get_center().x - p.global_position.x) < 26.0 and absf(r.get_center().y - p.global_position.y) < 40.0:
			# stand and strike until it breaks
			Input.action_release("move_right")
			if Engine.get_physics_frames() % 24 == 0:
				Input.action_press("attack")
	var incoming := false
	if _level.hazards:
		for a: Node2D in _level.hazards._arrows:
			if is_instance_valid(a) and a.global_position.distance_to(p.global_position) < 90.0 and not a.get_meta("deflected", false):
				incoming = true
	if incoming and p.has_shield:
		Input.action_press("block")
	else:
		Input.action_release("block")


func _fight_boss(p: Player) -> void:
	## Apollyon: hold the shield up at darts; keep clear of a wind-up; close in and strike
	## while he recovers after a swipe.
	var b: Node2D = _level.boss
	var tag := "%d/%d" % [b.phase, b.hp]
	if tag != _boss_seen:
		_boss_seen = tag
		print("%s bot: Apollyon phase %d, %d hits left, at %.1f s" % [_level_id, b.phase, b.hp, Engine.get_physics_frames() / 60.0])
	Input.action_release("move_right")
	Input.action_release("move_left")
	Input.action_release("block")
	if b.state == "fleeing":
		return
	var dx: float = b.global_position.x - p.global_position.x
	var incoming := false
	for a: Node2D in _level.hazards._arrows:
		if is_instance_valid(a) and a.global_position.distance_to(p.global_position) < 120.0 and not a.get_meta("deflected", false):
			incoming = true
	if b.state == "recover":
		if absf(dx) > 26.0:
			Input.action_press("move_right" if dx > 0 else "move_left")
		elif Engine.get_physics_frames() % 12 == 0:
			Input.action_press("attack")
		return
	if b.state in ["approach", "windup", "swipe"] and absf(dx) < 80.0:
		# step back out of reach (toward the side with more room)
		var away := "move_left" if dx > 0 else "move_right"
		if p.global_position.x / 16.0 < float(_level.def["boss"]["x0"]) + 2.0:
			away = "move_right" if dx > 0 else "move_left"
		Input.action_press(away)
		return
	if incoming:
		# face him, then hold the shield
		if (dx > 0) != (p.facing > 0):
			Input.action_press("move_right" if dx > 0 else "move_left")
		Input.action_press("block")
	elif (dx > 0) != (p.facing > 0):
		Input.action_press("move_right" if dx > 0 else "move_left")


func _ground_below(p: Player) -> bool:
	var space := p.get_world_2d().direct_space_state
	var q := PhysicsRayQueryParameters2D.create(p.global_position + Vector2(8 * p.facing, -2), p.global_position + Vector2(8 * p.facing, 120))
	return not space.intersect_ray(q).is_empty()


func _finish(ok: bool, frames: int, max_x: float, respawns: int) -> void:
	Input.action_release("move_right")
	Input.action_release("jump")
	Input.action_release("action")
	print("%s bot: %s in %.0f s of game time, furthest x %.0f tiles, respawns %d, light %d, hazard hits %d" % [
		_level_id, "REACHED EXIT" if ok else "DID NOT FINISH", frames / 60.0, max_x / 16.0, respawns, _level.light_count,
		_level.hazards.hits if _level.hazards else 0])
	var f: Dictionary = SaveSystem.data.get("flags", {})
	var notable := f.keys().filter(func(k: String) -> bool: return k == "burden_off" or k == "has_roll" or k.begins_with("has_") or k.contains("revealed") or k.begins_with("item_") or k.contains("target") or k.contains("_done") or k.contains("blocks"))
	if not notable.is_empty():
		print("%s bot: flags %s" % [_level_id, ", ".join(notable)])
	print("RESULT: %s" % ("PASS" if ok else "FAIL"))
	SaveSystem.erase(2)
	get_tree().quit(0 if ok else 1)
