extends Control

## Compact character selection with previews.
signal chosen(index: int)

var characters: Array = []
var current := 0


func _ready() -> void:
	visible = false
	resized.connect(queue_redraw)


func open(list: Array, selected: int) -> void:
	characters = list
	current = selected
	visible = true
	queue_redraw()


func _card(index: int) -> Rect2:
	var side := minf(size.x, size.y) * 0.3
	var gap := side * 0.12
	var total := characters.size() * side + (characters.size() - 1) * gap
	return Rect2((size.x - total) / 2.0 + index * (side + gap), (size.y - side) / 2.0, side, side)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var tap := false
	if event is InputEventScreenTouch:
		tap = event.pressed
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION:
		tap = event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if not tap:
		return
	get_viewport().set_input_as_handled()
	for i in characters.size():
		if _card(i).has_point(event.position):
			chosen.emit(i)
	# A tap on a card or outside closes the window.
	visible = false


func _draw() -> void:
	var font := ThemeDB.fallback_font
	for i in characters.size():
		var card := _card(i)
		draw_rect(card, Color(0.1, 0.12, 0.18, 0.95))
		draw_rect(card, Color(1, 0.8, 0.1) if i == current else Color(1, 1, 1, 0.4), false,
			8.0 if i == current else 2.0)
		# Crop the empty borders of the 512x512 art.
		var area := card.grow(-card.size.x * 0.08)
		draw_texture_rect_region(characters[i].idle_texture, area, Rect2(31, 31, 450, 450))
		var font_size := int(card.size.x * 0.11)
		var title: String = characters[i].display_name + (" ✓" if i == current else "")
		draw_string(font, Vector2(card.position.x, card.end.y + font_size * 1.2), title,
			HORIZONTAL_ALIGNMENT_CENTER, card.size.x, font_size, Color.WHITE)
