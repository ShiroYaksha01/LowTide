extends Node

const Session = preload("res://scripts/tests/expansion_session.gd")


func _ready() -> void:
	# RoomTransitions replaces the current scene on every handoff.
	get_tree().root.add_child.call_deferred(Session.new())
