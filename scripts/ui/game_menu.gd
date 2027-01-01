extends VBoxContainer
## The button list shared by the title and pause menus, with its Controls and Sound pages.
## Works with the mouse, arrows and Enter, the movement keys and Interact, and a gamepad.

signal controls_page_changed(open: bool)

const HINT := preload("res://scripts/ui/input_hint.gd")

const GOLD := Color("#d8b878")
const PARCHMENT := Color("#e8d9ae")
const CONTROLS := [
	["Move", "{move}"], ["Jump", "{jump}"], ["Run (hold)", "{sprint}"], ["Attack", "{slash}"],
	["Lantern Flare (3 oil)", "{special}"], ["Grab", "{grab}"], ["Interact", "{interact}"],
	["Heal (hold)", "{player_heal}  /  B"], ["Dash (tap, won from a boss)", "{sprint}"],
	["Back to lamp", "{player_reset}"], ["Pause", "{pause}  /  Start"],
]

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
	var focused := get_viewport().gui_get_focus_owner() as Button
	if focused == null or not is_ancestor_of(focused):
		return
	var turn := int(event.is_action_pressed(&"player_right") or event.is_action_pressed(&"ui_right")) \
			- int(event.is_action_pressed(&"player_left") or event.is_action_pressed(&"ui_left"))
	if turn != 0 and focused.has_meta(&"volume"):
		_turn_volume(focused, turn)
		get_viewport().set_input_as_handled()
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


## Left and right turn a volume down and up. Pressing it steps up, and round to silence again.
func _show_sound() -> void:
	_on_page = true
	_filling = true
	_clear()
	for kind: StringName in [&"Music", &"Sound"]:
		var row := _add_button("", Callable())
		row.set_meta(&"volume", kind)
		row.pressed.connect(_turn_volume.bind(row, 1, true))
		_write_volume(row)
	_add_button("Back", _show_list)
	var credit := Label.new()
	credit.text = CREDIT
	credit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	credit.add_theme_font_size_override(&"font_size", 13)
	credit.add_theme_color_override(&"font_color", Color(PARCHMENT, 0.5))
	add_child(credit)
	(get_child(0) as Button).grab_focus()
	_filling = false


func _turn_volume(row: Button, by: int, around := false) -> void:
	var kind: StringName = row.get_meta(&"volume")
	var step: int = Sound.volume(kind) + by
	Sound.set_volume(kind, step % (Sound.STEPS + 1) if around else step)
	_write_volume(row)
	Sound.play(&"ui_move")


func _write_volume(row: Button) -> void:
	var kind: StringName = row.get_meta(&"volume")
	row.text = "%s   %d%%" % ["Music" if kind == &"Music" else "Effects", Sound.volume(kind) * 10]


func _show_controls() -> void:
	_on_page = true
	_filling = true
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
