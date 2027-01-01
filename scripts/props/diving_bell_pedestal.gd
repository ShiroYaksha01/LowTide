extends Interactable

@export var ability_id: StringName = Ids.DIVING_BELL

@onready var _bell: Sprite2D = $BellDome
@onready var _status: Label = $Status


func _ready() -> void:
	WorldLabel.apply(_status)
	WorldState.ability_gained.connect(_on_ability_gained)
	WorldState.state_reset.connect(_update_presentation)
	_update_presentation()


func is_collected() -> bool:
	return ability_id != &"" and WorldState.has_ability(ability_id)


func can_interact() -> bool:
	return ability_id != &"" and not is_collected()


func _on_interact() -> void:
	if ability_id != &"":
		Sound.play(&"ability")
		WorldState.gain_ability(ability_id)


func _on_ability_gained(ability: StringName) -> void:
	if ability == ability_id:
		_update_presentation()


func _update_presentation() -> void:
	var collected := is_collected()
	_bell.visible = not collected
	_status.text = "Collected" if collected else "Diving Bell"
	_status.add_theme_color_override(&"font_color", Color("#7d9398") if collected else Color("#ffe082"))
