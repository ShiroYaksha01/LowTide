@tool
extends Node2D
## A platform thinner than a wall: a timber deck or a stone shelf, and whatever holds it up.
## Nothing in the rooms hangs in the air; see docs/LEVEL_DESIGN.md.

enum Support {
	## Stone, or timber let into the stone at its ends.
	WALL,
	## Chains up to an iron eye.
	CHAINS,
	## Piles down to a floor or a bed.
	POSTS,
	## Brass brackets.
	BRACKET,
}

const PIXEL := 2.0
const LEFT := preload("res://sprite/props/deck_left.png")
const MIDDLE := preload("res://sprite/props/deck_mid.png")
const RIGHT := preload("res://sprite/props/deck_right.png")
const LEDGE := preload("res://sprite/props/ledge.png")
const SHELF := preload("res://sprite/props/shelf.png")
const POST := preload("res://sprite/props/post.png")
const FOOT := preload("res://sprite/props/post_foot.png")
const BRACE := preload("res://sprite/props/brace.png")
const CHAIN := preload("res://sprite/props/chain.png")
const HOOK := preload("res://sprite/props/hook.png")
const ROPE := [Color("#0b0a12"), Color("#b6966a"), Color("#604836")]
## What carries a deck is dimmer than the deck, so the place to stand is always the brightest.
const RECEDE := Color(0.62, 0.62, 0.7)
## The stone shelf's end pieces, in art pixels.
const LEDGE_END := 16.0
## Above this width a hung deck needs a chain at each end instead of one bridle.
const BRIDLE_MAX := 170.0
const BRIDLE_RISE := 54.0

@export var area: Rect2
var stone := false
var tint := Color.WHITE
@export var support := Support.WALL
## The height of the eye it hangs from, or of the floor its piles stand on.
@export var reach := 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _draw() -> void:
	match support:
		Support.CHAINS:
			_draw_chains()
		Support.POSTS:
			_draw_posts()
	if stone:
		_draw_ledge()
	elif support == Support.BRACKET:
		draw_texture_rect(SHELF, Rect2(area.position, SHELF.get_size() * PIXEL), false)
	else:
		_draw_timber()


func _draw_timber() -> void:
	var ends := LEFT.get_width() * PIXEL
	var tall := LEFT.get_height() * PIXEL
	var x := area.position.x + ends
	var last := area.end.x - ends
	while x < last:
		var width := minf(MIDDLE.get_width() * PIXEL, last - x)
		draw_texture_rect_region(MIDDLE, Rect2(x, area.position.y, width, tall), Rect2(0.0, 0.0, width / PIXEL, tall / PIXEL))
		x += width
	draw_texture_rect(LEFT, Rect2(area.position, LEFT.get_size() * PIXEL), false)
	draw_texture_rect(RIGHT, Rect2(Vector2(last, area.position.y), RIGHT.get_size() * PIXEL), false)


func _draw_ledge() -> void:
	var tall := LEDGE.get_height()
	var ends := minf(LEDGE_END, floorf(area.size.x / PIXEL / 2.0))
	var x := area.position.x + ends * PIXEL
	var last := area.end.x - ends * PIXEL
	var middle := LEDGE.get_width() - LEDGE_END * 2.0
	while x < last:
		var width := minf(middle * PIXEL, last - x)
		draw_texture_rect_region(LEDGE, Rect2(x, area.position.y, width, tall * PIXEL), Rect2(LEDGE_END, 0.0, width / PIXEL, tall), tint)
		x += width
	draw_texture_rect_region(LEDGE, Rect2(area.position, Vector2(ends, tall) * PIXEL), Rect2(0.0, 0.0, ends, tall), tint)
	draw_texture_rect_region(LEDGE, Rect2(Vector2(last, area.position.y), Vector2(ends, tall) * PIXEL),
			Rect2(LEDGE.get_width() - ends, 0.0, ends, tall), tint)


func _draw_posts() -> void:
	var wide := POST.get_width() * PIXEL
	for side: float in [1.0, -1.0]:
		var x := area.position.x + 12.0 if side > 0.0 else area.end.x - 12.0 - wide
		var y := area.position.y + 18.0
		while y < reach:
			var tall := minf(POST.get_height() * PIXEL, reach - y)
			draw_texture_rect_region(POST, Rect2(x, y, wide, tall), Rect2(0.0, 0.0, POST.get_width(), tall / PIXEL), RECEDE)
			y += tall
		draw_texture_rect(FOOT, Rect2(Vector2(x - 8.0, reach - FOOT.get_height() * PIXEL), FOOT.get_size() * PIXEL), false, RECEDE)
		if reach - area.position.y > 70.0 and area.size.x > 100.0:
			var knee := BRACE.get_size() * PIXEL
			var foot := Vector2(x + wide - 2.0 if side > 0.0 else x + 2.0, area.position.y + 20.0)
			draw_set_transform(foot, 0.0, Vector2(side, 1.0))
			draw_texture_rect(BRACE, Rect2(Vector2.ZERO, knee), false, RECEDE)
			draw_set_transform(Vector2.ZERO)


func _draw_chains() -> void:
	if area.size.x > BRIDLE_MAX or area.position.y - reach < BRIDLE_RISE * 1.8:
		for x: float in [area.position.x + 16.0, area.end.x - 16.0]:
			hang(self, x, reach, area.position.y + 4.0)
		return
	var ring := Vector2(area.get_center().x, area.position.y - BRIDLE_RISE)
	for x: float in [area.position.x + 6.0, area.end.x - 8.0]:
		_rope(ring, Vector2(x, area.position.y + 2.0))
	hang(self, ring.x, reach, ring.y + 6.0)


## A chain from an iron eye down to something.
static func hang(on: CanvasItem, x: float, from: float, to: float) -> void:
	var link := CHAIN.get_size() * PIXEL
	var left := snappedf(x - link.x * 0.5, PIXEL)
	var y := from + 14.0
	while y < to:
		var tall := minf(link.y, to - y)
		on.draw_texture_rect_region(CHAIN, Rect2(left, y, link.x, tall), Rect2(0.0, 0.0, CHAIN.get_width(), tall / PIXEL), RECEDE)
		y += link.y
	on.draw_texture_rect(HOOK, Rect2(Vector2(left + link.x * 0.5 - HOOK.get_width(), from), HOOK.get_size() * PIXEL), false, RECEDE)


## Laid in whole art pixels, like the sprites.
func _rope(from: Vector2, to: Vector2) -> void:
	var steps := int(maxf(absf(to.x - from.x), absf(to.y - from.y)) / PIXEL)
	for step in steps + 1:
		var spot := from.lerp(to, float(step) / steps).snappedf(PIXEL)
		draw_rect(Rect2(spot - Vector2(2.0, 2.0), Vector2(6.0, 6.0)), ROPE[0])
	for step in steps + 1:
		var spot := from.lerp(to, float(step) / steps).snappedf(PIXEL)
		draw_rect(Rect2(spot, Vector2(2.0, 2.0)), ROPE[1 if step % 4 < 2 else 2])
