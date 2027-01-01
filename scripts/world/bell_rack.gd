extends Node2D
## The toll bells in the rafters of R4's hall, hung on chains from one long beam. The Tollkeeper
## shakes them loose (scripts/enemies/tollkeeper.gd); a new one is let down in place of each that
## falls. This node stands at the beam's left end.

const BEAM := preload("res://sprite/props/beam.png")
const CHAIN := preload("res://sprite/props/chain.png")
const BELL := preload("res://sprite/enemies/tollkeeper_bell.png")
const PIXEL := 2.0
## From the bell's top ring to its mouth, and how long it stays gone.
const BELL_TALL := 68.0
const GONE_TIME := 2.6
const LOWER_TIME := 0.9

@export var span := 1360.0
@export var posts := 6
@export var first := 130.0
@export var drop := 96.0

## For each post, seconds until a bell hangs there again; and seconds of rattling before it goes.
var _missing: Array[float] = []
var _loose: Array[float] = []
var _time := 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_missing.resize(posts)
	_missing.fill(0.0)
	_loose.resize(posts)
	_loose.fill(0.0)


func post_x(post: int) -> float:
	return position.x + first + post * (span - first * 2.0) / (posts - 1)


## The height of a hanging bell's mouth.
func mouth_y() -> float:
	return position.y + drop + BELL_TALL


func is_hung(post: int) -> bool:
	return _missing[post] <= 0.0 and _loose[post] <= 0.0


## The bell rattles for this long, and is then gone from its chain.
func loosen(post: int, warning: float) -> void:
	_loose[post] = warning


func _process(delta: float) -> void:
	_time += delta
	for post in posts:
		if _loose[post] > 0.0:
			_loose[post] -= delta
			if _loose[post] <= 0.0:
				_missing[post] = GONE_TIME + LOWER_TIME
		else:
			_missing[post] = maxf(_missing[post] - delta, 0.0)
	queue_redraw()


func _draw() -> void:
	for post in posts:
		var sway := sin(_time * 0.9 + post * 1.7) * 2.0
		if _loose[post] > 0.0:
			sway = sin(_time * 60.0) * 5.0
		# A lost bell leaves its chain drawn up; the next one comes down with it.
		var lowered := 1.0 - clampf(_missing[post] / LOWER_TIME, 0.0, 1.0)
		var length := drop * lowered if _missing[post] > 0.0 else drop
		var x := post_x(post) - position.x
		var y := 0.0
		while y < length:
			var tall := minf(CHAIN.get_height() * PIXEL, length - y)
			draw_texture_rect_region(CHAIN, Rect2(snappedf(x - CHAIN.get_width() + sway * y / drop, PIXEL), y,
					CHAIN.get_width() * PIXEL, tall), Rect2(0.0, 0.0, CHAIN.get_width(), tall / PIXEL))
			y += tall
		if _missing[post] < LOWER_TIME:
			draw_texture_rect(BELL, Rect2(Vector2(snappedf(x - 32.0 + sway, PIXEL), length), BELL.get_size() * PIXEL), false)
	var beam_x: float = 0.0
	while beam_x < span:
		var width := minf(BEAM.get_width() * PIXEL, span - beam_x)
		draw_texture_rect_region(BEAM, Rect2(beam_x, -BEAM.get_height() * PIXEL + 8.0, width, BEAM.get_height() * PIXEL),
				Rect2(0.0, 0.0, width / PIXEL, BEAM.get_height()))
		beam_x += width
