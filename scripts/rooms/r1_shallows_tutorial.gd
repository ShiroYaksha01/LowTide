extends "res://scripts/rooms/shallows_room.gd"

const DUMMY := preload("res://sprite/props/dummy.png")
const StoryIntro = preload("res://scripts/ui/story_intro.gd")
var _dummy_art: Sprite2D


func _ready() -> void:
	super._ready()
	$Switch/LampAnimation.animation_finished.connect(_on_lamp_animation_finished)
	$Switch/LampAnimation.animation_started.connect(_on_lamp_animation_started)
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
	_dummy_art = Sprite2D.new()
	_dummy_art.texture = DUMMY
	_dummy_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_dummy_art.scale = Vector2(2.0, 2.0)
	# It rocks on its foot.
	_dummy_art.offset = Vector2(0.0, -DUMMY.get_height() * 0.5)
	_dummy_art.position = Vector2(0.0, 32.0)
	$PracticeEnemy.add_child(_dummy_art)


func _wobble_dummy() -> void:
	var tween := create_tween()
	for angle in [0.28, -0.2, 0.12, -0.06, 0.0]:
		tween.tween_property(_dummy_art, "rotation", angle, 0.08)


func _on_lamp_animation_started(animation: StringName) -> void:
	if animation == &"lamp_on":
		Sound.play(&"door", $Door.global_position)
		create_tween().tween_property($Door, "open", 1.0,
				$Switch/LampAnimation.get_animation(animation).length)


func _on_target_hit(target: Area2D, _pogo: bool) -> void:
	if target == $PracticeEnemy:
		$PracticeEnemy.flash()
		Sound.play(&"hit", target.global_position)
		_wobble_dummy()


func _on_lamp_animation_finished(animation: StringName) -> void:
	if animation == &"lamp_on":
		RoomTransitions.travel_to(Ids.R2, Ids.SPAWN_FROM_R1)
