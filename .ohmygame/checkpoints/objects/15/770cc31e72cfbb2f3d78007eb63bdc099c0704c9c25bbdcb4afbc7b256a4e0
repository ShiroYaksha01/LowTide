extends PanelContainer

const TidePool = preload("res://scripts/world/tide_pool.gd")
const LOW_TINT := Color("#ffd59c")
const HIGH_TINT := Color("#9ee8e7")

@onready var _label: Label = $Text

var _pool: TidePool


func bind_pool(pool: TidePool) -> void:
	if _pool != pool:
		if is_instance_valid(_pool):
			_pool.tide_started.disconnect(_refresh)
			_pool.tide_settled.disconnect(_refresh)
		_pool = pool
		_pool.tide_started.connect(_refresh)
		_pool.tide_settled.connect(_refresh)
	_refresh(_pool.target_is_high)


func _refresh(high: bool) -> void:
	_label.add_theme_color_override(&"font_color", HIGH_TINT if high else LOW_TINT)
	if _pool.is_transitioning:
		_label.text = "↑  TIDE RISING" if high else "↓  TIDE DRAINING"
	else:
		_label.text = "↑  HIGH TIDE" if high else "↓  LOW TIDE"
