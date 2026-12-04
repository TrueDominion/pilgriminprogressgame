extends Node
## The painted City (city_c) hands on to Stage 1's fields (def "next_entry"). Walk Christian
## off the City's end and check that Stage 1 opens at checkpoint B with no intro and no
## title card, Pliable already walking with him, and the save pointing at Stage 1.
## Run headless:
##   godot --headless --fixed-fps 60 --path game res://tests/handoff_test.tscn

const TILE := 16.0
const MAX_FRAMES := 60 * 20


func _ready() -> void:
	Audio.enabled = false
	SaveSystem.current_slot = 2
	SaveSystem.erase(2)
	SaveSystem.data = SaveSystem.empty_state()
	var ok_new := str(SaveSystem.data["stage"]) == "city_c"
	SaveSystem.data["flags"]["city_c_intro"] = true
	Level.requested_id = str(SaveSystem.data["stage"])
	var city: Level = load("res://scenes/stage.tscn").instantiate()
	# the level is the current scene, so the stage change frees it and not this test
	get_tree().root.add_child.call_deferred(city)
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().current_scene = city
	var ex: Dictionary = city.def["exit"]
	city.player.global_position = city._tile_pos(float(ex["x"]) - 3.0, float(ex["h"]) + 1.0)
	var next: Level
	for frame in MAX_FRAMES:
		await get_tree().physics_frame
		Input.action_press("move_right")
		var cur := get_tree().current_scene
		if cur is Level and cur != city and is_instance_valid(cur) and (cur as Level).player != null:
			next = cur
			break
	Input.action_release("move_right")
	if next == null:
		print("Handoff: Stage 1 never opened")
		print("RESULT: FAIL")
		get_tree().quit(1)
		return
	for i in 30:
		await get_tree().physics_frame
	var tx := next.player.global_position.x / TILE
	var following: bool = next._follower != null and next._follower.get_meta("following", false)
	var ok: bool = ok_new and next.level_id == "stage1" and absf(tx - 170.5) < 3.0 and following \
		and not Dialogue.active and str(SaveSystem.data["stage"]) == "stage1" \
		and SaveSystem.data["flags"].get("city_c_complete", false)
	print("Handoff: new game starts in %s, next %s at tile %.1f (checkpoint B 170), Pliable following %s, dialogue open %s" % [
		"city_c" if ok_new else "?", next.level_id, tx, following, Dialogue.active])
	print("RESULT: %s" % ("PASS" if ok else "FAIL"))
	SaveSystem.erase(2)
	get_tree().quit(0 if ok else 1)
