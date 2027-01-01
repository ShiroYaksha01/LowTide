extends HBoxContainer
## Displays player health pips (LT-069 / LT-022 §2.4).

@export var player: Node

var _pips: Array[ColorRect] = []


func _ready() -> void:
	if is_instance_valid(player):
		bind_player(player)


func bind_player(target: Node) -> void:
	if is_instance_valid(player) and player.has_signal(&"health_changed") and player.health_changed.is_connected(_on_health_changed):
		player.health_changed.disconnect(_on_health_changed)
	player = target
	if is_instance_valid(player) and player.has_signal(&"health_changed"):
		player.health_changed.connect(_on_health_changed)
		_on_health_changed(player.get(&"health"), player.get(&"max_health"))


func _on_health_changed(current: int, max_value: int) -> void:
	while _pips.size() < max_value:
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(18.0, 18.0)
		add_child(pip)
		_pips.append(pip)
	for i in range(_pips.size()):
		_pips[i].visible = i < max_value
		_pips[i].color = Color("#ff8c66") if i < current else Color("#2b3a40")
