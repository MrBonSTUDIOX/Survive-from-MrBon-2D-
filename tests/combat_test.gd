extends SceneTree

var failed := 0


func check(ok: bool, text: String) -> void:
	print(("PASS " if ok else "FAIL ") + text)
	if not ok:
		failed += 1


func frames(count: int) -> void:
	for i in count:
		await physics_frame


func _initialize() -> void:
	var main: Node2D = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await frames(3)
	var player: Node2D = main.player
	var mrbon: Node2D = main.mrbon
	var npc: Node2D = main.npc

	# Walls from all four sides, full body
	for direction in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		for who in [player, mrbon]:
			who.knockback(direction * 9000.0)
			check(who.map_rect.grow(0.5).encloses(who.hurtbox()), "wall %s %s" % [who.name, direction])

	player.position = Vector2.ZERO
	npc.position = Vector2(160, 0)
	mrbon.position = Vector2(800, 800)
	await frames(30)
	check(npc.health == 100.0, "no damage without attack")
	main.attack(player)
	check(npc.health == 80.0, "attack damages NPC")
	main.attack(player)
	check(npc.health == 80.0, "attack cooldown")
	main.damage(npc, 500.0)
	check(npc.dead and not main.game_over, "NPC death has no death screen")

	main.select(1)
	player.position = Vector2.ZERO
	mrbon.position = Vector2(-150, 0)
	mrbon.sprite.flip_h = false
	main.attack(mrbon)
	check(player.health == 75.0, "MrBon damages Player")
	main.damage(player, 25.0)
	check(player.health == 75.0, "3 s protection")
	main.protection = 0.0
	main.damage(player, 500.0)
	check(player.dead and not main.game_over, "killing Player as MrBon has no death screen")

	main.set_speed(3.0)
	check(mrbon.speed_scale == 3.0, "speed up")
	main.set_speed(0.5)
	check(mrbon.speed_scale == 0.5, "speed down")

	var blood: Node = main.decals.get_child(main.decals.get_child_count() - 1)
	blood._process(19.0)
	check(not blood.is_queued_for_deletion(), "blood still there at 19 s")
	blood._process(1.5)
	check(blood.is_queued_for_deletion(), "blood removed after 20 s")

	main.mrbon_invulnerable = false
	main.damage(mrbon, 500.0)
	check(mrbon.dead and main.game_over, "own death shows death screen")
	print("ALL TESTS PASSED" if failed == 0 else "TESTS FAILED: %d" % failed)
	quit(failed)
