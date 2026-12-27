extends "res://scripts/enemies/enemy.gd"
## The Tollkeeper (docs/COMBAT_DESIGN.md): the drowned warden of the market. Stepping onto
## the east floor drops a gate behind the player. Four attacks, a second phase at half health
## with falling bells, and a stagger when hit hard enough. Winning lasts for the session.
##
## The fight is a loop of read, dodge, punish. Every attack names where it will land before it
## lands, and every attack leaves the warden winded: during RECOVER it cannot attack and cannot
## hurt on touch, which is the player's window to strike, to pogo off its head, or to heal.

## Left at twenty on purpose. Cutting it to shorten the fight was tried and measured worse: the
## stagger and the oil a wound pays both scale with this number, so a shorter warden takes the
## player's free damage and healing away with it. See take_slash.
const MAX_HEALTH := 20
## Two wounds a swing. The fight's length lives in how many openings the player must wait
## through, not in the health pool, so the way to shorten it is to make an opening worth more.
## Everything below that is counted per swing is divided by this, to keep the player's stagger
## and oil budget per wound exactly what it was at one wound a swing.
const SLASH_DAMAGE := 2
const HITS_TO_STAGGER := 4
const SHEET := preload("res://sprite/enemies/tollkeeper.png")
const ANCHOR := preload("res://sprite/enemies/tollkeeper_anchor.png")
const ZOOM := 1.75
const WALK_SPEED := 75.0
const WAVE_SPEED := 330.0
const WAVE_HEIGHT := 30.0
## Short of the hall's own width (525 px), so the thrown anchor always leaves ground to stand
## on. At 540 it covered everything in front of the warden and could only be dodged by
## getting behind it, which the wind-up is too short to allow.
const THROW_REACH := 440.0
const THROW_RADIUS: float = 30.0
const LEAP_TIME := 0.8
const LEAP_HEIGHT := 230.0
const BELL_FALL := 640.0
const BELL_DROP := 380.0
const BELL_WARNING := 0.8
## Bells hang in fixed places in the rafters, so the hall is something the player learns.
const BELL_POSTS := 4
## The punish window after an attack. Longer than a heal, so a clean dodge can pay for one.
const RECOVER_TIME := 1.25
const SLAM_REACH := 130.0
## Everything that is about to hurt is marked in this one colour, on the floor, before it lands.
const TELL := Color("#ff7a5c")

enum State { SLEEP, INTRO, IDLE, SLAM_UP, SLAM, THROW_WIND, THROW, LEAP_WIND, LEAP, LAND, RECOVER,
		STAGGER, ROAR, DYING }
## What each attack opens with, and how far from the warden it is worth using.
const ATTACKS: Array[Dictionary] = [
	{"wind": State.SLAM_UP, "near": 0.0, "far": 300.0},
	{"wind": State.THROW_WIND, "near": 160.0, "far": 9000.0},
	{"wind": State.LEAP_WIND, "near": 120.0, "far": 9000.0},
]

## Stepping east of this starts the fight. Both sit east of the Sluice at x=1910, so the tide
## lever and SW1 can be used without waking the warden: R4's puzzle is required progress and
## this fight is not.
@export var trigger_x := 1980.0
@export var arena_left := 1960.0
@export var arena_right := 2485.0

var state: State = State.SLEEP
var enraged := false
## Ground shockwaves: x position and direction of travel.
var waves: Array[Vector2] = []
## Falling bells: x position, warning time left, height above the floor.
var bells: Array[Vector3] = []
var anchor_x := 0.0

var _direction := -1.0
var _timer := 0.0
var _floor := 0.0
var _hits := 0
var _last_attack := -1
var _repeats := 0
var _leap_from := 0.0
var _leap_to := 0.0
var _throw_time := 0.0
var _throw_to: float = 0.0
var _initial_position: Vector2
var _initial_direction: float
var _gate: StaticBody2D
var _gate_fall: Tween
var _hud: CanvasLayer
var _bar: Control
var _card: VBoxContainer


func _ready() -> void:
	if WorldState.has_flag(Ids.R4_TOLLKEEPER_DEFEATED):
		queue_free()
		return
	super._ready()
	health = MAX_HEALTH
	_initial_position = position
	_initial_direction = _direction
	_floor = position.y
	# Drawn in front of the switches it guards.
	z_index = 1
	_add_box(Vector2(92.0, 140.0), Vector2(0.0, -70.0))
	_add_gate()
	_add_hud()


## Starts an action and its clock. Public so tests can ask for a particular attack.
func begin(next: State) -> void:
	var previous: State = state
	state = next
	# Enraged, it recovers much faster but still shows its wind-up: the fight speeds up
	# without becoming unreadable.
	var haste := 0.72 if enraged else 1.0
	var wind := 0.88 if enraged else 1.0
	match next:
		State.INTRO:
			_timer = 2.2
		State.IDLE:
			# Dead time between blows: the player can neither read nor answer anything here, so it
			# is the one timing that can be cut without blunting a tell.
			_timer = 0.45 * haste
		State.SLAM_UP:
			_timer = 0.8 * wind
		State.SLAM:
			_timer = 0.5 * haste
			_strike()
		State.THROW_WIND:
			_timer = 0.7 * wind
			_aim_throw()
		State.THROW:
			if previous != State.THROW_WIND:
				_aim_throw()
			_throw_time = 1.7 * haste
			_timer = _throw_time
			anchor_x = position.x
		State.LEAP_WIND:
			_timer = 0.7 * wind
			_aim_leap()
		State.LEAP:
			_timer = LEAP_TIME
			_leap_from = position.x
		State.LAND:
			_timer = 0.45 * haste
		State.RECOVER:
			_timer = RECOVER_TIME * (0.72 if enraged else 1.0)
		State.STAGGER:
			_timer = 2.2
			_hits = 0
		State.ROAR:
			_timer = 1.5
			enraged = true
			waves.clear()
			bells.clear()
			_shove()
		State.DYING:
			_timer = 2.4


func take_slash(_attacker: Node2D) -> void:
	if state in [State.SLEEP, State.INTRO, State.ROAR, State.DYING]:
		return
	health -= SLASH_DAMAGE
	_hits += 1
	_flash_left = 0.12
	# The warden's health is also the player's heal budget: one oil a wound, three oil a flame.
	# A wound on something this size pays extra, so twenty wounds yield twenty-five oil -- eight
	# flames' worth against six. Measured across 56 bot fights, this is what carried the win rate
	# from 62% to 90%; cutting the wound count instead made the fight worse, because staggers and
	# oil both scale with it.
	for _wound_oil in SLASH_DAMAGE:
		Health.add_oil()
	var wound := MAX_HEALTH - health
	if wound % 4 == 0:
		Health.add_oil()
	Juice.impact(position + Vector2(0.0, -80.0))
	_bar.queue_redraw()
	if health <= 0:
		_die()
	elif not enraged and health * 2 <= MAX_HEALTH:
		# A leap interrupted here never runs its landing code, so put it back on the floor
		# before the roar, exactly as the stagger branch below does.
		position.y = _floor
		begin(State.ROAR)
	elif _hits >= HITS_TO_STAGGER and state != State.LEAP:
		position.y = _floor
		begin(State.STAGGER)


## The slam and throw apply their own damage using the floor markers.
func _hurts_on_touch() -> bool:
	return state in [State.LEAP, State.LAND]


func _behave(delta: float) -> void:
	var player := _target()
	if player == null:
		return
	_timer = maxf(_timer - delta, 0.0)
	# The auction stairs are always open, so the player can climb out mid-fight and go and
	# solve the market. The warden must not keep attacking, shaking the camera and holding
	# the screen's health bar while that happens.
	if state not in [State.SLEEP, State.DYING] and not _in_arena(player):
		_sleep()
		return
	_move_waves(delta, player)
	_move_bells(delta, player)
	match state:
		State.SLEEP:
			if _steps_in(player):
				_wake()
		State.INTRO:
			_face(player)
			Juice.shake(3.0)
			if _timer == 0.0:
				_card.hide()
				begin(State.IDLE)
		State.IDLE:
			_face(player)
			if absf(player.position.x - position.x) > 190.0:
				position.x = clampf(position.x + _direction * WALK_SPEED * delta, arena_left + 60.0, arena_right - 60.0)
			if _timer == 0.0:
				_choose(player)
		State.SLAM_UP:
			if _timer == 0.0:
				begin(State.SLAM)
		State.SLAM, State.LAND:
			if _timer == 0.0:
				begin(State.RECOVER)
		State.RECOVER:
			if _timer == 0.0:
				begin(State.IDLE)
		State.THROW_WIND:
			if _timer == 0.0:
				begin(State.THROW)
		State.THROW:
			var out: float = sin(PI * (1.0 - _timer / _throw_time))
			anchor_x = lerpf(position.x, _throw_to, out)
			# Low enough to jump.
			if absf(player.position.x - anchor_x) <= THROW_RADIUS and player.position.y > _floor - 34.0:
				Health.damage(player, anchor_x - _direction)
			if _timer == 0.0:
				begin(State.RECOVER)
		State.LEAP_WIND:
			if _timer == 0.0:
				begin(State.LEAP)
		State.LEAP:
			var done := 1.0 - _timer / LEAP_TIME
			position = Vector2(lerpf(_leap_from, _leap_to, done), _floor - sin(PI * done) * LEAP_HEIGHT)
			if _timer == 0.0:
				position.y = _floor
				_crash(player)
		State.STAGGER, State.ROAR:
			if state == State.ROAR:
				Juice.shake(5.0)
			if _timer == 0.0:
				begin(State.IDLE)


func _wake() -> void:
	begin(State.INTRO)
	# The active checkpoint lamp is NOT touched here. Overwriting it meant a player who
	# walked into the arena, left, took the ferry to R2 and pressed Reset respawned back in
	# R4, which breaks the recovery contract in LT-018 and LT-052.
	_gate.get_child(0).set_deferred(&"disabled", false)
	_gate.show()
	_gate_fall = create_tween()
	_gate_fall.tween_property(_gate, "position:y", _floor - 105.0, 0.25).from(_floor - 320.0)
	_gate_fall.tween_callback(Juice.shake.bind(9.0))
	_hud.show()
	_card.show()


## Picks an attack that suits the range. It never uses the same one three times running, so
## the fight cannot be answered by counting, only by watching.
func _choose(player: CharacterBody2D) -> void:
	_face(player)
	var gap := absf(player.position.x - position.x)
	var open: Array[int] = []
	for index in ATTACKS.size():
		var attack := ATTACKS[index]
		if gap >= attack["near"] and gap <= attack["far"] and not (index == _last_attack and _repeats >= 2):
			open.append(index)
	if open.is_empty():
		# Close in, Slam is the only attack in range, so this branch used to hand back the
		# very attack the repetition limit had just refused. Offer the other one instead.
		var fallback := 0 if gap < 300.0 else 1
		if fallback == _last_attack and _repeats >= 2:
			fallback = 1 if fallback == 0 else 0
		open.append(fallback)
	var pick: int = open[randi() % open.size()]
	_repeats = _repeats + 1 if pick == _last_attack else 1
	_last_attack = pick
	begin(ATTACKS[pick]["wind"])


## The leap is committed at the wind-up, so its marker is honest and the player can walk off it.
func _aim_leap() -> void:
	var player := _target()
	_leap_to = clampf(player.position.x if player != null else position.x,
			arena_left + 60.0, arena_right - 60.0)


func _aim_throw() -> void:
	_throw_to = clampf(position.x + _direction * THROW_REACH, arena_left, arena_right)


func _slam_zone() -> Vector2:
	var near_edge: float = position.x - 20.0 * _direction
	var far_edge: float = position.x + (SLAM_REACH + 55.0) * _direction
	return Vector2(minf(near_edge, far_edge), maxf(near_edge, far_edge))


## The second phase opens by throwing the player clear instead of catching them standing in
## it: a turn they could not have read should not cost a flame.
func _shove() -> void:
	var player := _target()
	if player == null:
		return
	# The player's own knockback, which locks their movement for the moment it takes; setting
	# velocity here would be overwritten by their next input frame.
	player.call(&"take_hit", position.x)
	Juice.impact(position + Vector2(0.0, -80.0), 3.0, Color("#ffd594"))


func _face(player: CharacterBody2D) -> void:
	_direction = 1.0 if player.position.x > position.x else -1.0


func _strike() -> void:
	var player := _target()
	if player == null:
		return
	var at := position.x + _direction * SLAM_REACH
	Juice.impact(Vector2(at, _floor - 6.0), 2.2, Color("#9fd4dc"))
	var zone: Vector2 = _slam_zone()
	if player.position.x >= zone.x and player.position.x <= zone.y and player.position.y > _floor - 90.0:
		Health.damage(player, position.x)
	waves.append_array([Vector2(at - 30.0, -1.0), Vector2(at + 30.0, 1.0)])
	_drop_bells(player)


func _crash(player: CharacterBody2D) -> void:
	Juice.impact(position + Vector2(0.0, -6.0), 2.5, Color("#9fd4dc"))
	if absf(player.position.x - position.x) < 85.0 and player.position.y > _floor - 90.0:
		Health.damage(player, position.x)
	waves.append_array([Vector2(position.x - 70.0, -1.0), Vector2(position.x + 70.0, 1.0)])
	begin(State.LAND)
	_drop_bells(player)


## Where the post'th bell hangs.
func _bell_x(post: int) -> float:
	return arena_left + 95.0 + post * (arena_right - arena_left - 190.0) / (BELL_POSTS - 1)


## A heavy blow shakes bells loose. Two come down in the second phase, always with a clear lane
## between them, from the places they hang rather than onto the player's head. One more comes down
## wherever the player is fighting from the planks, in either phase: the warden will not let them
## sit above it, and the plank is a refuge, not a hiding place.
func _drop_bells(player: CharacterBody2D) -> void:
	if player != null and player.position.y < _floor - 60.0:
		bells.append(Vector3(clampf(player.position.x, arena_left + 20.0, arena_right - 20.0),
				BELL_WARNING, BELL_DROP))
	if not enraged:
		return
	var first := randi() % BELL_POSTS
	# Never the post next door, so there is always somewhere to stand between them.
	var second := (first + 2 + randi() % (BELL_POSTS - 3)) % BELL_POSTS
	for post in [first, second]:
		bells.append(Vector3(_bell_x(post), BELL_WARNING, BELL_DROP))


func _move_waves(delta: float, player: CharacterBody2D) -> void:
	for index in range(waves.size() - 1, -1, -1):
		waves[index].x += waves[index].y * WAVE_SPEED * delta
		if waves[index].x < arena_left or waves[index].x > arena_right:
			waves.remove_at(index)
		elif absf(player.position.x - waves[index].x) < 28.0 and player.position.y > _floor - WAVE_HEIGHT:
			Health.damage(player, waves[index].x)


func _move_bells(delta: float, player: CharacterBody2D) -> void:
	for index in range(bells.size() - 1, -1, -1):
		var bell := bells[index]
		if bell.y > 0.0:
			bell.y -= delta
		else:
			bell.z -= BELL_FALL * delta
		bells[index] = bell
		var height := _floor - bell.z
		if bell.y <= 0.0 and absf(player.position.x - bell.x) < 30.0 \
				and height > player.position.y - 76.0 and height < player.position.y + 20.0:
			Health.damage(player, bell.x)
		if bell.z <= 0.0:
			bells.remove_at(index)
			Juice.impact(Vector2(bell.x, _floor - 6.0), 0.7, Color("#c9a25c"))


func _die() -> void:
	begin(State.DYING)
	position.y = _floor
	collision_layer = 0
	collision_mask = 0
	waves.clear()
	bells.clear()
	_hud.hide()
	WorldState.set_flag(Ids.R4_TOLLKEEPER_DEFEATED)
	WorldState.gain_ability(Ids.LANTERN_DASH)
	defeated.emit()


## The long collapse, after which the gate lifts.
func _process(delta: float) -> void:
	if state != State.DYING:
		return
	var before := int(_timer / 0.3)
	_timer = maxf(_timer - delta, 0.0)
	modulate.a = clampf(_timer / 1.0, 0.0, 1.0)
	if int(_timer / 0.3) != before:
		Juice.impact(position + Vector2(randf_range(-60.0, 60.0), randf_range(-150.0, -20.0)), 1.8, Color("#ffd594"))
	if _timer == 0.0:
		var key: String = InputPrompts.keyboard_hint(&"player_dash")
		Health.announce("Lantern Dash", "The Tollkeeper has fallen. Press [%s] to dash" % key)
		queue_free()


func _add_gate() -> void:
	_gate = StaticBody2D.new()
	_gate.name = "ArenaGate"
	_gate.top_level = true
	_gate.collision_layer = 1
	_gate.collision_mask = 0
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(18.0, 210.0)
	shape.shape = box
	shape.disabled = true
	_gate.add_child(shape)
	for bar in 3:
		_add_iron(Rect2(-9.0 + bar * 7.0, -105.0, 4.0, 210.0), Color("#56707a"))
	for band in 4:
		_add_iron(Rect2(-12.0, -92.0 + band * 58.0, 24.0, 6.0), Color("#24343c"))
	add_child(_gate)
	_gate.global_position = Vector2(arena_left - 22.0, _floor - 105.0)
	_gate.hide()


func _add_iron(area: Rect2, colour: Color) -> void:
	var piece := Polygon2D.new()
	piece.polygon = PackedVector2Array([area.position, area.position + Vector2(area.size.x, 0.0),
			area.end, area.position + Vector2(0.0, area.size.y)])
	piece.color = colour
	_gate.add_child(piece)


## The name card of the entrance and the health bar across the bottom of the screen.
func _add_hud() -> void:
	_hud = CanvasLayer.new()
	_card = VBoxContainer.new()
	_bar = Control.new()
	_hud.layer = 9
	_card.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_card.offset_top = 120.0
	for part: Array in [["THE TOLLKEEPER", 52, "#f2e3bd"], ["Warden of the Drowned Market", 20, "#9fd4dc"]]:
		var label := Label.new()
		label.text = part[0]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override(&"font_size", part[1])
		label.add_theme_color_override(&"font_color", Color(part[2]))
		label.add_theme_color_override(&"font_outline_color", Color("#05090d"))
		label.add_theme_constant_override(&"outline_size", 10)
		_card.add_child(label)
	_hud.add_child(_card)
	_bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_bar.offset_top = -60.0
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.draw.connect(_draw_bar)
	_hud.add_child(_bar)
	add_child(_hud)
	_hud.hide()


func _draw_bar() -> void:
	var width := _bar.size.x * 0.5
	var at := Vector2((_bar.size.x - width) * 0.5, 22.0)
	_bar.draw_string(_bar.get_theme_default_font(), at + Vector2(0.0, -8.0), "The Tollkeeper",
			HORIZONTAL_ALIGNMENT_CENTER, width, 18, Color("#f2e3bd"))
	_bar.draw_rect(Rect2(at - Vector2(3.0, 3.0), Vector2(width + 6.0, 16.0)), Color("#05090d"))
	_bar.draw_rect(Rect2(at, Vector2(width * maxi(health, 0) / MAX_HEALTH, 10.0)), Color("#d9573f"))
	_bar.draw_rect(Rect2(at + Vector2(width * 0.5, 0.0), Vector2(2.0, 10.0)), Color("#f2e3bd"))


func _frame() -> int:
	match state:
		State.IDLE:
			var player := _target()
			if player != null and absf(player.position.x - position.x) > 190.0:
				return 2 + int(_clock * 5.0) % 2
		State.SLAM_UP:
			return 4
		State.SLAM, State.LAND:
			return 5
		State.LEAP_WIND:
			return 6
		State.LEAP:
			return 7
		State.THROW_WIND:
			return 8
		State.THROW:
			return 9
		State.RECOVER:
			# Slumped over the anchor, wide open.
			return 10
		State.STAGGER, State.DYING:
			return 10
		State.INTRO, State.ROAR:
			return 11
	return int(_clock * 1.6) % 2


## The stretch of floor the coming blow will cover, in world x as (left, right), or ZERO while
## nothing is wound up. It is the span _strike(), _crash() and the thrown anchor actually cover,
## so the marker cannot lie to the player. Public: the tests hold it to that.
func marked_zone() -> Vector2:
	match state:
		State.SLAM_UP:
			return _slam_zone()
		State.LEAP_WIND:
			return Vector2(_leap_to - 85.0, _leap_to + 85.0)
		State.THROW_WIND:
			return Vector2(minf(position.x, _throw_to) - THROW_RADIUS,
					maxf(position.x, _throw_to) + THROW_RADIUS)
	return Vector2.ZERO


## Paints that ground, so a hit taken is a read missed, not a surprise.
func _draw_tell() -> void:
	var zone := marked_zone()
	if zone == Vector2.ZERO:
		return
	var span := zone - Vector2(position.x, position.x)
	var floor_y := _floor - position.y
	var grow: float = 1.0 - _timer / maxf(0.2, 0.8 if state == State.SLAM_UP else 0.7)
	var pulse := 0.4 + 0.5 * grow
	var width := span.y - span.x
	# A low bar must be jumped; a tall one must be left.
	var height := 14.0 if state == State.THROW_WIND else 46.0 * grow
	draw_rect(Rect2(span.x, floor_y - height, width, height), Color(TELL, pulse * 0.3))
	draw_rect(Rect2(span.x, floor_y - 7.0, width, 7.0), Color("#241617"))
	draw_rect(Rect2(span.x, floor_y - 5.0, width, 4.0), Color(TELL, 0.7 + 0.3 * grow))
	# The far edge is the line to get behind, so draw it as a line.
	var edge := span.y if _direction > 0.0 else span.x
	draw_rect(Rect2(edge - 2.0, floor_y - height, 4.0, height), Color(TELL, pulse))


func _draw() -> void:
	var shake := Vector2.ZERO
	if state in [State.SLAM_UP, State.THROW_WIND, State.LEAP_WIND, State.ROAR]:
		shake.x = sin(_clock * 55.0) * 2.5
	elif state == State.DYING:
		shake = Vector2(randf_range(-5.0, 5.0), randf_range(-3.0, 3.0))
	_draw_tell()
	if enraged and state != State.RECOVER:
		_draw_glow(Vector2(0.0, -80.0), 120.0, 0.07)
	if state == State.RECOVER:
		# Its lantern gutters while it is winded, so the safe beat is visible across the hall.
		_draw_glow(Vector2(_direction * -6.0, -76.0), 22.0, 0.06)
	else:
		_draw_glow(Vector2(_direction * -6.0, -76.0), 34.0, 0.16)
	_draw_sheet(SHEET, _frame(), 12, Vector2(70.0, 142.0), ZOOM, _direction, shake)
	if state == State.THROW:
		var at := Vector2(anchor_x - position.x, -30.0)
		draw_line(Vector2(_direction * 40.0, -70.0), at, Color("#56707a"), 5.0)
		_draw_sheet(ANCHOR, 0, 1, Vector2(32.0, 32.0), ZOOM, _direction, at)
	for wave in waves:
		var at := Vector2(wave.x - position.x, _floor - position.y)
		draw_colored_polygon(PackedVector2Array([at + Vector2(-22, 0), at + Vector2(wave.y * 8.0, -WAVE_HEIGHT - 6.0),
				at + Vector2(-wave.y * 2.0, -12.0), at + Vector2(22, 0)]), Color("#8fd3e8", 0.85))
	for bell in bells:
		var floor_at := Vector2(bell.x - position.x, _floor - position.y)
		if bell.y > 0.0:
			# Where it is about to land.
			draw_rect(Rect2(floor_at + Vector2(-24.0, -4.0), Vector2(48.0, 4.0)), Color("#ff7a5c", 0.5 + 0.4 * sin(_clock * 20.0)))
		var at := floor_at + Vector2(0.0, -bell.z)
		draw_colored_polygon(PackedVector2Array([at + Vector2(-9, -26), at + Vector2(9, -26), at + Vector2(13, -6),
				at + Vector2(20, 0), at + Vector2(-20, 0), at + Vector2(-13, -6)]), Color("#a3855a"))
		draw_circle(at + Vector2(0.0, 3.0), 4.0, Color("#4b626c"))


## Stepping onto the east floor is what starts the fight.
func _steps_in(player: CharacterBody2D) -> bool:
	return player.position.x > trigger_x and player.position.x < arena_right \
			and player.position.y > _floor - 60.0


## Whether the player is still in the hall. Horizontal only: the arena has crates, planks and
## a high perch that the fight is meant to be fought from, and an earlier version of this
## check used height as well, which put the warden to sleep whenever the player climbed.
func _in_arena(player: CharacterBody2D) -> bool:
	return player.position.x > arena_left - 90.0 and player.position.x < arena_right + 90.0


## Puts the encounter back as it was found, so leaving and returning starts a clean fight
## rather than one the player has already chipped away at from outside.
func _sleep() -> void:
	state = State.SLEEP
	health = MAX_HEALTH
	enraged = false
	_hits = 0
	_repeats = 0
	_last_attack = -1
	_timer = 0.0
	_flash_left = 0.0
	position = _initial_position
	_direction = _initial_direction
	waves.clear()
	bells.clear()
	_hud.hide()
	_card.hide()
	if _gate_fall != null:
		_gate_fall.kill()
	_gate.position.y = _floor - 105.0
	_gate.get_child(0).set_deferred(&"disabled", true)
	_gate.hide()
	_bar.queue_redraw()
