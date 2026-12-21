extends SceneTree

const Campaign = preload('res://campaign.tscn')
const Durable = preload('res://durable.gd')
const SLOT := 'user://test-campaign-input.json'
var failures := 0

func _initialize() -> void:
	call_deferred('run')

func check(ok: bool, label: String) -> void:
	print(('PASS ' if ok else 'FAIL ')+label)
	if not ok: failures+=1

func key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode=code
	event.physical_keycode=code
	event.pressed=down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func press(code: Key) -> void:
	key(code,true)
	key(code,false)

func primary(at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position=root.get_stretch_transform()*at
	event.global_position=event.position
	event.button_index=MOUSE_BUTTON_LEFT
	event.pressed=down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func run() -> void:
	if FileAccess.file_exists(SLOT):
		push_error('Use a fresh XDG_DATA_HOME for campaign_input_test')
		quit(1)
		return
	var game := Campaign.instantiate()
	game.slot=SLOT
	root.add_child(game)
	await process_frame
	check(game.mode=='title' and not game.has_save,'first title with no save')
	press(KEY_ENTER)
	check(game.mode=='create','Enter opens the character creator')
	await process_frame
	press(KEY_ENTER)
	check(game.mode=='walk' and FileAccess.file_exists(SLOT),'Enter starts a playable save')
	# Native never clears this flag; clearing it here stands for a browser journal that refused the save.
	Durable.last_write_ok=false
	check(game._save() and game.ui.message.text.contains('Așteaptă câteva secunde'),'a refused save copy asks the player to wait')
	game.ui.toast('alt mesaj')
	check(game._save() and game.ui.message.text=='alt mesaj','the wait warning is shown once')
	press(KEY_ESCAPE)
	var claims: Array=game.ui.page.get_children().filter(func(n): return n is Label).map(func(n): return n.text)
	check('AȘTEAPTĂ PUȚIN ÎNAINTE SĂ ÎNCHIZI PAGINA' in claims and not 'PROGRES SALVAT' in claims,'pause keeps the warning instead of claiming a save')
	Durable.last_write_ok=true
	press(KEY_ENTER)
	press(KEY_ESCAPE)
	check(game.ui.page.get_children().any(func(n): return n is Label and n.text=='PROGRES SALVAT'),'pause confirms a normal save')
	press(KEY_ENTER)
	await process_frame
	var start: Vector3=game.valley.hero.position
	key(KEY_W,true)
	for i in 12: await physics_frame
	key(KEY_W,false)
	var walked: Vector3=game.valley.hero.position
	check(start.distance_to(walked)>.1,'W moves the hero from the startup position')
	key(KEY_RIGHT,true)
	for i in 12: await physics_frame
	key(KEY_RIGHT,false)
	check(walked.distance_to(game.valley.hero.position)>.1,'arrow key moves the hero')
	press(KEY_ESCAPE)
	var paused: Vector3=game.valley.hero.position
	key(KEY_D,true)
	for i in 12: await physics_frame
	key(KEY_D,false)
	check(game.mode=='pause' and game.valley.hero.position==paused,'pause stops walking')
	press(KEY_ENTER)
	press(KEY_M)
	check(game.mode=='map' and not game.valley.active,'M opens the map and stops play')
	press(KEY_ESCAPE)
	press(KEY_I)
	check(game.mode=='inventory' and game.valley.portrait,'I opens equipment from the route')
	press(KEY_ESCAPE)
	check(game.mode=='walk' and game.valley.hero.position==paused,'equipment restores field position')
	press(KEY_SPACE)
	var world: Node3D=game.valley
	var goal: String=game.story.goal()
	for i in 3600:
		if world.nearby==goal: break
		world._physics_process(1.0/120.0)
	check(world.nearby==goal,'Space takes the hero to the first objective')
	press(KEY_E)
	check(game.mode=='dialogue' and not world.active and game.voice.stream!=null,'E opens the first voiced conversation')
	press(KEY_ESCAPE)
	check(game.mode=='walk' and not game.voice.playing,'Escape returns to the field and stops the voice')
	if DisplayServer.get_name()!='headless':
		check(Input.mouse_mode==Input.MOUSE_MODE_CAPTURED,'native exploration captures the pointer')
		primary(Vector2(640,350),true)
		check(game.mode=='dialogue','captured world click opens dialogue')
		if game.mode=='dialogue':
			var progress: int=game.story.data.eve
			primary(game.ui.actions[0].get_global_rect().get_center(),false)
			check(game.mode=='dialogue' and game.story.data.eve==progress,'same mouse release cannot choose a dialogue response')
			press(KEY_ESCAPE)
	world.enter('toader')
	game._room()
	var in_room: Vector3=world.hero.position
	press(KEY_ESCAPE)
	check(game.mode=='pause' and world.room,'Escape pauses inside a house')
	press(KEY_ENTER)
	check(game.mode=='room' and world.hero.position==in_room,'resume stays in the same room')
	press(KEY_T)
	check(game.mode=='walk' and not world.room,'T returns outside')
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	game.queue_free()
	await process_frame
	await process_frame
	print('Campaign input failures: %d'%failures)
	quit(failures)
