extends Node
## Autoload "Juice": what makes a blow feel heavy. A split-second freeze, a camera shake and
## a burst of sparks.

const FREEZE_SCALE := 0.05
const SHAKE_FADE := 40.0

var _shake := 0.0
var _freeze_timer: Timer
var _previous_time_scale: float = 1.0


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


## strength 1 is an ordinary hit; a kill or a wound to the player is stronger.
func impact(at: Vector2, strength: float = 1.0, colour: Color = Color("#ffd594")) -> void:
	_shake = maxf(_shake, 5.0 * strength)
	_spark(at, strength, colour)
	_freeze(0.045 * strength)


func _freeze(seconds: float) -> void:
	if _freeze_timer.is_stopped():
		_previous_time_scale = Engine.time_scale
		Engine.time_scale = FREEZE_SCALE
	if seconds > _freeze_timer.time_left:
		_freeze_timer.start(seconds)


func _thaw() -> void:
	Engine.time_scale = _previous_time_scale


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


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_2d()
	if camera == null:
		_shake = 0.0
		return
	_shake = move_toward(_shake, 0.0, SHAKE_FADE * delta / maxf(Engine.time_scale, FREEZE_SCALE))
	camera.offset = Vector2(randf_range(-_shake, _shake), randf_range(-_shake, _shake))
