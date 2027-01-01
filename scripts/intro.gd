extends Control

## Company presentation, about 2.8 seconds. Tap or press a key to skip.
const LOGO := preload("res://assets/ui/studio_logo.png")
const GAME := "res://scenes/lobby.tscn"

var _done := false


func _ready() -> void:
	var background := ColorRect.new()
	background.color = Color(0.05, 0.06, 0.1)
	background.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(background)

	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(box)

	var logo := TextureRect.new()
	logo.texture = LOGO
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(0, 440)
	box.add_child(logo)

	var company := Label.new()
	company.text = "MrBon StudioX"
	company.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	company.add_theme_font_size_override("font_size", 52)
	box.add_child(company)

	box.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(box, "modulate:a", 1.0, 0.7)
	tween.tween_interval(1.5)
	tween.tween_property(box, "modulate:a", 0.0, 0.6)
	tween.tween_callback(_start_game)


func _input(event: InputEvent) -> void:
	if (event is InputEventScreenTouch or event is InputEventKey
			or event is InputEventMouseButton or event is InputEventJoypadButton) and event.is_pressed():
		_start_game()


func _start_game() -> void:
	if _done:
		return
	_done = true
	get_tree().change_scene_to_file.call_deferred(GAME)
