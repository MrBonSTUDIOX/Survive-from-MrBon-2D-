extends Control

const Main := preload("res://scripts/main.gd")


func _ready() -> void:
	var background := ColorRect.new()
	background.color = Color(0.05, 0.06, 0.1)
	add_child(background)
	background.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 20)
	add_child(box)
	box.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var logo := TextureRect.new()
	logo.texture = preload("res://assets/ui/studio_logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(0, 260)
	box.add_child(logo)
	var title := Label.new()
	title.text = "SURVIVE FROM MRBON 2D"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 44)
	box.add_child(title)
	_button(box, "PLAY", Color(0.85, 0.15, 0.15), "play")
	_button(box, "SANDBOX", Color(0.12, 0.4, 0.85), "sandbox")


func _button(box: Control, text: String, color: Color, mode: String) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(380, 90)
	button.size_flags_horizontal = SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size", 36)
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(20)
	for state in ["normal", "hover", "pressed"]:
		button.add_theme_stylebox_override(state, style)
	button.pressed.connect(func():
		Main.mode = mode
		get_tree().change_scene_to_file("res://scenes/main.tscn"))
	box.add_child(button)
