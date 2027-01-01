extends Node2D

const WORLD_WIDTH := 2300.0
const GROUND_Y := 450.0
const SHELL_POSITIONS := [Vector2(330, 414), Vector2(620, 350), Vector2(960, 414), Vector2(1330, 350), Vector2(1770, 414)]
const PLATFORM_DATA := [Vector3(520, 390, 150), Vector3(850, 390, 130), Vector3(1210, 390, 150), Vector3(1570, 390, 160)]
var player: CharacterBody2D
var shell_nodes: Array[Area2D] = []
var shell_count := 0
var won := false
var hud_counter: Label
var hud_message: Label
var time := 0.0

func _ready() -> void:
    player = get_node("Player")
    hud_counter = get_node("HUD/ShellCounter")
    hud_message = get_node("HUD/Message")
    _build_collision()
    _build_shells()
    player.position = Vector2(110, 400)

func _build_collision() -> void:
    _add_platform(Vector2(WORLD_WIDTH / 2.0, 485), Vector2(WORLD_WIDTH, 70))
    for data in PLATFORM_DATA:
        _add_platform(Vector2(data.x, data.y), Vector2(data.z, 18))

func _add_platform(center: Vector2, size: Vector2) -> void:
    var body := StaticBody2D.new()
    body.collision_layer = 1
    body.collision_mask = 0
    body.position = center
    var shape_node := CollisionShape2D.new()
    var shape := RectangleShape2D.new()
    shape.size = size
    shape_node.shape = shape
    body.add_child(shape_node)
    add_child(body)

func _build_shells() -> void:
    for index in range(SHELL_POSITIONS.size()):
        var shell := Area2D.new()
        shell.position = SHELL_POSITIONS[index]
        shell.collision_layer = 0
        shell.collision_mask = 2
        var collision := CollisionShape2D.new()
        var shape := CircleShape2D.new()
        shape.radius = 19.0
        collision.shape = shape
        shell.add_child(collision)
        shell.body_entered.connect(_on_shell_body_entered.bind(shell))
        add_child(shell)
        shell_nodes.append(shell)

func _on_shell_body_entered(body: Node2D, shell: Area2D) -> void:
    if body == player and is_instance_valid(shell):
        shell_count += 1
        shell.queue_free()
        hud_counter.text = "SHELLS  %d / 5" % shell_count
        if shell_count == 5:
            get_node("HUD/Objective").text = "All shells found. Follow the shore to the lighthouse!"

func _process(delta: float) -> void:
    time += delta
    if Input.is_action_just_pressed("restart"):
        get_tree().reload_current_scene()
    if not won and player.global_position.x >= 2140.0:
        if shell_count >= 5:
            won = true
            hud_message.text = "THE LIGHT IS HOME\nYou found every lost shell."
            hud_message.visible = true
        else:
            get_node("HUD/Objective").text = "The lighthouse is waiting... Find all 5 shells first."
    queue_redraw()

func _draw() -> void:
    # Sky and distant dusk gradient bands.
    draw_rect(Rect2(0, 0, WORLD_WIDTH, 540), Color("#172c45"))
    draw_rect(Rect2(0, 0, WORLD_WIDTH, 175), Color("#233d59"))
    draw_rect(Rect2(0, 175, WORLD_WIDTH, 110), Color("#31566a"))
    draw_rect(Rect2(0, 285, WORLD_WIDTH, 165), Color("#47777a"))
    # Moon / low sun.
    draw_circle(Vector2(780, 145), 38, Color("#f4c98c"))
    draw_circle(Vector2(780, 145), 45, Color(0.96, 0.76, 0.52, 0.12))
    # Far island silhouettes.
    for i in range(8):
        var x := float(i) * 330.0 - 60.0
        draw_colored_polygon(PackedVector2Array([Vector2(x, 330), Vector2(x + 95, 260), Vector2(x + 190, 315), Vector2(x + 280, 275), Vector2(x + 350, 340)]), Color("#294c58"))
    # Water bands and small wave dashes.
    draw_rect(Rect2(0, 330, WORLD_WIDTH, 120), Color("#39717a"))
    for i in range(52):
        var x := float(i) * 49.0
        var y := 355.0 + fposmod(float(i) * 37.0 + time * 9.0, 76.0)
        draw_line(Vector2(x, y), Vector2(x + 17, y), Color(0.65, 0.83, 0.78, 0.34), 2.0)
    # Beach and grass edge.
    draw_rect(Rect2(0, GROUND_Y, WORLD_WIDTH, 90), Color("#c49a70"))
    draw_rect(Rect2(0, GROUND_Y, WORLD_WIDTH, 8), Color("#e3c08b"))
    for i in range(110):
        var x := float(i) * 22.0
        var y := 466.0 + fposmod(float(i * 19), 58.0)
        draw_rect(Rect2(x, y, 3, 2), Color("#a87d5e"))
    # Platforms.
    for data in PLATFORM_DATA:
        var x := data.x - data.z / 2.0
        draw_rect(Rect2(x, data.y - 4, data.z, 13), Color("#55745f"))
        draw_rect(Rect2(x, data.y + 9, data.z, 9), Color("#86664f"))
        for j in range(int(data.z / 22.0)):
            draw_rect(Rect2(x + 10 + j * 22, data.y - 7, 8, 4), Color("#91a477"))
    # Shells (drawn at fixed points while their Area2D exists).
    for shell in shell_nodes:
        if is_instance_valid(shell):
            var p := shell.position
            draw_arc(p, 10, PI, TAU, 12, Color("#ffe1a7"), 4.0)
            draw_line(p + Vector2(-9, 2), p + Vector2(9, 2), Color("#ffe1a7"), 3.0)
            draw_line(p + Vector2(0, -8), p + Vector2(0, 2), Color("#dcae79"), 2.0)
    # Lighthouse on the far headland.
    draw_rect(Rect2(2115, 325, 70, 125), Color("#d8d1b8"))
    draw_rect(Rect2(2105, 315, 90, 16), Color("#394e58"))
    draw_rect(Rect2(2125, 285, 50, 34), Color("#e4d9b9"))
    draw_rect(Rect2(2134, 294, 32, 17), Color("#f3c77d"))
    draw_colored_polygon(PackedVector2Array([Vector2(2120, 285), Vector2(2150, 258), Vector2(2180, 285)]), Color("#a65f52"))
    draw_rect(Rect2(2142, 350, 17, 25), Color("#506a70"))
    # Beacon glow.
    draw_circle(Vector2(2150, 302), 75, Color(1.0, 0.78, 0.43, 0.055))
    draw_circle(Vector2(2150, 302), 43, Color(1.0, 0.78, 0.43, 0.07))
    # Palm silhouettes for a little coastal character.
    _draw_palm(Vector2(205, 450), 1.0)
    _draw_palm(Vector2(1930, 450), 0.8)

func _draw_palm(base: Vector2, scale_factor: float) -> void:
    draw_line(base, base + Vector2(-10, -82) * scale_factor, Color("#594c45"), 8.0 * scale_factor)
    var top := base + Vector2(-10, -82) * scale_factor
    for angle in [-2.8, -2.1, -1.35, -0.55, 0.15]:
        var end := top + Vector2(cos(angle) * 55.0, sin(angle) * 38.0) * scale_factor
        draw_line(top, end, Color("#344f4b"), 7.0 * scale_factor)
