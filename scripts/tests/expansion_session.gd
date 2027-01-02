extends CanvasLayer
## Lifetime is one F6 run. No production registrations or disk writes.
const R1 := &"expansion_r1"
const R2 := &"expansion_r2"
const CUT := &"expansion.mooring"
const OPEN := &"expansion.latch"
const LADDER := &"expansion.ladder"
const AUCTION := &"expansion.auction"
const PRESETS := ["R1   ·   Strand / new run", "R2   ·   First arrival",
	"R2   ·   From R3 / bridge", "R2   ·   Ferry / no Bell",
	"R2   ·   Ferry / with Bell", "R2   ·   From R6 / High"]
const SPAWNS := [Ids.SPAWN_CHECKPOINT, Ids.SPAWN_FROM_R1, Ids.SPAWN_FROM_R3,
	Ids.SPAWN_FROM_R4, Ids.SPAWN_FROM_R4, Ids.SPAWN_FROM_R6]
const GOLD := Color("#ffcc76")
const SEA := Color("#89e3d6")
var preset: int = -1
var room: TransitionRoom
var elapsed: float = 0
var visit: float = 0
var totals: Dictionary = {}
var visits: Dictionary = {}
var menu: ColorRect
var summary: Label
var hud: Label
var resume: Button
var restart: Button
var first: Button


func _ready() -> void:
	layer = 18
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not RoomTransitions.register_room(R1, "res://scenes/tests/expansion_r1.tscn") or not RoomTransitions.register_room(R2, "res://scenes/tests/expansion_r2.tscn"):
		push_error("Graybox room registration failed")
		return
	RoomTransitions.transition_completed.connect(_arrived)
	hud = _label(self, "", SEA, 17)
	hud.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	hud.offset_top = 10
	hud.add_theme_constant_override("outline_size", 6)
	menu = ColorRect.new()
	menu.color = Color("#0b1c29")
	add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	menu.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := VBoxContainer.new()
	center.add_child(box)
	box.add_theme_constant_override("separation", 8)
	_label(box, "LOWTIDE    /    ROUTE LAB     01", GOLD, 26)
	summary = _label(box, "", SEA, 16)
	resume = _button(box, "Resume", _close)
	restart = _button(box, "Restart preset", func() -> void: start(preset))
	for i: int in PRESETS.size():
		var button := _button(box, PRESETS[i], start.bind(i))
		if i == 0:
			first = button
	_label(box, "Return presets use CP1. R3, R4 and R6 stop at the boundary.", SEA, 15)
	_label(box, "A / D   Move     Right Shift   Jump     /   Slash     E   Use     R   Reset     Esc   Menu", Color.WHITE, 15)
	_show_menu()


func _label(parent: Node, title: String, tint: Color, size_px: int) -> Label:
	var label := Label.new()
	label.text = title
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", tint)
	label.add_theme_font_size_override("font_size", size_px)
	parent.add_child(label)
	return label


func _button(box: VBoxContainer, title: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size.y = 36
	button.pressed.connect(callback)
	box.add_child(button)
	return button


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		if preset < 0 or Respawn.is_respawning() or RoomTransitions.is_travelling() or ScreenFade.visible or DeathScreen.visible:
			return
		if menu.visible:
			_close()
		else:
			_show_menu()
	elif menu.visible and event.is_action_pressed(&"player_reset"):
		get_viewport().set_input_as_handled()


func _show_menu() -> void:
	get_tree().paused = true
	menu.show()
	resume.visible = preset >= 0
	restart.visible = resume.visible
	summary.text = "Select a start"
	if preset >= 0:
		summary.text = "Session    " + _time(elapsed)
		for id: StringName in totals:
			summary.text += "     %s   %s   (%d visits)" % [id, _time(totals[id]), visits[id]]
		print(summary.text)
		resume.grab_focus()
	else:
		first.grab_focus()


func _close() -> void:
	menu.hide()
	get_tree().paused = false


func start(index: int) -> void:
	if preset >= 0:
		_log_visit()
	preset = index
	room = null
	elapsed = 0
	totals.clear()
	visits.clear()
	_close()
	WorldState.new_game()
	WorldState.set_checkpoint(R2 if index >= 2 else R1, Ids.SPAWN_CHECKPOINT)
	if index >= 1:
		WorldState.set_flag(CUT)
		WorldState.set_flag(OPEN)
	if index >= 2:
		WorldState.set_flag(Ids.R2_HOIST_SOLVED)
		WorldState.set_flag(LADDER)
	if index >= 3:
		for flag: StringName in [Ids.R3_LEVER_RELEASED, AUCTION, Ids.R4_SWITCH_LOW, Ids.R4_SWITCH_HIGH, Ids.R4_TOLLKEEPER_DEFEATED]:
			WorldState.set_flag(flag)
		WorldState.gain_ability(Ids.LANTERN_DASH)
	if index >= 4:
		WorldState.gain_ability(Ids.DIVING_BELL)
	if not RoomTransitions.go_to(R1 if index == 0 else R2, SPAWNS[index]):
		push_error("Invalid graybox preset")


func _arrived(_id: StringName, _spawn: StringName, next: TransitionRoom) -> void:
	if is_instance_valid(room):
		_log_visit()
	room = next
	visit = 0
	visits[room.name] = visits.get(room.name, 0) + 1
	totals[room.name] = totals.get(room.name, 0.0)
	room.get_node("Player/Camera").snap()


func _log_visit() -> void:
	print("Graybox %s visit %d   %.2fs   total %.2fs" % [room.name, visits[room.name], visit, totals[room.name]])


func _time(seconds: float) -> String:
	return "%02d:%02d" % [floori(seconds / 60), int(seconds) % 60]


func _process(delta: float) -> void:
	if not is_instance_valid(room) or menu.visible or ScreenFade.visible or DeathScreen.visible:
		return
	if Respawn.is_respawning() or RoomTransitions.is_travelling() or room.player.is_down():
		return
	elapsed += delta
	visit += delta
	totals[room.name] += delta
	hud.text = "%s    /    %s   ·   %s    /    Room %s    /    Esc · Menu\n%s    ·    %s    ·    %s    ·    %s" % [
		_time(elapsed), room.name, room.call("screen_name"), _time(totals[room.name]),
		"High" if WorldState.tide == GameTypes.Tide.HIGH else "Low",
		"CP1" if WorldState.checkpoint_room == R2 else "Strand",
		"Bell" if WorldState.has_ability(Ids.DIVING_BELL) else "No Bell",
		"Dash" if WorldState.has_ability(Ids.LANTERN_DASH) else "No Dash"]


func _exit_tree() -> void:
	if is_instance_valid(room):
		_log_visit()
