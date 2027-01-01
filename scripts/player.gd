extends CharacterBody2D

const SPEED := 210.0
const JUMP_VELOCITY := -390.0
const GRAVITY := 980.0
var facing := 1
var walk_clock := 0.0

func _physics_process(delta: float) -> void:
    if not is_on_floor():
        velocity.y += GRAVITY * delta
    else:
        if velocity.y > 0.0:
            velocity.y = 0.0

    var direction := Input.get_axis("move_left", "move_right")
    if direction != 0.0:
        facing = int(sign(direction))
        velocity.x = direction * SPEED
        walk_clock += delta * 11.0
    else:
        velocity.x = move_toward(velocity.x, 0.0, SPEED * 8.0 * delta)
        walk_clock = 0.0

    if Input.is_action_just_pressed("jump") and is_on_floor():
        velocity.y = JUMP_VELOCITY

    move_and_slide()
    queue_redraw()

func _draw() -> void:
    # Small, deliberately chunky pixel-art castaway.
    var bob := 1.0 if is_on_floor() and absf(velocity.x) > 8.0 and int(walk_clock) % 2 == 0 else 0.0
    draw_rect(Rect2(-8, -15 + bob, 16, 17), Color("#d8a36d")) # coat/body
    draw_rect(Rect2(-7, -24 + bob, 14, 11), Color("#f0c79b")) # face
    draw_rect(Rect2(-8, -27 + bob, 16, 6), Color("#263b42")) # hair
    draw_rect(Rect2(-7, -10 + bob, 14, 4), Color("#355b61")) # scarf
    draw_rect(Rect2(-5, 2 + bob, 5, 11), Color("#273b4a"))
    draw_rect(Rect2(2, 2 + bob, 5, 11), Color("#273b4a"))
    draw_rect(Rect2(-7, 12 + bob, 7, 4), Color("#e8d6b2"))
    draw_rect(Rect2(1, 12 + bob, 7, 4), Color("#e8d6b2"))
    var eye_x := 3.0 * facing
    draw_rect(Rect2(eye_x - 1, -20 + bob, 2, 2), Color("#263238"))
    # Tiny backpack
    draw_rect(Rect2(-11 * facing, -12 + bob, 4, 10), Color("#9b6948"))
