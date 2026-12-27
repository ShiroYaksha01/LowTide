extends CanvasLayer
## The reading screen for a Keeper's page. Fades away when the player walks on.

const GOLD := Color("#d8b978")
const INK := Color("#f1e8d2")
const SECONDS := 10.0

var count_text: String
var quote_text: String

var _found := 0
var _total := 7
var _page: Control
var _title: Label
var _quote: Label
var _marks: Control
var _count: Label
var _fade: Tween


func _ready() -> void:
	layer = 8
	_page = Control.new()
	_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_page)
	_page.add_child(_shade())
	var column := VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_TOP_WIDE)
	column.offset_top = 70.0
	column.add_theme_constant_override(&"separation", 14)
	_page.add_child(column)
	var serif := SystemFont.new()
	serif.font_names = PackedStringArray(["Georgia", "Times New Roman", "serif"])
	var italic: SystemFont = serif.duplicate()
	italic.font_italic = true
	_title = _label(column, serif, 17, GOLD)
	_title.text = "T H E   K E E P E R ' S   P A G E"
	_ornament(column)
	_quote = _label(column, italic, 27, INK)
	_quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quote.custom_minimum_size = Vector2(620.0, 0.0)
	_quote.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_ornament(column)
	_marks = Control.new()
	_marks.custom_minimum_size = Vector2(0.0, 16.0)
	_marks.draw.connect(_draw_marks)
	column.add_child(_marks)
	_count = _label(column, serif, 15, GOLD)
	hide()


func show_page(quote: String, found: int, total: int) -> void:
	_found = found
	_total = total
	quote_text = quote
	count_text = "%d of %d pages found" % [found, total]
	_quote.text = quote
	_count.text = count_text
	_marks.queue_redraw()
	show()
	_page.modulate.a = 0.0
	_restart_fade()
	_fade.tween_property(_page, "modulate:a", 1.0, 0.35)
	_fade.tween_interval(SECONDS)
	_fade.tween_property(_page, "modulate:a", 0.0, 0.8)
	_fade.tween_callback(hide)


func close() -> void:
	_restart_fade()
	_fade.tween_property(_page, "modulate:a", 0.0, 0.3)
	_fade.tween_callback(hide)


func _restart_fade() -> void:
	if _fade:
		_fade.kill()
	_fade = create_tween()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	for action in [&"player_left", &"player_right", &"player_jump"]:
		if event.is_action_pressed(action):
			close()
			return


## A soft band of darkness behind the words, with no box around it.
func _shade() -> TextureRect:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	gradient.colors = PackedColorArray([Color(0, 0, 0, 0.88), Color(0, 0, 0, 0.7), Color(0, 0, 0, 0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	var shade := TextureRect.new()
	shade.texture = texture
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.set_anchors_preset(Control.PRESET_TOP_WIDE)
	shade.offset_top = -20.0
	shade.offset_bottom = 420.0
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return shade


func _label(parent: Control, font: Font, size: int, color: Color) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override(&"font", font)
	label.add_theme_font_size_override(&"font_size", size)
	label.add_theme_color_override(&"font_color", color)
	parent.add_child(label)
	return label


## A thin line that thins out to each side, with a diamond in the middle.
func _ornament(parent: Control) -> void:
	var line := Control.new()
	line.custom_minimum_size = Vector2(0.0, 14.0)
	line.draw.connect(func() -> void:
		var middle := line.size * 0.5
		for side in [-1.0, 1.0]:
			line.draw_polyline_colors(
					PackedVector2Array([middle + Vector2(14.0 * side, 0.0),
							middle + Vector2(210.0 * side, 0.0)]),
					PackedColorArray([GOLD, Color(GOLD, 0.0)]), 2.0)
			line.draw_circle(middle + Vector2(18.0 * side, 0.0), 2.5, GOLD)
		_diamond(line, middle, 7.0, GOLD, true))
	parent.add_child(line)


func _draw_marks() -> void:
	var start := _marks.size.x * 0.5 - (_total - 1) * 14.0
	for index in _total:
		var at := Vector2(start + index * 28.0, _marks.size.y * 0.5)
		_diamond(_marks, at, 6.0, GOLD, index < _found)


func _diamond(canvas: Control, at: Vector2, radius: float, color: Color, filled: bool) -> void:
	var points := PackedVector2Array([
		at + Vector2(0, -radius), at + Vector2(radius, 0),
		at + Vector2(0, radius), at + Vector2(-radius, 0), at + Vector2(0, -radius),
	])
	if filled:
		canvas.draw_colored_polygon(points.slice(0, 4), color)
	else:
		canvas.draw_polyline(points, Color(color, 0.55), 1.5)
