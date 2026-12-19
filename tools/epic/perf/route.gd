extends Node
## Autoload installed only into the private archive. The route runs at real frame rate.

var stage := ""
var frames: Array[float] = []
var spans := {}
var last_us := 0
var drawn := 0
var failed := false
var game
var options: Dictionary
const RANDOM_SEED := 2309
var trail_bounds := Rect2()
var trail_solids: Array[AABB] = []
var cached_trail: AStarGrid2D
var trail_cache_hits := 0

func _ready() -> void:
	options = JSON.parse_string(FileAccess.get_file_as_string("res://arena_perf/config.json"))
	seed(RANDOM_SEED)
	# Reset only the harness slot, including on warm reload of the same browser profile.
	DirAccess.remove_absolute("user://juramant.json")
	RenderingServer.frame_post_draw.connect(_drawn)
	call_deferred("_route")

func _drawn() -> void:
	drawn = Time.get_ticks_usec()

func _process(_dt: float) -> void:
	var now := Time.get_ticks_usec()
	if not stage.is_empty() and last_us > 0:
		frames.append((now - last_us) / 1000.0)
	last_us = now

func span(label: String, start: int) -> void:
	if not spans.has(label):
		spans[label] = []
	spans[label].append([stage, (Time.get_ticks_usec() - start) / 1000.0])

func cached_grid(bounds: Rect2, solids: Array[AABB]) -> AStarGrid2D:
	if cached_trail and bounds == trail_bounds and solids == trail_solids:
		trail_cache_hits += 1
		return cached_trail
	return null

func remember_grid(bounds: Rect2, solids: Array[AABB], grid: AStarGrid2D) -> void:
	trail_bounds = bounds
	trail_solids = solids.duplicate()
	cached_trail = grid

func mark(kind: String, data: Dictionary) -> void:
	print("ARENA_PERF ", JSON.stringify({"kind": kind, "ms": Time.get_ticks_msec(), "data": data}))

func check(condition: bool, label: String) -> bool:
	if not condition:
		failed = true
		mark("failure", {"label": label})
	return condition

func counters() -> Dictionary:
	var ids := {
		"process_s": Performance.TIME_PROCESS, "physics_s": Performance.TIME_PHYSICS_PROCESS,
		"game_static_bytes": Performance.MEMORY_STATIC, "resources": Performance.OBJECT_RESOURCE_COUNT,
		"nodes": Performance.OBJECT_NODE_COUNT, "orphan_nodes": Performance.OBJECT_ORPHAN_NODE_COUNT,
		"draw_calls": Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME,
		"primitives": Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME,
		"video_bytes": Performance.RENDER_VIDEO_MEM_USED,
		"pipelines_canvas": Performance.PIPELINE_COMPILATIONS_CANVAS,
		"pipelines_mesh": Performance.PIPELINE_COMPILATIONS_MESH,
		"pipelines_surface": Performance.PIPELINE_COMPILATIONS_SURFACE,
		"pipelines_draw": Performance.PIPELINE_COMPILATIONS_DRAW,
		"pipelines_specialization": Performance.PIPELINE_COMPILATIONS_SPECIALIZATION,
	}
	var result := {}
	for label in ids:
		result[label] = Performance.get_monitor(ids[label])
	if OS.has_feature("web"):
		result["chrome_js_heap_bytes"] = JavaScriptBridge.eval("performance.memory?.usedJSHeapSize ?? null")
		result["wasm_heap_capacity_bytes"] = JavaScriptBridge.eval("window.arenaHeap?.() ?? null")
	return result

func start(label: String) -> void:
	stage = label
	frames = []
	last_us = Time.get_ticks_usec()
	mark("start", {"stage": stage})

func end(extra := {}) -> void:
	var label := stage
	stage = ""
	mark("stage", {"stage": label, "frames_ms": frames, "monitors": counters(), "details": extra})

func wait_ms(ms: int) -> void:
	var deadline := Time.get_ticks_msec() + ms
	while Time.get_ticks_msec() < deadline:
		await get_tree().process_frame

func key(code: Key, down: bool) -> void:
	var input := InputEventKey.new()
	input.keycode = code
	input.physical_keycode = code
	input.pressed = down
	Input.parse_input_event(input)
	Input.flush_buffered_events()

func press(code: Key) -> void:
	key(code, true)
	key(code, false)

func click(point: Vector2) -> void:
	# Push canvas coordinates through Viewport's normal GUI dispatch on both exports.
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.global_position = point
		event.pressed = down
		get_viewport().push_input(event, true)

func action(label: String, invoke: Callable, expected: Callable, ms := 1100) -> void:
	start(label)
	var dispatched := Time.get_ticks_usec()
	invoke.call()
	var returned := Time.get_ticks_usec()
	await get_tree().process_frame
	while not expected.call() and Time.get_ticks_usec() - returned < 3000000:
		await get_tree().process_frame
	var reached := Time.get_ticks_usec()
	var valid: bool = expected.call()
	check(valid, label)
	await RenderingServer.frame_post_draw
	var rendered := drawn
	await wait_ms(ms)
	end({"dispatch_ms": (returned - dispatched) / 1000.0,
		"state_check_ms": (reached - dispatched) / 1000.0,
		"next_post_draw_ms": (rendered - dispatched) / 1000.0, "valid": valid,
		"mode": game.mode, "near": game.valley.nearby})

func finish() -> void:
	if not OS.has_feature("web"):
		var capture := OS.get_environment("ARENA_PERF_CAPTURE")
		if not capture.is_empty():
			await RenderingServer.frame_post_draw
			check(get_viewport().get_texture().get_image().save_png(capture) == OK, "native capture")
	mark("spans", spans)
	mark("done", {"ok": not failed, "monitors": counters(), "trail_cache_hits": trail_cache_hits})
	if not OS.has_feature("web"):
		get_tree().quit(int(failed))

func checkpoint(slot: String) -> void:
	game.slot = slot
	await action("checkpoint_title_" + slot.get_file(), game._title, func(): return game.has_save)

func portal_arrived(region: String, landing: String) -> bool:
	var bells: Dictionary = game.story.data.bells
	if game.mode != "walk" or bells.region != region:
		return false
	var floor: Node3D = game.valley.region
	if region == "valley":
		return floor == null and bells.anchor == "" and game.valley.nearby == landing
	return floor != null and bells.anchor == landing and game.valley.hero.position.is_equal_approx(floor.point(landing))

func check_portal_save(region: String, landing: String) -> void:
	var saved = JSON.parse_string(FileAccess.get_file_as_string(game.slot))
	var valid: bool = saved is Dictionary and saved.bells.region == region
	if valid and region == "valley":
		var point: Vector3 = game.story.get_script().SITES[landing]
		valid = saved.bells.anchor == "" and Vector2(saved.x,saved.z).is_equal_approx(Vector2(point.x,point.z))
	elif valid:
		valid = saved.bells.anchor == landing
	check(valid, "saved portal arrival " + landing)

func _route() -> void:
	while not get_tree().current_scene:
		await get_tree().process_frame
	game = get_tree().current_scene
	check(game.mode == "title" and not game.has_save, "isolated title")
	await RenderingServer.frame_post_draw
	mark("ready", {"engine_ms_to_draw": drawn / 1000.0, "renderer": RenderingServer.get_current_rendering_method(),
		"adapter": RenderingServer.get_video_adapter_name(), "viewport": str(get_viewport().get_visible_rect().size),
		"window": str(get_window().size), "options": options})
	if OS.has_feature("web"):
		while not JavaScriptBridge.eval("Boolean(window.arenaArmed)"):
			await get_tree().process_frame
	await action("first_input", click.bind(Vector2(326,462)), func(): return game.mode == "create")
	await action("new_game", press.bind(KEY_ENTER), func(): return game.mode == "walk")
	start("walk_w")
	var initial: Vector3 = game.valley.hero.position
	key(KEY_W, true)
	var walk_started := Time.get_ticks_msec()
	await wait_ms(1400)
	# If frames barely advance, let W remain held long enough to verify actual displacement.
	while initial.distance_to(game.valley.hero.position) <= .5 and Time.get_ticks_msec() - walk_started < 8000:
		await get_tree().process_frame
	key(KEY_W, false)
	var distance: float = initial.distance_to(game.valley.hero.position)
	check(distance > .5, "W advanced hero")
	end({"distance": distance, "held_ms": Time.get_ticks_msec() - walk_started})

	# Earlier QA uses private Journey saves and viewport inputs to stage known objectives.
	var journey_script = game.story.get_script()
	var journey = journey_script.new()
	journey.data.eve = journey_script.Midsummer.STEPS.size()
	var road := "user://perf-road.json"
	check(journey.save(journey_script.SITES.toader, road), "write road checkpoint")
	await checkpoint(road)
	await action("resume_road", click.bind(Vector2(326,462)), func(): return game.mode == "walk")
	for i in 3:
		await action("dialogue_%d" % i, press.bind(KEY_E), func(): return game.mode == "dialogue")
		check(game.voice.stream != null or options.skip_voice, "Toader bank stream %d" % i)
		await action("dialogue_close_%d" % i, press.bind(KEY_ESCAPE), func(): return game.mode == "walk", 700)

	journey.data.q = 1
	journey.data.decisions = {"1": 0}
	journey.data.arc = journey_script.Threads.ARCS.get(1, []).size()
	var bridge := "user://perf-bridge.json"
	check(journey.save(journey_script.SITES.bridge, bridge), "write bridge checkpoint")
	await checkpoint(bridge)
	await action("resume_bridge", click.bind(Vector2(326,462)), func(): return game.mode == "walk")
	for i in 3:
		await action("bridge_dialogue_%d" % i, press.bind(KEY_E), func(): return game.mode == "dialogue")
		await action("fight_%d" % i, press.bind(KEY_E), func(): return game.mode == "duel" and game.duel != null)
		if game.mode != "duel":
			await finish()
			return
		start("fight_play_%d" % i)
		press(KEY_J)
		key(KEY_D, true)
		await wait_ms(500)
		key(KEY_D, false)
		await wait_ms(750)
		end()
		# Deterministic loss setup. The game still detects loss and processes Enter/return.
		game.duel.hero.hp = 0
		var defeat_deadline := Time.get_ticks_msec() + 20000
		while (not game.duel.finished or game.duel.elapsed < .45) and Time.get_ticks_msec() < defeat_deadline:
			await get_tree().process_frame
		if not check(game.duel.finished and game.duel.elapsed >= .45, "duel accepts loss confirmation"):
			await finish()
			return
		await action("fight_return_%d" % i, press.bind(KEY_ENTER), func(): return game.mode == "walk" and game.duel == null)
		if game.duel != null:
			await finish()
			return

	var portal := "user://perf-portal.json"
	check(journey.resume("res://arena_perf/beyond.json"), "load prior QA portal fixture")
	check(journey.save(Vector3(journey.data.x,0,journey.data.z), portal), "write portal checkpoint")
	await checkpoint(portal)
	await action("beyond_resume", click.bind(Vector2(326,462)), func(): return game.mode == "walk" and game.story.data.bells.region == "beyond")
	for i in int(options.get("portal_cycles", 3)):
		var settle := 1100 if i < 3 else 400
		await action("portal_return_%d" % i, press.bind(KEY_E), portal_arrived.bind("valley", "square"), settle)
		check_portal_save("valley", "square")
		await action("portal_reentry_%d" % i, press.bind(KEY_E), portal_arrived.bind("beyond", "beyond.home"), settle)
		check_portal_save("beyond", "beyond.home")
		if failed:
			await finish()
			return
	await action("final_return", press.bind(KEY_E), portal_arrived.bind("valley", "square"), 1800)
	check_portal_save("valley", "square")
	await finish()
