class_name SimpleEnemy
extends CharacterBody2D
## Single simple enemy AI: patrols, detects player, chases, telegraphs & attacks via Health,
## and can be defeated by slashes or Lantern Flare (LT-080).

signal damaged(amount: int, remaining_hp: int)
signal attacked(target: Node2D)
signal defeated

enum State { PATROL, CHASE, ATTACK, HURT, DEFEATED }

@export_range(1, 20, 1) var max_health := 3
@export var patrol_speed := 75.0
@export var chase_speed := 135.0
@export var patrol_distance := 96.0
@export_range(0.05, 1.5, 0.05) var attack_windup := 0.22
@export_range(0.05, 1.0, 0.05) var attack_recovery := 0.18
@export_range(0.2, 5.0, 0.05) var attack_cooldown := 0.9
@export var gravity := 1275.0

@onready var _detect_zone: Area2D = $DetectZone
@onready var _attack_zone: Area2D = $AttackZone
@onready var _hurtbox: Area2D = $Hurtbox
@onready var _body_poly: Polygon2D = $Visual/Body
@onready var _eye_poly: Polygon2D = $Visual/Eye
@onready var _telegraph: Polygon2D = $Visual/Telegraph
@onready var _status: Label = $Status

var health := 3
var state: State = State.PATROL

var _spawn_x := 0.0
var _facing := 1.0
var _target: CharacterBody2D
var _attack_cooldown_timer := 0.0
var _state_timer := 0.0
var _attack_struck := false


func _init() -> void:
	add_to_group(&"enemies")


func _ready() -> void:
	health = max_health
	_spawn_x = global_position.x
	_detect_zone.body_entered.connect(_on_detect_entered)
	_detect_zone.body_exited.connect(_on_detect_exited)
	_telegraph.hide()
	_update_visuals()


func _physics_process(delta: float) -> void:
	if state == State.DEFEATED:
		return

	if _attack_cooldown_timer > 0.0:
		_attack_cooldown_timer = maxf(_attack_cooldown_timer - delta, 0.0)
	if _state_timer > 0.0:
		_state_timer = maxf(_state_timer - delta, 0.0)

	velocity.y = minf(velocity.y + gravity * delta, 900.0)

	match state:
		State.HURT:
			velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
			if _state_timer <= 0.0:
				state = State.CHASE if is_instance_valid(_target) else State.PATROL
				_update_visuals()
		State.ATTACK:
			velocity.x = 0.0
			if not _attack_struck and _state_timer <= 0.0:
				_resolve_attack_strike()
			elif _attack_struck and _state_timer <= 0.0:
				state = State.CHASE if is_instance_valid(_target) else State.PATROL
				_update_visuals()
		State.CHASE:
			if not is_instance_valid(_target):
				state = State.PATROL
				_update_visuals()
			elif _is_target_in_attack_range() and _attack_cooldown_timer <= 0.0:
				_begin_attack_telegraph(_target)
			else:
				var dx := _target.global_position.x - global_position.x
				if absf(dx) > 12.0:
					_set_facing(signf(dx))
					velocity.x = _facing * chase_speed
				else:
					velocity.x = 0.0
		State.PATROL:
			if is_instance_valid(_target):
				state = State.CHASE
				_update_visuals()
			else:
				if global_position.x >= _spawn_x + patrol_distance:
					_set_facing(-1.0)
				elif global_position.x <= _spawn_x - patrol_distance:
					_set_facing(1.0)
				velocity.x = _facing * patrol_speed

	move_and_slide()
	if state == State.PATROL and is_on_wall():
		_set_facing(-_facing)


func take_damage(amount := 1, from_pos := Vector2.INF) -> bool:
	if amount <= 0 or state == State.DEFEATED:
		return false
	health = maxi(health - amount, 0)
	damaged.emit(amount, health)
	if health <= 0:
		_die()
		return true

	state = State.HURT
	_state_timer = 0.2
	_attack_struck = false
	_telegraph.hide()
	var push_dir := -_facing
	if from_pos.is_finite():
		push_dir = -1.0 if global_position.x < from_pos.x else 1.0
	velocity = Vector2(120.0 * push_dir, -120.0)
	_update_visuals()
	return true


func _begin_attack_telegraph(target: CharacterBody2D) -> void:
	state = State.ATTACK
	_attack_struck = false
	_state_timer = attack_windup
	_set_facing(signf(target.global_position.x - global_position.x))
	_telegraph.show()
	_update_visuals()


func _resolve_attack_strike() -> void:
	_attack_struck = true
	_telegraph.hide()
	_attack_cooldown_timer = attack_cooldown
	_state_timer = attack_recovery
	if _is_target_in_attack_range() and _is_target_in_front(_target) and is_instance_valid(_target):
		if Health.damage(_target, global_position.x):
			attacked.emit(_target)
	_update_visuals()


func _die() -> void:
	state = State.DEFEATED
	velocity = Vector2.ZERO
	_telegraph.hide()
	_hurtbox.set_deferred(&"monitorable", false)
	_detect_zone.set_deferred(&"monitoring", false)
	_attack_zone.set_deferred(&"monitoring", false)
	_update_visuals()
	defeated.emit()
	queue_free()


func _is_target_in_attack_range() -> bool:
	if not is_instance_valid(_target):
		return false
	return _attack_zone.overlaps_body(_target)


func _is_target_in_front(target: Node2D) -> bool:
	if not is_instance_valid(target):
		return false
	return (target.global_position.x - global_position.x) * _facing >= 0.0


func _set_facing(dir: float) -> void:
	if is_zero_approx(dir):
		return
	_facing = -1.0 if dir < 0.0 else 1.0
	$Visual.scale.x = _facing


func _on_detect_entered(body: Node2D) -> void:
	if state == State.DEFEATED or not (body is CharacterBody2D):
		return
	_target = body as CharacterBody2D
	if state == State.PATROL:
		state = State.CHASE
		_update_visuals()


func _on_detect_exited(body: Node2D) -> void:
	if body == _target:
		_target = null
		if state == State.CHASE:
			state = State.PATROL
			_update_visuals()


func _update_visuals() -> void:
	match state:
		State.PATROL:
			_body_poly.color = Color("#5a3238")
			_eye_poly.color = Color("#f4c97a")
			_status.text = "Patrol (%d/%d)" % [health, max_health]
		State.CHASE:
			_body_poly.color = Color("#7d3338")
			_eye_poly.color = Color("#ff8f5e")
			_status.text = "Chase (%d/%d)" % [health, max_health]
		State.ATTACK:
			_body_poly.color = Color("#a83b36")
			_eye_poly.color = Color("#ffe082")
			_status.text = "Windup!" if not _attack_struck else "Recover"
		State.HURT:
			_body_poly.color = Color("#f2c1b6")
			_eye_poly.color = Color("#ffffff")
			_status.text = "Hurt (%d/%d)" % [health, max_health]
		State.DEFEATED:
			_body_poly.color = Color("#2d383c")
			_status.text = "Defeated"
