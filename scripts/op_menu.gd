extends PanelContainer

var main: Node2D
var _speed: HSlider


func _ready() -> void:
	visible = false
	var skin := Theme.new()
	skin.default_font_size = 24
	skin.set_stylebox("panel", "PanelContainer", _style(Color(0.07, 0.08, 0.12, 0.96), 18))
	skin.set_stylebox("normal", "Button", _style(Color(0.16, 0.19, 0.28), 10))
	skin.set_stylebox("hover", "Button", _style(Color(0.22, 0.27, 0.4), 10))
	skin.set_stylebox("pressed", "Button", _style(Color(0.15, 0.45, 0.9), 10))
	theme = skin
	var root := VBoxContainer.new()
	add_child(root)
	var tabs := TabContainer.new()
	tabs.custom_minimum_size = Vector2(540, 440)
	root.add_child(tabs)

	var move := _tab(tabs, "Speed")
	_speed = _slider(move, "Speed (x)", 0.25, 6.0, 0.25, main.speed_scale, main.set_speed)
	_button(move, "Normal speed 1x", func(): main.set_speed(1.0))

	var fight := _tab(tabs, "Combat")
	_slider(fight, "Player damage", 5, 100, 5, main.player_damage, func(v): main.player_damage = v)
	_slider(fight, "MrBon damage", 5, 100, 5, main.mrbon_damage, func(v): main.mrbon_damage = v)
	_slider(fight, "Attack cooldown (s)", 0.2, 3.0, 0.1, main.attack_cooldown,
		func(v): main.attack_cooldown = v)
	_toggle(fight, "MrBon invulnerable", true, func(v): main.mrbon_invulnerable = v)
	_toggle(fight, "MrBon auto attack", false, func(v): main.mrbon_auto_attack = v)

	var life := _tab(tabs, "Health")
	_toggle(life, "Player god mode", false, func(v): main.god_mode = v)
	_button(life, "Heal Player", func():
		if not main.player.dead:
			main.player.health = 100.0)
	_button(life, "Respawn Player", func(): main.revive(main.player))
	_button(life, "Respawn NPC", func(): main.revive(main.npc))
	_button(life, "Respawn MrBon", func(): main.revive(main.mrbon))

	_button(life, "Respawn Fearful NPC", func(): main.revive(main.fearful))
	_toggle(life, "NPC AI (movement)", true, func(v): main.npc_ai = v)

	var view := _tab(tabs, "View")
	_toggle(view, "Show hitboxes", false, func(v): main.show_hitboxes = v)
	_toggle(view, "Show ESP", false, func(v): main.show_esp = v)
	_button(view, "Clear blood", func():
		for decal in main.decals.get_children():
			decal.queue_free())
	_button(root, "Back to lobby", main.to_lobby)
	_button(root, "Close", func(): visible = false)


func _style(color: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(12)
	return style


func _tab(tabs: TabContainer, title: String) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.name = title
	box.add_theme_constant_override("separation", 12)
	tabs.add_child(box)
	return box


func _button(parent: Control, text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(0, 58)
	button.pressed.connect(action)
	parent.add_child(button)


func _toggle(parent: Control, text: String, on: bool, action: Callable) -> void:
	var button := CheckButton.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.button_pressed = on
	button.toggled.connect(action)
	parent.add_child(button)


func _slider(parent: Control, text: String, low: float, high: float, step: float,
		value: float, action: Callable) -> HSlider:
	var label := Label.new()
	parent.add_child(label)
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = step
	slider.value = value
	slider.custom_minimum_size = Vector2(0, 40)
	slider.focus_mode = Control.FOCUS_NONE
	parent.add_child(slider)
	label.text = "%s: %s" % [text, value]
	slider.value_changed.connect(func(v):
		label.text = "%s: %s" % [text, v]
		action.call(v))
	return slider


func _process(_delta: float) -> void:
	if not visible:
		return
	_speed.set_value_no_signal(main.speed_scale)
	var view := get_viewport_rect().size
	scale = Vector2.ONE * minf(1.0, minf(view.x / size.x, view.y / size.y))
	position = (view - size * scale) / 2.0
