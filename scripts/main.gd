extends Node2D

const SQUARES := 5
const SQUARE_SIZE := 512
const MAP_SIZE := Vector2(SQUARES * SQUARE_SIZE, SQUARES * SQUARE_SIZE)
const CAMERA_MARGIN := 320
const NPC_SPAWN := Vector2(-448, -320)
const HIT_SOUND := preload("res://audio/hit.ogg")
const DEATH_SOUND := preload("res://audio/death.ogg")
const Brain := preload("res://scripts/brain.gd")
const PLAYER_SCENE := preload("res://scenes/player.tscn")
const WALLS := [Rect2(-800, -640, 320, 128), Rect2(480, -640, 128, 384),
	Rect2(-800, 384, 128, 384), Rect2(320, 480, 384, 128)]
const FEARFUL_SPAWN := Vector2(448, 300)
## "play" or "sandbox", set by the lobby.
static var mode := "sandbox"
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

var npc: Node2D
var fearful: Node2D
var players: Array = []
var actors: Array = []
var brains: Array = []
var npc_ai := true
var music: AudioStreamPlayer
var decals: Node2D
var menu: Control
var bar: ProgressBar
var audio: AudioStreamPlayer
var cooldowns := {}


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
	players = [player]
	actors = [player, mrbon]
	npc = _spawn("npc", NPC_SPAWN, Color(0.6, 0.6, 0.6), "wander")
	fearful = _spawn("fearful", FEARFUL_SPAWN, Color(0.6, 0.8, 1.0), "fearful")
	player.walls = WALLS
	mrbon.walls = WALLS
	if mode == "play":
		for place in [Vector2(-900, -200), Vector2(300, -900), Vector2(-300, 900)]:
			players.append(_spawn("player", place, Color(1.0, 0.95, 0.6), "survivor"))
	var overlay := preload("res://scripts/overlay.gd").new()
	overlay.main = self
	overlay.z_index = 100
	add_child(overlay)
	audio = AudioStreamPlayer.new()
	add_child(audio)
	_setup_ui()
	if mode == "play":
		_start_match(randi() % 2)
	else:
		select(0)


func _spawn(id: String, at: Vector2, tint: Color, kind: String) -> Node2D:
	var who: Node2D = PLAYER_SCENE.instantiate()
	who.sound_id = id
	who.position = at
	who.walls = WALLS
	who.map_rect = Rect2(-MAP_SIZE / 2.0, MAP_SIZE)
	$World.add_child(who)
	who.sprite.self_modulate = tint
	actors.append(who)
	brains.append(Brain.new(self, who, kind))
	return who


## role: 0 = Player, 1 = MrBon
func _start_match(role: int) -> void:
	mrbon.position = Vector2(900, 900)
	select(role)
	if role == 0:
		brains.append(Brain.new(self, mrbon, "hunter"))
		mrbon.speed_scale = 0.85
	else:
		brains.append(Brain.new(self, player, "survivor"))
	var note := Label.new()
	note.text = "You are " + ("MrBon" if role == 1 else "Player")
	note.add_theme_font_size_override("font_size", 40)
	note.position = Vector2(20, 90)
	$UI.add_child(note)
	get_tree().create_timer(3.0).timeout.connect(note.queue_free)
	music = AudioStreamPlayer.new()
	add_child(music)
	for path in ["res://audio/match_music.mp3", "res://audio/match_music.ogg"]:
		if ResourceLoader.exists(path):
			var stream: AudioStream = load(path)
			stream.set("loop", false)
			music.stream = stream
	music.finished.connect(func(): end_match("GAME OVER"))
	if music.stream:
		music.play()
	else:
		push_warning("No match music: add res://audio/match_music.mp3")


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
	if mode == "sandbox":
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
	else:
		$UI/CharacterButton.queue_free()
	menu = preload("res://scripts/op_menu.gd").new()
	menu.main = self
	if mode == "sandbox":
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
	for character in actors:
		character.speed_scale = speed_scale


func _unhandled_input(event: InputEvent) -> void:
	var key: bool = event is InputEventKey and event.pressed and not event.echo \
		and event.physical_keycode == KEY_SPACE
	var pad: bool = event is InputEventJoypadButton and event.pressed \
		and event.button_index == JOY_BUTTON_X
	if key or pad:
		attack_selected()


func attack_selected() -> void:
	if not game_over and not menu.visible:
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
	for target in actors:
		var ahead: float = (target.position.x - attacker.position.x) * attacker.facing()
		if target != attacker and ahead >= 0.0 and area.intersects(target.hurtbox()):
			damage(target, amount, attacker.facing())


func damage(target: Node2D, amount: float, direction := 0.0) -> void:
	if target.dead or game_over:
		return
	if target in players and target.protection > 0.0:
		return
	if target == player and god_mode:
		return
	if target == mrbon and (mode == "play" or mrbon_invulnerable):
		return
	target.health = maxf(target.health - amount, 0.0)
	target.knockback(Vector2(direction * 60.0, 0))
	_add_blood(target.position + Vector2(0, 75))
	if target in players:
		target.protection = 3.0
		target.since_damage = 0.0
		target.regen_timer = 0.0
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
	if mode == "play":
		if target == characters[selected]:
			end_match("GAME OVER", true)
		else:
			# Win when every opposing player is eliminated.
			for other in players:
				if other != characters[selected] and not other.dead:
					return
			end_match("YOU WIN!")
	elif target == characters[selected]:
		_show_death_screen()


func revive(target: Node2D) -> void:
	target.set_dead(false)
	target.modulate = Color.WHITE
	target.protection = 0.0
	if target == npc:
		npc.position = NPC_SPAWN
	if target == fearful:
		fearful.position = FEARFUL_SPAWN


func _stop_gameplay() -> void:
	game_over = true
	if music:
		music.stop()
	for who in actors:
		who.set_physics_process(false)
		who.steps.stop()
	$UI.visible = false


func end_match(text: String, own_death := false) -> void:
	if game_over:
		return
	_stop_gameplay()
	_result(text, own_death)


func _show_death_screen() -> void:
	_stop_gameplay()
	_result("YOU DIED", true)
	get_tree().create_timer(20.0).timeout.connect(
		func(): get_tree().reload_current_scene())


func _result(text: String, blood: bool) -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	if blood:
		$World.visible = false
		var splat := preload("res://scripts/blood.gd").new()
		layer.add_child(splat)
		splat.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	layer.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 80)
	label.add_theme_constant_override("outline_size", 14)
	box.add_child(label)
	var back := Button.new()
	back.text = "BACK TO LOBBY"
	back.custom_minimum_size = Vector2(340, 80)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(to_lobby)
	box.add_child(back)


func to_lobby() -> void:
	get_tree().change_scene_to_file("res://scenes/lobby.tscn")


func _physics_process(delta: float) -> void:
	if game_over:
		return
	for key in cooldowns:
		cooldowns[key] = maxf(cooldowns[key] - delta, 0.0)
	for brain in brains:
		var who: Node2D = brain.actor
		if not who.dead and not who.controlled:
			if npc_ai:
				brain.update(delta)
			else:
				who.ai_input = Vector2.ZERO
	if mrbon_auto_attack and selected != 1 and not player.dead \
			and mrbon.attack_box().merge(mrbon.hurtbox()).intersects(player.hurtbox()):
		mrbon.sprite.flip_h = player.position.x < mrbon.position.x
		attack(mrbon)
	for who in players:
		who.protection = maxf(who.protection - delta, 0.0)
		who.since_damage += delta
		if who.since_damage >= 15.0 and not who.dead and who.health < 100.0:
			who.regen_timer += delta
			if who.regen_timer >= 2.0:
				who.regen_timer -= 2.0
				who.health = minf(who.health + 5.0, 100.0)
	bar.value = characters[selected].health


func _draw() -> void:
	var half := MAP_SIZE / 2.0
	for x in SQUARES:
		for y in SQUARES:
			var rect := Rect2(-half + Vector2(x, y) * SQUARE_SIZE, Vector2(SQUARE_SIZE, SQUARE_SIZE))
			var color := Color(0.30, 0.55, 0.32) if (x + y) % 2 == 0 else Color(0.26, 0.48, 0.28)
			draw_rect(rect, color)
			draw_rect(rect, Color(0.85, 0.9, 0.85, 0.8), false, 6.0)
	for wall in WALLS:
		draw_rect(wall, Color(0.45, 0.25, 0.15))
	draw_rect(Rect2(-half, MAP_SIZE).grow(12), Color(0.45, 0.25, 0.15), false, 24.0)
