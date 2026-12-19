extends SceneTree

# Requires a real window (e.g. isolated Xvfb on Linux); headless cannot capture the mouse.
const Campaign = preload('res://campaign.tscn')
var failures := 0

func _initialize() -> void:
	call_deferred('run')

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error('FAIL '+label)

func key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func secondary(down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_RIGHT
	event.pressed = down
	event.position = root.size * .5
	event.alt_pressed = Input.is_key_pressed(KEY_ALT)
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func pan(delta: Vector2) -> void:
	var event := InputEventPanGesture.new()
	event.delta = delta
	event.position = root.size * .5
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func run() -> void:
	if DisplayServer.get_name() == 'headless':
		print('SKIP mac_input_test: mouse capture needs a display')
		quit()
		return
	var game := Campaign.instantiate()
	root.add_child(game)
	await process_frame
	game.free_cursor = false
	game.valley.set_portrait(false)
	game._walk()
	var zoom: float = game.valley.zoom
	pan(Vector2(0,-1))
	var zoomed: float = game.valley.zoom
	check(zoomed<zoom,'vertical pan zooms in while captured')
	pan(Vector2(3,1))
	check(is_equal_approx(game.valley.zoom,zoomed),'horizontal pan leaves zoom unchanged')
	pan(Vector2(0,.5))
	check(is_equal_approx(game.valley.zoom,lerpf(zoomed,zoom,.5)),'vertical pan is proportional')
	pan(Vector2(0,.5))
	check(is_equal_approx(game.valley.zoom,zoom),'opposite vertical pan zooms out')
	key(KEY_ESCAPE,true)
	key(KEY_ESCAPE,false)
	pan(Vector2(0,-1))
	check(game.mode=='pause' and is_equal_approx(game.valley.zoom,zoom),'pause captures pan without zooming')
	key(KEY_ESCAPE,true)
	key(KEY_ESCAPE,false)
	game.free_cursor=true
	game._sync_mouse()
	var cover: Button=game.ui.button('Probă',470,300,340,func(): pass,false,120)
	var motion:=InputEventMouseMotion.new()
	motion.position=root.size*.5
	motion.global_position=motion.position
	Input.parse_input_event(motion)
	Input.flush_buffered_events()
	pan(Vector2(0,-1))
	check(is_equal_approx(game.valley.zoom,zoom),'a control under the free cursor receives the gesture')
	cover.hide()
	pan(Vector2(0,-1))
	check(game.valley.zoom<zoom,'vertical pan also zooms with the cursor free')
	game.free_cursor=false
	game._sync_mouse()
	var hunt: Node3D = game.valley.hunt
	check(hunt.set_drawn(true,game.story.data),'test can enter hunt')
	game._hunt_screen()
	check(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED,'native hunt captures pointer')
	secondary(true)
	check(hunt._mouse_guard,'captured secondary press starts mouse guard')
	key(KEY_ALT,true)
	check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE,'Alt frees pointer')
	secondary(false)
	check(not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT),'secondary release reached the input system')
	key(KEY_ALT,false)
	check(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED,'native Alt release recaptures pointer')
	check(not hunt._mouse_guard,'secondary release outside capture clears hunt guard')
	secondary(true)
	secondary(false)
	check(not hunt._mouse_guard,'ordinary secondary release still clears hunt guard')
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	game.queue_free()
	await process_frame
	await process_frame
	if failures == 0: print('PASS mac_input_test')
	quit(failures)
