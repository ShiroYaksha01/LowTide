extends Area2D

const LampLight := preload("res://scripts/world/lamp_light.gd")

@export var room_id: StringName = Ids.R2
@export var spawn_id: StringName = Ids.SPAWN_CHECKPOINT

@onready var _art: Sprite2D = $Art
@onready var _status: Label = $Status


var _time := 0.0
var _light: PointLight2D


func _ready() -> void:
	_light = LampLight.make(Vector2(0.0, -66.0), 4.5)
	add_child(_light)
	WorldLabel.apply(_status)
	body_entered.connect(_on_body_entered)
	WorldState.checkpoint_changed.connect(_on_checkpoint_changed)
	WorldState.state_reset.connect(_update_presentation)
	_update_presentation()


func _process(delta: float) -> void:
	_time += delta
	_art.frame = 1 + int(_time * 8.0) % 3
	_light.energy = LampLight.flicker(_time)


func is_active_checkpoint() -> bool:
	return WorldState.checkpoint_room == room_id and WorldState.checkpoint_spawn == spawn_id


func _on_body_entered(body: Node2D) -> void:
	if not (body is CharacterBody2D):
		return
	if not is_active_checkpoint():
		Sound.play(&"checkpoint", global_position)
	WorldState.set_checkpoint(room_id, spawn_id)
	Health.refill()


func _on_checkpoint_changed(_room: StringName, _spawn: StringName) -> void:
	_update_presentation()


func _update_presentation() -> void:
	var lit := is_active_checkpoint()
	_light.enabled = lit
	set_process(lit)
	_art.frame = 1 if lit else 0
	_status.text = "Checkpoint Active" if lit else "Unlit Lamp"
	_status.add_theme_color_override(&"font_color", Color("#ffd594") if lit else Color("#8fa3a8"))
