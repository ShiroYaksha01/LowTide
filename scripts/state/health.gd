extends CanvasLayer
## Autoload "Health": the player's lantern flames (docs/COMBAT_DESIGN.md), kept across rooms,
## the lantern oil that fighting fills and healing spends, and their display.

const MAX_FLAMES := 5
const SAFE_TIME := 1.0
const MAX_OIL := 9
## Oil spent on one flame, and how long the heal key must be held.
const HEAL_COST := 3
## The lantern flare costs the same as a flame: burn it on them, or keep it for yourself.
const FLARE_COST := 3
## A new lantern holds one flare, so the special works the first time it is tried.
const START_OIL := 3
const OIL_SHORT_TIME := 0.45
const HEAL_TIME := 0.8

var flames: int = MAX_FLAMES
var oil: int = START_OIL
## Set by the dev menu only.
var invincible := false

var _safe_left := 0.0
var _player: CharacterBody2D
var _row := Control.new()
var _heal_held := 0.0
var _oil_short_left := 0.0


func _ready() -> void:
	layer = 10
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.draw.connect(_draw_flames)
	add_child(_row)
	Respawn.respawned.connect(refill.unbind(3))
	WorldState.state_reset.connect(_on_new_game)


## Takes one flame and knocks the player away from from_x. False when the hit did not count.
func damage(player: CharacterBody2D, from_x: float) -> bool:
	if invincible or _safe_left > 0.0 or flames == 0 or Respawn.is_respawning() or RoomTransitions.is_travelling():
		return false
	if player.call(&"is_dash_safe") or player.call(&"is_down"):
		return false
	flames -= 1
	_heal_held = 0.0
	Juice.impact(player.global_position + Vector2(0.0, -40.0), 1.8, Color("#ff7a5c"))
	_safe_left = SAFE_TIME
	_player = player
	_row.queue_redraw()
	player.call(&"take_hit", from_x)
	if flames > 0:
		Sound.play(&"hurt")
	else:
		# The oil spills with the lantern.
		oil = 0
		Respawn.respawn(Respawn.REASON_DEFEAT)
	return true


func is_healing() -> bool:
	return _heal_held > 0.0


func add_oil() -> void:
	oil = mini(oil + 1, MAX_OIL)
	_row.queue_redraw()


func can_flare() -> bool:
	return oil >= FLARE_COST


func spend_flare() -> void:
	oil -= FLARE_COST
	_row.queue_redraw()


## The special was asked for without the oil to pay: the measure flashes red.
func show_oil_short() -> void:
	if _oil_short_left <= 0.0:
		Sound.play(&"oil_low")
	_oil_short_left = OIL_SHORT_TIME
	_row.queue_redraw()


func _on_new_game() -> void:
	oil = START_OIL
	refill()


## Holding the heal key while standing still turns oil into a flame.
func _heal(delta: float) -> void:
	var room := get_tree().current_scene as TransitionRoom
	# A room is mid-build during a transition, so its player can be null for a frame.
	var still := not Respawn.is_respawning() and room != null and room.player != null and room.player.is_on_floor() \
			and absf(room.player.velocity.x) < 1.0
	var before := _heal_held
	if still and Input.is_action_pressed(&"player_heal") and oil >= HEAL_COST and flames < MAX_FLAMES:
		if _heal_held == 0.0:
			Sound.play(&"heal_charge")
		_heal_held += delta
		if _heal_held >= HEAL_TIME:
			_heal_held = 0.0
			oil -= HEAL_COST
			flames += 1
			Sound.play(&"heal")
			Juice.impact(room.player.global_position + Vector2(0.0, -40.0), 0.8, Color("#fff2cf"))
	else:
		_heal_held = 0.0
	if _heal_held != before:
		_row.queue_redraw()


func refill() -> void:
	flames = MAX_FLAMES
	_safe_left = 0.0
	if is_instance_valid(_player):
		_player.modulate.a = 1.0
	_row.queue_redraw()


func _physics_process(delta: float) -> void:
	_row.visible = get_tree().current_scene is TransitionRoom
	_heal(delta)
	if _oil_short_left > 0.0:
		_oil_short_left = maxf(_oil_short_left - delta, 0.0)
		_row.queue_redraw()
	if _safe_left <= 0.0:
		return
	# A body does not blink: only the living are safe for a second.
	_safe_left = 0.0 if flames == 0 else maxf(_safe_left - delta, 0.0)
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
		else:
			shape.append(shape[0])
			_row.draw_polyline(shape, Color(0.6, 0.7, 0.75, 0.6), 2.0)
	# Lantern oil: three measures of three, each worth one flame.
	var empty := Color(0.6, 0.7, 0.75, 0.25)
	if _oil_short_left > 0.0:
		empty = empty.lerp(Color("#ff5a48"), _oil_short_left / OIL_SHORT_TIME)
	for measure in MAX_OIL:
		var group_offset: float = floorf(float(measure) / HEAL_COST) * 6.0
		var left: float = 20.0 + measure * 15.0 + group_offset
		_row.draw_rect(Rect2(left, 112.0, 13.0, 7.0),
				Color("#8fd3e8") if measure < oil else empty)
	if _heal_held > 0.0 and flames < MAX_FLAMES:
		_row.draw_arc(Vector2(34.0 + flames * 30.0, 90.0), 14.0, -PI * 0.5,
				-PI * 0.5 + TAU * _heal_held / HEAL_TIME, 24, Color("#fff2cf"), 3.0)
