extends CanvasLayer
## Autoload "DevMenu": the ` key (left of 1) opens a side panel to watch and bend the game while it runs.
## It does nothing until it is opened. Set ENABLED to false for a build players should not have it in.
## Notes: docs/DEV_MENU.md.

const ENABLED := true

const Rooms := preload("res://scripts/rooms/shallows_room.gd")
const RoomCamera := preload("res://scripts/world/room_camera.gd")
const Tollkeeper := preload("res://scripts/enemies/tollkeeper.gd")
const HitboxView := preload("res://scripts/dev/hitbox_view.gd")

const WIDTH := 372.0
const REFRESH := 0.1
const LOG_LINES := 200
## A frame longer than this is felt as a stutter.
const SLOW_FRAME := 0.05
const WORST_WINDOW := 2.0
const SPEEDS: Array[float] = [0.1, 0.25, 0.5, 1.0, 2.0, 4.0]
const FLY_SPEED := 700.0
const FLY_FAST := 1700.0
const WIDE_ZOOM := 0.5
## Where each room is entered when it is picked from the list.
const ROOMS: Dictionary[StringName, Array] = {
	Ids.R1: [Rooms.R1_SCENE, Ids.SPAWN_CHECKPOINT], Ids.R2: [Rooms.R2_SCENE, Ids.SPAWN_CHECKPOINT],
	Ids.R3: [Rooms.R3_SCENE, Ids.SPAWN_FROM_R2], Ids.R4: [Rooms.R4_SCENE, Ids.SPAWN_FROM_R3],
	Ids.R5: [Rooms.R5_SCENE, Ids.SPAWN_CHECKPOINT],
}
const DOOR_FLAGS: Array[StringName] = [
	Ids.R1_LAMP_STAIR, Ids.R1_LAMP_LEDGE, Ids.R1_LAMP_CELLS, Ids.R2_HOIST_SOLVED, Ids.R3_LEVER_RELEASED,
	Ids.R4_SWITCH_LOW, Ids.R4_SWITCH_HIGH,
]
## Heard all the time, so they would bury everything else.
const QUIET_CUES: Array[StringName] = [&"step", &"heart", &"skitter", &"ui_move"]
const GOLD := Color("#ffd595")
const TEXT := Color("#dfe7ea")

var flying := false
var endless_oil := false
var wide := false

var _panel := PanelContainer.new()
var _hud := PanelContainer.new()
var _stats := Label.new()
var _hud_stats := Label.new()
var _log_text := Label.new()
var _spawn_row: HFlowContainer
var _flag_boxes: Dictionary[StringName, CheckBox] = {}
var _speed_buttons: Dictionary[float, Button] = {}
var _freeze: CheckBox
var _hitboxes := CanvasLayer.new()
var _log: PackedStringArray = []
var _sounds: PackedStringArray = []
var _refresh_left := 0.0
var _last_tick := 0
var _frames: Array[Vector2] = []
var _slow_frames := 0
var _listed_room := 0
var _flames := 0
var _flyer: CharacterBody2D
var _flyer_layer := 0
var _wide_camera: RoomCamera
var _close_zoom := 0.0


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not ENABLED:
		set_process(false)
		set_process_input(false)
		return
	_build()
	_last_tick = Time.get_ticks_usec()
	_flames = Health.flames
	WorldState.tide_changed.connect(func(tide: GameTypes.Tide) -> void: note("tide %s" % _tide_name(tide)))
	WorldState.flag_changed.connect(_on_flag_changed)
	WorldState.ability_gained.connect(func(ability: StringName) -> void: note("ability gained: %s" % ability))
	WorldState.checkpoint_changed.connect(func(room: StringName, _spawn: StringName) -> void: note("checkpoint: %s" % room))
	WorldState.state_reset.connect(_on_new_game)
	RoomTransitions.transition_completed.connect(func(room: StringName, spawn: StringName, _scene: TransitionRoom) -> void:
		note("entered %s at %s" % [room, spawn]))
	RoomTransitions.transition_cancelled.connect(func(room: StringName, spawn: StringName, reason: String) -> void:
		note("FAILED to enter %s at %s: %s" % [room, spawn, reason]))
	Respawn.respawned.connect(func(reason: StringName, room: StringName, _spawn: StringName) -> void:
		note("back at the lamp in %s (%s)" % [room, reason]))
	Sound.played.connect(_on_sound)


func is_open() -> bool:
	return _panel.visible


## Adds a line to the log, with the time the game has run.
func note(line: String) -> void:
	_log.append("%7.1f  %s" % [Time.get_ticks_msec() / 1000.0, line])
	if _log.size() > LOG_LINES:
		_log.remove_at(0)
	if _log_text.is_visible_in_tree():
		_write_log()


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and (key.physical_keycode == KEY_QUOTELEFT or key.keycode == KEY_QUOTELEFT):
		if key.pressed and not key.echo:
			_panel.visible = not _panel.visible
			_refresh()
		# Both halves of the press, or letting go would also wake the opening story.
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	var player := _player()
	if is_open() and click != null and click.button_index == MOUSE_BUTTON_RIGHT and player != null:
		if click.pressed:
			player.global_position = player.get_global_mouse_position()
			player.velocity = Vector2.ZERO
			note("moved to %s" % player.global_position.round())
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	_time_frame()
	if Health.flames != _flames:
		note("flames %d to %d" % [_flames, Health.flames])
		_flames = Health.flames
	if endless_oil and Health.oil < Health.MAX_OIL:
		Health.add_oil()
	_keep_wide()
	_refresh_left -= _frames[-1].y
	if _refresh_left <= 0.0 and (_panel.visible or _hud.visible):
		_refresh()


func _physics_process(delta: float) -> void:
	var player := _player()
	if flying and player != _flyer and player != null:
		_take_off(player)
	if not flying or player == null or get_tree().paused:
		return
	var way := Input.get_vector(&"player_left", &"player_right", &"player_up", &"player_down")
	if Input.is_action_pressed(&"player_jump"):
		way.y = -1.0
	var speed := FLY_FAST if Input.is_action_pressed(&"player_sprint") else FLY_SPEED
	player.global_position += way * speed * delta / Engine.time_scale


# ---------------------------------------------------------------- watching

## Measured on the wall clock: the engine's own delta is capped and slowed.
func _time_frame() -> void:
	var now := Time.get_ticks_usec()
	var seconds := (now - _last_tick) / 1000000.0
	_last_tick = now
	_frames.append(Vector2(now / 1000000.0, seconds))
	while _frames[0].x < now / 1000000.0 - WORST_WINDOW:
		_frames.remove_at(0)
	if seconds > SLOW_FRAME:
		_slow_frames += 1
		note("slow frame: %d ms" % roundi(seconds * 1000.0))


func _refresh() -> void:
	_refresh_left = REFRESH
	_stats.text = stats()
	_hud_stats.text = _stats.text
	_freeze.set_pressed_no_signal(get_tree().paused)
	for speed: float in _speed_buttons:
		_speed_buttons[speed].set_pressed_no_signal(is_equal_approx(speed, _speed()))
	var scene := get_tree().current_scene
	if scene != null and scene.get_instance_id() != _listed_room:
		_listed_room = scene.get_instance_id()
		_list_spawns()


func stats() -> String:
	var worst := 0.0
	for frame: Vector2 in _frames:
		worst = maxf(worst, frame.y)
	var lines: PackedStringArray = [
		"%d fps   worst frame %d ms   slow frames %d" % [Engine.get_frames_per_second(), roundi(worst * 1000.0), _slow_frames],
		"%d nodes   %d draw calls" % [Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
				Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)],
		"room %s   tide %s   lamp %s" % [_room_id() if _player() != null else &"none", _tide_name(WorldState.tide),
				WorldState.checkpoint_room],
		"flames %d/%d   oil %d/%d" % [Health.flames, Health.MAX_FLAMES, Health.oil, Health.MAX_OIL],
	]
	var player := _player()
	if player != null:
		lines.append("at %d, %d   speed %d, %d" % [player.global_position.x, player.global_position.y, player.velocity.x, player.velocity.y])
		lines.append("%s   %s   water %d" % [player.sprite.animation, "on floor" if player.is_on_floor() else "in the air", player.get_water_depth()])
		lines.append(_enemy_line(player))
	lines.append("music %s   air %s" % [Sound.music_track(), Sound.ambience_track()])
	lines.append("sounds %s" % ", ".join(_sounds))
	return "\n".join(lines)


func _enemy_line(player: CharacterBody2D) -> String:
	var nearest: Node2D = null
	var enemies := get_tree().get_nodes_in_group(&"enemies")
	for node: Node in enemies:
		var enemy := node as Node2D
		if enemy == null:
			continue
		if nearest == null or _gap(enemy, player) < _gap(nearest, player):
			nearest = enemy
	if nearest == null:
		return "no enemies"
	var line := "%d enemies   nearest %s, %d px, health %d" % [enemies.size(), nearest.name, _gap(nearest, player), nearest.get(&"health")]
	if nearest is Tollkeeper:
		line += ", %s" % Tollkeeper.State.find_key(nearest.state)
	return line


func _gap(enemy: Node2D, player: Node2D) -> float:
	return enemy.global_position.distance_to(player.global_position)


func _on_sound(cue: StringName) -> void:
	_sounds.append(cue)
	if _sounds.size() > 4:
		_sounds.remove_at(0)
	if not cue in QUIET_CUES:
		note("sound %s" % cue)


func _on_flag_changed(flag: StringName, value: bool) -> void:
	note("flag %s %s" % [flag, "on" if value else "off"])
	if _flag_boxes.has(flag):
		_flag_boxes[flag].set_pressed_no_signal(value)


func _on_new_game() -> void:
	note("new game")
	for flag: StringName in _flag_boxes:
		_flag_boxes[flag].set_pressed_no_signal(WorldState.has_flag(flag))


func _write_log() -> void:
	# Newest first, so it never has to be scrolled.
	var lines := _log.duplicate()
	lines.reverse()
	_log_text.text = "\n".join(lines)


## Everything needed to understand a problem, as text to paste into a chat or an issue.
func report() -> String:
	var flags: PackedStringArray = []
	for flag: StringName in _flag_boxes:
		if WorldState.has_flag(flag):
			flags.append(flag)
	var abilities: PackedStringArray = []
	for ability: StringName in [Ids.DIVING_BELL, Ids.LANTERN_DASH]:
		if WorldState.has_ability(ability):
			abilities.append(ability)
	return "LOW TIDE REPORT   %s, Godot %s, %s\n\n%s\n\nflags: %s\nabilities: %s\n\nlog\n%s\n" % [
		Time.get_datetime_string_from_system(), Engine.get_version_info().string, OS.get_name(),
		stats(), ", ".join(flags), ", ".join(abilities), "\n".join(_log)]


func _copy_report() -> void:
	DisplayServer.clipboard_set(report())
	print(report())
	note("report copied, and printed to the console")


# ---------------------------------------------------------------- bending

## Works from the title too, and leaves the pause menu on the way.
func go(room: StringName, spawn: StringName) -> void:
	if Respawn.is_respawning() or RoomTransitions.is_travelling():
		note("busy changing rooms, try again")
		return
	if PauseMenu.is_open():
		PauseMenu.close()
	get_tree().paused = false
	for id: StringName in ROOMS:
		RoomTransitions.register_room(id, ROOMS[id][0])
	if _player() != null:
		RoomTransitions.travel_to(room, spawn)
		return
	await ScreenFade.close()
	if not RoomTransitions.go_to(room, spawn):
		ScreenFade.open()


func _reload() -> void:
	var room := get_tree().current_scene as TransitionRoom
	if room != null:
		var id: StringName = _room_id()
		if ROOMS.has(id):
			go(id, ROOMS[id][1] if room.arrival_spawn_id.is_empty() else room.arrival_spawn_id)


func _new_game() -> void:
	WorldState.new_game()
	go(Ids.R1, Ids.SPAWN_CHECKPOINT)


func set_flying(on: bool) -> void:
	flying = on
	if not on and is_instance_valid(_flyer):
		_flyer.collision_layer = _flyer_layer
		_flyer.velocity = Vector2.ZERO
		_flyer.set_physics_process(true)
	_flyer = null


## Off every layer, so walls, enemies, doors and pits all let the player by.
func _take_off(player: CharacterBody2D) -> void:
	_flyer = player
	_flyer_layer = player.collision_layer
	player.collision_layer = 0
	player.velocity = Vector2.ZERO
	player.set_physics_process(false)


func _keep_wide() -> void:
	var camera := get_viewport().get_camera_2d() as RoomCamera
	if wide and camera != null and camera != _wide_camera:
		_wide_camera = camera
		_close_zoom = camera.close_zoom
		camera.close_zoom = WIDE_ZOOM
	elif not wide and _wide_camera != null:
		if is_instance_valid(_wide_camera):
			_wide_camera.close_zoom = _close_zoom
		_wide_camera = null


## A blow stops time for a moment and then puts back what it found, so that has to be told as well.
func _set_speed(speed: float) -> void:
	if Juice.is_frozen():
		Juice.resume_speed = speed
	else:
		Engine.time_scale = speed
	_refresh()


func _speed() -> float:
	return Juice.resume_speed if Juice.is_frozen() else Engine.time_scale


func _turn_tide() -> void:
	var room := get_tree().current_scene
	if room == null:
		return
	for node: Node in room.find_children("*", "", true, false):
		if node.has_method(&"request_toggle"):
			if not node.call(&"request_toggle"):
				note("the room refused to turn the tide")
			return
	WorldState.tide = GameTypes.Tide.HIGH if WorldState.tide == GameTypes.Tide.LOW else GameTypes.Tide.LOW


func _fill() -> void:
	Health.refill()
	while Health.oil < Health.MAX_OIL:
		Health.add_oil()


func _kill_all() -> void:
	var player := _player()
	if player == null:
		return
	for enemy: Node in get_tree().get_nodes_in_group(&"enemies"):
		if enemy is Tollkeeper:
			if enemy.state not in [Tollkeeper.State.SLEEP, Tollkeeper.State.INTRO, Tollkeeper.State.DYING]:
				enemy.health = 0
				enemy.call(&"_die")
		elif enemy.get(&"health") > 0:
			if enemy.has_method(&"_wound"):
				enemy.call(&"_wound", player, enemy.get(&"health"))
			elif enemy.has_method(&"take_damage"):
				enemy.call(&"take_damage", enemy.get(&"health"), player.global_position)


## One chip short of the second phase, so the next hit starts it.
func _wear_boss_down() -> void:
	for enemy: Node in get_tree().get_nodes_in_group(&"enemies"):
		if enemy is Tollkeeper:
			enemy.health = mini(enemy.health, floori(Tollkeeper.MAX_HEALTH * 0.5) + 1)
			note("the Tollkeeper has %d health" % enemy.health)
			return
	note("there is no Tollkeeper here")


func _open_doors() -> void:
	for flag: StringName in DOOR_FLAGS:
		WorldState.set_flag(flag)
	note("use Reload room to rebuild its props")


func _player() -> TransitionRoom.PlayerController:
	var room := get_tree().current_scene as TransitionRoom
	return room.player if room != null and is_instance_valid(room.player) and room.player.is_inside_tree() else null


func _room_id() -> StringName:
	var scene := get_tree().current_scene
	for id: StringName in ROOMS:
		if scene != null and scene.scene_file_path == ROOMS[id][0]:
			return id
	return &"test"


func _tide_name(tide: GameTypes.Tide) -> String:
	return "high" if tide == GameTypes.Tide.HIGH else "low"


# ---------------------------------------------------------------- the panel

func _build() -> void:
	var look := Theme.new()
	look.default_font = ThemeDB.fallback_font
	look.default_font_size = 13
	look.set_color(&"font_color", &"Label", TEXT)
	look.set_color(&"checkbox_unchecked_color", &"CheckBox", Color("#9fb4be"))
	look.set_color(&"checkbox_checked_color", &"CheckBox", GOLD)
	for kind: StringName in [&"Button", &"CheckBox"]:
		look.set_color(&"font_pressed_color", kind, GOLD)
		look.set_color(&"font_hover_pressed_color", kind, GOLD)
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed"]:
		var face := StyleBoxFlat.new()
		face.bg_color = Color("#2c4450") if state != &"normal" else Color("#1b2c35")
		face.set_corner_radius_all(3)
		face.content_margin_left = 8.0
		face.content_margin_right = 8.0
		face.content_margin_top = 3.0
		face.content_margin_bottom = 3.0
		look.set_stylebox(state, &"Button", face)
	for panel: PanelContainer in [_hud, _panel]:
		var back := StyleBoxFlat.new()
		back.bg_color = Color(0.02, 0.05, 0.07, 0.86)
		back.set_content_margin_all(10.0)
		panel.add_theme_stylebox_override(&"panel", back)
		panel.theme = look
		panel.hide()
		add_child(panel)
	_hud.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_hud.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(_hud_stats)

	_panel.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	_panel.offset_left = -WIDTH
	var column := VBoxContainer.new()
	_panel.add_child(column)
	_heading(column, "DEV MENU   ` closes   right-click moves the player")
	_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stats.custom_minimum_size.y = 190.0
	column.add_child(_stats)
	var tabs := TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.get_tab_bar().focus_mode = Control.FOCUS_NONE
	column.add_child(tabs)
	_build_play(_tab(tabs, "Play"))
	_build_rooms(_tab(tabs, "Rooms"))
	_build_flags(_tab(tabs, "Flags"))
	_build_log(_tab(tabs, "Log"))

	_hitboxes.layer = 5
	_hitboxes.follow_viewport_enabled = true
	_hitboxes.hide()
	_hitboxes.add_child(HitboxView.new())
	add_child(_hitboxes)


func _build_play(box: VBoxContainer) -> void:
	_toggle(box, "No damage (pits still kill)", func(on: bool) -> void: Health.invincible = on)
	_toggle(box, "Endless oil", func(on: bool) -> void: endless_oil = on)
	_toggle(box, "Fly through walls (run goes faster)", set_flying)
	_toggle(box, "Show hitboxes", func(on: bool) -> void: _hitboxes.visible = on)
	_toggle(box, "Wide camera", func(on: bool) -> void: wide = on)
	_toggle(box, "Keep the numbers up when this is closed", func(on: bool) -> void: _hud.visible = on)
	_freeze = _toggle(box, "Freeze the game", func(on: bool) -> void: get_tree().paused = on or PauseMenu.is_open())
	_heading(box, "Speed")
	var speeds := _row(box)
	for speed: float in SPEEDS:
		var button := _button(speeds, "%sx" % speed, _set_speed.bind(speed))
		button.toggle_mode = true
		_speed_buttons[speed] = button
	_heading(box, "Now")
	var now := _row(box)
	_button(now, "Fill flames and oil", _fill)
	_button(now, "Turn the tide", _turn_tide)
	_button(now, "Kill enemies", _kill_all)
	_button(now, "Boss to phase 2", _wear_boss_down)
	_button(now, "Give Diving Bell", WorldState.gain_ability.bind(Ids.DIVING_BELL))
	_button(now, "Give Dash", WorldState.gain_ability.bind(Ids.LANTERN_DASH))


func _build_rooms(box: VBoxContainer) -> void:
	_heading(box, "Go to")
	var rooms := _row(box)
	for id: StringName in ROOMS:
		_button(rooms, String(id).to_upper(), go.bind(id, ROOMS[id][1]))
	_button(rooms, "Boss", go.bind(Ids.R4, Ids.SPAWN_ARENA))
	_heading(box, "Places in this room")
	_spawn_row = _row(box)
	_heading(box, "Start over")
	var again := _row(box)
	_button(again, "Reload room", _reload)
	_button(again, "Back to lamp", func() -> void:
		if _player() != null and not get_tree().paused:
			Respawn.reset())
	_button(again, "New game", _new_game)


func _list_spawns() -> void:
	for child: Node in _spawn_row.get_children():
		child.queue_free()
	var room := get_tree().current_scene as TransitionRoom
	if room == null or room.spawns == null:
		return
	for spawn: Node in room.spawns.get_children():
		_button(_spawn_row, spawn.name, func() -> void:
			if is_instance_valid(room) and room.player != null:
				room.player.global_position = (spawn as Node2D).global_position
				room.player.velocity = Vector2.ZERO)


func _build_flags(box: VBoxContainer) -> void:
	_button(_row(box), "Open every door", _open_doors)
	_heading(box, "Some props only notice after Reload room")
	var ids := (Ids as Script).get_script_constant_map()
	for id: String in ids:
		# Flags are the only IDs written with dots.
		var flag: StringName = ids[id]
		if String(flag).contains("."):
			_flag_boxes[flag] = _toggle(box, flag, func(on: bool) -> void: WorldState.set_flag(flag, on))


func _build_log(box: VBoxContainer) -> void:
	var tools := _row(box)
	_button(tools, "Copy report", _copy_report)
	_button(tools, "Clear", func() -> void:
		_log.clear()
		_slow_frames = 0
		_write_log())
	_log_text.visibility_changed.connect(_write_log)
	_log_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_log_text)


func _tab(tabs: TabContainer, title: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = title
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)
	return box


func _heading(box: Container, text: String) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override(&"font_color", GOLD)
	box.add_child(label)


func _row(box: Container) -> HFlowContainer:
	var row := HFlowContainer.new()
	box.add_child(row)
	return row


## Nothing here takes the focus: the keys go on moving the player while the panel is open.
func _button(box: Container, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	box.add_child(button)
	return button


func _toggle(box: Container, text: String, action: Callable) -> CheckBox:
	var check := CheckBox.new()
	check.text = text
	check.focus_mode = Control.FOCUS_NONE
	check.toggled.connect(action)
	box.add_child(check)
	return check
