extends Interactable
## One of the Keeper's seven hidden pages (docs/PAGES_AND_FINALE.md).

const ART := preload("res://sprite/props/page.png")
const SOFT := preload("res://sprite/rooms/soft.png")
const PagePopup := preload("res://scripts/ui/keeper_page_popup.gd")
## All seven, for the found counter.
const PAGES: Array[StringName] = [
	Ids.R1_PAGE, Ids.R2_PAGE, Ids.R3_PAGE, Ids.R4_PAGE, Ids.R5_PAGE, Ids.R6_PAGE, Ids.R7_PAGE,
]

@export var flag: StringName
@export_multiline var page_text: String

var _time := 0.0

@onready var _popup: PagePopup = $Popup


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	assert(flag in PAGES, "%s needs a page flag" % name)
	WorldState.state_reset.connect(_update_presence)
	_update_presence()


func can_interact() -> bool:
	return not WorldState.has_flag(flag)


func _on_interact() -> void:
	Sound.play(&"page")
	WorldState.set_flag(flag)
	var found := PAGES.filter(WorldState.has_flag).size()
	_popup.show_page(page_text, found, PAGES.size())
	_update_presence()


func _update_presence() -> void:
	visible = can_interact()
	# The popup is its own canvas layer, so hiding the page leaves it on screen.
	if can_interact():
		_popup.hide()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var lift := -28.0 + snappedf(sin(_time * 2.5) * 4.0, 2.0)
	var glow := 0.7 + 0.3 * sin(_time * 3.0)
	draw_texture_rect(SOFT, Rect2(Vector2(-64.0, lift - 64.0), Vector2(128.0, 128.0)), false, Color(1.0, 0.77, 0.42, 0.5 * glow))
	draw_texture_rect(ART, Rect2(Vector2(0.0, lift) - ART.get_size(), ART.get_size() * 2.0), false)
