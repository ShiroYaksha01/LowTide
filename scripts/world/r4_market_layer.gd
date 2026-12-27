@tool
extends "res://scripts/world/castle_depths.gd"
## R4: the drowned market hall, in pixel art (tools/make_room_art.py), two world units to a
## pixel. Nothing but the raised tide basin and the channel below looks like water you can
## enter. See docs/STORY.md.

const BACKDROP := preload("res://sprite/rooms/market.png")
const PLANKS := preload("res://sprite/rooms/plank.png")
const BODY := preload("res://sprite/rooms/market_body.png")
const CAP := preload("res://sprite/rooms/market_cap.png")
const PIER := preload("res://sprite/rooms/pier.png")
const WATER := preload("res://sprite/rooms/water.png")
const WOOD := Color("#2a1e22")
const TIMBER := Color("#ceA470")
const BRONZE := Color("#94703c")
## Floating place names the scenery now makes unnecessary. Prompts still appear up close.
## SW1/Status, SigilChest/Hint and FerryDoor/Sign are deliberately NOT here: they report state
## ("Need Low Tide" / "Ready" / "Activated", and which lock the ferry still wants), which
## R4-REQ-03 and R4-REQ-13 require on screen. The ferry uses distance checks rather than an
## Interactable, so its sign is the only prompt the player gets.
const SIGNS: Array[NodePath] = [^"Cashier", ^"Hatch", ^"Hall", ^"WheelSign", ^"Balcony",
		^"Door/Sign"]

## Its platforms carry the collision; this draws the stone and timber over them.
@export var geometry: Node2D


func _ready() -> void:
	super._ready()
	if Engine.is_editor_hint() or layer != Layer.ROOM:
		return
	for path in SIGNS:
		var sign_node := get_parent().get_node_or_null(path) as CanvasItem
		if sign_node != null:
			sign_node.hide()


func _light_spots() -> Array[Array]:
	var spots: Array[Array] = [[Vector2(2150.0, -20.0), 3.2, 0.6, Color("#ffc9a0")]]
	for lamp: Vector2 in [Vector2(150, 200), Vector2(560, 190), Vector2(1140, 0), Vector2(1610, 0),
			Vector2(1915, 130), Vector2(2330, 130)]:
		spots.append([lamp, 1.5, 0.75, WARM])
	return spots


func _draw_room() -> void:
	draw_texture_rect(BACKDROP, Rect2(0.0, -381.0, 2520.0, 786.0), false)
	_draw_water()
	_draw_supports()
	for child in geometry.get_children():
		if child is StaticBody2D and child.is_in_group(&"market_stairs"):
			if child.visible:
				_draw_stairs(child)
		elif child is StaticBody2D:
			var area := Rect2(child.position, child.block_size)
			if child.name == &"CashierGate":
				# The room script hides the gate when it opens.
				if child.visible:
					_draw_gate(area)
			elif child.name == &"LowerWalkway":
				_tile(PIER, Rect2(area.position, Vector2(area.size.x, 44.0)))
			elif child.is_in_group(&"market_planks"):
				_tile(PLANKS, area)
			else:
				_draw_stone(area, BODY, CAP)
	_draw_motes()


## The flooded channel under the pier, drifting slowly.
func _draw_water() -> void:
	var drift := floorf(fposmod(_time * 6.0, 64.0)) * PIXEL
	_tile(WATER, Rect2(-drift, 449.0, 2656.0, 200.0))


## Piles under the pier, posts under the booth and chains holding the galleries up.
func _draw_supports() -> void:
	for x in range(90, 2520, 196):
		_box(x, 449.0, 14.0, 46.0, WOOD)
		_box(x - 3.0, 493.0, 20.0, 4.0, Color("#68a4b8"))
	for x: float in [786.0, 1040.0]:
		_box(x - 4.0, 234.0, 8.0, 171.0, WOOD)
	for hang: Vector2 in [Vector2(1652, 34), Vector2(1960, 34), Vector2(2040, 100), Vector2(2460, 100)]:
		var y := -381.0
		while y < hang.y:
			_box(hang.x - 2.0, y, 4.0, 8.0, IRON)
			y += 12.0


func _draw_stairs(ramp: Node2D) -> void:
	var edge: PackedVector2Array = ramp.get_node("Slope").polygon
	var from: Vector2 = ramp.position + edge[0]
	var to: Vector2 = ramp.position + edge[1]
	draw_line(from + Vector2(0.0, 12.0), to + Vector2(0.0, 12.0), WOOD, 20.0)
	var count := ceili(absf(to.y - from.y) / 14.0)
	var width := (to.x - from.x) / count + 4.0
	for step in count:
		var at := from.lerp(to, float(step) / count)
		_box(snappedf(at.x, PIXEL), snappedf(at.y - 6.0, PIXEL), width, 6.0, TIMBER)


## The iron gate of the cashier's booth. It blocks the way, so it stays clearly visible.
func _draw_gate(area: Rect2) -> void:
	for bar in 3:
		_box(area.position.x + bar * 8.0, area.position.y, 4.0, area.size.y, Color("#8ea4bc"))
	for band in 4:
		_box(area.position.x - 2.0, area.position.y + 12.0 + band * 52.0, area.size.x + 4.0, 6.0, BRONZE)
