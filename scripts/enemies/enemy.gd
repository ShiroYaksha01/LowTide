extends Area2D
## Shared behaviour of the soot creatures (docs/COMBAT_DESIGN.md): slashes wear them down,
## touching one costs a flame, and they return when the room is loaded again.

const LampLight := preload("res://scripts/world/lamp_light.gd")
const FLASH_TIME := 0.25
## Wounds from one lantern flare. It costs three oil, so it hits harder than a slash.
const FLARE_WOUNDS := 2
const GLOW := Color("#ff9a52")
const RIM := Color("#8fd3e8")

signal defeated

var health: int = 1
## The ember in a creature lights the stone around it, so nothing waits unseen in the dark.
var ember_height := -20.0
var ember_size := 3.2
var ember: PointLight2D

var _flash_left := 0.0
var _clock := 0.0


func _init() -> void:
	add_to_group(&"enemies")


func _ready() -> void:
	# Layer "Hook targets" lets the existing slashes find it; mask is the player.
	collision_layer = 2
	collision_mask = 32
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ember = LampLight.make(Vector2(0.0, ember_height), ember_size)
	ember.color = GLOW
	add_child(ember)


func take_slash(attacker: Node2D) -> void:
	Health.add_oil()
	_wound(attacker, 1)


## The lantern flare burns through armour and pays no oil back.
func take_flare(flare: Node2D) -> void:
	_wound(flare, FLARE_WOUNDS)


func _wound(attacker: Node2D, wounds: int) -> void:
	health -= wounds
	_flash_left = FLASH_TIME
	_on_wounded(attacker)
	var struck := global_position + Vector2(0.0, -20.0)
	var away := signf(global_position.x - attacker.global_position.x)
	if health > 0:
		Sound.play(&"hit", struck)
		Juice.impact(struck, 1.0, Juice.DEFAULT_SPARK, away)
		return
	Sound.play(&"kill", struck)
	Juice.impact(struck, 2.0, Juice.DEFAULT_SPARK, away)
	collision_layer = 0
	collision_mask = 0
	defeated.emit()
	var tween := create_tween().set_parallel()
	tween.tween_property(self, "scale", Vector2(1.6, 0.2), 0.2)
	tween.tween_property(self, "modulate:a", 0.0, 0.2)
	tween.chain().tween_callback(queue_free)


func _physics_process(delta: float) -> void:
	_clock += delta
	# Overbright while wounded, so a hit that counted is obvious.
	self_modulate = Color(3.0, 3.0, 3.0) if _flash_left > 0.0 else Color.WHITE
	queue_redraw()
	if health <= 0:
		return
	_flash_left = maxf(_flash_left - delta, 0.0)
	_behave(delta)
	if not _hurts_on_touch():
		return
	for body in get_overlapping_bodies():
		if RoomTransitions.is_active_player(body):
			Health.damage(body as CharacterBody2D, global_position.x)


func _behave(_delta: float) -> void:
	push_error("%s must override _behave()" % name)


func _on_wounded(_attacker: Node2D) -> void:
	pass


func _hurts_on_touch() -> bool:
	return true


## The player in this room, or null while a room change is under way.
func _target() -> CharacterBody2D:
	var room := get_tree().current_scene as TransitionRoom
	return room.player if room != null else null


func _add_box(size: Vector2, center: Vector2) -> void:
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = size
	shape.shape = box
	shape.position = center
	add_child(shape)


## Draws one frame of a sprite sheet drawn facing right. anchor is the point of the frame,
## in art pixels, that sits on the node's position.
func _draw_sheet(sheet: Texture2D, frame: int, frames: int, anchor: Vector2, zoom: float,
		facing: float = 1.0, offset: Vector2 = Vector2.ZERO) -> void:
	var size := Vector2(sheet.get_width() / float(frames), sheet.get_height())
	draw_set_transform(offset, 0.0, Vector2(zoom * facing, zoom))
	draw_texture_rect_region(sheet, Rect2(-anchor, size), Rect2(Vector2(size.x * frame, 0.0), size))
	draw_set_transform(Vector2.ZERO)


## A soft ember light behind a creature, so it reads against the dark stone.
func _draw_glow(at: Vector2, radius: float, strength: float = 0.1) -> void:
	draw_circle(at, radius, Color(GLOW, strength))
	draw_circle(at, radius * 0.6, Color(GLOW, strength))
