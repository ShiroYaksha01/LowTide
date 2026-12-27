extends CharacterBody2D

signal target_hit(target: Area2D, pogo: bool)

const Pushable = preload("res://scripts/player/pushable_body.gd")
const InputHint = preload("res://scripts/ui/input_hint.gd")
const SWIM_SURFACE_DEPTH := 48.0
const SWIM_VISUAL_SPEED := 320.0
const DASH_SPEED := 620.0
const DASH_TIME := 0.18
const DASH_COOLDOWN := 0.45
const GHOST_GAP := 0.035
const RECOIL_SPEED := 230.0
const RECOIL_FADE := 1500.0

@export var run_speed := 250.0
@export var sprint_speed := 400.0
@export var jump_speed := 520.0
@export var rebound_speed := 555.0
@export var gravity := 1275.0
@export var max_fall_speed := 900.0
@export var coyote_time := 0.1
@export var jump_buffer_time := 0.1
@export var swim_speed := Vector2(180.0, 235.0)
@export var swim_accel: float = 900.0
@export var swim_drag: float = 650.0
@export var swim_exit_boost: float = 340.0
@export var max_surface_swim_depth: float = 72.0
@export var surface_buoyancy_speed: float = 160.0
@export var diving_bell_swim_multiplier: float = 1.2
@export var grab_speed := 72.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var _reach: Area2D = $InteractionReach
@onready var _water: Area2D = $WaterProbe
@onready var _hook_cast: ShapeCast2D = $HookReach
@onready var _up_cast: ShapeCast2D = $UpReach
@onready var _down_cast: ShapeCast2D = $DownReach
@onready var _slash_fx: AnimatedSprite2D = $SlashEffect
@onready var _hook_offset: float = _hook_cast.position.x
@onready var _sprite_rest_y: float = sprite.position.y
@onready var _interact_prompt: PanelContainer = $InteractPrompt
@onready var _grab_prompt: PanelContainer = $GrabPrompt

var _action: StringName = &""
var _transition_locked := false
var _attack_queued := false
var _swing_resolved := false
var _slash_started := false

## The side slash arc is drawn wider than its 96 px sheet frame so the streak ends
## where HookReach ends. Without it the hitbox would reach past anything on screen.
const SLASH_STRETCH := 1.25
var _swing_elapsed := 0.0
var _swing_duration := 0.0
var _slash_fx_time := 0.0
var _swing_hit_time := 0.0
var _swam_upward := false
var _in_water: bool = false
var _coyote_timer := 0.0
var _jump_buffer_timer := 0.0
var _interaction: Interactable
var _held_body: Pushable
var _dash_left := 0.0
var _dash_wait := 0.0
var _ghost_wait := 0.0
var _air_dash_used := false
var _recoil := 0.0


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
	_attack_queued = false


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
	_update_interaction_prompts()


func _physics_process(delta: float) -> void:
	if _transition_locked:
		return
	var move := Input.get_axis(&"player_left", &"player_right")
	var up := Input.is_action_pressed(&"player_up")
	var down := Input.is_action_pressed(&"player_down")
	var wants_attack := _attack_queued
	_attack_queued = false
	_recoil = move_toward(_recoil, 0.0, RECOIL_FADE * delta)
	_dash_wait = maxf(_dash_wait - delta, 0.0)

	if _action == &"respawn":
		velocity.y += gravity * delta
		move_and_slide()
		return

	if _water.has_overlapping_areas() and _action != &"hurt":
		if not _in_water:
			_dash_left = 0.0
			_ghost_wait = 0.0
			# Keep entry momentum within swimming speed so a fast fall can brake in water.
			velocity = velocity.limit_length(maxf(swim_speed.x, swim_speed.y))
		_in_water = true
		_action = &""
		_interaction = null
		_held_body = null
		_coyote_timer = 0.0
		_jump_buffer_timer = 0.0
		_stop_slash()
		var swim_input: Vector2 = Input.get_vector(&"player_left", &"player_right", &"player_up", &"player_down")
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
		var rate: float = swim_drag if swim_input.is_zero_approx() else swim_accel
		velocity = velocity.move_toward(target_velocity, rate * delta)
		_play_swim(swim_input)
		move_and_slide()
		return

	if _in_water:
		_in_water = false
		if velocity.y < 0.0 and (_swam_upward or up or Input.is_action_pressed(&"player_jump")):
			velocity.y = minf(velocity.y, -swim_exit_boost)

	if _dash(delta):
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
	velocity.y = minf(velocity.y + gravity * delta, max_fall_speed)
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
				_start_slash(clip, not grounded)
		elif Input.is_action_just_pressed(&"player_use_hook") and _can_use_hook():
			_begin_swing(&"hook_use")
		elif wants_jump and can_jump:
			_held_body = null
			_coyote_timer = 0.0
			_jump_buffer_timer = 0.0
			velocity.y = -jump_speed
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

	var vertical_speed := velocity.y
	move_and_slide()
	_check_swing(delta)
	if is_on_floor():
		if _action == &"":
			if _swam_upward and not is_zero_approx(move):
				_start_action(&"water_exit")
			elif not grounded and vertical_speed > 100.0:
				_start_action(&"land", 1.5 if absf(velocity.x) > 0.1 else 1.0)
		_swam_upward = false
	if _action == &"" and _held_body == null:
		_play_locomotion()


func play_respawn() -> void:
	_held_body = null
	_interaction = null
	_swam_upward = false
	_in_water = false
	_coyote_timer = 0.0
	_jump_buffer_timer = 0.0
	velocity = Vector2.ZERO
	_start_action(&"respawn")


## from_x is where the blow came from; without it the player is knocked backwards.
func take_hit(from_x: float = NAN) -> void:
	if _action == &"hurt":
		return
	_held_body = null
	_interaction = null
	_swam_upward = false
	_in_water = false
	_coyote_timer = 0.0
	_jump_buffer_timer = 0.0
	var away := 1.0 if sprite.flip_h else -1.0
	if not is_nan(from_x):
		away = 1.0 if global_position.x >= from_x else -1.0
	velocity = Vector2(150.0 * away, -190.0)
	_start_action(&"hurt")


## A short, level burst, won from the Tollkeeper. One per jump. True while it is under way.
func _dash(delta: float) -> bool:
	if is_on_floor():
		_air_dash_used = false
	if _action == &"hurt":
		_dash_left = 0.0
		return false
	if _dash_left <= 0.0:
		if not Input.is_action_just_pressed(&"player_dash") or _dash_wait > 0.0 or _air_dash_used \
				or _action == &"interact" or not WorldState.has_ability(Ids.LANTERN_DASH):
			return false
		_stop_slash()
		_action = &""
		_held_body = null
		_dash_left = DASH_TIME
		_dash_wait = DASH_COOLDOWN
		_ghost_wait = 0.0
		_air_dash_used = not is_on_floor()
		_play(&"run", 2.0)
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
	if clip == &"hook_use":
		_swing_hit_time = _frame_start(frames, clip, 3)
	else:
		_slash_fx_time = _frame_start(frames, clip, 1)
		_swing_hit_time = _slash_fx_time + _frame_start(_slash_fx.sprite_frames, &"fx_attack_slash", 1)


func _frame_start(frames: SpriteFrames, clip: StringName, index: int) -> float:
	var duration := 0.0
	for frame in index:
		duration += frames.get_frame_duration(clip, frame)
	return duration / frames.get_animation_speed(clip)


func _face(direction: float) -> void:
	if not is_zero_approx(direction):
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


func _update_interaction_prompts() -> void:
	if not is_on_floor() or _action != &"" or _water.has_overlapping_areas():
		_interact_prompt.hide()
		_grab_prompt.hide()
		return

	var interactable := _find_interactable()
	_interact_prompt.visible = interactable != null
	if interactable != null:
		_place_prompt(_interact_prompt, interactable, interactable.prompt_height, "{interact} " + interactable.prompt)

	var crate := _get_grab_target()
	_grab_prompt.visible = crate != null
	if crate != null:
		var prompt := "Hold {grab} to push" if crate.push_on_grab else "{grab} Grab"
		_place_prompt(_grab_prompt, crate, crate.prompt_height, prompt)


func _place_prompt(card: PanelContainer, target: Node2D, height: float, text: String) -> void:
	var label: InputHint = card.get_node(^"Text")
	label.prompt_text = text
	var minimum_size := card.get_combined_minimum_size()
	if card.size != minimum_size:
		card.size = minimum_size
	card.global_position = target.global_position - Vector2(card.size.x * 0.5, height + card.size.y)


func _is_timed_swing() -> bool:
	return _action in [&"attack_side", &"slash_up", &"hook_use"]


func _check_swing(delta: float) -> void:
	if _action == &"slash_down":
		if not _swing_resolved and is_on_floor() and _slash_fx.visible:
			_resolve_swing_hit(_down_cast)
		return
	if not _is_timed_swing():
		return

	_swing_elapsed += delta
	if _action != &"hook_use" and not _slash_started and _swing_elapsed >= _slash_fx_time:
		_start_slash(_action)
	if not _swing_resolved and _swing_elapsed >= _swing_hit_time:
		_swing_resolved = true
		_resolve_swing_hit(_up_cast if _action == &"slash_up" else _hook_cast)
	if _swing_elapsed >= _swing_duration:
		_action = &""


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
			_start_action(&"pogo")
		if target.has_method(&"take_slash"):
			target.call(&"take_slash", self)
			if not pogo and reach == _hook_cast:
				_recoil = RECOIL_SPEED * signf(global_position.x - target.global_position.x)
		target_hit.emit(target, pogo)
		return


func _play_swim(direction: Vector2) -> void:
	if direction.y < 0.0:
		_play(&"swim_up")
	elif direction.y > 0.0:
		_play(&"swim_down")
	elif not is_zero_approx(direction.x):
		_play(&"swim")
	else:
		_play(&"swim_idle")


func _play_locomotion() -> void:
	if not is_on_floor():
		if _swam_upward:
			_play(&"swim_up")
		else:
			_play(&"jump" if velocity.y < 0.0 else &"fall")
	elif absf(velocity.x) > 0.1:
		var cadence := absf(velocity.x) / maxf(run_speed, 1.0)
		_play(&"run", maxf(cadence, 0.1))
	else:
		_play(&"idle")


func _play(clip: StringName, rate := 1.0) -> void:
	if sprite.animation != clip or (sprite.is_playing() and not is_equal_approx(sprite.get_playing_speed(), rate)):
		sprite.play(clip, rate)


func _start_action(clip: StringName, rate := 1.0) -> void:
	_stop_slash()
	_slash_started = false
	_action = clip
	sprite.stop()
	sprite.play(clip, rate)


func _start_slash(clip: StringName, stay_at_strike := false) -> void:
	_slash_started = true
	var facing := -1.0 if sprite.flip_h else 1.0
	_slash_fx.top_level = false
	match clip:
		&"slash_up":
			_slash_fx.position = Vector2(0.0, -40.0)
			_slash_fx.rotation_degrees = -90.0
			_slash_fx.scale = Vector2(1.0, facing)
		&"slash_down":
			_slash_fx.position = Vector2(0.0, -26.0)
			_slash_fx.rotation_degrees = 90.0
			_slash_fx.scale = Vector2(1.0, facing)
		_:
			_slash_fx.position = Vector2(9.0 * facing, -42.0)
			_slash_fx.rotation = 0.0
			_slash_fx.scale = Vector2(SLASH_STRETCH * facing, 1.0)
	if stay_at_strike:
		var strike_transform := _slash_fx.global_transform
		_slash_fx.top_level = true
		_slash_fx.global_transform = strike_transform
	_slash_fx.show()
	_slash_fx.play(&"fx_attack_slash")


func _stop_slash() -> void:
	if _slash_fx.visible:
		_slash_fx.stop()
		_slash_fx.hide()


func _on_sprite_animation_changed() -> void:
	# The three practice-only strips still use the original row-57 foot anchor.
	sprite.offset.y = 3.0 if sprite.animation in [&"slash_up", &"slash_down", &"pogo"] else 0.0


func _on_animation_finished() -> void:
	if sprite.animation == _action and not _is_timed_swing():
		_action = &""
		_interaction = null
