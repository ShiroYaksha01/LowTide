class_name TideBlocker
extends Area2D
## Refuses a tide change while the player overlaps this zone (LT-038).

@export var block_on_low := false
@export var block_on_high := true


func _ready() -> void:
	add_to_group(&"tide_blockers")


func can_change_tide(target: GameTypes.Tide) -> bool:
	var should_block := (target == GameTypes.Tide.HIGH and block_on_high) \
		or (target == GameTypes.Tide.LOW and block_on_low)
	if not should_block:
		return true
	return not has_overlapping_bodies()
