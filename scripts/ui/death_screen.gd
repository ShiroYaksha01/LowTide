extends CanvasLayer
## Autoload "DeathScreen": the dark that closes on the lamplighter, YOU DIED, and the dark opening
## again at the lamp. Respawn decides when; this only shows it. Beats: docs/COMBAT_DESIGN.md.

const TRANSITION := preload("res://resources/shaders/death_transition.gdshader")
const DIAMOND: Texture2D = preload("res://assets/sprites/ui/transition_diamond.png")
const FONT: Font = preload("res://assets/fonts/HighSchoolUsaSans-52vx.ttf")
const WORDS := "YOU DIED"
const BLOOD := Color("#a3180f")

const CLOSE_TIME := 1.15
## Nothing at all between the dark and the words, and again before the lamp.
const HUSH := 0.45
const WORDS_IN := 1.3
const WORDS_HOLD := 1.2
const WORDS_OUT := 0.8
const OPEN_TIME := 1.7
## How long after open() the player starts to wake, so the embers are not missed in the dark.
const WAKE_AFTER := HUSH + 0.7
const GROWTH := 1.1
const BODY_HEIGHT := 28.0

var _cover := ColorRect.new()
var _ink := ShaderMaterial.new()
var _sweep := GradientTexture2D.new()
var _words := Label.new()
## A second death can start while the dark is still opening from the first; it takes over.
var _sweeping: Tween
var _closed := false
var _skip := false


func _ready() -> void:
	# Over the lantern flames, the boss bar and the pause menu.
	layer = 30
	var ramp := Gradient.new()
	ramp.set_color(0, Color.WHITE)
	ramp.set_color(1, Color.BLACK)
	_sweep.gradient = ramp
	_sweep.fill = GradientTexture2D.FILL_RADIAL
	_sweep.width = 256
	_sweep.height = 256
	_ink.shader = TRANSITION
	_ink.set_shader_parameter(&"gradient_texture", _sweep)
	_ink.set_shader_parameter(&"gradient_fixed", true)
	_ink.set_shader_parameter(&"shape_texture", DIAMOND)
	_ink.set_shader_parameter(&"shape_tiling", 30.0)
	_ink.set_shader_parameter(&"shape_feathering", 0.06)
	_cover.material = _ink
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_cover)

	_words.text = WORDS
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var spaced := FontVariation.new()
	spaced.base_font = FONT
	spaced.spacing_glyph = 16
	_words.add_theme_font_override(&"font", spaced)
	_words.add_theme_font_size_override(&"font_size", 185)
	_words.add_theme_color_override(&"font_color", BLOOD)
	_words.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_words)
	hide()


func _unhandled_input(event: InputEvent) -> void:
	if _closed and (event.is_action_pressed(&"player_jump") or event.is_action_pressed(&"player_hook")
			or event.is_action_pressed(&"ui_accept")):
		_skip = true


func is_closed() -> bool:
	return _closed


## The dark comes in from the edges to the fallen player, then the words come and go.
## Returns with the screen black, ready for the room to change behind it.
func close_on(player: Node2D) -> void:
	_words.modulate.a = 0.0
	_centre_on(player)
	_set_factor(0.0)
	show()
	await _sweep_to(1.0, CLOSE_TIME, Tween.EASE_IN)
	_closed = true
	_skip = false
	await get_tree().create_timer(HUSH).timeout
	Sound.play(&"you_died")
	_words.pivot_offset = _words.size * 0.5
	_words.scale = Vector2.ONE
	var swell := create_tween()
	swell.tween_property(_words, ^"scale", Vector2.ONE * GROWTH, WORDS_IN + WORDS_HOLD + WORDS_OUT)
	var fade := create_tween()
	fade.tween_property(_words, ^"modulate:a", 1.0, WORDS_IN).set_trans(Tween.TRANS_SINE)
	await fade.finished
	# A press hurries the words along, but never hides them before they have been read.
	var held := 0.0
	while held < WORDS_HOLD and not _skip:
		await get_tree().process_frame
		held += get_process_delta_time()
	fade = create_tween()
	fade.tween_property(_words, ^"modulate:a", 0.0, WORDS_OUT).set_trans(Tween.TRANS_SINE)
	await fade.finished
	swell.kill()


## The same sweep backwards: light spreads out from the player in whatever room is there now.
func open() -> void:
	_closed = false
	# Let the new room settle its camera before anything of it shows.
	await get_tree().create_timer(HUSH).timeout
	var room := get_tree().current_scene as TransitionRoom
	if room != null:
		_centre_on(room.player)
	await _sweep_to(0.0, OPEN_TIME, Tween.EASE_OUT)
	hide()


func _sweep_to(factor: float, seconds: float, ease_type: Tween.EaseType) -> void:
	if _sweeping != null:
		_sweeping.kill()
	_sweeping = create_tween()
	_sweeping.tween_method(_set_factor, 1.0 - factor, factor, seconds).set_trans(Tween.TRANS_SINE).set_ease(ease_type)
	await _sweeping.finished


func _set_factor(factor: float) -> void:
	_ink.set_shader_parameter(&"factor", factor)


## Points the gradient at the player, in the shader's own square space (its aspect_uv), and
## stretches it to the farthest corner so the dark starts exactly at the edge of the screen.
func _centre_on(player: Node2D) -> void:
	var view := get_viewport().get_visible_rect().size
	_ink.set_shader_parameter(&"node_resolution", view)
	var aspect := view.y / view.x
	var body := player.get_global_transform_with_canvas() * Vector2(0.0, -BODY_HEIGHT)
	var at := body.clamp(Vector2.ZERO, view) / view.x
	at.y += 0.5 - aspect * 0.5
	var reach := 0.0
	for x: float in [0.0, 1.0]:
		for y: float in [0.5 - aspect * 0.5, 0.5 + aspect * 0.5]:
			reach = maxf(reach, at.distance_to(Vector2(x, y)))
	_sweep.fill_from = at
	_sweep.fill_to = at + Vector2(reach, 0.0)
