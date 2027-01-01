extends Interactable
## A winch of the R2 cargo hoists.

const WINCH := preload("res://sprite/props/winch.png")
const PIXEL := 2.0
## The winch sheet holds a quarter turn.
const STEPS := 4

signal pulled

## Indices of the hoists this winch moves.
var drives: Array[int] = []
var locked := false
var moving := false

var _turn := 0.0:
	set(value):
		_turn = value
		_drum.frame = posmod(roundi(_turn / (PI / 2.0) * STEPS), STEPS)
var _drum: Sprite2D


func _ready() -> void:
	_drum = _sprite(WINCH, STEPS, Vector2(0.0, -29.0))


func can_interact() -> bool:
	return not locked and not moving


func _on_interact() -> void:
	create_tween().tween_property(self, "_turn", _turn + PI, 0.5)
	Sound.play(&"winch", global_position)
	pulled.emit()


func _sprite(sheet: Texture2D, columns: int, at: Vector2) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = sheet
	sprite.hframes = columns
	sprite.scale = Vector2.ONE * PIXEL
	sprite.position = at
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)
	return sprite
