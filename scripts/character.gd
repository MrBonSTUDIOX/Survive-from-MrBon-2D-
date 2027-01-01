extends Node2D

## Shared movement and animation for MrBon and the player.

@export var display_name := "Character"
@export var idle_texture: Texture2D
@export var walk_1_texture: Texture2D
@export var walk_2_texture: Texture2D
@export var footsteps: AudioStream
@export var walk_speed := 320.0  # pixels per second
@export var run_speed := 520.0
@export var walk_frame_time := 0.5
@export var run_frame_time := 0.3
@export_range(-40.0, 12.0) var footsteps_volume_db := 0.0
@export_range(0.0, 0.9) var gamepad_deadzone := 0.2

## Body box relative to the node, used as hurtbox (and MrBon's attack hitbox).
@export var body_box := Rect2(-24, -20, 48, 108)

var speed_scale := 1.0
## Full visible body: blocks walls and receives damage.
var health := 100.0
var max_health := 100.0
var dead := false
var walls: Array = []
## Name of frame sounds: audio/frames/<sound_id>_1 and _2 (.ogg or .mp3)
var sound_id := ""
var protection := 0.0
var since_damage := 0.0
var regen_timer := 0.0
var _frame_sounds: Array = [null, null]
var _frame_player: AudioStreamPlayer
var map_rect := Rect2(-1280, -1280, 2560, 2560)
## True for the character the user is playing now.
var controlled := false
var joystick: Control
var sprint_button: Control
## Extra analog input (future OpenXR thumbstick).
var external_input := Vector2.ZERO
## Movement for a character that is not controlled (future monster behaviour).
var ai_input := Vector2.ZERO
var ai_running := false

var _walking := false
var _running := false
var _frame := 0
var _timer := 0.0

@onready var sprite: Sprite2D = $Sprite
@onready var steps: AudioStreamPlayer = $Footsteps
@onready var camera: Camera2D = $Camera


func _ready() -> void:
	if footsteps is AudioStreamOggVorbis:
		(footsteps as AudioStreamOggVorbis).loop = true
	steps.stream = footsteps
	steps.volume_db = footsteps_volume_db
	sprite.texture = idle_texture
	if sound_id == "":
		sound_id = String(display_name).to_lower()
	_frame_player = AudioStreamPlayer.new()
	add_child(_frame_player)
	for i in 2:
		for ext in ["ogg", "mp3"]:
			var path := "res://audio/frames/%s_%d.%s" % [sound_id, i + 1, ext]
			if ResourceLoader.exists(path):
				_frame_sounds[i] = load(path)


## Quieter with distance from the screen centre, silent far away.
func _volume() -> float:
	var camera_2d := get_viewport().get_camera_2d()
	var far := 0.0 if camera_2d == null else position.distance_to(camera_2d.get_screen_center_position())
	return -80.0 if far > 900.0 else footsteps_volume_db - far / 45.0


func _frame_sound(index: int) -> void:
	steps.volume_db = _volume()
	if _frame_sounds[index] and steps.volume_db > -60.0:
		_frame_player.stream = _frame_sounds[index]
		_frame_player.volume_db = steps.volume_db
		_frame_player.play()


func _physics_process(delta: float) -> void:
	var direction := _read_input() if controlled else ai_input.limit_length(1.0)
	var running := _wants_run() if controlled else ai_running
	var before := position
	var speed := (run_speed if running else walk_speed) * speed_scale
	move(direction * speed * delta)
	var moving := position.distance_squared_to(before) > 0.0001
	# The art faces right. Vertical movement and standing keep the last facing.
	if direction.x > 0.1:
		sprite.flip_h = false
	elif direction.x < -0.1:
		sprite.flip_h = true
	_update_animation(moving, moving and running, delta)


## Keeps the whole body inside the walls.
func confine(point: Vector2) -> Vector2:
	return point.clamp(map_rect.position - body_box.position, map_rect.end - body_box.end)


func blocked(point: Vector2) -> bool:
	var box := Rect2(point + body_box.position, body_box.size)
	for wall in walls:
		if box.intersects(wall):
			return true
	return false


## Moves per axis, so characters slide along walls.
func move(offset: Vector2) -> void:
	for part in [Vector2(offset.x, 0), Vector2(0, offset.y)]:
		var next := confine(position + part)
		if not blocked(next):
			position = next


func knockback(offset: Vector2) -> void:
	for i in 6:
		move(offset / 6.0)


func facing() -> float:
	return -1.0 if sprite.flip_h else 1.0


func attack_box() -> Rect2:
	var x := body_box.end.x if facing() > 0.0 else body_box.position.x - 70.0
	return Rect2(position + Vector2(x, body_box.position.y), Vector2(70, body_box.size.y))


func swing() -> void:
	var tween := create_tween()
	tween.tween_property(sprite, "rotation", 0.3 * facing(), 0.08)
	tween.tween_property(sprite, "rotation", 0.0, 0.15)


func set_dead(value: bool) -> void:
	dead = value
	visible = not value
	set_physics_process(not value)
	if value:
		_walking = false
		steps.stop()
	else:
		health = max_health
		sprite.texture = idle_texture


func hurtbox() -> Rect2:
	return Rect2(position + body_box.position, body_box.size)


func _wants_run() -> bool:
	if Input.is_physical_key_pressed(KEY_SHIFT):
		return true
	if sprint_button and sprint_button.held:
		return true
	for device in Input.get_connected_joypads():
		if Input.is_joy_button_pressed(device, JOY_BUTTON_A):
			return true
	return false


func _read_input() -> Vector2:
	var keys := Vector2(
		_axis(KEY_A, KEY_LEFT, KEY_D, KEY_RIGHT),
		_axis(KEY_W, KEY_UP, KEY_S, KEY_DOWN)
	)
	var total := keys.normalized() + external_input
	if joystick:
		total += joystick.value
	for device in Input.get_connected_joypads():
		var stick := Vector2(
			Input.get_joy_axis(device, JOY_AXIS_LEFT_X),
			Input.get_joy_axis(device, JOY_AXIS_LEFT_Y)
		)
		var length := stick.length()
		if length > gamepad_deadzone:
			total += stick / length * minf((length - gamepad_deadzone) / (1.0 - gamepad_deadzone), 1.0)
	# Diagonal is never faster than straight movement.
	return total.limit_length(1.0)


func _axis(neg_a: Key, neg_b: Key, pos_a: Key, pos_b: Key) -> float:
	var value := 0.0
	if Input.is_physical_key_pressed(neg_a) or Input.is_physical_key_pressed(neg_b):
		value -= 1.0
	if Input.is_physical_key_pressed(pos_a) or Input.is_physical_key_pressed(pos_b):
		value += 1.0
	return value


func _update_animation(moving: bool, running: bool, delta: float) -> void:
	if moving != _walking:
		_walking = moving
		_running = running
		_frame = 0
		_timer = 0.0
		if moving:
			sprite.texture = walk_1_texture
			steps.play()
			_frame_sound(0)
		else:
			sprite.texture = idle_texture
			steps.stop()
		return
	if not moving:
		return
	if running != _running:
		_running = running
		_timer = 0.0
	_timer += delta
	var interval := run_frame_time if running else walk_frame_time
	if _timer >= interval:
		_timer -= interval
		_frame = 1 - _frame
		sprite.texture = walk_2_texture if _frame == 1 else walk_1_texture
		_frame_sound(_frame)
