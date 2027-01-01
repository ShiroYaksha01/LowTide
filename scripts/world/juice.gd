extends Node
## Autoload "Juice": what makes a blow feel heavy. A split-second freeze, a camera shake and
## a burst of sparks.

const FREEZE_SCALE := 0.05
const SHAKE_FADE := 40.0
const COLLECT_BURST: Texture2D = preload("res://pixelfx/exports/collect-burst.png")

## One-shot sheets from the Pixel Effects panel: columns, rows, frames, and the pixel that sits
## on the spot being struck. Drawn at the rooms' own pixel size.
const HIT_SPARK := {sheet = preload("res://pixelfx/exports/hit-spark.png"), columns = 4, rows = 4, frames = 16, pivot = Vector2(44, 44)}
const CRIT_HIT := {sheet = preload("res://pixelfx/exports/crit-hit.png"), columns = 5, rows = 6, frames = 28, pivot = Vector2(84, 82)}
const FLARE_BURST := {sheet = preload("res://pixelfx/exports/flare-burst.png"), columns = 5, rows = 5, frames = 22, pivot = Vector2(64, 64)}
const FX_FPS := 30.0
const FX_SCALE := 2.0
const DEFAULT_SPARK := Color("#ffd594")
const FX_MATERIAL := preload("res://resources/fx_unshaded.tres")

var _shake := 0.0
var _freeze_timer: Timer
## The speed the game goes back to after a blow.
var resume_speed: float = 1.0


func _ready() -> void:
	_freeze_timer = Timer.new()
	_freeze_timer.one_shot = true
	_freeze_timer.ignore_time_scale = true
	_freeze_timer.process_mode = Node.PROCESS_MODE_ALWAYS
	_freeze_timer.timeout.connect(_thaw)
	add_child(_freeze_timer)


## A camera shake alone.
func shake(pixels: float) -> void:
	_shake = maxf(_shake, pixels)


## Animate a visual copy so the actual pickup can grant its reward immediately.
func fly_pickup(item: Node2D, target: Node2D, tint: Color) -> Tween:
	var room: Node2D = target.get_parent() as Node2D
	var token: Node2D = item.duplicate() as Node2D
	room.add_child(token)
	token.z_index = 18
	token.show()
	var start: Vector2 = item.global_position
	var crown: Vector2 = start + Vector2(0, -106)
	token.global_position = start
	_pickup_flash(room, start, tint, 0.78)
	var flight: Tween = token.create_tween()
	flight.tween_property(token, ^"global_position", crown, 0.24).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	flight.tween_method(func(t: float) -> void:
		var angle: float = t * TAU
		token.global_position = crown + Vector2(27.0 * sin(angle), 10.0 * (cos(angle) - 1.0))
		token.rotation = 0.24 * sin(angle)
	, 0.0, 1.0, 0.48)
	flight.tween_method(func(t: float) -> void:
		token.global_position = crown.lerp(target.global_position + Vector2(0, -33), t)
		token.scale = Vector2.ONE * lerpf(1.0, 0.4, t)
	, 0.0, 1.0, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	flight.tween_callback(func() -> void:
		_pickup_flash(target, target.global_position + Vector2(0, -33), tint, 1.25)
		Sound.play(&"pickup")
		token.queue_free())
	return flight


func _pickup_flash(parent: Node2D, at: Vector2, tint: Color, size: float) -> void:
	var flash: Sprite2D = Sprite2D.new()
	flash.texture = COLLECT_BURST
	flash.hframes = 7
	flash.vframes = 6
	flash.offset.y = -9.0
	flash.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	flash.material = preload("res://resources/pickup_glow.tres")
	flash.modulate = tint
	flash.scale = Vector2.ONE * size
	flash.z_index = 22
	parent.add_child(flash)
	flash.global_position = at
	var animation: Tween = flash.create_tween()
	animation.tween_property(flash, ^"frame", 41, 1.35)
	animation.tween_callback(flash.queue_free)


## strength 1 is an ordinary hit; a kill or a wound to the player is stronger.
## facing is the way the blow travelled, so its sparks fly on past the target.
func impact(at: Vector2, strength: float = 1.0, colour: Color = DEFAULT_SPARK, facing: float = 1.0) -> void:
	_shake = maxf(_shake, 5.0 * strength)
	# The sheets are already gold; any other colour tints them.
	var tint := Color.WHITE if colour == DEFAULT_SPARK else colour
	play(CRIT_HIT if strength >= 2.0 else HIT_SPARK, at, facing, tint)
	_spark(at, strength, colour)
	_freeze(0.045 * strength)


## Plays one of the sheets above once, at a spot in the room.
func play(fx: Dictionary, at: Vector2, facing: float = 1.0, tint: Color = Color.WHITE) -> void:
	var room: Node = get_tree().current_scene
	if room == null:
		return
	var flash := Sprite2D.new()
	flash.texture = fx.sheet
	flash.hframes = fx.columns
	flash.vframes = fx.rows
	flash.centered = false
	flash.offset = -fx.pivot
	flash.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	flash.material = FX_MATERIAL
	flash.modulate = tint
	flash.scale = Vector2(FX_SCALE * (-1.0 if facing < 0.0 else 1.0), FX_SCALE)
	flash.position = at
	flash.z_index = 21
	room.add_child.call_deferred(flash)
	flash.ready.connect(func() -> void:
		var animation := flash.create_tween()
		animation.tween_property(flash, ^"frame", fx.frames - 1, fx.frames / FX_FPS)
		animation.tween_callback(flash.queue_free))


func is_frozen() -> bool:
	return not _freeze_timer.is_stopped()


func _freeze(seconds: float) -> void:
	if _freeze_timer.is_stopped():
		resume_speed = Engine.time_scale
		Engine.time_scale = FREEZE_SCALE
	if seconds > _freeze_timer.time_left:
		_freeze_timer.start(seconds)


func _thaw() -> void:
	Engine.time_scale = resume_speed


func _spark(at: Vector2, strength: float, colour: Color) -> void:
	var room: Node = get_tree().current_scene
	if room == null:
		return
	var burst := CPUParticles2D.new()
	burst.position = at
	burst.z_index = 20
	burst.one_shot = true
	burst.explosiveness = 1.0
	burst.amount = int(10 * strength)
	burst.lifetime = 0.3
	burst.spread = 180.0
	burst.gravity = Vector2(0.0, 500.0)
	burst.initial_velocity_min = 90.0
	burst.initial_velocity_max = 260.0 * strength
	burst.scale_amount_min = 2.0
	burst.scale_amount_max = 4.0
	burst.color = colour
	burst.finished.connect(burst.queue_free)
	room.add_child.call_deferred(burst)
	burst.set_deferred(&"emitting", true)


## Water thrown up by a body going in or coming out. strength 1 is a fall at full speed.
func splash(at: Vector2, strength: float) -> void:
	var room: Node = get_tree().current_scene
	if room == null:
		return
	for sheet: Array in [[Color("#bfeef0"), 1.0, 2.0], [Color("#5fa9b8"), 0.7, 4.0]]:
		var burst := CPUParticles2D.new()
		burst.position = at
		burst.z_index = 3
		burst.one_shot = true
		burst.explosiveness = 0.95
		burst.amount = int(lerpf(8.0, 26.0, strength))
		burst.lifetime = 0.55
		burst.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		burst.emission_rect_extents = Vector2(14.0, 1.0)
		burst.direction = Vector2.UP
		burst.spread = 34.0
		burst.gravity = Vector2(0.0, 900.0)
		burst.initial_velocity_min = 80.0 * sheet[1]
		burst.initial_velocity_max = lerpf(170.0, 420.0, strength) * sheet[1]
		burst.scale_amount_min = 2.0
		burst.scale_amount_max = sheet[2] + 2.0
		burst.color = sheet[0]
		burst.finished.connect(burst.queue_free)
		room.add_child.call_deferred(burst)
		burst.set_deferred(&"emitting", true)


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_2d()
	if camera == null:
		_shake = 0.0
		return
	_shake = move_toward(_shake, 0.0, SHAKE_FADE * delta / maxf(Engine.time_scale, FREEZE_SCALE))
	camera.offset = Vector2(randf_range(-_shake, _shake), randf_range(-_shake, _shake))
