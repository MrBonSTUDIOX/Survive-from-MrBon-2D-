extends Node2D

const SQUARES := 5
const SQUARE_SIZE := 512
const MAP_SIZE := Vector2(SQUARES * SQUARE_SIZE, SQUARES * SQUARE_SIZE)
const CAMERA_MARGIN := 320

@onready var characters: Array = [$World/Player, $World/MrBon]
@onready var joystick: Control = $UI/Joystick
@onready var sprint: Control = $UI/Sprint
@onready var picker: Control = $UI/Picker

const HIT_SOUND := preload("res://audio/hit.ogg")
const DEATH_SOUND := preload("res://audio/death.ogg")
const NPC_SPAWN := Vector2(-448, -320)
const DAMAGE := 25.0
const HIT_COOLDOWN := 3.0
const REGEN_DELAY := 15.0

var selected := 0
var health := 100.0
var dead := false
var show_hitboxes := false
var show_esp := false
var speed_scale := 1.0
var cooldown := 0.0
var since_damage := 0.0
var regen_timer := 0.0
var npc: Area2D
var menu: PanelContainer
var bar: ProgressBar
var audio: AudioStreamPlayer
var blood: CPUParticles2D

@onready var player: Node2D = $World/Player
@onready var mrbon: Node2D = $World/MrBon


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
	$UI/CharacterButton.pressed.connect(_open_picker)
	picker.chosen.connect(select)
	select(0)
	_setup_extras()


func _setup_extras() -> void:
	# NPC: stands still, has a collision area, no health.
	npc = Area2D.new()
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(48, 108)
	shape.shape = rectangle
	shape.position = Vector2(0, 34)
	npc.add_child(shape)
	var sprite := Sprite2D.new()
	sprite.texture = player.idle_texture
	sprite.scale = Vector2(0.5, 0.5)
	sprite.modulate = Color(0.6, 0.6, 0.6)
	npc.add_child(sprite)
	npc.position = NPC_SPAWN
	$World.add_child(npc)

	var overlay := preload("res://scripts/overlay.gd").new()
	overlay.main = self
	overlay.z_index = 100
	add_child(overlay)

	audio = AudioStreamPlayer.new()
	add_child(audio)

	blood = CPUParticles2D.new()
	blood.emitting = false
	blood.one_shot = true
	blood.amount = 30
	blood.lifetime = 0.6
	blood.explosiveness = 1.0
	blood.spread = 180.0
	blood.initial_velocity_min = 80.0
	blood.initial_velocity_max = 260.0
	blood.gravity = Vector2(0, 500)
	blood.scale_amount_min = 4.0
	blood.scale_amount_max = 10.0
	blood.color = Color(0.75, 0.0, 0.03)
	blood.z_index = 50
	add_child(blood)

	bar = ProgressBar.new()
	bar.value = health
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	bar.offset_left = -150
	bar.offset_right = 150
	bar.offset_top = 16
	bar.offset_bottom = 52
	$UI.add_child(bar)

	var op := preload("res://scripts/action_button.gd").new()
	op.label = "OP"
	op.corner = Vector2(0, 0)
	op.radius_factor = 0.06
	op.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$UI.add_child(op)
	op.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu = preload("res://scripts/op_menu.gd").new()
	menu.main = self
	$UI.add_child(menu)
	op.pressed.connect(func(): menu.visible = not menu.visible)
	# The picker must get input first, so keep it last.
	$UI.move_child(picker, -1)
	print("Device: ", OS.get_model_name(), " / ", OS.get_name())
	for device in Input.get_connected_joypads():
		print("Gamepad: ", Input.get_joy_name(device))


func npc_box() -> Rect2:
	return Rect2(npc.position + Vector2(-24, -20), Vector2(48, 108))


func respawn_npc() -> void:
	# Moves the only NPC back, so duplicates are impossible.
	npc.position = NPC_SPAWN


func set_speed(value: float) -> void:
	speed_scale = value
	for character in characters:
		character.speed_scale = value


func _physics_process(delta: float) -> void:
	if dead:
		return
	cooldown = maxf(cooldown - delta, 0.0)
	player.modulate = Color(1, 0.7, 0.7) if cooldown > 0.0 else Color.WHITE
	if cooldown == 0.0 and mrbon.hurtbox().intersects(player.hurtbox()):
		_damage()
		return
	since_damage += delta
	if since_damage >= REGEN_DELAY and health < 100.0:
		regen_timer += delta
		if regen_timer >= 2.0:
			regen_timer -= 2.0
			health = minf(health + 5.0, 100.0)
			bar.value = health


func _damage() -> void:
	health = maxf(health - DAMAGE, 0.0)
	bar.value = health
	cooldown = HIT_COOLDOWN
	since_damage = 0.0
	regen_timer = 0.0
	if health <= 0.0:
		_die()
		return
	audio.stream = HIT_SOUND
	audio.play()
	blood.position = player.position
	blood.restart()


func _die() -> void:
	dead = true
	audio.stream = DEATH_SOUND
	audio.play()
	for character in characters:
		character.set_physics_process(false)
		character.steps.stop()
	$World.visible = false
	$UI.visible = false
	blood.visible = false
	var layer := CanvasLayer.new()
	add_child(layer)
	var splat := preload("res://scripts/blood.gd").new()
	layer.add_child(splat)
	splat.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().create_timer(3.0).timeout
	get_tree().reload_current_scene()


func select(index: int) -> void:
	selected = index
	for i in characters.size():
		characters[i].controlled = i == index
	var camera: Camera2D = characters[index].camera
	camera.make_current()
	camera.reset_smoothing()


func _open_picker() -> void:
	joystick._reset()
	sprint.release()
	picker.open(characters, selected)


func _draw() -> void:
	var half := MAP_SIZE / 2.0
	for x in SQUARES:
		for y in SQUARES:
			var rect := Rect2(-half + Vector2(x, y) * SQUARE_SIZE, Vector2(SQUARE_SIZE, SQUARE_SIZE))
			var color := Color(0.30, 0.55, 0.32) if (x + y) % 2 == 0 else Color(0.26, 0.48, 0.28)
			draw_rect(rect, color)
			draw_rect(rect, Color(0.85, 0.9, 0.85, 0.8), false, 6.0)
