extends PanelContainer

var main: Node2D
var _info: Label


func _ready() -> void:
	visible = false
	var box := VBoxContainer.new()
	add_child(box)
	_add(box, "Show/Hide Hitboxes", func(): main.show_hitboxes = not main.show_hitboxes)
	_add(box, "Show/Hide ESP", func(): main.show_esp = not main.show_esp)
	_add(box, "NPC Respawn", func(): main.respawn_npc())
	_add(box, "Speed +1x", func(): main.set_speed(minf(main.speed_scale + 1.0, 3.0)))
	_add(box, "∞ MAX SPEED (safe 6x)", func(): main.set_speed(6.0))
	_add(box, "Normal speed (1x)", func(): main.set_speed(1.0))
	_add(box, "Close", func(): visible = false)
	_info = Label.new()
	_info.add_theme_font_size_override("font_size", 18)
	box.add_child(_info)


func _add(box: VBoxContainer, text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(380, 64)
	button.add_theme_font_size_override("font_size", 26)
	button.pressed.connect(action)
	box.add_child(button)


func _process(_delta: float) -> void:
	if not visible:
		return
	var pads: Array[String] = []
	for device in Input.get_connected_joypads():
		pads.append(Input.get_joy_name(device))
	_info.text = "Speed: %.0fx\nDevice: %s (%s)\nGamepads: %s" % [
		main.speed_scale, OS.get_model_name(), OS.get_name(),
		"none" if pads.is_empty() else ", ".join(pads)]
	reset_size()
	position = (get_viewport_rect().size - size) / 2.0
