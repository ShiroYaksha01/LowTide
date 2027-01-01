extends CanvasLayer
## Autoload "ScreenFade": the dark between one scene and the next. The screen closes, the scene changes
## behind it, and it opens again once the new one runs smoothly. A death has its own: DeathScreen.

const CLOSE_TIME := 0.4
const OPEN_TIME := 0.7
const INK := Color("#02060a")
## The first frames of a room are its slowest. None of them may show, but nobody waits for ever either.
const SETTLED_FRAME := 0.05
const SETTLED_FRAMES := 4
const SETTLE_LIMIT := 1.5

var _cover := ColorRect.new()
var _tween: Tween
var _changing := false
## Counts every order to close or open. A later one always wins over an earlier one still waiting.
var _turn := 0


func _ready() -> void:
	# Over the rooms and their displays, under the death screen.
	layer = 25
	_cover.color = INK
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_cover)
	hide()
	RoomTransitions.transition_completed.connect(_on_room_changed.unbind(3))
	RoomTransitions.transition_cancelled.connect(open.unbind(3))


func close(seconds := CLOSE_TIME) -> void:
	_turn += 1
	if not visible:
		_cover.modulate.a = 0.0
	show()
	await _fade_to(1.0, seconds)


func open() -> void:
	if not visible:
		return
	_turn += 1
	var turn := _turn
	_cover.modulate.a = 1.0
	if _tween != null:
		_tween.kill()
	var smooth := 0
	var waited := 0.0
	while smooth < SETTLED_FRAMES and waited < SETTLE_LIMIT:
		await get_tree().process_frame
		if turn != _turn:
			return
		var delta := get_process_delta_time()
		waited += delta
		smooth = smooth + 1 if delta < SETTLED_FRAME else 0
	await _fade_to(0.0, OPEN_TIME)
	if turn == _turn:
		hide()


## For scenes that are not rooms, or are entered from one that is not.
func change_scene(path: String) -> void:
	if _changing:
		return
	_changing = true
	await close()
	get_tree().change_scene_to_file(path)
	_changing = false
	open()


func _on_room_changed() -> void:
	if DeathScreen.is_closed():
		hide()
		return
	# Should anything change the room without a close, it still opens from the dark.
	show()
	open()


func _fade_to(alpha: float, seconds: float) -> void:
	if _tween != null:
		_tween.kill()
	var tween := create_tween()
	_tween = tween
	tween.tween_property(_cover, ^"modulate:a", alpha, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# Not its signal: a tween that is cut short never sends one, and whoever waits would wait for ever.
	while tween.is_valid():
		await get_tree().process_frame
