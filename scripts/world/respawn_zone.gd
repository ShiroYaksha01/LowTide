class_name RespawnZone
extends Area2D
## A hazard (spikes, deep water) or out-of-bounds strip. Touching it sends the active
## player back to the active checkpoint. Set collision_mask to the Player layer (32).

@export_enum("hazard", "out_of_bounds") var reason: String = "hazard"


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if RoomTransitions.is_active_player(body):
		Respawn.respawn(StringName(reason))
