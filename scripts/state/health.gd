extends CanvasLayer
## Autoload "Health": the player's lantern flames (docs/COMBAT_DESIGN.md), kept across rooms,
## the lantern oil that fighting fills and healing spends, and their display.

const MAX_FLAMES := 5
const SAFE_TIME := 1.0
const MAX_OIL := 9
## Oil spent on one flame, and how long the heal key must be held.
const HEAL_COST := 3
const HEAL_TIME := 0.8
const ShadeScene = preload("res://scenes/enemies/shade.tscn")

var flames: int = MAX_FLAMES
var oil: int = 0

## Death's price, held until the shade is broken: one flame the lantern cannot relight,
## and the oil it was carrying, left at the spot where it went out.
var cracked := false
var shade_room := ""
var shade_at := Vector2.ZERO
var shade_oil: int = 0

var _safe_left := 0.0
var _player: CharacterBody2D
var _row := Control.new()
var _heal_held := 0.0


func _ready() -> void:
	layer = 10
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.draw.connect(_draw_flames)
	add_child(_row)
	Respawn.respawned.connect(refill.unbind(3))
	WorldState.state_reset.connect(_on_new_game)


## Takes one flame and knocks the player away from from_x. False when the hit did not count.
func damage(player: CharacterBody2D, from_x: float) -> bool:
	if _safe_left > 0.0 or flames == 0 or Respawn.is_respawning():
		return false
	flames -= 1
	_heal_held = 0.0
	Juice.impact(player.global_position + Vector2(0.0, -40.0), 1.8, Color("#ff7a5c"))
	_safe_left = SAFE_TIME
	_player = player
	_row.queue_redraw()
	player.call(&"take_hit", from_x)
	if flames == 0:
		_drop_shade(player)
		Respawn.respawn(Respawn.REASON_DEFEAT)
	return true


## The lantern it was carrying stays where it fell. Dying again before reclaiming the last
## one forfeits that oil: there is only ever one shade, and it is always the newest death.
func _drop_shade(player: CharacterBody2D) -> void:
	var carried := oil
	oil = 0
	var room := get_tree().current_scene as TransitionRoom
	if room == null:
		return
	shade_room = room.scene_file_path
	shade_at = player.global_position
	shade_oil = carried
	cracked = true


## The flame comes back lit and the oil comes back with it. Called by the shade on defeat.
func reclaim() -> void:
	cracked = false
	shade_room = ""
	flames = mini(flames + 1, MAX_FLAMES)
	oil = mini(oil + shade_oil, MAX_OIL)
	shade_oil = 0
	announce("Lantern mended", "The flame it took burns again.")
	_row.queue_redraw()


## How many flames the lantern can hold right now. A shade out in the world costs one.
func max_flames() -> int:
	return MAX_FLAMES - (1 if cracked else 0)


## Puts the shade back in the room it was left in, once that room is on screen again.
func _tend_shade() -> void:
	if shade_room.is_empty() or Respawn.is_respawning():
		return
	var room := get_tree().current_scene as TransitionRoom
	if room == null or room.scene_file_path != shade_room:
		return
	if get_tree().get_first_node_in_group(&"shade") != null:
		return
	var shade: Node2D = ShadeScene.instantiate()
	shade.position = shade_at
	room.add_child.call_deferred(shade)


func add_oil() -> void:
	oil = mini(oil + 1, MAX_OIL)
	_row.queue_redraw()


## A short banner across the screen, for something newly won.
func announce(title: String, line: String) -> void:
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	box.offset_top = 150.0
	for part: Array in [[title, 34], [line, 18]]:
		var label := Label.new()
		label.text = part[0]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override(&"font_size", part[1])
		label.add_theme_color_override(&"font_color", Color("#ffd594"))
		label.add_theme_color_override(&"font_outline_color", Color("#05090d"))
		label.add_theme_constant_override(&"outline_size", 8)
		box.add_child(label)
	add_child(box)
	var fade := box.create_tween()
	fade.tween_interval(3.5)
	fade.tween_property(box, "modulate:a", 0.0, 0.8)
	fade.tween_callback(box.queue_free)


func _on_new_game() -> void:
	oil = 0
	cracked = false
	shade_room = ""
	shade_oil = 0
	refill()


## Holding the heal key while standing still turns oil into a flame.
func _heal(delta: float) -> void:
	var room := get_tree().current_scene as TransitionRoom
	# A room is mid-build during a transition, so its player can be null for a frame.
	var still := room != null and room.player != null and room.player.is_on_floor() \
			and absf(room.player.velocity.x) < 1.0
	var before := _heal_held
	if still and Input.is_action_pressed(&"player_heal") and oil >= HEAL_COST and flames < max_flames():
		_heal_held += delta
		if _heal_held >= HEAL_TIME:
			_heal_held = 0.0
			oil -= HEAL_COST
			flames += 1
			Juice.impact(room.player.global_position + Vector2(0.0, -40.0), 0.8, Color("#fff2cf"))
	else:
		_heal_held = 0.0
	if _heal_held != before:
		_row.queue_redraw()


func refill() -> void:
	flames = max_flames()
	_safe_left = 0.0
	if is_instance_valid(_player):
		_player.modulate.a = 1.0
	_row.queue_redraw()


func _physics_process(delta: float) -> void:
	_row.visible = get_tree().current_scene is TransitionRoom
	_tend_shade()
	_heal(delta)
	if _safe_left <= 0.0:
		return
	_safe_left = maxf(_safe_left - delta, 0.0)
	if is_instance_valid(_player):
		# Blink while the player cannot be hit again.
		_player.modulate.a = 0.4 if fmod(_safe_left, 0.2) > 0.1 else 1.0


func _draw_flames() -> void:
	for index in MAX_FLAMES:
		var at := Vector2(34.0 + index * 30.0, 90.0)
		var shape := PackedVector2Array([at + Vector2(0, -16), at + Vector2(8, -3),
				at + Vector2(8, 5), at + Vector2(0, 11), at + Vector2(-8, 5), at + Vector2(-8, -3)])
		if index < flames:
			_row.draw_circle(at, 15.0, Color(1.0, 0.77, 0.42, 0.18))
			_row.draw_colored_polygon(shape, Color("#ffc46b"))
			_row.draw_circle(at + Vector2(0, 3), 4.0, Color("#fff2cf"))
		elif index < max_flames():
			shape.append(shape[0])
			_row.draw_polyline(shape, Color(0.6, 0.7, 0.75, 0.6), 2.0)
		else:
			# The cracked slot: struck through until the shade gives it back.
			shape.append(shape[0])
			_row.draw_polyline(shape, Color(0.45, 0.3, 0.33, 0.5), 2.0)
			_row.draw_line(at + Vector2(-7, -7), at + Vector2(7, 7), Color("#c2564e"), 2.0)
			_row.draw_line(at + Vector2(7, -7), at + Vector2(-7, 7), Color("#c2564e"), 2.0)
	# Lantern oil: three measures of three, each worth one flame.
	for measure in MAX_OIL:
		var group_offset: float = floorf(float(measure) / HEAL_COST) * 6.0
		var left: float = 20.0 + measure * 15.0 + group_offset
		_row.draw_rect(Rect2(left, 112.0, 13.0, 7.0),
				Color("#8fd3e8") if measure < oil else Color(0.6, 0.7, 0.75, 0.25))
	if _heal_held > 0.0 and flames < max_flames():
		_row.draw_arc(Vector2(34.0 + flames * 30.0, 90.0), 14.0, -PI * 0.5,
				-PI * 0.5 + TAU * _heal_held / HEAL_TIME, 24, Color("#fff2cf"), 3.0)
