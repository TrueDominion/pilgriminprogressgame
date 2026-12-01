extends Node
## Stage 5 rules (design/levels/stage5.md):
## 1. The arbour: standing up before 4 s keeps the Roll; dozing past 4 s loses it, the
##    summit gate stays shut, and picking the Roll up again opens it.
## 2. The lions: the 2 tiles between the paws are always safe; inside a paw's reach is not.
## Run headless: godot --headless --fixed-fps 60 --path game res://tests/stage5_test.tscn

const TILE := 16.0


func _ready() -> void:
	Audio.enabled = false
	Settings.assist = true
	Dialogue.autoplay_choice = 1
	SaveSystem.current_slot = 2
	SaveSystem.erase(2)
	SaveSystem.data = SaveSystem.empty_state()
	for f in ["stage5_intro", "stage5_hill", "stage5_lions_warning", "stage5_watchful"]:
		SaveSystem.data["flags"][f] = true
	Level.requested_id = "stage5"
	var level: Level = load("res://scenes/stage.tscn").instantiate()
	add_child(level)
	await get_tree().process_frame
	var f: Dictionary = SaveSystem.data["flags"]
	var rest: Dictionary = level.def["rests"][0]
	var p := level.player

	# 1a. a short rest keeps the Roll
	p.respawn_at(Vector2(34.5 * TILE, -35 * TILE))
	level._rest(rest)
	await _frames(int(3.0 * 60))
	Input.action_press("move_right")
	await _frames(10)
	Input.action_release("move_right")
	var kept: bool = f.get("has_roll", false)

	# 1b. a long rest loses it; the gate at the summit stays shut
	p.respawn_at(Vector2(34.5 * TILE, -35 * TILE))
	level._rest(rest)
	await _frames(int(5.0 * 60))
	var lost: bool = not f.get("has_roll", true) and f.get("stage5_roll_lost", false)
	p.respawn_at(Vector2(58 * TILE, -66 * TILE))
	await _hold_right(4.0)
	var gate_held := p.global_position.x < 62 * TILE

	# 1c. picking the Roll up again opens the gate
	var roll_entry: Dictionary = {}
	for it: Dictionary in level._interactables:
		if it["kind"] == "item" and it["data"]["id"] == "roll":
			roll_entry = it
	if not roll_entry.is_empty():
		level._use_item(roll_entry)
		await _frames(120)
	p.respawn_at(Vector2(58 * TILE, -66 * TILE))
	await _hold_right(3.0)
	var gate_open := p.global_position.x > 64 * TILE

	# 2. the lions
	var hz: Hazards = level.hazards
	p.respawn_at(Vector2(93 * TILE, -66 * TILE))
	var before := hz.hits
	await _frames(6 * 60)
	var middle_hits := hz.hits - before
	p.respawn_at(Vector2(89.5 * TILE, -66 * TILE))
	before = hz.hits
	await _frames(6 * 60)
	var reach_hits := hz.hits - before

	var ok := kept and lost and gate_held and gate_open and middle_hits == 0 and reach_hits > 0
	print("Stage 5: short rest keeps the Roll %s; long rest loses it %s; gate held %s; gate opens with the Roll %s; lions: middle %d hits, in reach %d hits" % [
		kept, lost, gate_held, gate_open, middle_hits, reach_hits])
	print("RESULT: %s" % ("PASS" if ok else "FAIL"))
	SaveSystem.erase(2)
	get_tree().quit(0 if ok else 1)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _hold_right(seconds: float) -> void:
	Input.action_press("move_right")
	await _frames(int(seconds * 60))
	Input.action_release("move_right")
