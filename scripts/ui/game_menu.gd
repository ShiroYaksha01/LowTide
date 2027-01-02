extends VBoxContainer
## The button list shared by the title and pause menus, with its Controls and Sound pages.
## Works with the mouse, arrows and Enter, the movement keys and Interact, and a gamepad.

signal controls_page_changed(open: bool)

const ControlsPage = preload("res://scripts/ui/controls_page.gd")
const VolumeRow = preload("res://scripts/ui/volume_row.gd")

const GOLD := Color("#d8b878")
const PARCHMENT := Color("#e8d9ae")

## The music's licence asks for this where players can see it. All of it: docs/CREDITS.md.
const CREDIT := """Music in the rooms and the fight: Scott Buckley, scottbuckley.com.au
"Hiraeth", "Ephemera", "Undertow", "I Walk With Ghosts", "Decoherence", "Juggernaut"
Edited to loop. CC BY 4.0, creativecommons.org/licenses/by/4.0"""

## [text, Callable] pairs. Controls, Sound and Fullscreen are added before the last one.
var entries: Array = []

var _on_page := false
## Filling a list moves the focus too, and that is not the player choosing.
var _filling := false


func _ready() -> void:
	add_theme_constant_override(&"separation", 6)
	alignment = BoxContainer.ALIGNMENT_CENTER
	if not entries.is_empty():
		_show_list()


func show_entries(value: Array) -> void:
	entries = value
	_show_list()


func _unhandled_input(event: InputEvent) -> void:
	if _on_page and event.is_action_pressed(&"ui_cancel"):
		_show_list()
		get_viewport().set_input_as_handled()
		return
	var focused: Control = get_viewport().gui_get_focus_owner()
	# The UI already navigates with the left stick. Analog motion can emit
	# many release events near neutral, even without a deliberate press.
	if event is InputEventJoypadMotion or focused == null or not is_ancestor_of(focused):
		return
	# Native menu controls keep priority even if Interact moves to a menu key.
	var interact: bool = event.is_action_released(&"player_interact") and not (
			event.is_action(&"ui_accept") or event.is_action(&"ui_cancel")
			or event.is_action(&"ui_up") or event.is_action(&"ui_down")
			or event.is_action(&"ui_left") or event.is_action(&"ui_right"))
	if focused is HSlider:
		var row: VolumeRow = focused.get_parent()
		# Sliders already handle arrows and D-pad. Keep the game's movement keys too.
		var turn: int = int(event.is_action_pressed(&"player_right", true)) \
				- int(event.is_action_pressed(&"player_left", true))
		if turn != 0:
			focused.value += turn
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed(&"ui_accept") or interact:
			row.toggle_mute()
			get_viewport().set_input_as_handled()
			return
	var side := -1
	if event.is_action_pressed(&"player_up"):
		side = SIDE_TOP
	elif event.is_action_pressed(&"player_down"):
		side = SIDE_BOTTOM
	elif event.is_action_pressed(&"player_left"):
		side = SIDE_LEFT
	elif event.is_action_pressed(&"player_right"):
		side = SIDE_RIGHT
	if side >= 0:
		var next := focused.find_valid_focus_neighbor(side)
		if next:
			next.grab_focus()
		get_viewport().set_input_as_handled()
	elif focused is Button and interact:
		# On release, so the same press does not also act in the room that follows.
		get_viewport().set_input_as_handled()
		focused.pressed.emit()


func _show_list() -> void:
	_on_page = false
	_filling = true
	_clear()
	for index in entries.size():
		if index == entries.size() - 1:
			_add_button("Controls", _show_controls)
			_add_button("Sound", _show_sound)
			_add_button("Fullscreen", _toggle_fullscreen)
		_add_button(entries[index][0], entries[index][1])
	(get_child(0) as Button).grab_focus()
	_filling = false
	controls_page_changed.emit(false)


func _show_sound() -> void:
	_on_page = true
	_filling = true
	_clear()
	for kind: StringName in [&"Master", &"Music", &"Sound"]:
		var row: VolumeRow = VolumeRow.new(kind, GOLD, PARCHMENT)
		add_child(row)
		row.draw.connect(_draw_row_marks.bind(row))
		row.slider.focus_entered.connect(_on_focus)
		if kind == &"Master":
			row.slider.grab_focus()
	_add_button("Back", _show_list)
	var credit := Label.new()
	credit.text = CREDIT
	credit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	credit.add_theme_font_size_override(&"font_size", 13)
	credit.add_theme_color_override(&"font_color", Color(PARCHMENT, 0.5))
	add_child(credit)
	_filling = false


func _show_controls() -> void:
	_on_page = true
	_filling = true
	_clear()
	var page: ControlsPage = ControlsPage.new()
	page.back_requested.connect(_show_list)
	add_child(page)
	_filling = false
	controls_page_changed.emit(true)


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
	button.add_theme_font_size_override(&"font_size", 25)
	button.add_theme_color_override(&"font_color", Color(PARCHMENT, 0.65))
	for state in [&"font_focus_color", &"font_hover_color", &"font_pressed_color",
			&"font_hover_pressed_color"]:
		button.add_theme_color_override(state, Color("#fff4d6"))
	for state in [&"normal", &"hover", &"pressed", &"focus"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	button.draw.connect(_draw_marks.bind(button))
	if action.is_valid():
		button.pressed.connect(Sound.play.bind(&"ui_pick"))
		button.pressed.connect(action)
	button.focus_entered.connect(_on_focus)
	button.mouse_entered.connect(button.grab_focus)
	add_child(button)
	return button


func _on_focus() -> void:
	if not _filling:
		Sound.play(&"ui_move")


## A diamond and a fading line on each side of the chosen entry.
func _draw_marks(button: Button) -> void:
	if not button.has_focus():
		return
	var font := button.get_theme_font(&"font")
	var half := font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			button.get_theme_font_size(&"font_size")).x * 0.5
	_draw_wings(button, half)


func _draw_row_marks(row: VolumeRow) -> void:
	if row.slider.has_focus():
		_draw_wings(row, row.size.x * 0.5)


func _draw_wings(control: Control, half: float) -> void:
	var centre: Vector2 = control.size * 0.5
	for side in [-1.0, 1.0]:
		var at := centre + Vector2((half + 22.0) * side, 1.0)
		control.draw_colored_polygon(PackedVector2Array([
			at + Vector2(0.0, -6.0), at + Vector2(6.0, 0.0), at + Vector2(0.0, 6.0),
			at + Vector2(-6.0, 0.0),
		]), GOLD)
		control.draw_polyline_colors(PackedVector2Array([
			at + Vector2(10.0 * side, 0.0), at + Vector2(56.0 * side, 0.0),
		]), PackedColorArray([GOLD, Color(GOLD, 0.0)]), 2.0)
