extends Interactable
## One of the Keeper's stair lamps (docs/STORY.md): an iron brazier. Lighting it sets a session
## flag, so it stays lit across room changes and respawns.

const LampLight := preload("res://scripts/world/lamp_light.gd")

@export var flag: StringName

var _time := 0.0
var _light: PointLight2D

@onready var _art: Sprite2D = $Art


func _ready() -> void:
	_light = LampLight.make(Vector2(0.0, -78.0), 5.0)
	add_child(_light)
	WorldState.flag_changed.connect(_update_light.unbind(2))
	WorldState.state_reset.connect(_update_light)
	_update_light()


func is_lit() -> bool:
	return WorldState.has_flag(flag)


func can_interact() -> bool:
	return not is_lit()


func _on_interact() -> void:
	Sound.play(&"lamp", global_position)
	WorldState.set_flag(flag)


func _update_light() -> void:
	_light.enabled = is_lit()
	set_process(is_lit())
	_art.frame = 1 if is_lit() else 0


func _process(delta: float) -> void:
	_time += delta
	_art.frame = 1 + int(_time * 9.0) % 3
	_light.energy = LampLight.flicker(_time)
