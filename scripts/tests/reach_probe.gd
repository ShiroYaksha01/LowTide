extends Node
## Measures how far the side slash actually reaches, in pixels between centres.
## Run with: godot --headless --fixed-fps 60 --path . res://scenes/tests/reach_probe.tscn

const R3 := "res://scenes/rooms/r3_flooded_street.tscn"

func _ready() -> void:
	await get_tree().process_frame
	get_tree().current_scene = null
	WorldState.new_game()
	var room: TransitionRoom = load(R3).instantiate()
	get_tree().root.add_child(room)
	get_tree().current_scene = room
	var player: CharacterBody2D = room.player
	for n in ["WorkshopMite", "WorkshopMoth", "WalkwaySentry"]:
		var node: Node = room.get_node_or_null(n)
		if node != null:
			node.queue_free()
	# The mite is vulnerable at all times; the sentry only is while it pants,
	# which would measure its state machine instead of the slash.
	var sentry: Area2D = room.get_node("WalkwayMite")
	sentry.set_physics_process(false)
	await _frames(20)

	var floor_y := player.global_position.y
	var hit_at := 0.0
	for step in 40:
		var gap := 40.0 + float(step) * 4.0
		if not await _try(player, sentry, floor_y, gap):
			break
		hit_at = gap
	print("MAX_SIDE_SLASH_REACH_PX=", hit_at)
	var half: float = (player.get_node("BodyShape").shape as RectangleShape2D).size.x * 0.5
	print("PLAYER_HALF_WIDTH=", half, "  MITE_HALF_WIDTH=21")
	print("SURFACE_GAP_PX=", hit_at - half - 21.0)
	get_tree().quit()

## Stands the player `gap` px left of the sentry, faces right, swings once.
func _try(player: CharacterBody2D, sentry: Area2D, floor_y: float, gap: float) -> bool:
	sentry.health = 99
	var before: int = sentry.health
	# Turn the player to face right FIRST. Placing the target before this walked the player
	# roughly 8 px of the gap closed before the swing, so the reach this probe reported was
	# that much longer than the slash actually is.
	player.velocity = Vector2.ZERO
	Input.action_press(&"player_right")
	await _frames(2)
	Input.action_release(&"player_right")
	player.velocity = Vector2.ZERO
	await _frames(1)
	sentry.global_position = Vector2(player.global_position.x + gap, floor_y)
	await _frames(1)
	var event := InputEventAction.new()
	event.action = &"player_hook"
	event.pressed = true
	Input.parse_input_event(event)
	await _frames(30)
	return sentry.health < before

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame
