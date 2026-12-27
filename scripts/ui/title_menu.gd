extends Control
## The title screen: a moonlit sea, Tidewatch castle with its dark lighthouse, and the
## keeper's apprentice waiting on the jetty. Laid out from the window size, so it fits
## wide and narrow windows.

const GameMenu := preload("res://scripts/ui/game_menu.gd")
const ShallowsRoom := preload("res://scripts/rooms/shallows_room.gd")
const HINT := preload("res://scripts/ui/input_hint.gd")
const HERO := preload("res://sprite/player/player_frames.tres")
const START_ROOM := "res://scenes/rooms/r1_shallows_tutorial.tscn"

const WARM := Color("#ffc46b")
const MOONLIGHT := Color("#bfe0e4")
const CASTLE := Color("#060e17")
const RIM := Color(0.42, 0.66, 0.72, 0.55)

var _time := 0.0
var _glow: GradientTexture2D
var _hero: AnimatedSprite2D
var _hint: RichTextLabel

@onready var menu: GameMenu = $Menu


func _ready() -> void:
	_glow = _make_glow()
	_style_heading($Name, false)
	_style_heading($Subtitle, true)
	_hero = AnimatedSprite2D.new()
	_hero.sprite_frames = HERO
	_hero.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_hero.scale = Vector2(3.0, 3.0)
	_hero.flip_h = true
	add_child(_hero)
	_hero.play(&"idle")
	_hint = HINT.new()
	_hint.prompt_text = "{interact} Choose"
	_hint.fit_content = true
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.modulate = Color(1.0, 1.0, 1.0, 0.5)
	add_child(_hint)
	resized.connect(_place)
	_place()
	menu.show_entries([["New Game", _new_game], ["Quit", get_tree().quit]])
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.8)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _new_game() -> void:
	ShallowsRoom.hub_chest_opened = false
	WorldState.new_game()
	# A new game arrives in the Shallows for the first time again.
	AreaTitle.forget()
	get_tree().change_scene_to_file(START_ROOM)


func _place() -> void:
	_hero.position = _jetty() + Vector2(0.0, -87.0)
	_hint.position = Vector2(0.0, size.y - 38.0)
	_hint.size = Vector2(size.x, 30.0)


func _horizon() -> float:
	return size.y * 0.72


## Where the apprentice stands.
func _jetty() -> Vector2:
	return Vector2(size.x * 0.82, _horizon() + 40.0)


func _style_heading(label: Label, italic: bool) -> void:
	var serif := SystemFont.new()
	serif.font_names = PackedStringArray(["Georgia", "Times New Roman", "serif"])
	serif.font_italic = italic
	label.add_theme_font_override(&"font", serif)
	label.add_theme_color_override(&"font_shadow_color", Color(0.0, 0.02, 0.04, 0.85))
	label.add_theme_constant_override(&"shadow_offset_y", 4)


func _make_glow() -> GradientTexture2D:
	var falloff := Gradient.new()
	falloff.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	falloff.colors = PackedColorArray([
		Color.WHITE, Color(1.0, 1.0, 1.0, 0.35), Color(1.0, 1.0, 1.0, 0.0),
	])
	var glow := GradientTexture2D.new()
	glow.gradient = falloff
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1.0, 0.5)
	glow.width = 256
	glow.height = 256
	return glow


func _halo(at: Vector2, radius: Vector2, color: Color) -> void:
	draw_texture_rect(_glow, Rect2(at - radius, radius * 2.0), false, color)


func _draw() -> void:
	var horizon := _horizon()
	var moon := Vector2(size.x * 0.8, size.y * 0.23)
	_draw_sky(horizon, moon)
	_draw_ridge(horizon, 120.0, 0.0061, Color("#112b3d"))
	_draw_ridge(horizon, 66.0, 0.0113, Color("#0b1e2d"))
	_halo(Vector2(size.x * 0.5, horizon), Vector2(size.x * 0.75, 70.0), Color(0.35, 0.62, 0.68, 0.22))
	# Drawn a little smaller, so the lighthouse keeps clear sky above it.
	draw_set_transform(Vector2(maxf(size.x * 0.16, 200.0), horizon + 8.0), 0.0, Vector2(0.9, 0.9))
	_draw_castle(Vector2.ZERO)
	draw_set_transform(Vector2.ZERO)
	_draw_sea(horizon, moon.x)
	_draw_jetty(_jetty())
	# A soft shade so the title and menu stay readable over the scenery.
	_halo(Vector2(size.x * 0.5, size.y * 0.56), Vector2(330.0, 300.0), Color(0.0, 0.02, 0.04, 0.75))
	_draw_ornament(Vector2(size.x * 0.5, 176.0))
	_draw_embers()


func _draw_sky(horizon: float, moon: Vector2) -> void:
	draw_polygon(PackedVector2Array([
		Vector2.ZERO, Vector2(size.x, 0.0), Vector2(size.x, horizon), Vector2(0.0, horizon),
	]), PackedColorArray([
		Color("#050a14"), Color("#050a14"), Color("#1b4256"), Color("#1b4256"),
	]))
	for index in 120:
		var star := Vector2(fposmod(index * 173.3, size.x), fposmod(index * 97.7, horizon * 0.8))
		var shine := 0.3 + 0.3 * sin(_time * 1.4 + index * 2.1)
		var side := 3.0 if index % 17 == 0 else 1.5
		draw_rect(Rect2(star, Vector2(side, side)), Color(0.82, 0.92, 1.0, shine))
	_halo(moon, Vector2(230.0, 230.0), Color(0.55, 0.8, 0.86, 0.28))
	_halo(moon, Vector2(80.0, 80.0), Color(0.8, 0.93, 0.95, 0.55))
	draw_circle(moon, 34.0, Color("#dcecee"), true, -1.0, true)
	for crater in [Vector3(-10.0, -8.0, 7.0), Vector3(11.0, 5.0, 5.0), Vector3(-4.0, 14.0, 4.0)]:
		draw_circle(moon + Vector2(crater.x, crater.y), crater.z, Color("#c3d9dd"))
	# Long clouds drifting across the moon.
	for index in 6:
		var width := 190.0 + (index * 61 % 130)
		var x := fposmod(index * 337.0 + _time * (5.0 + index), size.x + width * 2.0) - width
		var y := 70.0 + (index * 83 % 260)
		_halo(Vector2(x, y), Vector2(width, 17.0 + index % 3 * 6.0), Color(0.12, 0.25, 0.34, 0.6))


## A line of far cliffs standing on the horizon.
func _draw_ridge(horizon: float, height: float, wave: float, color: Color) -> void:
	var points := PackedVector2Array([Vector2(0.0, horizon + 2.0)])
	var x := 0.0
	while x <= size.x + 32.0:
		var lift := absf(sin(x * wave) * 0.65 + sin(x * wave * 2.7 + 1.3) * 0.35)
		points.append(Vector2(x, horizon - 8.0 - lift * height))
		x += 32.0
	points.append(Vector2(x, horizon + 2.0))
	draw_colored_polygon(points, color)


func _draw_castle(base: Vector2) -> void:
	# The rock it stands on.
	draw_colored_polygon(PackedVector2Array([
		base + Vector2(-260.0, 4.0), base + Vector2(-196.0, -48.0), base + Vector2(-160.0, -56.0),
		base + Vector2(-118.0, -92.0), base + Vector2(116.0, -96.0), base + Vector2(150.0, -58.0),
		base + Vector2(208.0, -40.0), base + Vector2(262.0, 4.0),
	]), CASTLE)
	_wall(base, Rect2(-128.0, -178.0, 232.0, 96.0))
	_tower(base, -150.0, 46.0, 206.0)
	_tower(base, 96.0, 40.0, 168.0)
	_tower(base, -92.0, 34.0, 236.0)
	_draw_lighthouse(base)
	# A bridge out to a lone watch tower.
	_wall(base, Rect2(148.0, -74.0, 118.0, 18.0))
	for x in [166.0, 214.0]:
		draw_circle(base + Vector2(x + 14.0, -20.0), 18.0, Color("#14324a"))
		draw_rect(Rect2(base + Vector2(x - 4.0, -20.0), Vector2(36.0, 24.0)), Color("#14324a"))
	_tower(base, 262.0, 30.0, 120.0)
	var flicker := 0.75 + 0.25 * sin(_time * 6.0) * sin(_time * 1.7)
	for window in [Vector2(-134.0, -168.0), Vector2(-80.0, -200.0), Vector2(-44.0, -140.0),
			Vector2(64.0, -128.0), Vector2(112.0, -132.0), Vector2(274.0, -92.0), Vector2(-3.0, -272.0)]:
		_halo(base + window + Vector2(3.0, 7.0), Vector2(22.0, 26.0), Color(WARM, 0.3 * flicker))
		draw_rect(Rect2(base + window, Vector2(6.0, 14.0)), Color(WARM, flicker))


## A block of wall with battlements and a moonlit right edge.
func _wall(base: Vector2, area: Rect2) -> void:
	var at := base + area.position
	draw_rect(Rect2(at, area.size), CASTLE)
	var x := 0.0
	while x + 12.0 <= area.size.x:
		draw_rect(Rect2(at + Vector2(x, -10.0), Vector2(12.0, 10.0)), CASTLE)
		x += 24.0
	draw_rect(Rect2(at + Vector2(area.size.x - 2.0, 0.0), Vector2(2.0, area.size.y)), RIM)


func _tower(base: Vector2, x: float, width: float, height: float) -> void:
	var at := base + Vector2(x, -height)
	draw_rect(Rect2(at, Vector2(width, height - 40.0)), CASTLE)
	draw_rect(Rect2(at + Vector2(-5.0, 0.0), Vector2(width + 10.0, 9.0)), CASTLE)
	var peak := at + Vector2(width * 0.5, -width * 1.35)
	draw_colored_polygon(PackedVector2Array([
		at + Vector2(-7.0, 0.0), peak, at + Vector2(width + 7.0, 0.0),
	]), CASTLE)
	draw_line(peak, at + Vector2(width + 7.0, 0.0), RIM, 2.0)
	draw_line(at + Vector2(width - 1.0, 9.0), at + Vector2(width - 1.0, height - 100.0), RIM, 2.0)
	# A tattered pennant.
	var wave := sin(_time * 2.4 + x) * 4.0
	draw_line(peak, peak + Vector2(0.0, -18.0), CASTLE, 2.0)
	draw_colored_polygon(PackedVector2Array([
		peak + Vector2(0.0, -18.0), peak + Vector2(22.0, -14.0 + wave), peak + Vector2(0.0, -8.0),
	]), Color("#3a2630"))


## Tall, and dark at the top: only a dying ember is left in the lamp room.
func _draw_lighthouse(base: Vector2) -> void:
	draw_colored_polygon(PackedVector2Array([
		base + Vector2(-40.0, -96.0), base + Vector2(-25.0, -388.0), base + Vector2(27.0, -388.0),
		base + Vector2(42.0, -96.0),
	]), CASTLE)
	draw_line(base + Vector2(27.0, -388.0), base + Vector2(42.0, -96.0), RIM, 2.0)
	draw_rect(Rect2(base + Vector2(-38.0, -398.0), Vector2(78.0, 10.0)), CASTLE)
	draw_rect(Rect2(base + Vector2(-20.0, -436.0), Vector2(42.0, 38.0)), Color("#173040"))
	for bar in [-20.0, -7.0, 7.0, 20.0]:
		draw_rect(Rect2(base + Vector2(bar, -436.0), Vector2(2.0, 38.0)), CASTLE)
	var ember := 0.5 + 0.5 * sin(_time * 0.9)
	_halo(base + Vector2(1.0, -414.0), Vector2(26.0, 20.0), Color(WARM, 0.12 + 0.22 * ember))
	draw_colored_polygon(PackedVector2Array([
		base + Vector2(-30.0, -436.0), base + Vector2(1.0, -466.0), base + Vector2(32.0, -436.0),
	]), CASTLE)
	draw_line(base + Vector2(1.0, -466.0), base + Vector2(32.0, -436.0), RIM, 2.0)


func _draw_sea(horizon: float, moon_x: float) -> void:
	draw_polygon(PackedVector2Array([
		Vector2(0.0, horizon), Vector2(size.x, horizon), Vector2(size.x, size.y), Vector2(0.0, size.y),
	]), PackedColorArray([
		Color("#123a48"), Color("#123a48"), Color("#040d14"), Color("#040d14"),
	]))
	# The moon's path on the water.
	for row in 18:
		var y := horizon + 4.0 + row * row * 0.55 + row * 3.0
		var width := 18.0 + row * 7.0 + sin(_time * 2.3 + row * 1.9) * 12.0
		var sway := sin(_time * 1.3 + row) * (4.0 + row)
		draw_rect(Rect2(moon_x - width * 0.5 + sway, y, width, 2.0),
				Color(MOONLIGHT, 0.55 - row * 0.025))
	for row in 9:
		var y := horizon + 3.0 + row * row * 2.6
		var spacing := 46.0 + row * 16.0
		for index in int(size.x / spacing) + 3:
			var x := (index - 1) * spacing + fposmod(row * 37.0 + _time * (3.0 + row), spacing)
			var lift := sin(_time * 1.8 + index * 0.9 + row) * (1.0 + row * 0.4)
			draw_rect(Rect2(x, y + lift, 10.0 + row * 3.0, 2.0), Color(0.36, 0.7, 0.72, 0.3 - row * 0.02))


func _draw_jetty(at: Vector2) -> void:
	var wood := Color("#120e0c")
	for x in [-70.0, 6.0, 88.0]:
		draw_rect(Rect2(at + Vector2(x, 0.0), Vector2(12.0, size.y - at.y)), wood)
	var deck := Rect2(at.x - 92.0, at.y, size.x - at.x + 92.0, 14.0)
	draw_rect(deck, Color("#1c1511"))
	draw_rect(Rect2(deck.position, Vector2(deck.size.x, 3.0)), Color("#6d5944"))
	for plank in int(deck.size.x / 34.0):
		draw_rect(Rect2(deck.position + Vector2(plank * 34.0, 3.0), Vector2(2.0, 11.0)), wood)
	# The lamp post beside the apprentice.
	draw_rect(Rect2(at + Vector2(62.0, -104.0), Vector2(6.0, 104.0)), wood)
	draw_rect(Rect2(at + Vector2(38.0, -104.0), Vector2(30.0, 5.0)), wood)
	var flicker := 0.85 + 0.15 * sin(_time * 7.0) * sin(_time * 2.3)
	var lamp := at + Vector2(42.0, -88.0)
	_halo(lamp, Vector2(150.0, 130.0), Color(WARM, 0.22 * flicker))
	_halo(at + Vector2(20.0, 46.0), Vector2(90.0, 26.0), Color(WARM, 0.25 * flicker))
	draw_line(at + Vector2(42.0, -100.0), lamp, wood, 2.0)
	draw_rect(Rect2(lamp + Vector2(-7.0, 0.0), Vector2(14.0, 17.0)), Color(WARM, flicker))
	draw_rect(Rect2(lamp + Vector2(-9.0, -3.0), Vector2(18.0, 4.0)), wood)


func _draw_ornament(centre: Vector2) -> void:
	var gold := Color(GameMenu.GOLD, 0.9)
	for side in [-1.0, 1.0]:
		draw_polyline_colors(PackedVector2Array([
			centre + Vector2(16.0 * side, 0.0), centre + Vector2(210.0 * side, 0.0),
		]), PackedColorArray([gold, Color(gold, 0.0)]), 2.0)
	draw_colored_polygon(PackedVector2Array([
		centre + Vector2(0.0, -7.0), centre + Vector2(7.0, 0.0), centre + Vector2(0.0, 7.0),
		centre + Vector2(-7.0, 0.0),
	]), gold)


## Warm motes rising off the water.
func _draw_embers() -> void:
	for index in 22:
		var rise := fposmod(_time * (9.0 + index % 5 * 3.0) + index * 71.0, size.y * 0.55)
		var x := fposmod(index * 191.0, size.x) + sin(_time * 0.8 + index) * 14.0
		var fade := sin(rise / (size.y * 0.55) * PI)
		draw_rect(Rect2(x, size.y - rise, 2.0, 2.0), Color(WARM, 0.55 * fade))
