class_name RoomExit
extends Area2D

@export var destination_room: StringName
@export var destination_spawn: StringName
@export var departure_enabled := true

var _arrival_player: CharacterBody2D


func _ready() -> void:
	set_physics_process(false)
	body_entered.connect(_on_body_entered)


func protect_arrival(player: CharacterBody2D) -> void:
	# Shape geometry is available even before monitoring reports its first overlap.
	if _overlaps_player_shapes(player):
		_arrival_player = player
		set_physics_process(true)


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(_arrival_player) or not _overlaps_player_shapes(_arrival_player):
		_arrival_player = null
		set_physics_process(false)


func _on_body_entered(body: Node2D) -> void:
	if Respawn.is_respawning():
		return
	if departure_enabled and body != _arrival_player and RoomTransitions.is_active_player(body):
		RoomTransitions.travel_to(destination_room, destination_spawn)


func _overlaps_player_shapes(player: CharacterBody2D) -> bool:
	for exit_owner in get_shape_owners():
		if is_shape_owner_disabled(exit_owner):
			continue
		var exit_transform := global_transform * shape_owner_get_transform(exit_owner)
		for player_owner in player.get_shape_owners():
			if player.is_shape_owner_disabled(player_owner):
				continue
			var player_transform := player.global_transform * player.shape_owner_get_transform(player_owner)
			for exit_index in shape_owner_get_shape_count(exit_owner):
				var exit_shape := shape_owner_get_shape(exit_owner, exit_index)
				for player_index in player.shape_owner_get_shape_count(player_owner):
					var player_shape := player.shape_owner_get_shape(player_owner, player_index)
					if exit_shape.collide(exit_transform, player_shape, player_transform):
						return true
	return false
