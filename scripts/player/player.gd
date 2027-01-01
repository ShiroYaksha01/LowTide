extends CharacterBody2D

signal target_hit(target: Area2D, pogo: bool)
signal health_changed(current: int, max_health: int)
signal damaged(amount: int, current: int)
signal defeated

const Pushable = preload("res://scripts/player/pushable_body.gd")
const ReachGlint = preload("res://scripts/player/reach_glint.gd")
const SWIM_SURFACE_DEPTH := 48.0
const SWIM_VISUAL_SPEED := 320.0
## Left alone without the Bell, the player comes up to float with their head out.
const FLOAT_DEPTH := 46.0
const FLOAT_PULL := 4.0
const DASH_SPEED := 620.0
## Slower than this up or down, the player is at the top of the arc.
const APEX_SPEED := 120.0
## Entering water faster than this still looks like falling until the body is under.
const SPLASH_SPEED := 40.0
## Faster than any jump on level ground comes down.
const HEAVY_LANDING := 640.0
const DASH_TIME := 0.18
const DASH_COOLDOWN := 0.45
## Sprint and dash share a button: let go within this time and it was a dash, not a sprint.
const DASH_TAP_TIME := 0.2
## Nothing can hurt the player during a dash, nor for this moment after it. The burst can end
## inside a small enemy, so this is long enough to walk out of the far side.
const DASH_SAFE_TAIL := 0.22
const GHOST_GAP := 0.035
const RECOIL_SPEED := 230.0
const RECOIL_FADE := 1500.0

@export var run_speed := 250.0
@export var sprint_speed := 400.0
## Take-off speed. Holding jump all the way up gives the full height the rooms are built around.
@export var jump_speed := 520.0
## Letting go of jump early slows the climb to this speed, so a shorter press is a lower hop.
@export var jump_release_speed := 200.0
@export var rebound_speed := 555.0
@export var gravity := 1275.0
@export var max_fall_speed := 900.0
@export var coyote_time := 0.1
@export var jump_buffer_time := 0.1
@export var swim_speed := Vector2(180.0, 235.0)
@export var swim_accel: float = 900.0
@export var swim_drag: float = 650.0
## Leaving the water with jump or up held throws the player this high, enough for any quay.
@export var swim_exit_boost: float = 450.0
@export var max_surface_swim_depth: float = 72.0
@export var surface_buoyancy_speed: float = 160.0
@export var diving_bell_swim_multiplier: float = 1.2
@export var grab_speed := 72.0
@export_range(1, 10, 1) var max_health := 3
@export_range(1, 10, 1) var attack_damage := 1
@export_range(0.0, 5.0, 0.05) var hurt_invulnerability_time := 0.8

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var _reach: Area2D = $InteractionReach
@onready var _water: Area2D = $WaterProbe
@onready var _hook_cast: ShapeCast2D = $HookReach
@onready var _up_cast: ShapeCast2D = $UpReach
@onready var _down_cast: ShapeCast2D = $DownReach
@onready var _slash_fx: AnimatedSprite2D = $SlashEffect
@onready var _hook_offset: float = _hook_cast.position.x
@onready var _sprite_rest_y: float = sprite.position.y
@onready var _glint: ReachGlint = $Glint

var _action: StringName = &""
var _transition_locked := false
var _walking_out := false
var _attack_queued := false
var _swing_resolved := false
var _slash_started := false

## The slash sheets (pixelfx/fx/melee/hook-slash*.js) are drawn to fill the three reach shapes.
## This is where the player's feet sit on each sheet, in art pixels.
const SLASH_FEET := {
	&"slash_side": Vector2(56.0, 84.0),
	&"slash_rise": Vector2(56.0, 84.0),
	&"slash_up": Vector2(56.0, 88.0),
	&"slash_down": Vector2(56.0, 48.0),
}
const SLASH_SCALE := 2.0
## A down slash can still land this many effect frames after it starts, no later.
const DOWN_SLASH_FRAMES := 3
const FlareScene := preload("res://scenes/player/lantern_flare.tscn")
const FLARE_FROM := Vector2(34.0, -36.0)
const FLARE_KICK := 170.0
var _slash_rising := false
var _swing_elapsed := 0.0
var _swing_duration := 0.0
var _slash_fx_time := 0.0
var _swing_hit_time := 0.0
var _swam_upward := false
var _swim_level := false
var _in_water: bool = false
var _coyote_timer := 0.0
var _jump_buffer_timer := 0.0
var _invulnerability_timer := 0.0
var _jump_rising := false
var _interaction: Interactable
var _held_body: Pushable
var _dash_left := 0.0
var _dash_wait := 0.0
var _dash_tap := 0.0
var _dash_safe := 0.0
var _ghost_wait := 0.0
var _air_dash_used := false
var _recoil := 0.0
var _wake_wait := 0.0
var _wake_rate := 1.0
var _lantern_energy := -1.0
var health := 3


func _ready() -> void:
	health = max_health
	health_changed.emit(health, max_health)


func is_invulnerable() -> bool:
	return _invulnerability_timer > 0.0 or _action == &"hurt" or is_down()


func heal(amount: int) -> void:
	if amount <= 0 or health >= max_health:
		return
	health = mini(health + amount, max_health)
	health_changed.emit(health, max_health)


func reset_health() -> void:
	health = max_health
	_invulnerability_timer = 0.0
	health_changed.emit(health, max_health)


func is_underwater() -> bool:
	return _in_water


func has_diving_bell() -> bool:
	return WorldState.has_ability(Ids.DIVING_BELL)


func can_deep_dive() -> bool:
	return has_diving_bell()


func get_water_depth() -> float:
	var max_depth: float = 0.0
	for pool in _water.get_overlapping_areas():
		if pool.has_method(&"get_surface_y"):
			var surface_y: float = pool.call(&"get_surface_y")
			max_depth = maxf(max_depth, global_position.y - surface_y)
	return max_depth


func set_transition_locked(locked: bool) -> void:
	_transition_locked = locked
	_walking_out = false
	_attack_queued = false


## Out of the player's hands, but still moving the way they were going while the screen darkens.
func walk_out() -> void:
	set_transition_locked(true)
	_walking_out = true


func _ready() -> void:
	sprite.frame_changed.connect(_on_frame_changed)


func _unhandled_input(event: InputEvent) -> void:
	if not _transition_locked and event.is_action_pressed(&"player_hook"):
		_attack_queued = true


func _process(delta: float) -> void:
	var sink_offset := 0.0
	for pool in _water.get_overlapping_areas():
		if pool.has_method(&"get_surface_y"):
			var surface_y: float = pool.call(&"get_surface_y")
			var depth := global_position.y - surface_y
			sink_offset = maxf(sink_offset, clampf(SWIM_SURFACE_DEPTH - depth, 0.0, SWIM_SURFACE_DEPTH))
	sprite.position.y = move_toward(sprite.position.y, _sprite_rest_y + sink_offset, SWIM_VISUAL_SPEED * delta)
	_update_glint()


func _physics_process(delta: float) -> void:
	if _invulnerability_timer > 0.0:
		_invulnerability_timer = maxf(_invulnerability_timer - delta, 0.0)
	if _transition_locked:
		if _walking_out:
			if not is_on_floor() and not is_underwater():
				velocity.y = minf(velocity.y + gravity * delta, max_fall_speed)
			move_and_slide()
		return
	var move := Input.get_axis(&"player_left", &"player_right")
	var up := Input.is_action_pressed(&"player_up")
	var down := Input.is_action_pressed(&"player_down")
	var wants_attack := _attack_queued
	_attack_queued = false
	_recoil = move_toward(_recoil, 0.0, RECOIL_FADE * delta)
	_dash_wait = maxf(_dash_wait - delta, 0.0)
	_dash_safe = maxf(_dash_safe - delta, 0.0)
	var wants_dash := _dash_tapped(delta)

	if _action == &"respawn":
		_wake_wait -= delta
		if _wake_wait <= 0.0 and not sprite.is_playing():
			sprite.play(&"respawn", _wake_rate)
			_kindle(1.0 / _wake_rate)
			# A reset is a quick way back, not an event.
			if _wake_rate <= 1.0:
				Sound.play(&"wake", global_position)
		velocity.y += gravity * delta
		move_and_slide()
		return
	if _action == &"death":
		_fall_dead(delta)
		return

	if _water.has_overlapping_areas() and _action != &"hurt":
		if not _in_water:
			if velocity.y > SPLASH_SPEED:
				Juice.splash(Vector2(global_position.x, global_position.y - get_water_depth()), velocity.y / max_fall_speed)
				Sound.play(&"splash", global_position, lerpf(-9.0, 2.0, velocity.y / max_fall_speed))
			_dash_left = 0.0
			_dash_safe = 0.0
			_ghost_wait = 0.0
			# Keep entry momentum within swimming speed so a fast fall can brake in water.
			velocity = velocity.limit_length(maxf(swim_speed.x, swim_speed.y))
		_in_water = true
		_action = &""
		_interaction = null
		_held_body = null
		_coyote_timer = 0.0
		_jump_buffer_timer = 0.0
		_jump_rising = false
		_stop_slash()
		var swim_input: Vector2 = Input.get_vector(&"player_left", &"player_right", &"player_up", &"player_down")
		# Jump swims up too: it is what a player presses first after falling in.
		if Input.is_action_pressed(&"player_jump"):
			swim_input = Vector2(swim_input.x, -1.0).limit_length()
		_face(swim_input.x)
		var deep_dive_allowed: bool = can_deep_dive()
		var depth: float = get_water_depth()
		if not deep_dive_allowed and depth >= max_surface_swim_depth and swim_input.y > 0.0:
			swim_input.y = 0.0
		_swam_upward = swim_input.y < 0.0
		var active_swim_speed: Vector2 = swim_speed * (diving_bell_swim_multiplier if deep_dive_allowed else 1.0)
		var target_velocity: Vector2 = swim_input * active_swim_speed
		if not deep_dive_allowed and depth > max_surface_swim_depth + 4.0 and swim_input.y >= 0.0:
			target_velocity.y = -surface_buoyancy_speed
		elif not deep_dive_allowed and is_zero_approx(swim_input.y):
			target_velocity.y = clampf((FLOAT_DEPTH - depth) * FLOAT_PULL, -surface_buoyancy_speed, surface_buoyancy_speed)
		var rate: float = swim_drag if swim_input.is_zero_approx() else swim_accel
		velocity = velocity.move_toward(target_velocity, rate * delta)
		_play_swim(swim_input)
		move_and_slide()
		return

	if _in_water:
		_in_water = false
		if velocity.y < 0.0 and (_swam_upward or up or Input.is_action_pressed(&"player_jump")):
			velocity.y = minf(velocity.y, -swim_exit_boost)
			Juice.splash(global_position + Vector2(0.0, -30.0), 0.2)
			Sound.play(&"surface", global_position)

	if _dash(delta, move, wants_dash):
		return

	var grounded := is_on_floor()
	if grounded:
		_coyote_timer = coyote_time
	else:
		_coyote_timer = maxf(_coyote_timer - delta, 0.0)

	var jump_pressed := Input.is_action_just_pressed(&"player_jump")
	if jump_pressed:
		_jump_buffer_timer = jump_buffer_time
	else:
		_jump_buffer_timer = maxf(_jump_buffer_timer - delta, 0.0)

	var can_jump := (grounded or _coyote_timer > 0.0) and _action != &"interact"
	var wants_jump := jump_pressed or _jump_buffer_timer > 0.0
	if _jump_rising and not Input.is_action_pressed(&"player_jump"):
		velocity.y = maxf(velocity.y, -jump_release_speed)
		_jump_rising = false
	velocity.y = minf(velocity.y + gravity * delta, max_fall_speed)
	if velocity.y >= 0.0:
		_jump_rising = false
	if _action != &"hurt":
		var sprint := Input.is_action_pressed(&"player_sprint")
		velocity.x = move * (sprint_speed if sprint else run_speed) + _recoil
		if _action == &"" or _action == &"land":
			_face(move)

		if wants_attack and _can_use_hook():
			var clip := &"attack_side"
			if down:
				clip = &"slash_down"
			elif up:
				clip = &"slash_up"
			_begin_swing(clip)
			if clip == &"slash_down":
				if not grounded:
					# An aerial miss stays a miss even if we reach the target during recovery.
					if velocity.y > 0.0:
						_resolve_swing_hit(_down_cast, true)
					_swing_resolved = true
				_start_slash(clip)
		elif Input.is_action_just_pressed(&"player_special") and _can_use_hook():
			if Health.can_flare():
				_jump_rising = false
				_begin_swing(&"cast")
			else:
				Health.show_oil_short()
		elif wants_jump and can_jump:
			_held_body = null
			_coyote_timer = 0.0
			_jump_buffer_timer = 0.0
			velocity.y = -jump_speed
			Sound.play(&"jump", global_position)
			_jump_rising = true
			if _action == &"land" or _action == &"water_exit":
				_action = &""
		elif grounded and _action == &"":
			if Input.is_action_just_pressed(&"player_interact"):
				_begin_interaction()
			elif Input.is_action_pressed(&"player_grab"):
				_move_held_body(move, delta)
			else:
				_held_body = null
		else:
			_held_body = null

	if _action == &"interact":
		velocity.x = 0.0
		if is_instance_valid(_interaction) and sprite.frame >= 2:
			var target := _interaction
			_interaction = null
			if _reach.overlaps_area(target):
				target.interact()
	elif _action == &"water_exit":
		velocity.x = 0.0
	elif _action == &"cast":
		# He stands, or hangs in the air, behind the flare.
		velocity = Vector2(_recoil, 0.0)

	var vertical_speed := velocity.y
	move_and_slide()
	_check_swing(delta)
	if is_on_floor():
		if _action == &"":
			if _swam_upward and not is_zero_approx(move):
				_start_action(&"water_exit")
			elif not grounded and vertical_speed > 100.0:
				_start_action(&"land", 1.5 if absf(velocity.x) > 0.1 else 1.0)
				if vertical_speed > HEAVY_LANDING:
					Sound.play(&"land_hard", global_position)
				else:
					Sound.play(&"land", global_position, lerpf(-8.0, 3.0, vertical_speed / HEAVY_LANDING))
		_swam_upward = false
	if _action == &"" and _held_body == null:
		_play_locomotion()


## Wakes at the lamp after wait seconds, out of the embers.
func play_respawn(wait := 0.0, rate := 1.0) -> void:
	_held_body = null
	_interaction = null
	_swam_upward = false
	_in_water = false
	_coyote_timer = 0.0
	_jump_buffer_timer = 0.0
	_invulnerability_timer = 0.0
	health = max_health
	health_changed.emit(health, max_health)
	_jump_rising = false
	velocity = Vector2.ZERO
	_start_action(&"respawn")
	sprite.pause()
	_wake_wait = wait
	_wake_rate = rate
	var light := _lantern_light()
	if light != null:
		_lantern_energy = light.energy if _lantern_energy < 0.0 else _lantern_energy
		light.energy = 0.0


## The last hit. Nothing the player presses counts from here until play_respawn().
func die() -> void:
	_held_body = null
	_interaction = null
	_jump_rising = false
	_dash_left = 0.0
	_start_action(&"death")
	Sound.play(&"death")
	var light := _lantern_light()
	if light != null:
		_lantern_energy = light.energy
		# Low while it stands on the ground, then out with the frame that shows it dark.
		var dying := create_tween()
		dying.tween_property(light, ^"energy", _lantern_energy * 0.45, 0.9)
		dying.tween_property(light, ^"energy", 0.0, 0.35).set_delay(0.05)


## Dying, or not yet awake again: nothing can hit a player who cannot move.
func is_down() -> bool:
	return _action == &"death" or _action == &"respawn"


## A body only falls: it slides to a stop on stone and sinks slowly in water.
func _fall_dead(delta: float) -> void:
	if _water.has_overlapping_areas():
		velocity = velocity.move_toward(Vector2(0.0, 40.0), swim_drag * delta)
	else:
		velocity.y = minf(velocity.y + gravity * delta, max_fall_speed)
		if is_on_floor():
			velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
	move_and_slide()


## The light castle_depths.gd hangs on the lantern. Practice scenes have none.
func _lantern_light() -> PointLight2D:
	return get_node_or_null(^"LanternLight") as PointLight2D


func _kindle(seconds: float) -> void:
	var light := _lantern_light()
	if light != null:
		create_tween().tween_property(light, ^"energy", _lantern_energy, seconds).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


func take_damage(amount := 1, knockback_from := Vector2.INF) -> bool:
	if amount <= 0 or is_invulnerable() or health <= 0:
		return false
	health = maxi(health - amount, 0)
	_invulnerability_timer = hurt_invulnerability_time
	_held_body = null
	_interaction = null
	_swam_upward = false
	_in_water = false
	_coyote_timer = 0.0
	_jump_buffer_timer = 0.0
	_jump_rising = false
	var away := 1.0 if sprite.flip_h else -1.0
	if knockback_from.is_finite():
		away = 1.0 if global_position.x >= knockback_from.x else -1.0
	velocity = Vector2(150.0 * away, -190.0)
	_start_action(&"hurt")
	damaged.emit(amount, health)
	health_changed.emit(health, max_health)
	if health <= 0:
		defeated.emit()
		if Respawn != null:
			Respawn.respawn(Respawn.REASON_DEFEAT)
	return true


## from_x is where the blow came from; without it the player is knocked backwards.
func take_hit(from_x: float = NAN) -> void:
	var source := Vector2(from_x, global_position.y) if not is_nan(from_x) else Vector2.INF
	take_damage(1, source)


func is_dash_safe() -> bool:
	return _dash_safe > 0.0


## True on the tick the sprint button is let go after a quick tap. A longer press only sprints.
func _dash_tapped(delta: float) -> bool:
	_dash_tap = maxf(_dash_tap - delta, 0.0)
	if Input.is_action_just_pressed(&"player_sprint"):
		_dash_tap = DASH_TAP_TIME
	if _dash_tap <= 0.0 or Input.is_action_pressed(&"player_sprint"):
		return false
	_dash_tap = 0.0
	return true


## A short, level burst, won from the Tollkeeper. One per jump. True while it is under way.
func _dash(delta: float, move: float, wanted: bool) -> bool:
	if is_on_floor():
		_air_dash_used = false
	if _action == &"hurt":
		_dash_left = 0.0
		return false
	if _dash_left <= 0.0:
		if not wanted or _dash_wait > 0.0 or _air_dash_used \
				or _action == &"interact" or not WorldState.has_ability(Ids.LANTERN_DASH):
			return false
		_stop_slash()
		_action = &""
		_held_body = null
		_jump_rising = false
		_face(move)
		_dash_left = DASH_TIME
		_dash_safe = DASH_TIME + DASH_SAFE_TAIL
		_dash_wait = DASH_COOLDOWN
		_ghost_wait = 0.0
		_air_dash_used = not is_on_floor()
		_play(&"dash")
		Sound.play(&"dash", global_position)
	_dash_left -= delta
	_ghost_wait -= delta
	if _ghost_wait <= 0.0:
		_ghost_wait = GHOST_GAP
		_leave_ghost()
	velocity = Vector2(-DASH_SPEED if sprite.flip_h else DASH_SPEED, 0.0)
	move_and_slide()
	return true


## A fading copy of the hero left behind by a dash.
func _leave_ghost() -> void:
	var ghost := Sprite2D.new()
	ghost.texture = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ghost.flip_h = sprite.flip_h
	ghost.offset = sprite.offset
	ghost.modulate = Color(0.55, 0.85, 1.0, 0.55)
	get_parent().add_child(ghost)
	ghost.global_transform = sprite.global_transform
	var fade := ghost.create_tween()
	fade.tween_property(ghost, "modulate:a", 0.0, 0.25)
	fade.tween_callback(ghost.queue_free)


func _can_use_hook() -> bool:
	return _action in [&"", &"land", &"water_exit"] or (_action == &"pogo" and velocity.y > 0.0)


func _begin_swing(clip: StringName) -> void:
	_held_body = null
	_swing_resolved = false
	_start_action(clip)
	if clip == &"slash_down":
		return
	# Read the authored timing once. Physics owns the strike and recovery even
	# when rendering skips a frame or finishes the animation between ticks.
	var frames := sprite.sprite_frames
	_swing_elapsed = 0.0
	_swing_duration = _frame_start(frames, clip, frames.get_frame_count(clip))
	if clip == &"cast":
		_swing_hit_time = _frame_start(frames, clip, 2)
	else:
		_slash_fx_time = _frame_start(frames, clip, 1)
		_swing_hit_time = _slash_fx_time + _frame_start(_slash_fx.sprite_frames, &"slash_side", 1)


func _frame_start(frames: SpriteFrames, clip: StringName, index: int) -> float:
	var duration := 0.0
	for frame in index:
		duration += frames.get_frame_duration(clip, frame)
	return duration / frames.get_animation_speed(clip)


func _face(direction: float) -> void:
	if not is_zero_approx(direction):
		if sprite.flip_h != (direction < 0.0):
			# The tail of the last cut belongs to the side he has just turned away from.
			_stop_slash()
		sprite.flip_h = direction < 0.0
		_hook_cast.position.x = -_hook_offset if sprite.flip_h else _hook_offset


func _move_held_body(move: float, delta: float) -> void:
	_held_body = _get_grab_target()
	if _held_body == null:
		return

	var crate_side := signf(_held_body.global_position.x - global_position.x)
	if _held_body.push_on_grab and is_zero_approx(move):
		move = crate_side
	_face(crate_side)
	velocity.x = _held_body.slide_by(move * grab_speed * delta) / delta
	if is_zero_approx(velocity.x):
		_play(&"idle")
	else:
		_play(&"push" if move * crate_side > 0.0 else &"pull")


func _get_grab_target() -> Pushable:
	if is_instance_valid(_held_body) and _reach.overlaps_body(_held_body):
		return _held_body
	var nearest: Pushable
	var nearest_distance := INF
	for body in _reach.get_overlapping_bodies():
		var distance := absf(body.global_position.x - global_position.x)
		if body is Pushable and distance < nearest_distance:
			nearest_distance = distance
			nearest = body
	return nearest


func _find_interactable() -> Interactable:
	var nearest: Interactable
	var nearest_distance := INF
	for area in _reach.get_overlapping_areas():
		var target := area as Interactable
		if target == null or not target.can_interact():
			continue
		var distance := global_position.distance_squared_to(target.global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = target
	return nearest


func _begin_interaction() -> void:
	_interaction = _find_interactable()
	if _interaction != null:
		_held_body = null
		_face(_interaction.global_position.x - global_position.x)
		_start_action(&"interact")


func _update_glint() -> void:
	if not is_on_floor() or _action != &"" or _water.has_overlapping_areas():
		_glint.settle(null)
		return
	var target: Node2D = _find_interactable()
	if target == null:
		target = _get_grab_target()
	_glint.settle(target)


func _is_timed_swing() -> bool:
	return _action in [&"attack_side", &"slash_up", &"cast"]


func _check_swing(delta: float) -> void:
	if _action == &"slash_down":
		if not _swing_resolved and is_on_floor() and _slash_fx.visible and _slash_fx.frame < DOWN_SLASH_FRAMES:
			_resolve_swing_hit(_down_cast)
		return
	if not _is_timed_swing():
		return

	_swing_elapsed += delta
	if _action != &"cast" and not _slash_started and _swing_elapsed >= _slash_fx_time:
		_start_slash(_action)
	if not _swing_resolved and _swing_elapsed >= _swing_hit_time:
		_swing_resolved = true
		if _action == &"cast":
			_release_flare()
		else:
			_resolve_swing_hit(_up_cast if _action == &"slash_up" else _hook_cast)
	if _swing_elapsed >= _swing_duration:
		_action = &""


## The special: the lantern throws its own fire, for as much oil as a flame costs to relight.
func _release_flare() -> void:
	Health.spend_flare()
	Sound.play(&"flare", global_position)
	var facing := -1.0 if sprite.flip_h else 1.0
	_recoil = -FLARE_KICK * facing
	var flare: LanternFlare = FlareScene.instantiate()
	flare.launch(self, facing, global_position + Vector2(FLARE_FROM.x * facing, FLARE_FROM.y))
	get_parent().add_child(flare)
	Juice.shake(5.0)


func _resolve_swing_hit(reach: ShapeCast2D, pogo := false) -> void:
	reach.force_shapecast_update()
	for index in range(reach.get_collision_count()):
		var target := reach.get_collider(index) as Area2D
		if target == null:
			continue
		if pogo and global_position.y > target.global_position.y:
			continue
		_swing_resolved = true
		if pogo:
			velocity.y = -rebound_speed
			_jump_rising = false
			_start_action(&"pogo")
		if target.has_method(&"take_slash"):
			target.call(&"take_slash", self)
			if not pogo and reach == _hook_cast:
				_recoil = RECOIL_SPEED * signf(global_position.x - target.global_position.x)
		elif target.has_method(&"take_damage"):
			target.call(&"take_damage", attack_damage, global_position)
		elif target.get_parent() != null and target.get_parent().has_method(&"take_damage"):
			target.get_parent().call(&"take_damage", attack_damage, global_position)
		target_hit.emit(target, pogo)
		return


func _play_swim(direction: Vector2) -> void:
	var clip := &"swim_idle"
	if direction.y < 0.0:
		clip = &"swim_up"
	elif direction.y > 0.0:
		clip = &"swim_down"
	elif not is_zero_approx(direction.x):
		clip = &"swim"
	var level := clip == &"swim" or clip == &"swim_down"
	if not String(sprite.animation).begins_with("swim"):
		# Still dropping in: keep the fall until the water has taken hold.
		if velocity.y > SPLASH_SPEED and get_water_depth() < SWIM_SURFACE_DEPTH:
			_play(&"fall")
			return
		_swim_level = false
	if level != _swim_level:
		if level:
			sprite.play(&"swim_lean")
		else:
			sprite.play_backwards(&"swim_lean")
	elif not (sprite.animation == &"swim_lean" and sprite.is_playing()):
		_play(clip)
	_swim_level = level


func _play_locomotion() -> void:
	if not is_on_floor():
		if velocity.y < -APEX_SPEED:
			_play_at(&"jump", inverse_lerp(-jump_speed, -APEX_SPEED, velocity.y))
		elif velocity.y < APEX_SPEED:
			_play_at(&"apex", inverse_lerp(-APEX_SPEED, APEX_SPEED, velocity.y))
		else:
			_play(&"fall")
	elif absf(velocity.x) > 0.1:
		# Up to a normal pace he walks; anything faster is a run. Each clip is drawn for its own speed.
		var running := absf(velocity.x) > run_speed * 1.1
		var cadence := absf(velocity.x) / maxf(sprint_speed if running else run_speed, 1.0)
		_play(&"run" if running else &"walk", maxf(cadence, 0.1))
	elif Health.is_healing():
		_play(&"heal")
	elif Input.is_action_pressed(&"player_up"):
		_play(&"look_up")
	elif Input.is_action_pressed(&"player_down"):
		_play(&"look_down")
	else:
		_play(&"idle")


## Holds the frame that lies this far (0 to 1) through a clip, for poses that follow speed, not time.
func _play_at(clip: StringName, along: float) -> void:
	if sprite.animation != clip or sprite.is_playing():
		sprite.play(clip)
		sprite.pause()
	var count := sprite.sprite_frames.get_frame_count(clip)
	sprite.frame = clampi(int(along * count), 0, count - 1)


func _play(clip: StringName, rate := 1.0) -> void:
	if sprite.animation != clip or (sprite.is_playing() and not is_equal_approx(sprite.get_playing_speed(), rate)):
		sprite.play(clip, rate)


func _start_action(clip: StringName, rate := 1.0) -> void:
	_stop_slash()
	_slash_started = false
	_action = clip
	sprite.stop()
	sprite.play(clip, rate)


## The effect is a child at the hero's feet and stays one, so it goes wherever the hero goes.
func _start_slash(clip: StringName) -> void:
	_slash_started = true
	Sound.play(&"slash", global_position)
	var facing := -1.0 if sprite.flip_h else 1.0
	var cut := clip
	if clip == &"attack_side":
		# Side cuts take turns falling and rising, so a flurry reads as separate blows.
		cut = &"slash_rise" if _slash_rising else &"slash_side"
		_slash_rising = not _slash_rising
	_slash_fx.offset = -SLASH_FEET[cut]
	_slash_fx.scale = Vector2(SLASH_SCALE * facing, SLASH_SCALE)
	_slash_fx.show()
	_slash_fx.play(cut)


func _stop_slash() -> void:
	if _slash_fx.visible:
		_slash_fx.stop()
		_slash_fx.hide()


## Feet and arms are heard on the drawn frames where they meet stone or water.
func _on_frame_changed() -> void:
	match sprite.animation:
		&"walk", &"run":
			if sprite.frame % 4 == 0:
				Sound.play(&"step", global_position, 3.0 if sprite.animation == &"run" else 0.0)
		&"push", &"pull":
			if sprite.frame % 3 == 0:
				Sound.play(&"shove", global_position)
		&"swim", &"swim_up", &"swim_down":
			if sprite.frame == 0:
				Sound.play(&"swim", global_position)


func _on_animation_finished() -> void:
	if sprite.animation == _action and not _is_timed_swing() and _action != &"death":
		_action = &""
		_interaction = null
