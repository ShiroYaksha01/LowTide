extends VBoxContainer
## The button list shared by the title and pause menus, with its Controls page.
## Works with the mouse, arrows and Enter, the movement keys and Interact, and a gamepad.

const HINT := preload("res://scripts/ui/input_hint.gd")

const GOLD := Color("#d8b878")
const PARCHMENT := Color("#e8d9ae")
const CONTROLS := [
	["Move", "{move}"], ["Jump", "{jump}"], ["Run", "{sprint}"], ["Attack", "{slash}"],
	["Hook", "{hook}"], ["Grab", "{grab}"], ["Interact", "{interact}"],
	["Heal (hold)", "{player_heal}  /  B"], ["Dash (won from a boss)", "{player_dash}  /  LB"],
	["Back to lamp", "{player_reset}"], ["Pause", "{pause}  /  Start"],
]

## [text, Callable] pairs. Controls and Fullscreen are added before the last one.
var entries: Array = []

var _on_controls := false


func _ready() -> void:
	add_theme_constant_override(&"separation", 6)
	alignment = BoxContainer.ALIGNMENT_CENTER
	if not entries.is_empty():
		_show_list()


func show_entries(value: Array) -> void:
	entries = value
	_show_list()


func _unhandled_input(event: InputEvent) -> void:
	if _on_controls and event.is_action_pressed(&"ui_cancel"):
		_show_list()
		get_viewport().set_input_as_handled()
		return
	var focused := get_viewport().gui_get_focus_owner() as Button
	if focused == null or not is_ancestor_of(focused):
		return
	var side := -1
	if event.is_action_pressed(&"player_up"):
		side = SIDE_TOP
	elif event.is_action_pressed(&"player_down"):
		side = SIDE_BOTTOM
	if side >= 0:
		var next := focused.find_valid_focus_neighbor(side)
		if next:
			next.grab_focus()
		get_viewport().set_input_as_handled()
	elif event.is_action_released(&"player_interact"):
		# On release, so the same press does not also act in the room that follows.
		get_viewport().set_input_as_handled()
		focused.pressed.emit()


func _show_list() -> void:
	_on_controls = false
	_clear()
	for index in entries.size():
		if index == entries.size() - 1:
			_add_button("Controls", _show_controls)
			_add_button("Fullscreen", _toggle_fullscreen)
		_add_button(entries[index][0], entries[index][1])
	(get_child(0) as Button).grab_focus()


func _show_controls() -> void:
	_on_controls = true
	_clear()
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override(&"h_separation", 40)
	grid.add_theme_constant_override(&"v_separation", 4)
	add_child(grid)
	for row in CONTROLS:
		var label := Label.new()
		label.text = row[0]
		label.add_theme_color_override(&"font_color", GOLD)
		grid.add_child(label)
		var hint: RichTextLabel = HINT.new()
		hint.prompt_text = row[1]
		hint.fit_content = true
		hint.autowrap_mode = TextServer.AUTOWRAP_OFF
		hint.custom_minimum_size.x = 170.0
		grid.add_child(hint)
	_add_button("Back", _show_list).grab_focus()


func _toggle_fullscreen() -> void:
	var window := get_window()
	window.mode = Window.MODE_WINDOWED if window.mode == Window.MODE_FULLSCREEN \
			else Window.MODE_FULLSCREEN


func _clear() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()


func _add_button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(300.0, 40.0)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var serif := SystemFont.new()
	serif.font_names = PackedStringArray(["Georgia", "Times New Roman", "serif"])
	button.add_theme_font_override(&"font", serif)
	button.add_theme_font_size_override(&"font_size", 25)
	button.add_theme_color_override(&"font_color", Color(PARCHMENT, 0.65))
	for state in [&"font_focus_color", &"font_hover_color", &"font_pressed_color",
			&"font_hover_pressed_color"]:
		button.add_theme_color_override(state, Color("#fff4d6"))
	for state in [&"normal", &"hover", &"pressed", &"focus"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	button.draw.connect(_draw_marks.bind(button))
	button.pressed.connect(action)
	button.mouse_entered.connect(button.grab_focus)
	add_child(button)
	return button


## A diamond and a fading line on each side of the chosen entry.
func _draw_marks(button: Button) -> void:
	if not button.has_focus():
		return
	var font := button.get_theme_font(&"font")
	var half := font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			button.get_theme_font_size(&"font_size")).x * 0.5
	var centre := button.size * 0.5
	for side in [-1.0, 1.0]:
		var at := centre + Vector2((half + 22.0) * side, 1.0)
		button.draw_colored_polygon(PackedVector2Array([
			at + Vector2(0.0, -6.0), at + Vector2(6.0, 0.0), at + Vector2(0.0, 6.0),
			at + Vector2(-6.0, 0.0),
		]), GOLD)
		button.draw_polyline_colors(PackedVector2Array([
			at + Vector2(10.0 * side, 0.0), at + Vector2(56.0 * side, 0.0),
		]), PackedColorArray([GOLD, Color(GOLD, 0.0)]), 2.0)
