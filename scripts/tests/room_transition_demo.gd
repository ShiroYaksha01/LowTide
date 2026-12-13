extends Node

const ROOM_A := "res://scenes/tests/room_transition_a.tscn"
const ROOM_B := "res://scenes/tests/room_transition_b.tscn"


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	RoomTransitions.register_room(Ids.R3, ROOM_A)
	RoomTransitions.register_room(Ids.R4, ROOM_B)
	RoomTransitions.go_to(Ids.R3, Ids.SPAWN_FROM_R2)
