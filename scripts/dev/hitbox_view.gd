extends Node2D
## Draws the collision shapes of the current room for the dev menu. It works in exported builds, where the
## engine's own "Visible Collision Shapes" does not.

const SOLID := Color("#4fa8ff")
const PLAYER := Color("#7dff8a")
const DANGER := Color("#ff5548")
const USABLE := Color("#ffd35a")
const AREA := Color("#c98bff")
const INTERACTABLE_LAYER := 4


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	var room := get_tree().current_scene
	if room == null:
		return
	for node: Node in room.find_children("*", "CollisionShape2D", true, false):
		var holder := node as CollisionShape2D
		if holder.shape != null:
			draw_set_transform_matrix(holder.global_transform)
			holder.shape.draw(get_canvas_item(), Color(_colour(holder.get_parent()), 0.08 if holder.disabled else 0.35))
	for node: Node in room.find_children("*", "CollisionPolygon2D", true, false):
		var holder := node as CollisionPolygon2D
		if holder.polygon.size() > 2:
			var outline := holder.polygon.duplicate()
			outline.append(outline[0])
			draw_set_transform_matrix(holder.global_transform)
			draw_polyline(outline, Color(_colour(holder.get_parent()), 0.2 if holder.disabled else 0.9), 2.0)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _colour(body: Node) -> Color:
	if body is RespawnZone or body.is_in_group(&"enemies"):
		return DANGER
	if body is CharacterBody2D:
		return PLAYER
	if body is Area2D:
		return USABLE if (body as Area2D).collision_layer & INTERACTABLE_LAYER else AREA
	return SOLID
