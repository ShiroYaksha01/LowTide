extends HBoxContainer
## A single focus stop per channel. Accept and the speaker both toggle mute.

var slider: HSlider = HSlider.new()
var speaker: Button = Button.new()
var _percent: Label = Label.new()
var _kind: StringName
var _dragging: bool = false


func _init(kind: StringName, gold: Color, parchment: Color) -> void:
	_kind = kind
	name = kind
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_theme_constant_override(&"separation", 12)
	var caption: Label = Label.new()
	caption.text = {&"Master": "Master Volume", &"Music": "Music", &"Sound": "Effects"}[kind]
	caption.custom_minimum_size.x = 180
	caption.add_theme_font_size_override(&"font_size", 24)
	add_child(caption)

	speaker.name = "Speaker"
	speaker.focus_mode = Control.FOCUS_NONE
	speaker.custom_minimum_size = Vector2(44, 46)
	speaker.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state: StringName in [&"normal", &"hover", &"pressed"]:
		speaker.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	speaker.draw.connect(_draw_speaker.bind(gold, parchment))
	speaker.pressed.connect(toggle_mute)
	add_child(speaker)

	slider.name = "Volume"
	slider.custom_minimum_size = Vector2(310, 46)
	slider.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	slider.max_value = 100
	slider.step = 1
	slider.value = Sound.volume(kind)
	var knob: GradientTexture2D = _knob(gold, parchment)
	slider.add_theme_icon_override(&"grabber", knob)
	slider.add_theme_icon_override(&"grabber_highlight", knob)
	slider.add_theme_stylebox_override(&"slider", _track(Color("#405457")))
	slider.add_theme_stylebox_override(&"grabber_area", _track(gold))
	slider.add_theme_stylebox_override(&"grabber_area_highlight", _track(parchment))
	slider.add_theme_stylebox_override(&"focus", StyleBoxEmpty.new())
	slider.mouse_entered.connect(slider.grab_focus)
	slider.focus_entered.connect(_highlight.bind(true))
	slider.focus_exited.connect(_highlight.bind(false))
	slider.drag_started.connect(func() -> void: _dragging = true)
	slider.drag_ended.connect(_finish_drag.unbind(1))
	slider.value_changed.connect(_change)
	add_child(slider)

	_percent.custom_minimum_size.x = 68
	_percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_percent.add_theme_font_size_override(&"font_size", 22)
	_percent.add_theme_color_override(&"font_color", gold)
	caption.add_theme_color_override(&"font_color", parchment)
	add_child(_percent)
	_highlight(false)
	_refresh()


func _knob(rim: Color, face: Color) -> GradientTexture2D:
	var knob: GradientTexture2D = GradientTexture2D.new()
	knob.width = 22
	knob.height = 22
	knob.fill = GradientTexture2D.FILL_RADIAL
	knob.fill_from = Vector2(0.5, 0.5)
	knob.fill_to = Vector2(1, 0.5)
	knob.gradient = Gradient.new()
	knob.gradient.offsets = PackedFloat32Array([0.0, 0.7, 0.8, 0.92, 1.0])
	knob.gradient.colors = PackedColorArray([Color("#fff4d6"), face, rim, rim, Color(rim, 0)])
	return knob


func _track(color: Color) -> StyleBoxFlat:
	var track: StyleBoxFlat = StyleBoxFlat.new()
	track.bg_color = color
	track.set_corner_radius_all(3)
	track.content_margin_top = 3
	track.content_margin_bottom = 3
	return track


func _highlight(active: bool) -> void:
	modulate.a = 1.0 if active else 0.72
	queue_redraw()


func toggle_mute() -> void:
	slider.grab_focus()
	slider.value = 0 if slider.value > 0 else Sound.last_audible(_kind)
	Sound.play(&"ui_pick")


func _change(value: float) -> void:
	Sound.set_volume(_kind, roundi(value), _dragging)
	_refresh()


func _finish_drag() -> void:
	if _dragging:
		_dragging = false
		Sound.set_volume(_kind, roundi(slider.value))


func _exit_tree() -> void:
	_finish_drag()


func _refresh() -> void:
	_percent.text = "%d%%" % Sound.volume(_kind)
	speaker.tooltip_text = "Mute" if slider.value > 0 else "Unmute"
	speaker.queue_redraw()


func _draw_speaker(gold: Color, parchment: Color) -> void:
	var ink: Color = parchment if speaker.is_hovered() else gold
	speaker.draw_set_transform(speaker.size * 0.5)
	if speaker.is_hovered():
		speaker.draw_circle(Vector2.ZERO, 20, Color(gold, 0.15), true, -1, true)
	speaker.draw_colored_polygon(PackedVector2Array([
		Vector2(-14, -5), Vector2(-9, -5), Vector2(-2, -11),
		Vector2(-2, 11), Vector2(-9, 5), Vector2(-14, 5),
	]), ink)
	if slider.value == 0:
		speaker.draw_line(Vector2(3, -5), Vector2(13, 5), ink, 2.5, true)
		speaker.draw_line(Vector2(3, 5), Vector2(13, -5), ink, 2.5, true)
	else:
		for radius: int in [8, 14]:
			speaker.draw_arc(Vector2(-2, 0), radius, -0.82, 0.82, 16, ink, 2.5, true)
	speaker.draw_set_transform(Vector2.ZERO)
