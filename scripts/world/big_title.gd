class_name BigTitle
extends Node2D
## Huge white words standing in the room itself: in front of its walls, behind whoever walks past.
## They cut in with no animation, hold, and fade out. They keep to the middle of the view and to one
## size on screen, but their feet stay on the given floor.

const RoomCamera := preload("res://scripts/world/room_camera.gd")
const CameraFrame := preload("res://scripts/world/camera_frame.gd")
const FONT: Font = preload("res://assets/fonts/HighSchoolUsaSans-52vx.ttf")
const UNSHADED := preload("res://resources/fx_unshaded.tres")
## Over the room's walls and doors, under its floors, props, creatures and the player.
const DEPTH := -1
const SIZE := 160
const SPACING := 10
const LINE_SIZE := 24
const LINE_GAP := 26.0
## Screen pixels between the letters and the floor, so the player's head and shoulders cross them.
const LIFT := 34.0
const HOLD := 3.2
const FADE := 1.4
## After the words are gone, a held shot takes this long to close in on the player again.
const SETTLE := 1.1

var words := ""
var line := ""
var floor_y := 0.0

var _shot: CameraFrame
var _wide := FontVariation.new()


static func stand(room: Node, title: String, small: String, on_floor: float) -> BigTitle:
	var big := BigTitle.new()
	big.name = "BigTitle"
	big.words = title
	big.line = small
	big.floor_y = on_floor
	room.add_child(big)
	return big


## Keeps this wide shot for as long as the words stand. If the view closed in while they were being
## read, they would slide with it. It only follows the player along the floor.
func hold(shot: CameraFrame) -> void:
	_shot = shot
	_shot.reparent(self)


func _physics_process(_delta: float) -> void:
	var room := get_tree().current_scene as TransitionRoom
	if _shot != null and room != null:
		_shot.focus.x = room.player.global_position.x


func _ready() -> void:
	z_index = DEPTH
	material = UNSHADED
	_wide.base_font = FONT
	_wide.spacing_glyph = SPACING
	# After the camera has moved for this frame.
	process_priority = 100
	_keep_in_view()
	var fade := create_tween()
	fade.tween_interval(HOLD)
	fade.tween_property(self, ^"modulate:a", 0.0, FADE)
	fade.tween_callback(_close_in)


## Eases the held shot down to the camera's own view, so nothing jumps when it lets go.
func _close_in() -> void:
	var camera := get_viewport().get_camera_2d() as RoomCamera
	if _shot == null or camera == null:
		queue_free()
		return
	var settle := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	settle.tween_property(_shot, ^"shot_zoom", camera.close_zoom, SETTLE)
	settle.tween_property(_shot, ^"focus:y", floor_y - camera.headroom, SETTLE)
	settle.chain().tween_callback(queue_free)


func _process(_delta: float) -> void:
	_keep_in_view()


func _keep_in_view() -> void:
	var to_room := get_viewport().canvas_transform.affine_inverse()
	var middle := get_viewport_rect().size.x * 0.5
	global_position = Vector2((to_room * Vector2(middle, 0.0)).x, floor_y)
	global_scale = to_room.get_scale()


func _draw() -> void:
	var width := _wide.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, SIZE).x - SPACING
	draw_string(_wide, Vector2(-width * 0.5, -LIFT), words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, SIZE, Color.WHITE)
	if line.is_empty():
		return
	var small := FONT.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, LINE_SIZE).x
	var top := -LIFT - _wide.get_ascent(SIZE) - LINE_GAP + SIZE * 0.2
	draw_string(FONT, Vector2(-small * 0.5, top), line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, LINE_SIZE, Color.WHITE)
