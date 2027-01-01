class_name AreaTitle
extends Label
## The name of the place, once, as you enter it -- and nothing else on the screen.
##
## This replaces the objective banner. A running objective tells the player what the
## designer wants next; a place name tells them where they are and leaves the next
## move to them. The Keeper's notes already carry everything a room needs to say, and
## they say it in the world rather than over it.

## Areas, not rooms. R1 and R2 are both the Shallows, so crossing between them is not
## an arrival anywhere new and the title stays quiet.
@export var area := ""

const INK := Color("#e8d9bb")
const RULE := Color("#8fb3b0")
const SIZE := 22
const RULE_WIDTH := 150.0
const RULE_HEIGHT := 1.0
const LIFT := 120.0
const FADE_IN := 0.9
const HOLD := 1.9
const FADE_OUT := 1.3

## Survives the room change that would otherwise re-announce the area you are already in.
## Reset by the title screen, so a new game titles the Shallows again.
static var _announced := ""


static func forget() -> void:
	_announced = ""


func _ready() -> void:
	add_theme_color_override(&"font_color", INK)
	add_theme_font_size_override(&"font_size", SIZE)
	add_theme_constant_override(&"outline_size", 0)
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text = area.to_upper()

	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 1.0
	anchor_bottom = 1.0
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_left = 0.0
	offset_right = 0.0
	offset_top = 0.0
	offset_bottom = -LIFT

	var rule := ColorRect.new()
	rule.name = "Rule"
	rule.color = RULE
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	rule.offset_left = -RULE_WIDTH * 0.5
	rule.offset_right = RULE_WIDTH * 0.5
	rule.offset_top = 6.0
	rule.offset_bottom = 6.0 + RULE_HEIGHT
	add_child(rule)

	if area.is_empty() or area == _announced:
		queue_free()
		return
	_announced = area
	Sound.play(&"arrive")
	_announce()


func _announce() -> void:
	modulate.a = 0.0
	var fade := create_tween()
	fade.tween_property(self, ^"modulate:a", 1.0, FADE_IN)
	fade.tween_interval(HOLD)
	fade.tween_property(self, ^"modulate:a", 0.0, FADE_OUT)
	fade.tween_callback(queue_free)
