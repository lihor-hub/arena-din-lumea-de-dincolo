extends SceneTree

const Game = preload("res://campaign.gd")
const Journey = preload("res://journey.gd")
const Life = preload("res://horezu/life.gd")
const Layout = preload("res://horezu/layout.gd")

var game := Game.new()
var world = game.valley
var failures := 0
var captures := ""

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	if not ok: failures+=1
	print("PASS " if ok else "FAIL ",label)

func stand(point: Vector3, aim := Vector3.ZERO) -> void:
	world.hero.position=world.ground.surface(point)
	check(world.can_walk(world.hero.position),"walkable " + str(point))
	if aim!=Vector3.ZERO:
		var offset:=point-aim
		world.yaw=atan2(offset.x,offset.z)
	world._navigate(false)
	world._update_camera(1)
	game._process(0)

func key(code: Key) -> void:
	var event:=InputEventKey.new()
	event.keycode=code
	for down in [true,false]:
		event.pressed=down
		root.push_input(event,true)

func accept_controller() -> void:
	var event:=InputEventJoypadButton.new()
	event.button_index=JOY_BUTTON_A
	for down in [true,false]:
		event.pressed=down
		root.push_input(event,true)

func labels() -> String:
	var words := ""
	for node in game.ui.page.get_children():
		if node is Label and not node.is_queued_for_deletion(): words+=node.text+"\n"
	return words

func screen(label: String) -> void:
	if captures.is_empty(): return
	await process_frame
	RenderingServer.force_draw()
	var image:=root.get_texture().get_image()
	check(image.get_size()==Vector2i(960,540) and
		image.save_jpg(captures.path_join(label+".jpg"),.88)==OK,"capture " + label)
	print("VIEW ",label,"  hero=",world.hero.position,"  boom=",world.boom_length,"  phase=",world.summer.phase)

func click(button: Button) -> void:
	var position := button.get_global_rect().get_center()
	var movement := InputEventMouseMotion.new()
	movement.position=position
	root.push_input(movement,true)
	var event := InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_LEFT
	event.position=position
	for down in [true,false]:
		event.pressed=down
		root.push_input(event,true)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty(): captures=args[0]
	root.size=Vector2i(960,540)
	root.content_scale_size=Vector2i(1280,720)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	game.slot="user://horezu-life-test.json"
	game.muted=true
	game.free_cursor=true
	root.add_child(game)
	world.set_process(false)
	world.set_physics_process(false)
	var story := game.story
	story.create("Toma",0,0)
	story.data.eve=Journey.Midsummer.STEPS.size()
	story.data.q=4
	for q in story.data.q:
		var step: Dictionary=Journey.Tale.STEPS[q]
		if step.has("boss"): story.data.gold+=25
		if step.has("choices"): story.data.choices[str(q)]=0
	story.data.x=Layout.POTTERY.x
	story.data.z=Layout.POTTERY.z
	check(Journey.valid(story.data.duplicate(true)),"valid q=4 fixture")
	game._begin()
	var before := story.data.duplicate(true)
	var save := FileAccess.get_file_as_string(game.slot)
	stand(Layout.POTTERY,Life.TILE_MOUNT)
	check(world.nearby=="horezu_pottery" and "Cercetează" in game.ui.hint.text,"pottery discovery prompt")
	await screen("01-atelier")
	key(KEY_E)
	check(game.mode=="dialogue" and "Apropie-te" not in labels() and "săgeată" in labels()
		and game.ui.actions.size()==3 and game.voice.stream!=null and game.voice.actor==null,"E opens the narrated clay clue, with replay")
	await screen("02-indiciu")
	key(KEY_ESCAPE)
	check(game.mode=="walk" and not game.parish_life.tile_set,"discovery can be skipped")
	key(KEY_E)
	click(game.ui.actions[0])
	check(game.mode=="walk" and game.parish_life.tile_set,"mouse places the sign and resumes walking")
	var tile: Node3D=game.parish_life.tile
	var point: Vector2=Layout.ROAD[7]
	var direction:=Vector3(point.x-tile.position.x,0,point.y-tile.position.z).normalized()
	check(tile.position==Life.TILE_MOUNT and (-tile.basis.z).dot(direction)>.999,"mesh relocates and points toward the orchard bend")
	await screen("03-semn")
	key(KEY_E)
	check(game.ui.actions.size()==2 and "arată acum" in labels() and game.voice.stream!=null,"discovery can be reread, narrated")
	key(KEY_E)
	check(game.mode=="walk" and story.data==before and FileAccess.get_file_as_string(game.slot)==save,
		"discovery leaves the save, inventory and plot unchanged")
	var resumed:=Journey.new()
	check(resumed.resume(game.slot),"existing slot format resumes")
	game.story=resumed
	game._begin()
	check(not game.parish_life.tile_set and world.hero.position.distance_to(Layout.POTTERY)<.01,"reload restores save and permits discovery again")
	stand(Layout.POTTERY)
	key(KEY_E)
	key(KEY_E)
	check(game.mode=="walk" and game.parish_life.tile_set,"E can place the sign too")

	stand(Layout.POTTERY)
	game.parish_life.reset_tile()
	key(KEY_E)
	accept_controller()
	check(game.mode=="walk" and game.parish_life.tile_set,"focused discovery accepts the stock controller button")
	if game.mode!="walk": key(KEY_ESCAPE)

	check(world.plot(Layout.WELL,true),"walk from sign to the well along the open lane")
	for tick in 2400:
		if world.route.is_empty(): break
		world._process(1.0/120)
		world._physics_process(1.0/120)
	check(world.hero.position.distance_to(Layout.WELL)<.33,"arrive at well after discovery: " + str(world.hero.position))
	world._navigate(false)
	key(KEY_E)
	check("Poteca fagilor" in labels() and "Fântâna de la livadă" in labels() and game.voice.stream!=null and game.voice.actor==null,"well points toward monastery and valley, narrated")
	key(KEY_ENTER)
	stand(Life.PORCH,Vector3(-16.77,1.08,-17.84))
	check("Pridvorul bisericii" in game.ui.hint.text and world.nearby.is_empty(),"pridvor contextual prompt")
	key(KEY_E)
	check("slujbele" in labels() and "familiile îngrijesc mormintele" in labels() and game.voice.stream!=null and game.voice.actor==null,
		"pridvor distinguishes worship and care of graves")
	await screen("04-pridvor")
	key(KEY_E)

	stand(Journey.SITES.grave)
	key(KEY_E)
	check("Strigoiul" in labels() and game.ui.actions[0].text=="Înfruntă adversarul","q=4 boss interaction wins at graves")
	key(KEY_ESCAPE)
	story=game.story
	story.data.q=5
	game._walk()
	check(world.guardian==null,"q=5 removes cemetery opponent")
	stand(Journey.SITES.grave)
	key(KEY_E)
	check(Game.GREETINGS.grave in labels() and Life.PORCH_NOTE not in labels(),"q=5 keeps the grave greeting")
	key(KEY_E)

	for id in ["hermit","abbey"]:
		story.data.mountain=3 if id=="hermit" else 5
		game._walk()
		stand(Journey.SITES[id])
		key(KEY_E)
		var words:String=story.mountain_task().words
		check(words in labels() and Life.ROLES[id][1] in labels() and game.voice.stream!=null and
			world.conversation.actor==world.villagers[id],"original " + id + " subtitle, actor and voice plus role")
		if id=="abbey":
			check(game.choice_page and game.bell_choice_answers.size()==2,"Irina keeps bronze choice")
		key(KEY_ESCAPE)

	story.data.q=19
	story.data.bells.active=true
	story.data.bells.tracking=true
	story.data.bells.events={"valley.after":0,"valley.oath":1,"beyond.bell":0,"valley.slate":0,"court.watch":0}
	game._walk()
	check(world.villagers.ilinca.visible and world.villagers.ilinca.position.is_equal_approx(Vector3(-13.15,0,-14.55)),
		"Homecoming Ilinca is at the graves")
	stand(Journey.SITES.grave)
	key(KEY_E)
	check(world.conversation.actor==world.villagers.ilinca and Life.PORCH_NOTE not in labels(),"Homecoming has priority at grave")
	key(KEY_ESCAPE)
	story.data.bells.region="court"
	story.data.bells.floor="market"
	story.data.bells.events={}
	await world.load_floor(story,"court.entry")
	check(not game.parish_life.is_visible_in_tree() and world.region.people.has("Dascălul Sava")
		and not world.region.people.has("Iovan"),"Court hides parish props and retains Sava and Iovan staging")
	story.data.bells.events["court.cantor"]=0
	await world.load_floor(story,"court.entry")
	check(world.region.people.has("Iovan"),"Court stages Iovan after cantor")
	print("RESULT failures=",failures)
	game.queue_free()
	await process_frame
	quit(int(failures!=0))
