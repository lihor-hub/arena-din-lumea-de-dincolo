extends SceneTree

const Game = preload("res://campaign.gd")
const Journey = preload("res://journey.gd")
const Highland = preload("res://highland_art.gd")
const DT := 1.0 / 120.0

var failures := 0
var ticks := 0
var game := Game.new()
var world = game.valley


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	game.slot = "user://horezu-b-architecture.json"
	game.free_cursor = true
	game.muted = true
	root.add_child(game)
	world.set_physics_process(false)
	world.set_process(false)
	game.story.data.eve = Journey.Midsummer.STEPS.size()
	game.story.data.q = 4
	game._begin()

	for item in [
		["nave", -12.4, -18.7], ["apse", -9.06, -18.7], ["porch", -15.96, -18.7],
		["plastered house", -23.2, -19.8], ["timber house", -30.3, -17.6],
		["orchard house", -25, -24.05], ["shed", -30.5, -21.475],
		["rack", -30.2, -19.8], ["kiln", -31.03, -23.63], ["well", -23.805, -26.795],
		["garden side", -31.65, -14.5], ["churchyard rail", -16, -13.325],
		["first grave cross", -15.35, -14.4], ["west abbey wing", -56.575, -51.90],
		["east abbey wing", -52.975, -51.90], ["abbey cells", -51.1, -60],
	]:
		check(not world.can_walk(surface(item[1], item[2])), "blocked " + item[0])

	for x in [-13.0, -12.5, -12.0, -11.5, -11.0]:
		check(world.can_walk(surface(x, -13.325)), "parish gate " + str(x))
	for z in [-19.5, -19.0, -18.5, -18.0, -17.5]:
		check(world.can_walk(surface(-19.1, z)), "side gate " + str(z))
	for x in [-55.5, -55.0, -54.5, -54.0]:
		check(world.can_walk(surface(x, -51.90)), "abbey gate " + str(x))
	for x in [-31.0, -30.5, -30.0]:
		check(world.can_walk(surface(x, -13.91)), "garden gate " + str(x))
	for z in range(-16, -12):
		for x in range(-28, -18):
			check(world.ground.can_stand(surface(x / 2.0, z)), "fight floor " + str(Vector2(x / 2.0, z)))

	check(not world.ground.clear_view(Vector3(-12.4, 1.60, -18.7)), "nave occludes camera")
	check(world.ground.clear_view(Vector3(-12.4, 4.22, -18.7)), "clear above the ridge")
	check(world.ground.clear_view(Vector3(-16.40, 1.49, -18.70)), "open porch sightline")
	check(world.ground.clear_view(Vector3(-15.35, 1.63, -14.40)), "clear over the crosses")
	check(world.ground.clear_view(Vector3(-16, 1.44, -13.325)), "clear over the rail")
	check(world.ground.clear_view(surface(-54.75, -51.90) + Vector3.UP * 1.50), "abbey threshold view")
	check(not world.ground.clear_view(surface(-56.575, -51.90) + Vector3.UP * 1.50), "the wing occludes at eye level")
	check(world.ground.clear_view(surface(-56.575, -51.90) + Vector3.UP * 2.05), "lens can see above the wing")
	check(not world.can_walk(surface(-56, -55.65)), "old chapel step stays solid")
	check(world.guardian != null and world.guardian.position.is_equal_approx(
		Vector3(-11.68, 0, -14.83)), "q=4 Strigoiul anchor")
	check(world.villagers.abbey.position.is_equal_approx(surface(-56, -54.7)), "Irina anchor")

	world.hero.position = surface(-53.5, -50.5)
	for z in [-51.0, -52.8, -51.0, -52.8]:
		walk(Vector2(-54.75, z))
	walk(Vector2(-56, -54))
	for point in [Vector2(-56.86, -54.57), Vector2(-56.84, -55.34), Vector2(-56.15, -55.49),
			Vector2(-56.84, -55.34), Vector2(-56.86, -54.57)]:
		approach(point)
	for point in [Vector2(-56, -53.2), Vector2(-60.5, -51.8), Vector2(-65.5, -50.7),
			Vector2(-69.5, -51.2), Vector2(-73, -48.3), Vector2(-76, -48)]:
		walk(point)
	for rect: Rect2 in Highland.ABBEY_ADDITIONS:
		var y := surface(rect.get_center().x, rect.get_center().y).y
		var variation := 0.0
		for point in [rect.position, rect.end, Vector2(rect.position.x, rect.end.y),
				Vector2(rect.end.x, rect.position.y)]:
			variation = maxf(variation, absf(surface(point.x, point.y).y - y))
		print("FOUNDATION ", rect, " y=", y, " corner_deviation=", variation)
		var footing_depth := .48 if rect == Highland.ABBEY_ADDITIONS[2] else .25
		check(variation < footing_depth, "abbey footing follows grade")
	print("RESULT failures=", failures, " ticks=", ticks)
	game.queue_free()
	await process_frame
	quit(int(failures != 0))


func surface(x: float, z: float) -> Vector3:
	return world.ground.surface(Vector3(x, 0, z))


func walk(point: Vector2) -> void:
	var p := surface(point.x, point.y)
	if not world.plot(p, true):
		check(false, "plot " + str(p))
		return
	var steps := 0
	while world.hero.position.distance_to(p) > .18 and steps < 4400 and not world.route.is_empty():
		world._process(DT)
		world._physics_process(DT)
		steps += 1
	ticks += steps
	print("WALK target=", p, " reached=", world.hero.position, " boom=", world.boom_length)
	check(world.hero.position.distance_to(p) < .46, "arrive " + str(p))


func approach(point: Vector2) -> void:
	# Set the steering target directly. The half-metre click grid cannot resolve
	# the turn around Irina into the last few centimetres before the old steps.
	var p := surface(point.x, point.y)
	world.route.clear()
	world.route.append(Vector3(p.x, 0, p.z))
	world.face_route = true
	var steps := 0
	while world.hero.position.distance_to(p) > .14 and steps < 400 and not world.route.is_empty():
		world._process(DT)
		world._physics_process(DT)
		steps += 1
	ticks += steps
	print("APPROACH target=", p, " reached=", world.hero.position, " boom=", world.boom_length)
	check(world.hero.position.distance_to(p) <= .16, "steer " + str(p))


func check(value: bool, label: String) -> void:
	if not value:
		printerr("FAIL ", label)
		failures += 1
