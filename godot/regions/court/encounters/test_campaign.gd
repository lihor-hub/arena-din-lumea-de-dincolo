extends SceneTree
## Verifies the production ledger encounter, retreat, and one payout in a private save.

const Game = preload('res://campaign.gd')
const Journey = preload('res://journey.gd')
const Story = preload('res://regions/court/story.gd')
const BoutTest = preload('res://regions/court/encounters/test_bout.gd')
const SLOT := 'user://court-encounter-fixture.json'
const ID := 'court.ledger_guard'

var game := Game.new()
var failures := 0

func _initialize() -> void:
	call_deferred('run')

func check(ok: bool, label: String) -> bool:
	if not ok:
		failures += 1
		push_error('FAIL '+label)
	return ok

func press(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	root.push_input(event)
	var release:=InputEventKey.new()
	release.keycode=key
	root.push_input(release)

func find_bout() -> Node3D:
	for child in game.get_children():
		if child.has_signal('finished') and child.has_method('simulate'): return child
	return null

func walk_to(site: String) -> bool:
	if not game.route_to(site): return false
	for i in 5600:
		if game.valley.nearby==site: return true
		if game.valley.route.is_empty(): return false
		game.valley._physics_process(1.0/120.0)
	return false

func capture(label: String) -> void:
	var folder := OS.get_environment("COURT_CAPTURES")
	if folder.is_empty(): return
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(folder.path_join(label+".png"))==OK,"save "+label+" capture")

func run() -> void:
	var initial := Journey.new()
	initial.data.eve = Journey.Midsummer.STEPS.size()
	initial.data.q = Journey.Tale.STEPS.size()
	for step in Journey.Tale.STEPS:
		if step.has('boss'): initial.data.gold += 25
	initial.data.style=2
	initial.data.choices = {'9':1,'17':1,'19':0}
	initial.data.decisions = {'15':1}
	initial.start_bells()
	for id in ['valley.wreath','valley.toader','valley.luca','valley.loom','valley.slate']:
		initial.resolve_bell(id,0)
	check(initial.travel_bells('market') == 'court.entry','enter court through the shipped portal')
	for id in Story.EVENTS:
		if id==ID: break
		if Journey.Bells.available(initial.data,id):
			initial.resolve_bell(id,2 if id=='court.belfry' else 0)
	var balance: int = initial.data.gold
	check(initial.save(Journey.SITES.market,SLOT),'write private fixture save')
	game.slot = SLOT
	root.add_child(game)
	game.valley.set_physics_process(false)
	game._toggle_sound()
	check(game.has_save,'valid pre-bout campaign save loaded')
	game._begin()
	var answers: Array = []
	game.bell_resolved.connect(func(id: String, answer: int) -> void:
		if id == ID: answers.append(answer))
	if not check(walk_to(ID),'walk to the production encounter'):
		quit(failures)
		return
	for turn in 32:
		game.valley.yaw = turn*TAU/32
		game.valley._update_camera(1)
		if game.valley.boom_length >= .72 and game.valley.boom_length < 1.65: break
	check(game.valley.boom_length >= .72 and game.valley.boom_length < 1.65,"approach the ledger along a wall")
	press(KEY_E)
	check(not game.valley.hero.body.visible,"short camera boom keeps hero geometry out of the dialogue")
	await capture("dialogue")
	check(game.bell_page == ID and game.mode == 'dialogue','approach and interact through normal campaign input')
	press(KEY_ENTER)
	var bout := find_bout()
	if not check(bout != null and game.mode == 'court_combat' and not game.valley.is_inside_tree(),'choice runs the real combat scene'):
		quit(failures)
		return
	bout.begin()
	check(not bout.screen.feedback.text.contains(bout.spec.objective),"objective appears once")
	await capture("bout")
	press(KEY_ESCAPE)
	check(bout.state == "pause","Escape pauses the encounter before retreat")
	bout.screen.leave.pressed.emit()
	await process_frame
	await process_frame
	check(answers.is_empty() and game.story.data.gold == balance and game.mode == 'walk','retreat resumes exploration without an award')
	check(game.valley.is_inside_tree() and game.valley.region != null and game.valley.nearby == ID,'retreat restores the active floor')
	game.valley._update_camera(1)
	check(not game.valley.hero.body.visible,"short camera boom keeps hero geometry out of exploration after retreat")
	await capture("retreat")
	press(KEY_E)
	press(KEY_ENTER)
	bout = find_bout()
	if not check(bout != null,'retry via the same interaction'):
		quit(failures)
		return
	bout.set_physics_process(false)
	press(KEY_ENTER)
	BoutTest.play_unarmed_group(bout)
	check(bout.result=='counterplay','deliver both sets of papers without touching the guards')
	press(KEY_ENTER)
	bout.exit()
	await process_frame
	await process_frame
	check(game.mode == 'walk' and answers == [1], 'nonlethal result uses the declared alternate choice once')
	var reload := Journey.new()
	check(reload.resume(SLOT) and reload.data.bells.events.get(ID) == 1 and reload.data.gold == balance+16,'validated save contains outcome and one reward')
	check(reload.data.decisions == initial.data.decisions and reload.data.choices == initial.data.choices and reload.data.bells.anchor == 'court.entry','old choices and arrival anchor preserved')
	press(KEY_E)
	check(find_bout() == null and answers.size() == 1 and game.story.data.gold == balance+16,'completed event cannot replay for coins')
	game.queue_free()
	await process_frame
	await process_frame
	print('Court encounter campaign fixture failures=',failures)
	quit(failures)
