extends Node2D

const SQUARES := 5
const SQUARE_SIZE := 512
const MAP_SIZE := Vector2(SQUARES * SQUARE_SIZE, SQUARES * SQUARE_SIZE)
const CAMERA_MARGIN := 320
const NPC_SPAWN := Vector2(-448, -320)
const HIT_SOUND := preload("res://audio/hit.ogg")
const DEATH_SOUND := preload("res://audio/death.ogg")
const Button2 := preload("res://scripts/action_button.gd")

@onready var player: Node2D = $World/Player
@onready var mrbon: Node2D = $World/MrBon
@onready var characters: Array = [$World/Player, $World/MrBon]
@onready var joystick: Control = $UI/Joystick
@onready var sprint: Control = $UI/Sprint
@onready var picker: Control = $UI/Picker

var selected := 0
var game_over := false
# Settings changed from the OP Menu
var speed_scale := 1.0
var player_damage := 20.0
var mrbon_damage := 25.0
var attack_cooldown := 0.8
var god_mode := false
var mrbon_invulnerable := true
var mrbon_auto_attack := false
var show_hitboxes := false
var show_esp := false

var npc: Area2D
var decals: Node2D
var menu: Control
var bar: ProgressBar
var audio: AudioStreamPlayer
var cooldowns := {}
var protection := 0.0
var since_damage := 0.0
var regen_timer := 0.0


func _ready() -> void:
	var half := MAP_SIZE / 2.0
	for character in characters:
		character.map_rect = Rect2(-half, MAP_SIZE)
		character.joystick = joystick
		character.sprint_button = sprint
		var camera: Camera2D = character.camera
		camera.limit_left = int(-half.x) - CAMERA_MARGIN
		camera.limit_top = int(-half.y) - CAMERA_MARGIN
		camera.limit_right = int(half.x) + CAMERA_MARGIN
		camera.limit_bottom = int(half.y) + CAMERA_MARGIN
	decals = Node2D.new()
	add_child(decals)
	move_child(decals, 0)
	npc = preload("res://scripts/npc.gd").new()
	npc.setup(player.idle_texture)
	npc.position = NPC_SPAWN
	$World.add_child(npc)
	var overlay := preload("res://scripts/overlay.gd").new()
	overlay.main = self
	overlay.z_index = 100
	add_child(overlay)
	audio = AudioStreamPlayer.new()
	add_child(audio)
	_setup_ui()
	select(0)


func _setup_ui() -> void:
	bar = ProgressBar.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	bar.offset_left = -150
	bar.offset_right = 150
	bar.offset_top = 150
	bar.offset_bottom = 184
	$UI.add_child(bar)
	_button("ATK", Vector2(1, 1), 0.085, Vector2(2.7, 0)).pressed.connect(attack_selected)
	_button("OP", Vector2(0, 0), 0.06, Vector2.ZERO).pressed.connect(
		func(): menu.visible = not menu.visible)
	_button("SPD-", Vector2(0, 0), 0.06, Vector2(2.4, 0)).pressed.connect(
		func(): set_speed(speed_scale - 0.25))
	_button("SPD+", Vector2(0, 0), 0.06, Vector2(4.8, 0)).pressed.connect(
		func(): set_speed(speed_scale + 0.25))
	$UI/CharacterButton.pressed.connect(func():
		joystick._reset()
		sprint.release()
		picker.open(characters, selected))
	picker.chosen.connect(select)
	menu = preload("res://scripts/op_menu.gd").new()
	menu.main = self
	$UI.add_child(menu)
	# The picker must get input first, so keep it last.
	$UI.move_child(picker, -1)


func _button(text: String, corner: Vector2, radius: float, slot: Vector2) -> Control:
	var button := Button2.new()
	button.label = text
	button.corner = corner
	button.radius_factor = radius
	button.slot = slot
	button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$UI.add_child(button)
	button.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return button


func select(index: int) -> void:
	if characters[index].dead:
		return
	selected = index
	for i in characters.size():
		characters[i].controlled = i == index
	var camera: Camera2D = characters[index].camera
	camera.make_current()
	camera.reset_smoothing()


func set_speed(value: float) -> void:
	speed_scale = clampf(value, 0.25, 6.0)
	for character in characters:
		character.speed_scale = speed_scale


func _unhandled_input(event: InputEvent) -> void:
	var key: bool = event is InputEventKey and event.pressed and not event.echo \
		and event.physical_keycode == KEY_SPACE
	var pad: bool = event is InputEventJoypadButton and event.pressed \
		and event.button_index == JOY_BUTTON_X
	if key or pad:
		attack_selected()


func attack_selected() -> void:
	if not menu.visible:
		attack(characters[selected])


## Damage happens only here: the attack box must overlap the target's body.
func attack(attacker: Node2D) -> void:
	if game_over or attacker.dead or cooldowns.get(attacker, 0.0) > 0.0:
		return
	cooldowns[attacker] = attack_cooldown
	attacker.swing()
	var amount := mrbon_damage if attacker == mrbon else player_damage
	var area: Rect2 = attacker.attack_box().merge(attacker.hurtbox())
	# Only the side the attacker faces.
	for target in [player, mrbon, npc]:
		var ahead: float = (target.position.x - attacker.position.x) * attacker.facing()
		if target != attacker and ahead >= 0.0 and area.intersects(target.hurtbox()):
			damage(target, amount, attacker.facing())


func damage(target: Node2D, amount: float, direction := 0.0) -> void:
	if target.dead or game_over:
		return
	if target == player and (god_mode or protection > 0.0):
		return
	if target == mrbon and mrbon_invulnerable:
		return
	target.health = maxf(target.health - amount, 0.0)
	target.knockback(Vector2(direction * 60.0, 0))
	_add_blood(target.position + Vector2(0, 75))
	if target == player:
		protection = 3.0
		since_damage = 0.0
		regen_timer = 0.0
	if target.health <= 0.0:
		_kill(target)
		return
	audio.stream = HIT_SOUND
	audio.play()
	target.modulate = Color(1, 0.55, 0.55)
	create_tween().tween_property(target, "modulate", Color.WHITE, 0.5)


func _add_blood(at: Vector2) -> void:
	var decal := preload("res://scripts/blood_decal.gd").new()
	decal.position = at
	decals.add_child(decal)


func _kill(target: Node2D) -> void:
	audio.stream = DEATH_SOUND
	audio.play()
	target.set_dead(true)
	# The death screen appears only when the character YOU control dies.
	if target == characters[selected]:
		_show_death_screen()


func revive(target: Node2D) -> void:
	target.set_dead(false)
	target.modulate = Color.WHITE
	if target == npc:
		npc.position = NPC_SPAWN
	if target == player:
		protection = 0.0


func _show_death_screen() -> void:
	game_over = true
	for character in characters:
		character.set_physics_process(false)
		character.steps.stop()
	$World.visible = false
	$UI.visible = false
	var layer := CanvasLayer.new()
	add_child(layer)
	var splat := preload("res://scripts/blood.gd").new()
	layer.add_child(splat)
	splat.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var restart := Button.new()
	restart.text = "RESTART"
	restart.custom_minimum_size = Vector2(240, 70)
	layer.add_child(restart)
	restart.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 40)
	restart.pressed.connect(func(): get_tree().reload_current_scene())
	get_tree().create_timer(20.0).timeout.connect(
		func(): get_tree().reload_current_scene())


func _physics_process(delta: float) -> void:
	if game_over:
		return
	for key in cooldowns:
		cooldowns[key] = maxf(cooldowns[key] - delta, 0.0)
	protection = maxf(protection - delta, 0.0)
	if mrbon_auto_attack and selected != 1 and not player.dead \
			and mrbon.attack_box().merge(mrbon.hurtbox()).intersects(player.hurtbox()):
		mrbon.sprite.flip_h = player.position.x < mrbon.position.x
		attack(mrbon)
	since_damage += delta
	if since_damage >= 15.0 and not player.dead and player.health < 100.0:
		regen_timer += delta
		if regen_timer >= 2.0:
			regen_timer -= 2.0
			player.health = minf(player.health + 5.0, 100.0)
	bar.value = characters[selected].health


func _draw() -> void:
	var half := MAP_SIZE / 2.0
	for x in SQUARES:
		for y in SQUARES:
			var rect := Rect2(-half + Vector2(x, y) * SQUARE_SIZE, Vector2(SQUARE_SIZE, SQUARE_SIZE))
			var color := Color(0.30, 0.55, 0.32) if (x + y) % 2 == 0 else Color(0.26, 0.48, 0.28)
			draw_rect(rect, color)
			draw_rect(rect, Color(0.85, 0.9, 0.85, 0.8), false, 6.0)
	draw_rect(Rect2(-half, MAP_SIZE).grow(12), Color(0.45, 0.25, 0.15), false, 24.0)
