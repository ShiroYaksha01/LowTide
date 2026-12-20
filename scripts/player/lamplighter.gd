extends AnimatedSprite2D

# Each expression occupies one copy of the body atlas with the same pose layout.
enum Face { OPEN, HALF, CLOSED, CURIOUS, GLANCE, HAPPY }

@onready var eyes: Sprite2D = $Eyes
@onready var body: CharacterBody2D = get_parent()
@onready var rest_scale := scale

var _rng := RandomNumberGenerator.new()
var _blink_in := 0.0
var _expression_in := 0.0
var _expression_left := 0.0
var _expression := Face.OPEN
var _breath := 0.0
var _lean := 0.0


func _ready() -> void:
	_blink_in = _rng.randf_range(1.6, 3.5)
	_expression_in = _rng.randf_range(3.0, 5.0)
	frame_changed.connect(_sync_eyes)
	animation_changed.connect(_sync_eyes)
	_sync_eyes()


func _process(delta: float) -> void:
	_blink_in -= delta
	if _blink_in <= 0.0:
		_blink_in = _rng.randf_range(2.4, 5.1)

	if animation == &"idle":
		_expression_in -= delta
		_expression_left = maxf(0.0, _expression_left - delta)
		if _expression_in <= 0.0 and _blink_in > 1.1:
			_expression = _rng.randi_range(Face.CURIOUS, Face.HAPPY) as Face
			_expression_left = _rng.randf_range(0.5, 0.9)
			_expression_in = _rng.randf_range(4.5, 8.0)
	else:
		_expression_left = 0.0
		_expression_in = maxf(_expression_in, 3.0)
	_sync_eyes()
	_update_pose(delta)


func _face() -> Face:
	if animation == &"hurt":
		return Face.CLOSED if frame < 2 else Face.HALF
	if animation == &"respawn":
		return Face.OPEN
	if _blink_in < 0.15:
		return Face.CLOSED if _blink_in > 0.035 and _blink_in < 0.115 else Face.HALF
	if animation == &"idle" and _expression_left > 0.0:
		return _expression
	return Face.OPEN


func _sync_eyes() -> void:
	var pose := sprite_frames.get_frame_texture(animation, frame) as AtlasTexture
	if pose == null:
		return
	var region := pose.region
	region.position.x += _face() * pose.atlas.get_width()
	eyes.region_rect = region
	eyes.flip_h = flip_h


func _update_pose(delta: float) -> void:
	# Pivot at the soles. Smooth changes of weight without delaying player input.
	var stretch := 0.0
	var lean := 0.0
	match animation:
		&"idle":
			_breath = fmod(_breath + delta * TAU / 2.04, TAU)
			stretch = sin(_breath) * 0.015
		&"run":
			lean = clampf(body.velocity.x / 400.0, -1.0, 1.0) * 0.085
			stretch = -0.023 * cos((frame + frame_progress) * PI / 2.0)
		&"jump", &"fall", &"pogo":
			stretch = minf(absf(body.velocity.y) / 520.0, 1.0) * 0.06
			lean = body.velocity.x * 0.0001
		&"land":
			stretch = -0.055 if frame == 0 else 0.012
		&"attack_side", &"hook_use":
			lean = (-1.0 if flip_h else 1.0) * 0.065
	_lean = lerpf(_lean, lean, 1.0 - exp(-18.0 * delta))
	skew = _lean
	scale = scale.lerp(rest_scale * Vector2(1.0 - stretch * 0.65, 1.0 + stretch), 1.0 - exp(-25.0 * delta))
