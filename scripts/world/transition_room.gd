class_name TransitionRoom
extends Node2D

const PlayerController = preload("res://scripts/player/player.gd")

@export var player: PlayerController
@export var spawns: Node2D

var arrival_spawn_id: StringName


func find_spawn(spawn_id: StringName) -> RoomSpawn:
	if spawns == null or not is_ancestor_of(spawns):
		return null
	for child in spawns.get_children():
		if child.name == spawn_id:
			return child as RoomSpawn
	return null
