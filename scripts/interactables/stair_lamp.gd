extends Interactable
## One of the Keeper's stair lamps (docs/STORY.md). Lighting it sets a session flag, so it
## stays lit across room changes and respawns.

const WARM := Color("#ffc46b")
const IRON := Color("#3c4d58")

@export var flag: StringName

var _time := 0.0
var _light: PointLight2D


func _ready() -> void:
	var falloff := Gradient.new()
	falloff.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	var glow := GradientTexture2D.new()
	glow.gradient = falloff
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1.0, 0.5)
	_light = PointLight2D.new()
	_light.texture = glow
	_light.texture_scale = 5.0
	_light.color = WARM
	_light.position = Vector2(0.0, -66.0)
	add_child(_light)
	WorldState.flag_changed.connect(_update_light.unbind(2))
	WorldState.state_reset.connect(_update_light)
	_update_light()


func is_lit() -> bool:
	return WorldState.has_flag(flag)


func can_interact() -> bool:
	return not is_lit()


func _on_interact() -> void:
	WorldState.set_flag(flag)


func _update_light() -> void:
	_light.enabled = is_lit()
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-12.0, -6.0, 24.0, 6.0), IRON)
	draw_rect(Rect2(-3.0, -54.0, 6.0, 48.0), IRON)
	var flicker := 0.85 + 0.15 * sin(_time * 8.0) * sin(_time * 2.6)
	if is_lit():
		for ring in 3:
			draw_circle(Vector2(0.0, -66.0), 40.0 - ring * 12.0, Color(WARM, 0.07 * flicker))
	else:
		# A faint breathing ring, so a dark lamp still catches the eye.
		var pulse := 0.5 + 0.5 * sin(_time * 2.4)
		draw_arc(Vector2(0.0, -66.0), 22.0 + pulse * 6.0, 0.0, TAU, 24, Color(WARM, 0.12 + 0.2 * pulse), 2.0)
	draw_rect(Rect2(-10.0, -76.0, 20.0, 22.0),
			Color(WARM, flicker) if is_lit() else Color("#1b2b33"))
	draw_rect(Rect2(-10.0, -76.0, 20.0, 22.0), IRON, false, 3.0)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-15.0, -76.0), Vector2(0.0, -88.0), Vector2(15.0, -76.0),
	]), IRON)
