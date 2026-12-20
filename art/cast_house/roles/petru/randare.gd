extends SceneTree

const Folk = preload("res://folk.gd")
const Tailor = preload("res://tailor.gd")
const Layers = preload("res://atelier/cast_house/layers.gd")
const Game = preload("res://campaign.gd")
const Region = preload("res://regions/region_space.gd")
const Catalog = preload("res://regions/catalog.gd")
const FontAsset = preload("res://fonts/LiberationSerif-Bold.ttf")
const SPEAKER := "Petru, vânătorul"
const TILE := Vector2i(430, 410)
var output: String
var failed := false

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[1] not in ["atelier", "ținuturi", "portret"]:
		push_error("Aștept dosarul de ieșire și una dintre probele atelier, ținuturi, portret.")
		quit(1)
		return
	output = args[0]
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1290, 900)
	match args[1]:
		"atelier": await _atelier()
		"ținuturi": await _regiuni()
		"portret": await _portret()
	quit(1 if failed else 0)

func _atelier() -> void:
	var grid := _grid()
	var angles := [0.0, -.68, 1.48]
	var labels := ["Față", "Trei sferturi", "Profil"]
	for take in 2:
		for i in 3:
			var view := _tile(grid, ("Înainte" if take == 0 else "Montat") + " · " + labels[i])
			var stage := Node3D.new()
			view.add_child(stage)
			var world := WorldEnvironment.new()
			var env := Environment.new()
			env.background_mode = Environment.BG_COLOR
			env.background_color = Color("303537")
			env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			env.ambient_light_color = Color("f5eddd")
			env.ambient_light_energy = .66
			world.environment = env
			stage.add_child(world)
			var sun := DirectionalLight3D.new()
			sun.rotation_degrees = Vector3(-23,-24,0)
			stage.add_child(sun)
			var actor := Folk.new()
			stage.add_child(actor)
			actor.build("lodge")
			Tailor.fit(actor)
			actor.set_process(false)
			actor.get_node("TailoredClothes").set_process(false)
			actor.rotation.y = angles[i]
			if take == 1: Layers.folk(actor, "petru", "vale")
			_camera(stage, Vector3(0,1.58,4), Vector3(0,1.58,0), 1.12)
	await _save("montaj.png")
	grid.free()

func _regiuni() -> void:
	var grid := _grid()
	var story := Game.Journey.new()
	story.data.answers = [1,0]
	var specs := [
		["copper.petru","Vadul din Câmpia de Aramă",{"copper.petru":0}],
		["glass.cloister","Streașina din Munții de Sticlă",{"copper.petru":0}],
		["beyond.threshold","Pragul din Tărâm",{"copper.petru":0}],
	]
	for posed in 2:
		for spec in specs:
			var view := _tile(grid, spec[1] + (" · apropiere" if posed == 0 else " · portret"))
			var addr := Catalog.site_address(spec[0])
			story.data.bells.merge({"active":true,"region":addr[0],"floor":addr[1],"events":spec[2]}, true)
			var stage := Region.new()
			view.add_child(stage)
			stage.build(story.data)
			view.find_world_3d().environment = stage.environment
			var actor: Node3D = stage.people[SPEAKER]
			actor.set_process(false)
			if posed == 1:
				actor.speak(true)
				for i in 39: actor._process(1.0 / 120.0)
			var center := actor.position + Vector3.UP * (1.14 if posed == 0 else 1.59)
			var distance := 3.6
			var side := 2.1 if posed == 0 else -.95
			if posed == 1 and addr[0] == "glass":
				# Peretele de sub streașină rămâne în afara cadrului.
				distance = 2.25
				side = 1.24
			var offset := actor.basis.z * distance + actor.basis.x * side
			_camera(stage, center + offset, center, 2.4 if posed == 0 else 1.06)
	await _save("tinuturi.png")
	grid.free()

func _portret() -> void:
	root.size = Vector2i(1280,720)
	root.content_scale_size = Vector2i(1280,720)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	var game := Game.new()
	game.slot = "user://randare-petru.json"
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	game._begin()
	var valley := game.valley
	var actor: Node3D = valley.villagers.lodge
	var spot: Vector3 = actor.position
	for aim in [Vector3.BACK, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD]:
		valley.hero.position = valley.ground.surface(spot + aim * 1.9)
		var nearby := Game.PersonalEncounters.nearby(valley, game.story)
		if nearby.any(func(p): return p.id == "petru"): break
	valley._physics_process(1.0 / 120.0)
	valley.set_physics_process(false)
	var pages := Game.PersonalEncounters.nearby(valley, game.story)
	var found := pages.filter(func(p): return p.id == "petru")
	if found.is_empty():
		failed = true
		push_error("Oferta lui Petru nu este vizibilă de la popas.")
	else:
		var page: Dictionary = found.front()
		game._personal_scene(page)
		await _save("portret.png")
		game._personal_key(KEY_1)
		game._personal_key(KEY_ENTER)
		await _save("izvorul.png")
		game.story.data.erase(Game.PersonalEncounters.STATE)
		game._personal_scene(page)
		game.personal_actions[1].pressed.emit()
		game._personal_key(KEY_ENTER)
		await _save("pragul.png")
	DirAccess.remove_absolute(game.slot)
	game.free()

func _grid() -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 0)
	grid.add_theme_constant_override("v_separation", 0)
	root.add_child(grid)
	return grid

func _tile(grid: GridContainer, caption: String) -> SubViewport:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	grid.add_child(column)
	var label := Label.new()
	label.text = caption
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.custom_minimum_size = Vector2(TILE.x, 40)
	label.add_theme_font_override("font", FontAsset)
	label.add_theme_font_size_override("font_size", 19)
	column.add_child(label)
	var layout := SubViewportContainer.new()
	layout.custom_minimum_size = TILE
	column.add_child(layout)
	var view := SubViewport.new()
	view.own_world_3d = true
	view.size = TILE
	layout.add_child(view)
	return view

func _camera(stage: Node3D, position: Vector3, target: Vector3, scale: float) -> void:
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = scale
	stage.add_child(cam)
	cam.position = position
	cam.look_at(target)
	cam.current = true

func _save(name: String) -> void:
	for i in 2: await RenderingServer.frame_post_draw
	var result := root.get_texture().get_image().save_png(output.path_join(name))
	if result != OK:
		failed = true
		push_error("Nu s-a salvat " + name)
