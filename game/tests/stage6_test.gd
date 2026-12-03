extends Node
## Stage 6 rules (design/levels/stage6.md):
## 1. The arena's far wall holds until Apollyon flees.
## 2. Losing all Hope mid-fight restarts the current phase, not the fight.
## 3. Leaving mid-fight and coming back starts the fight again (the event re-arms).
## 4. When he flees: the wall opens, Hope is restored, and his Scroll is collected.
## 5. The dark: near black (8%) in the valley with the lamp lit; full light outside it.
## Run headless: godot --headless --fixed-fps 60 --path game res://tests/stage6_test.tscn

const TILE := 16.0


func _ready() -> void:
	Audio.enabled = false
	Settings.assist = false
	Dialogue.autoplay_choice = 1
	SaveSystem.current_slot = 2
	SaveSystem.erase(2)
	SaveSystem.data = SaveSystem.empty_state()
	SaveSystem.data["flags"]["stage6_intro"] = true
	var level := await _load()
	var p := level.player
	var f: Dictionary = SaveSystem.data["flags"]

	# 1. the far wall holds before the fight
	p.respawn_at(Vector2(93 * TILE, 0))
	await _hold_right(2.0)
	var wall_held := p.global_position.x < 97 * TILE

	# start the fight: walk in at the event
	p.respawn_at(Vector2(64 * TILE, 0))
	await _hold_right(0.5)
	await _until(func() -> bool: return level.boss != null and not level._busy, 30.0)
	var started := level.boss != null
	await _frames(2)   # the freeze for the lines lifts on the next frame

	# 2. phase 2, then lose all Hope: phase 2 again, with all four hits to go
	level.boss._start_phase(2)
	level.boss.hp = 2
	p.hope = 1
	p._invuln = 0.0
	p.hurt(p.global_position.x + 10.0)
	await _frames(60)
	var phase_kept: bool = level.boss.phase == 2 and level.boss.hp == 4 and p.hope == p.max_hope

	# 3. leave mid-fight and come back: the fight starts again
	level.queue_free()
	await get_tree().process_frame
	var level2 := await _load()
	var rearmed: bool = not SaveSystem.data["flags"].get("stage6_apollyon", false)
	level = level2
	p = level.player
	p.respawn_at(Vector2(64 * TILE, 0))
	await _hold_right(0.5)
	await _until(func() -> bool: return level.boss != null and not level._busy, 30.0)
	var again: bool = level.boss != null and level.boss.phase == 1

	# 4. the last hit of phase 3: he flees
	level.boss._start_phase(3)
	level.boss.hp = 1
	p.hope = 1
	level.boss.take_hit("deflect")
	await _until(func() -> bool: return f.get("stage6_boss_done", false) and not level._busy, 30.0)
	await _frames(30)
	var fled: bool = level.boss == null and SaveSystem.data["flags"].get("stage6_boss_done", false)
	var healed := p.hope == p.max_hope
	var scroll: bool = "s6_apollyon" in SaveSystem.data.get("scrolls", [])
	p.respawn_at(Vector2(94 * TILE, 0))
	await _hold_right(1.5)
	var wall_open := p.global_position.x > 99 * TILE

	# 5. the dark
	p.respawn_at(Vector2(150 * TILE, 0))
	await _frames(10)
	var dark_c: Color = level._dark.color
	var lamp_e: float = level._lamp.energy
	p.respawn_at(Vector2(40 * TILE, 0))
	await _frames(10)
	var light_c: Color = level._dark.color
	var dark_ok := dark_c.r < 0.1 and lamp_e > 1.0 and light_c.r > 0.99

	var ok: bool = wall_held and started and phase_kept and rearmed and again and fled and healed and scroll and wall_open and dark_ok
	print("Stage 6: wall held %s; fight starts %s; Hope lost keeps phase 2 %s; re-armed after leaving %s; fight again %s; flees %s; healed %s; Scroll %s; wall opens %s; dark %.2f lamp %.1f, outside %.2f" % [
		wall_held, started, phase_kept, rearmed, again, fled, healed, scroll, wall_open, dark_c.r, lamp_e, light_c.r])
	print("RESULT: %s" % ("PASS" if ok else "FAIL"))
	SaveSystem.erase(2)
	get_tree().quit(0 if ok else 1)


func _load() -> Level:
	Level.requested_id = "stage6"
	var level: Level = load("res://scenes/stage.tscn").instantiate()
	add_child(level)
	await get_tree().process_frame
	return level


func _until(cond: Callable, seconds: float) -> void:
	for i in int(seconds * 60):
		if cond.call():
			return
		await get_tree().physics_frame


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _hold_right(seconds: float) -> void:
	Input.action_press("move_right")
	await _frames(int(seconds * 60))
	Input.action_release("move_right")
