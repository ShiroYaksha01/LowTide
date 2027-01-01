@tool
extends AnimatableBody2D
## R4's cargo lift: the deck, and the chains that run up to the tower's pulleys.

const Deck := preload("res://scripts/world/deck.gd")
const ART := preload("res://sprite/props/lift.png")
const PIXEL := 2.0
const PULLEY_Y := 14.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _draw() -> void:
	for x: float in [-80.0, 80.0]:
		Deck.hang(self, x, PULLEY_Y - 14.0 - position.y, 2.0)
	draw_texture_rect(ART, Rect2(Vector2(-ART.get_width(), 0.0), ART.get_size() * PIXEL), false)
