extends "res://scripts/ui/input_hint.gd"
## A note from the Keeper (docs/STORY.md), shown while the player is close.

## Opaque for as long as it is worth reading, then a short snap out. Paper is not text painted on
## the wall: held at half alpha across a wide band it goes grey and unreadable while still sitting
## in plain view, so the band is 45 px -- about a fifth of a second at a run.
const NEAR := 200.0
const FAR := 245.0
## A note is a scrap of paper someone pinned up, not a billboard. At the room's 0.75 zoom the
## body has to stay well under the player's own height or the paper covers the art behind it.
const TITLE_SIZE := 10
const BODY_SIZE := 13

## Paper, read against a castle of cold wet stone. The Keeper's notes are the only writing in the
## game that is darker than what is behind it, so they read as an object someone left rather than
## as the game talking: every other label is light on dark.
const PAPER := Color("#e3d2a9")
const PAPER_EDGE := Color("#8d6c43")
const TITLE_INK := Color("#9a5f28")
const BODY_INK := Color("#34271b")

@export var player: Node2D
## Door and wall signs use this script too, for the same fade. Only the Keeper's own notes are
## paper; a sign is painted on the building and has nothing behind it.
@export var framed := false


func _ready() -> void:
	# Style first: the parent's _ready builds the text, and it has to measure itself against the
	# font size and margins it will actually be drawn with, or the last line falls outside the paper.
	if framed:
		make_note(self)
	else:
		make_plain(self)
	super._ready()


## A sign on a door or a wall: the same card every other label in the room stands on.
static func make_plain(label: RichTextLabel) -> void:
	label.add_theme_color_override(&"default_color", Color("#dfe9e6"))
	WorldLabel.apply(label)


## A sheet of paper pinned to the wall: dark ink needs no outline, and the drop shadow is what
## lifts it off the brick.
static func make_note(label: RichTextLabel) -> void:
	var paper := StyleBoxFlat.new()
	paper.bg_color = PAPER
	paper.border_color = PAPER_EDGE
	paper.set_border_width_all(2)
	paper.content_margin_left = 11.0
	paper.content_margin_right = 11.0
	paper.content_margin_top = 8.0
	paper.content_margin_bottom = 9.0
	paper.shadow_color = Color(0.02, 0.05, 0.08, 0.5)
	paper.shadow_size = 5
	paper.shadow_offset = Vector2(2.0, 4.0)
	label.add_theme_stylebox_override(&"normal", paper)
	label.add_theme_color_override(&"default_color", BODY_INK)
	label.add_theme_font_size_override(&"normal_font_size", BODY_SIZE)
	label.add_theme_constant_override(&"outline_size", 0)
	label.add_theme_constant_override(&"line_separation", 2)


## The first line is the note's heading, the rest is what the Keeper wrote. Signs keep the plain
## token handling of the parent, which turns {interact} into the player's own button.
func _refresh() -> void:
	if not framed:
		super._refresh()
		return
	clear()
	var parts := prompt_text.split("\n", true, 1)
	push_color(TITLE_INK)
	push_font_size(TITLE_SIZE)
	add_text(parts[0].to_upper())
	pop()
	pop()
	if parts.size() < 2:
		return
	newline()
	push_color(BODY_INK)
	add_text(parts[1])
	pop()


func _process(_delta: float) -> void:
	var distance := absf(player.global_position.x - get_rect().get_center().x)
	modulate.a = 1.0 - smoothstep(NEAR, FAR, distance)
