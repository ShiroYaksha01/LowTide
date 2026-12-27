extends CanvasLayer
## The opening lines from docs/STORY.md, shown once when the game starts in R1.

const PlayerController = preload("res://scripts/player/player.gd")
const HINT := preload("res://scripts/ui/input_hint.gd")

var player: PlayerController


func _ready() -> void:
	layer = 10
	player.set_transition_locked(true)
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.04, 0.06)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var column := VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override(&"separation", 18)
	add_child(column)
	for line in [
		"The great lamp has gone out. The sea is coming in.",
		"Your master went down to the engine and never came back.",
		"Climb. Relight the lamp.",
	]:
		var label := Label.new()
		label.text = line
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_font_size_override(&"font_size", 26)
		label.add_theme_color_override(&"font_color", Color("#e8d9ae"))
		column.add_child(label)
	var hint: RichTextLabel = HINT.new()
	hint.prompt_text = "{interact} Wake up"
	hint.fit_content = true
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(hint)


func _unhandled_input(event: InputEvent) -> void:
	# On release, so the same press does not also act in the room.
	if event.is_action_released(&"player_interact") or event.is_action_released(&"player_jump"):
		player.set_transition_locked(false)
		queue_free()
