extends Control
## Salt and fog drift past the old light on the headland.

const GameMenu := preload("res://scripts/ui/game_menu.gd")
const SEA_FOG: Texture2D = preload("res://sprite/rooms/title_sea_fog.png")
const FOG_FRAME_COUNT: int = 360
const FOG_LOOP_SECONDS: float = 48.0
const BEACON_TURN_SECONDS: float = 36.0
const START_ROOM := "res://scenes/rooms/r1_shallows_tutorial.tscn"
var _time: float = 0.0
var _glow: GradientTexture2D
var _controls_open: bool = false

@onready var menu: GameMenu = $Menu


func _ready() -> void:
	var gradient: Gradient = Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.36, 1.0])
	gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.35), Color.TRANSPARENT])
	_glow = GradientTexture2D.new()
	_glow.gradient = gradient
	_glow.fill = GradientTexture2D.FILL_RADIAL
	_glow.fill_from = Vector2(0.5, 0.5)
	_glow.fill_to = Vector2(1.0, 0.5)
	_glow.width = 256
	_glow.height = 256
	menu.controls_page_changed.connect(_switch_page)
	resized.connect(_place)
	menu.show_entries([["New Game", _new_game], ["Quit", get_tree().quit]])
	modulate.a = 0.0
	create_tween().tween_property(self, ^"modulate:a", 1.0, 0.65)


func _new_game() -> void:
	WorldState.new_game()
	AreaTitle.forget()
	get_tree().change_scene_to_file(START_ROOM)


func _switch_page(open: bool) -> void:
	_controls_open = open
	$Name.visible = not open
	$Subtitle.visible = not open
	_place()


func _place() -> void:
	$Name.offset_top = size.y * 0.245
	$Name.offset_bottom = $Name.offset_top + 100.0
	$Subtitle.offset_top = $Name.offset_bottom + 1.0
	$Subtitle.offset_bottom = $Subtitle.offset_top + 32.0
	var list_center: float = size.y * (0.50 if _controls_open else 0.665)
	menu.offset_top = list_center - size.y * 0.5 - 110.0
	menu.offset_bottom = list_center - size.y * 0.5 + 110.0


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _halo(at: Vector2, radius: Vector2, tint: Color) -> void:
	draw_texture_rect(_glow, Rect2(at - radius, radius * 2.0), false, tint)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#050d12"))
	_halo(size * Vector2(0.50, 0.37), size * Vector2(0.66, 0.72), Color("#214246"))
	_halo(size * Vector2(0.40, 0.84), size * Vector2(0.45, 0.17), Color("#142e37a0"))
	_draw_headland()
	_draw_fog()
	_draw_tide()
	_draw_salt()


func _draw_salt() -> void:
	for i in 155:
		var depth: float = float((i * 31) % 97) / 97.0
		var x: float = fposmod(i * 719.3 + _time * (3.0 + depth * 10.0) + sin(_time * 0.19 + i) * 9.0, size.x + 16.0) - 8.0
		var y: float = fposmod(i * 383.7 - _time * (5.0 + depth * 13.0) + sin(i * 2.1 + _time * 0.31) * 5.0, size.y + 16.0) - 8.0
		var tint: Color = Color("#d5b883") if i % 6 == 0 else Color("#b0d4cf")
		tint.a = (0.13 + depth * 0.48) * (0.8 + 0.2 * sin(_time * 0.65 + i))
		if i % 9 == 0:
			_halo(Vector2(x, y), Vector2.ONE * (2.5 + depth * 3.0), tint)
		else:
			draw_circle(Vector2(x, y), 0.65 + depth * 0.85, tint, true, -1.0, true)


func _draw_tide() -> void:
	var horizon: float = size.y * 0.875
	for i in 45:
		var x: float = fposmod(i * 231.5 + _time * (1.2 + i % 4), size.x + 100.0) - 50.0
		var y: float = horizon + size.y * 0.14 * pow(float((i * 13) % 47) / 47.0, 1.65)
		var reach: float = 12.0 + i % 33
		var light: Color = Color(0.36, 0.57, 0.58, 0.09 + 0.05 * sin(_time + i))
		draw_polyline_colors(PackedVector2Array([Vector2(x - reach,y), Vector2(x,y - 1.0), Vector2(x + reach,y)]),
				PackedColorArray([Color(light, 0), light, Color(light, 0)]), 1.0, true)


func _draw_headland() -> void:
	var shore: Vector2 = size * Vector2(0.19, 0.875)
	var unit: float = minf(size.x / 1152.0, size.y / 648.0)
	draw_set_transform(shore, 0.0, Vector2.ONE * unit)
	var stone: Color = Color("#263b41")
	var shadow: Color = Color("#102229")
	var trim: Color = Color("#42565a")
	_halo(Vector2(-12,-94), Vector2(183,147), Color("#37565a80"))
	var phase: float = TAU * _time / BEACON_TURN_SECONDS
	var lens: Vector2 = Vector2(0, -159)
	_draw_beacon_sweep(lens, phase)
	draw_colored_polygon(PackedVector2Array([Vector2(-22,-37),Vector2(-12,-146),
			Vector2(11,-146),Vector2(23,-37)]), stone)
	draw_colored_polygon(PackedVector2Array([Vector2(-22,-37),Vector2(-12,-146),
			Vector2(-4,-146),Vector2(-8,-37)]), shadow)
	for band: int in 3:
		var y: float = -58.0 - band * 27.0
		var width: float = 20.0 - band * 2.5
		draw_line(Vector2(-width,y), Vector2(width,y-1), Color("#182c32"), 2)
	draw_rect(Rect2(-18,-149,36,4), trim)
	draw_rect(Rect2(-13,-168,26,19), Color("#344b50"))
	_halo(lens, Vector2(18, 10), Color(0.82, 0.84, 0.69, 0.06 + 0.04 * sin(phase)))
	for x: int in [-13,-5,4,12]:
		draw_line(Vector2(x,-168),Vector2(x,-149),shadow,2)
	draw_colored_polygon(PackedVector2Array([Vector2(-18,-168), Vector2(0,-181),
			Vector2(18,-168)]), Color("#1c3037"))
	draw_line(Vector2(0,-180),Vector2(0,-186),trim,1)
	draw_line(Vector2(-20,-154),Vector2(20,-154),trim,1)
	for x: int in [-20,20]:
		draw_line(Vector2(x,-154),Vector2(x,-148),trim,1)
	_halo(Vector2(5,-102),Vector2(17,19), Color("#d9a46b57"))
	draw_rect(Rect2(3,-106,4,8), Color("#dcaf78"))
	draw_rect(Rect2(2,-102,6,1), shadow)
	draw_rect(Rect2(-52,-53,33,18), shadow)
	draw_colored_polygon(PackedVector2Array([Vector2(-58,-52),Vector2(-43,-66),Vector2(-24,-64),Vector2(-15,-52)]),stone)
	var rock: PackedVector2Array = PackedVector2Array([Vector2(-270,0),Vector2(-182,-9),
			Vector2(-161,-17),Vector2(-130,-17),Vector2(-103,-32),Vector2(-82,-29),
			Vector2(-59,-44),Vector2(-18,-41),Vector2(5,-47),Vector2(36,-39),
			Vector2(46,-23),Vector2(74,-18),Vector2(85,-8),Vector2(132,-2),Vector2(149,2),Vector2(-270,2)])
	draw_colored_polygon(rock, Color("#0b191f"))
	draw_polyline(rock.slice(2,13),Color("#283b40"),1.3,true)
	draw_set_transform(Vector2.ZERO)


func _draw_beacon_sweep(lens: Vector2, phase: float) -> void:
	# Foreshorten the shaft as the rotating lens faces toward or away from shore.
	var reach: Vector2 = Vector2(285.0 * cos(phase), -8.0 + 9.0 * sin(phase))
	var middle: Vector2 = lens + reach * 0.35
	var tip: Vector2 = lens + reach
	var glow: Color = Color(0.77, 0.83, 0.74, 0.065 * absf(cos(phase)))
	var clear: Color = Color(glow, 0.0)
	for side: float in [-1.0, 1.0]:
		var soft_edge: Vector2 = middle + Vector2(0, side * 9.0)
		draw_polygon(PackedVector2Array([lens, middle, soft_edge]),
				PackedColorArray([glow, glow, clear]))
		draw_polygon(PackedVector2Array([middle, tip, tip + Vector2(0, side * 24.0), soft_edge]),
				PackedColorArray([glow, clear, clear, clear]))


func _draw_fog() -> void:
	var phase: float = fmod(_time, FOG_LOOP_SECONDS) * FOG_FRAME_COUNT / FOG_LOOP_SECONDS
	var first: int = floori(phase)
	var blend: float = phase - first
	var bank: Rect2 = Rect2(0, size.y * 0.44, size.x, size.y * 0.47)
	_draw_fog_frame(bank, first, 1.0 - blend)
	_draw_fog_frame(bank, (first + 1) % FOG_FRAME_COUNT, blend)


func _draw_fog_frame(bank: Rect2, frame: int, weight: float) -> void:
	var source: Rect2 = Rect2((frame % 20) * 160, floori(frame / 20.0) * 90, 160, 90)
	draw_texture_rect_region(SEA_FOG, bank, source, Color(0.64, 0.80, 0.80, 0.27 * weight))
