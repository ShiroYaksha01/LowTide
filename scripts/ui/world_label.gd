class_name WorldLabel
extends RefCounted
## One card behind every label that belongs to a thing in the room: place names, door signs and
## the state readouts on lamps, switches and gates.
##
## R2 and R3 each carried their own copy of this style and used it on four labels between them,
## while the rest of the game wrote bare outlined text straight onto the brick. The card is now a
## single resource, and anything standing in the world reads from it, so the game has one voice
## for "this is a thing here" and another, the darker prompt card on the player, for "you can act
## on it".

const CARD := preload("res://scenes/ui/wayfinding_card.tres")


## Leaves the label's own colour alone: a switch still says open in green and shut in red, and the
## card is only what makes that colour readable over lamplight or a bright window.
static func apply(label: Control) -> void:
	label.add_theme_stylebox_override(&"normal", CARD)
	label.add_theme_constant_override(&"outline_size", 0)
