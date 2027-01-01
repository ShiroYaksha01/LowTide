extends TransitionRoom
## Isolated LT-072 fixture. Only a direct launch uses the entrance as a test respawn.

const TideControl = preload("res://scripts/tests/tide_test_controller.gd")
const Hint = preload("res://scripts/ui/input_hint.gd")
const EngineTrigger = preload("res://scripts/tests/r7_engine_trigger.gd")

var _health_was_visible: bool

@onready var controller: TideControl = $TideController
@onready var switches: Array[Interactable] = [$SwitchA, $SwitchB, $SwitchC]
@onready var anchor: Interactable = $Anchor
@onready var bell: Interactable = $Bell
@onready var engine: EngineTrigger = $Engine
@onready var _prompt: Hint = $Prompt/Text
@onready var _reach: Area2D = $Player/InteractionReach


func _enter_tree() -> void:
	_health_was_visible = Health.visible
	Health.hide()
	# Assign registry IDs before the switches restore their visuals in _ready().
	$SwitchA.flag_id = Ids.R7_SWITCH_A
	$SwitchB.flag_id = Ids.R7_SWITCH_B
	$SwitchC.flag_id = Ids.R7_SWITCH_C


func _exit_tree() -> void:
	Health.visible = _health_was_visible


func _ready() -> void:
	if arrival_spawn_id.is_empty():
		if not RoomTransitions.register_room(Ids.R7, scene_file_path):
			push_error("Cannot register R7 graybox")
			return
		WorldState.set_checkpoint(Ids.R7, Ids.SPAWN_FROM_R6)
	$TideBadge.bind_pool(controller.tide_pool)
	WorldLabel.apply($Anchor/Status)
	for station: Interactable in [switches[0], anchor, switches[1], bell, switches[2], engine]:
		var caption: Label = station.get_node("Status")
		caption.position.y = -153
		caption.add_theme_font_size_override(&"font_size", 16)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.physical_keycode == KEY_N and event.is_pressed() \
			and not event.is_echo() and not Respawn.is_respawning():
		# Restart the fixture with the same session reset as the title menu.
		WorldState.new_game()
		WorldState.set_checkpoint(Ids.R7, Ids.SPAWN_FROM_R6)
		if not RoomTransitions.go_to(Ids.R7, Ids.SPAWN_FROM_R6):
			push_error("Cannot restart R7 graybox")


func _physics_process(_delta: float) -> void:
	# Stations are spaced so only one can overlap the player's reach.
	for area: Area2D in _reach.get_overlapping_areas():
		if area is Interactable and area.can_interact() and player.is_on_floor():
			_prompt.prompt_text = "{interact} · " + area.prompt
			$Prompt.visible = true
			return
	$Prompt.visible = false


func _draw() -> void:
	draw_rect(Rect2(-1200, -700, 3600, 2100), Color("#0c1b26"))
	var steel: Color = Color("#345362")
	var trim: Color = Color("#71939b")
	draw_line(Vector2(40, 86), Vector2(1112, 86), steel, 2)
	for station: Interactable in [switches[0], anchor, switches[1], bell, switches[2], engine]:
		var x: float = station.position.x
		draw_rect(Rect2(x - 76, 182, 152, 218), Color("#132c39"))
		draw_line(Vector2(x - 76, 182), Vector2(x + 76, 182), steel, 4)
		draw_rect(Rect2(x - 14, 420, 28, 500), Color("#1d3743"))
		draw_line(Vector2(x - 14, 474), Vector2(x - 68, 420), steel, 8)
		draw_line(Vector2(x + 14, 474), Vector2(x + 68, 420), steel, 8)
	draw_rect(Rect2(0, 400, 1152, 24), steel)
	draw_rect(Rect2(0, 400, 1152, 4), trim)
	for x: int in range(12, 1152, 48):
		draw_circle(Vector2(x, 414), 3, Color("#172d38"))
