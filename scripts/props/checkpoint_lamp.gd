extends Interactable

@export var room_id: StringName = &"r2"
@export var spawn_id: StringName = &"checkpoint"

@onready var _flame: Polygon2D = $Flame
@onready var _halo: Polygon2D = $Halo
@onready var _status: Label = $Status


func _ready() -> void:
	WorldState.checkpoint_changed.connect(_on_checkpoint_changed)
	WorldState.state_reset.connect(_update_presentation)
	_update_presentation()


func is_active_checkpoint() -> bool:
	return WorldState.checkpoint_room == room_id and WorldState.checkpoint_spawn == spawn_id


func can_interact() -> bool:
	return not is_active_checkpoint()


func _on_interact() -> void:
	WorldState.set_checkpoint(room_id, spawn_id)


func _on_checkpoint_changed(_room: StringName, _spawn: StringName) -> void:
	_update_presentation()


func _update_presentation() -> void:
	var lit := is_active_checkpoint()
	_flame.color = Color("#ffc46b") if lit else Color("#536468")
	_halo.visible = lit
	_status.text = "Checkpoint Active" if lit else "Unlit Lamp"
	_status.add_theme_color_override(&"font_color", Color("#ffd594") if lit else Color("#8fa3a8"))
