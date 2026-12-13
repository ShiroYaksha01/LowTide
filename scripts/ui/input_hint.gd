extends RichTextLabel

@export_multiline var prompt_text := "":
	set(value):
		if prompt_text == value:
			return
		prompt_text = value
		if is_node_ready():
			_refresh()

var _token_pattern := RegEx.create_from_string("\\{([a-z_]+)\\}")


func _ready() -> void:
	InputPrompts.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	clear()
	var cursor := 0
	for token in _token_pattern.search_all(prompt_text):
		add_text(prompt_text.substr(cursor, token.get_start() - cursor))
		var hint := StringName(token.get_string(1))
		var glyph := InputPrompts.controller_icon(hint)
		if glyph:
			add_image(glyph, 24, 24)
		else:
			add_text("[%s]" % InputPrompts.keyboard_hint(hint))
		cursor = token.get_end()
	add_text(prompt_text.substr(cursor))
