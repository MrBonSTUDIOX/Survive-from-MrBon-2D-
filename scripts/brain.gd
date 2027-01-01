extends RefCounted

## AI for bots and NPCs. Paths go around walls (AStarGrid2D).
const CELL := 128

var kind := "wander"  # wander, fearful, survivor, hunter
var actor: Node2D
var main: Node2D
var state := "idle"  # idle, walking, frightened
var grid := AStarGrid2D.new()
var path: Array = []
var wait := 0.0
var think := 0.0
var stuck := 0.0
var last := Vector2.ZERO


func _init(owner_main: Node2D, who: Node2D, type: String) -> void:
	main = owner_main
	actor = who
	kind = type
	grid.region = Rect2i(-10, -10, 20, 20)
	grid.cell_size = Vector2(CELL, CELL)
	grid.offset = Vector2(CELL, CELL) / 2.0
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for x in range(-10, 10):
		for y in range(-10, 10):
			var point := Vector2(x, y) * CELL + grid.offset
			grid.set_point_solid(Vector2i(x, y),
				actor.blocked(point) or not actor.confine(point).is_equal_approx(point))


func _cell(point: Vector2) -> Vector2i:
	return Vector2i((point / CELL).floor()).clamp(Vector2i(-10, -10), Vector2i(9, 9))


func _free_cell() -> Vector2i:
	for i in 50:
		var cell := Vector2i(randi_range(-10, 9), randi_range(-10, 9))
		if not grid.is_point_solid(cell):
			return cell
	return _cell(actor.position)


func go_to(target: Vector2) -> void:
	var from := _cell(actor.position)
	# Standing next to a wall can fall into a solid cell: start from a free neighbour.
	if grid.is_point_solid(from):
		var nearest := INF
		for x in range(-2, 3):
			for y in range(-2, 3):
				var cell := _cell(actor.position) + Vector2i(x, y)
				if grid.region.has_point(cell) and not grid.is_point_solid(cell):
					var distance: float = actor.position.distance_to(Vector2(cell) * CELL + grid.offset)
					if distance < nearest:
						nearest = distance
						from = cell
	path = Array(grid.get_point_path(from, _cell(target), true))
	if path.size() > 1:
		path.pop_front()


func wander() -> void:
	go_to(Vector2(_free_cell()) * CELL + grid.offset)


## The free place that is farthest from the monster.
func flee(threat: Vector2) -> void:
	var best := actor.position
	var score := -INF
	for i in 25:
		var point := Vector2(_free_cell()) * CELL + grid.offset
		var away := (actor.position - threat).normalized().dot((point - actor.position).normalized())
		var value := point.distance_to(threat) - 0.4 * point.distance_to(actor.position) + away * 500.0
		if value > score:
			score = value
			best = point
	go_to(best)


func _nearest_player(limit: float) -> Node2D:
	var best: Node2D = null
	for other in main.players:
		var distance: float = actor.position.distance_to(other.position)
		if other != actor and not other.dead and distance < limit:
			limit = distance
			best = other
	return best


func update(delta: float) -> void:
	think -= delta
	wait -= delta
	var running := false
	var monster: Node2D = main.mrbon
	var distance: float = INF if monster.dead else actor.position.distance_to(monster.position)
	var prey: Node2D = null
	if kind in ["fearful", "survivor"] and distance < (700.0 if state == "frightened" else 500.0):
		if state != "frightened" or think <= 0.0:
			think = 0.6
			flee(monster.position)
		state = "frightened"
		running = distance < 450.0
	else:
		if state == "frightened":
			path.clear()
		if kind == "hunter":
			prey = _nearest_player(INF)
		elif kind == "survivor":
			prey = _nearest_player(350.0)
		if prey:
			if think <= 0.0:
				think = 0.4
				go_to(prey.position)
		elif path.is_empty() and wait <= 0.0:
			wander()
		state = "walking" if not path.is_empty() else "idle"
	if prey and actor.attack_box().size.x + actor.body_box.size.x > actor.position.distance_to(prey.position):
		actor.sprite.flip_h = prey.position.x < actor.position.x
		main.attack(actor)
	while not path.is_empty() and actor.position.distance_to(path[0]) < 24.0:
		path.pop_front()
		if path.is_empty():
			wait = randf_range(0.3, 2.0)
	var direction := Vector2.ZERO if path.is_empty() else actor.position.direction_to(path[0])
	# Stuck on a corner: pick another way.
	if direction != Vector2.ZERO and actor.position.distance_to(last) < 1.0:
		stuck += delta
		if stuck > 0.5:
			stuck = 0.0
			wander()
	else:
		stuck = 0.0
	last = actor.position
	actor.ai_input = direction
	actor.ai_running = running
