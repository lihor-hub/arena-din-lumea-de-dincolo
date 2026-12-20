extends SceneTree
## Drives the normal campaign at the mill checkpoint via real viewport input.
## Optional first argument is a private directory for rendered captures.

const Game = preload("res://campaign.gd")
const Journey = Game.Journey
const SLOT := "user://test-evidence-board.json"
const DT := 1.0/120.0

var game := Game.new()
var failures := 0
var capture := ""

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> bool:
	if not ok:
		push_error("FAIL "+label)
		failures+=1
	return ok

func press(key: Key) -> void:
	for down in [true,false]:
		var event := InputEventKey.new()
		event.keycode=key
		event.pressed=down
		root.push_input(event,true)

func click(button: Button) -> void:
	var position := button.get_global_transform_with_canvas()*(button.size*.5)
	var motion := InputEventMouseMotion.new()
	motion.position=position
	root.push_input(motion,true)
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_LEFT
		event.position=position
		event.global_position=position
		event.pressed=down
		root.push_input(event,true)

func walk_to(site: String) -> bool:
	if game.valley.nearby!=site: game.route_to(site)
	for tick in 5200:
		if game.valley.nearby==site: return true
		game.valley._physics_process(DT)
	return check(false,"walk to "+site)

func shot(name: String) -> void:
	await process_frame
	if capture.is_empty(): return
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(capture.path_join(name+".png"))==OK,"capture "+name)
	# Keep recorded scenes on screen long enough to read when --write-movie is used.
	for frame in 65: await process_frame

func further_boards() -> void:
	var coins := Journey.new()
	coins.data.eve=Journey.Midsummer.STEPS.size()
	coins.data.q=6
	coins.data.arc=1
	coins.data.gold=50
	var position: Vector3=Journey.SITES.manor
	coins.data.x=position.x
	coins.data.z=position.z
	game.story=coins
	game._begin()
	if walk_to("manor"):
		press(KEY_E)
		if check(game.mode=="proof","coin evidence opens from manor"):
			var board := game.proof_board
			await shot("05-coins")
			press(KEY_ESCAPE)
			check(game.mode=="walk" and coins.data.arc==1,"escape preserves old checkpoint objective")
			press(KEY_E)
			board=game.proof_board
			press(KEY_F2)
			press(KEY_R)
			check(board.aid.text==coins.task().words,"coin testimony matches original subtitle")
			var spoken := game.voice.stream
			check(spoken!=null and game.voice.playing,"existing bank replays the groom’s coin testimony")
			press(KEY_R)
			check(game.voice.playing and game.voice.stream==spoken,"R replays the same recording")
			press(KEY_F2)
			for key in [KEY_2,KEY_3,KEY_E]: press(key)
			check(game.mode=="proof" and coins.data.arc==1,"eagle mismatches the earlier payment")
			for key in [KEY_4,KEY_E]: press(key)
			check(game.mode=="walk" and coins.data.arc==2 and coins.data.gold==50,"coin proof preserves economy")
	var forest := Journey.new()
	forest.data.eve=Journey.Midsummer.STEPS.size()
	forest.data.forest=4
	forest.data.woodland=true
	position=Journey.SITES.dance
	forest.data.x=position.x
	forest.data.z=position.z
	game.story=forest
	game._begin()
	if walk_to("dance"):
		press(KEY_E)
		if check(game.mode=="proof","the three statements open at the speakers"):
			await shot("06-sisters")
			for key in [KEY_1,KEY_2,KEY_3,KEY_E]: press(key)
			check(game.mode=="proof" and forest.data.forest==4,"inconsistent verdicts stay on board")
			press(KEY_2)
			press(KEY_E)
			check(game.mode=="walk" and forest.data.forest==5 and forest.data.answers.is_empty(),
				"logic changes chapter progress without adding a moral answer")

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty(): capture=args[0]
	var checkpoint := Journey.new()
	checkpoint.data.eve=Journey.Midsummer.STEPS.size()
	checkpoint.data.q=1
	checkpoint.data.arc=1
	check(checkpoint.save(Journey.SITES.mill,SLOT),"write checkpoint before the mill activity")
	game.slot=SLOT
	root.add_child(game)
	game.muted=true
	game._apply_mute()
	game._begin()
	game.valley.set_physics_process(false)
	if walk_to("mill"):
		press(KEY_E)
		press(KEY_ENTER)
		for key in [KEY_1,KEY_2,KEY_3,KEY_E,KEY_E]: press(key)
	check(game.story.data.arc==2,"finish the regular mill trial")
	if walk_to("square"):
		if DisplayServer.get_name()!="headless": game._sync_mouse(true)
		press(KEY_E)
	if check(game.mode=="proof","E opens the first evidence board from the square"):
		var board := game.proof_board
		check(DisplayServer.get_name()=="headless" or Input.mouse_mode==Input.MOUSE_MODE_VISIBLE,"board releases pointer")
		await shot("01-footprints")
		press(KEY_E)
		check(board.selected==[-1,-1] and game.story.data.arc==2,"incomplete submission does not advance")
		press(KEY_1)
		click(board.cards[3])
		check(board.selected==[0,1],"keyboard and mouse inspect the actual evidence cards")
		press(KEY_E)
		check(game.mode=="proof" and game.story.data.arc==2 and board.selected==[0,1],"mismatch preserves the board and objective")
		check(board.status.text.contains("trei cuie"),"feedback describes the mismatched marks")
		await shot("02-footprints-mismatch")
		click(board.cards[2])
		await shot("03-footprints-comparison")
		press(KEY_R)
		check(board.aid.text==game.story.task().words and not game.voice.playing,"muted testimony still has exact captions")
		press(KEY_F2)
		press(KEY_R)
		check(game.voice.playing and game.voice.actor==null,"footprints testimony uses narration, not a bystander")
		press(KEY_F2)
		check(not game.voice.playing,"mute cuts off the board’s current testimony")
		press(KEY_H)
		check(board.aid.text==board.case_data.hints[0],"help starts with a nudge")
		press(KEY_H)
		press(KEY_H)
		check(board.aid.text==board.case_data.hints[2],"explicit solution is accessible")
		click(board.submit_button)
		var loaded := Journey.new()
		check(game.mode=="walk" and game.story.data.arc==3 and game.story.data.gold==0,
			"correct proof advances once without a new reward")
		check(loaded.resume(SLOT) and loaded.data.arc==3 and loaded.goal()=="mill",
			"next load restores the Ionuț objective")
		await shot("04-next-objective")
	await further_boards()
	var tally := Journey.Secrets.inspect('toader','masa',{'clues':Journey.Secrets.CLUES.values()})
	game._open_proof(tally,func(): pass)
	if game.muted: press(KEY_F2)
	press(KEY_R)
	check(game.proof_board.aid.text==tally.words and game.voice.playing and game.voice.actor==null,
		"tally caption keeps Grigore’s label but replays the original narration")
	game._walk()
	check(game.voice.stream==null,"leaving evidence clears the testimony")
	DirAccess.remove_absolute(SLOT)
	game.free()
	print("Evidence board failures: %d"%failures)
	quit(1 if failures else 0)
