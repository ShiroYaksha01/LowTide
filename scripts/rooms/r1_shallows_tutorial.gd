extends "res://scripts/rooms/shallows_room.gd"

const QuayLayer = preload("res://scripts/world/r1_cellar_layer.gd")
const StoryIntro = preload("res://scripts/ui/story_intro.gd")
const KeeperNote = preload("res://scripts/ui/keeper_note.gd")
## A teaching sign is fully shown within NEAR pixels and gone beyond FAR.
const SIGN_NEAR := 260.0
const SIGN_FAR := 380.0

@onready var _signs: Array[RichTextLabel] = [$MoveSign, $JumpSign, $ExitSign, $ShaftSign, $KeeperNote]
@onready var _backdrop: QuayLayer = $RoomArt

var _dummy_art: QuayLayer


func _ready() -> void:
	super._ready()
	$Switch/LampAnimation.animation_finished.connect(_on_lamp_animation_finished)
	$Switch/LampAnimation.animation_started.connect(_on_lamp_animation_started)
	for sign_label in _signs:
		KeeperNote.make_plain(sign_label)
	_dress_dummy()
	# The door is what you use; the lamp post that stood in it stays out of sight.
	for part in [$Switch/Post, $Switch/Bulb, $Switch/DoorSwitchOutline]:
		part.hide()
	# Only when the game starts here: not on the way back from R2, not in tests.
	if get_tree().current_scene == self:
		var intro := StoryIntro.new()
		intro.player = player
		add_child(intro)


## Swaps the placeholder shapes for the drawn straw dummy. Its hitbox is unchanged.
func _dress_dummy() -> void:
	for part in [$PracticeEnemy/Shell, $PracticeEnemy/Face, $PracticeEnemy/Eyes]:
		part.hide()
	_dummy_art = QuayLayer.new()
	_dummy_art.layer = QuayLayer.Layer.DUMMY
	_dummy_art.position = Vector2(0.0, 32.0)
	$PracticeEnemy.add_child(_dummy_art)


func _wobble_dummy() -> void:
	var tween := create_tween()
	for angle in [0.28, -0.2, 0.12, -0.06, 0.0]:
		tween.tween_property(_dummy_art, "rotation", angle, 0.08)


func _process(_delta: float) -> void:
	for sign_label in _signs:
		var distance := player.global_position.distance_to(sign_label.get_rect().get_center())
		sign_label.modulate.a = 1.0 - smoothstep(SIGN_NEAR, SIGN_FAR, distance)


func _on_lamp_animation_started(animation: StringName) -> void:
	if animation == &"lamp_on":
		create_tween().tween_property($Door, "open", 1.0,
				$Switch/LampAnimation.get_animation(animation).length)


func _on_target_hit(target: Area2D, _pogo: bool) -> void:
	if target == $PracticeEnemy:
		$PracticeEnemy.flash()
		_wobble_dummy()


func _on_lamp_animation_finished(animation: StringName) -> void:
	if animation == &"lamp_on":
		RoomTransitions.go_to(Ids.R2, Ids.SPAWN_FROM_R1)
