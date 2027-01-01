extends SceneTree

var failed := 0
var Main: GDScript


func check(ok: bool, text: String) -> void:
	print(("PASS " if ok else "FAIL ") + text)
	if not ok:
		failed += 1


func frames(count: int) -> void:
	for i in count:
		await physics_frame


func open(mode: String) -> Node2D:
	Main.mode = mode
	var main: Node2D = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await frames(3)
	return main


func _initialize() -> void:
	Main = load("res://scripts/main.gd")
	var lobby: Node = load("res://scenes/lobby.tscn").instantiate()
	root.add_child(lobby)
	await frames(2)
	check(lobby.find_children("*", "Button", true, false).size() == 2, "lobby has 2 buttons")
	lobby.free()

	var main: Node2D = await open("sandbox")
	check(main.music == null and main.menu.is_inside_tree(), "sandbox: no music, OP menu")
	var start: Vector2 = main.npc.position
	await frames(240)
	check(main.npc.position.distance_to(start) > 50.0, "NPC moves")
	var inside := false
	for i in 600:
		await physics_frame
		inside = inside or main.npc.blocked(main.npc.position) or main.fearful.blocked(main.fearful.position)
	check(not inside, "NPCs never inside walls")
	main.mrbon.position = main.fearful.position + Vector2(-200, 0)
	var before: float = main.fearful.position.distance_to(main.mrbon.position)
	await frames(90)
	check(main.fearful.position.distance_to(main.mrbon.position) > before, "fearful NPC escapes")
	main.npc_ai = false
	main.player.position = Vector2.ZERO
	main.npc.position = Vector2(160, 0)
	main.mrbon.position = Vector2(900, 900)
	main.player.sprite.flip_h = false
	await frames(5)
	check(main.npc.health == 100.0, "no damage without attack")
	main.attack(main.player)
	check(main.npc.health == 80.0, "ATK damages NPC")
	main.set_speed(0.5)
	check(main.player.speed_scale == 0.5, "sandbox speed")
	main.free()

	var roles := {}
	for i in 12:
		var match_scene: Node2D = await open("play")
		roles[match_scene.selected] = true
		match_scene.free()
	check(roles.size() == 2, "both roles appear")

	main = await open("play")
	check(not main.menu.is_inside_tree() and main.speed_scale == 1.0, "play: no OP menu, default speed")
	main.damage(main.mrbon, 999.0)
	check(not main.mrbon.dead, "MrBon immune")
	var other: Node2D = main.players[1]
	main.damage(other, 20.0)
	check(other.health == 80.0, "players can be damaged")
	main.music.finished.emit()
	check(main.game_over, "music finished ends match")
	main.free()

	main = await open("play")
	for who in main.players:
		if who != main.characters[main.selected]:
			who.protection = 0.0
			main.damage(who, 999.0)
	check(main.game_over and not main.characters[main.selected].dead, "all opponents dead: win")
	main.free()
	print("ALL TESTS PASSED" if failed == 0 else "TESTS FAILED: %d" % failed)
	quit(failed)
