extends RefCounted
## The warm pool of light around a lamp that the player has lit.

const WARM := Color("#ffc46b")


static func make(at: Vector2, size: float) -> PointLight2D:
	var falloff := Gradient.new()
	falloff.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	var glow := GradientTexture2D.new()
	glow.gradient = falloff
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1.0, 0.5)
	var light := PointLight2D.new()
	light.texture = glow
	light.texture_scale = size
	light.color = WARM
	light.position = at
	light.height = 46.0
	return light


static func flicker(time: float) -> float:
	return 0.9 + 0.1 * sin(time * 8.0) * sin(time * 2.6)
