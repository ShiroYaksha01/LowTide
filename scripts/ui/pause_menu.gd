extends CanvasLayer
## Autoload "PauseMenu": Pause (default Esc or Start) pauses a room. Does nothing outside rooms.

const GameMenu := preload("res://scripts/ui/game_menu.gd")
const TITLE := "res://scenes/ui/title_menu.tscn"

var _screen: Control


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause"):
		if is_open():
			close()
		elif get_tree().current_scene is TransitionRoom and not Respawn.is_respawning() and not RoomTransitions.is_travelling() \
				and not DeathScreen.visible:
			open()
		else:
			return
		get_viewport().set_input_as_handled()
	elif is_open() and event.is_action_pressed(&"ui_cancel"):
		# Reached only from the main list: the Controls page takes it first.
		close()
		get_viewport().set_input_as_handled()


func is_open() -> bool:
	return _screen != null


func open() -> void:
	get_tree().paused = true
	Sound.play(&"ui_pick")
	_screen = Control.new()
	_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_screen)
	var shade := ColorRect.new()
	shade.color = Color(0.01, 0.03, 0.05, 0.82)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen.add_child(shade)
	var column := VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override(&"separation", 24)
	_screen.add_child(column)
	var heading := Label.new()
	heading.text = "P A U S E D"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override(&"font_size", 34)
	heading.add_theme_color_override(&"font_color", GameMenu.PARCHMENT)
	column.add_child(heading)
	var menu := GameMenu.new()
	menu.name = "Menu"
	menu.entries = [
		["Resume", close], ["Back to lamp", _back_to_lamp], ["Quit to title", _quit_to_title],
	]
	menu.controls_page_changed.connect(func(opened: bool) -> void:
		heading.visible = not opened
		shade.color.a = 0.98 if opened else 0.82)
	column.add_child(menu)


func close() -> void:
	_screen.queue_free()
	_screen = null
	Sound.play(&"ui_pick")
	get_tree().paused = false


func _back_to_lamp() -> void:
	close()
	Respawn.reset()


func _quit_to_title() -> void:
	close()
	ScreenFade.change_scene(TITLE)
