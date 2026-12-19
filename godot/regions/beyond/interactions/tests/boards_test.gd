extends SceneTree
## Run in an imported private Godot copy: godot --headless -s regions/beyond/interactions/tests/boards_test.gd -- <0|1|2>
## Requires Campaign's BeyondInteractions.try_start hook. Starts from a legacy Glass completion.

const Game = preload('res://campaign.gd')
const Journey = preload('res://journey.gd')
const Bells = Journey.Bells
const Loom = preload('res://regions/beyond/interactions/loom.gd')
const Crossing = preload('res://regions/beyond/interactions/crossing.gd')
const SLOT := 'user://test-beyond-boards.json'
const LOOM := 'beyond.table'
const PARLEY := 'beyond.parley'

var game := Game.new()
var failures := 0
var checks := 0
var resolved: Array[String] = []
var keys := 0
var clicks := 0

func _initialize() -> void:
	call_deferred('run')

func check(ok: bool, label: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		push_error('FAIL '+label)
	return ok

func press(key: Key) -> void:
	keys += 1
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	root.push_input(event)
	var release := InputEventKey.new()
	release.keycode = key
	root.push_input(release)

func click(button: Button) -> void:
	clicks += 1
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = button.get_global_rect().get_center()
	event.pressed = true
	root.push_input(event,true)
	var release := event.duplicate() as InputEventMouseButton
	release.pressed = false
	root.push_input(release,true)

func walk_to(id: String) -> bool:
	if not check(game.route_to(id),'route to '+id): return false
	for i in 5600:
		if game.valley.nearby == id: return true
		if game.valley.route.is_empty(): break
		game.valley._physics_process(1.0/120.0)
	return check(false,'reach '+id)

func write_fixture(style: int, already_done: bool) -> bool:
	var fixture := Journey.new()
	var d := fixture.data
	d.q = Journey.Tale.STEPS.size()
	d.eve = Journey.Midsummer.STEPS.size()
	d.style = style
	d.vow = 0
	d.choices = {'9':style%2,'17':style%2,'19':style%2}
	d.decisions = {'15':style%2}
	for step in Journey.Tale.STEPS:
		if step.has('boss'): d.gold += 25
	var record := {
		'valley.wreath':0,'valley.toader':0,'valley.loom':0,'valley.luca':0,'valley.slate':0,
		'court.costea':0,'court.mircea':0,'court.register':0,'court.watch':style%2,
		'copper.names':0,'copper.toll':0,'copper.forge':style%2,'copper.trail':0,
		'glass.shelter':0,'glass.reflection':0,'glass.luca':0,'glass.brothers':style%2,
		'beyond.threshold':0,
	}
	if already_done:
		record.merge({'beyond.table':0,'beyond.name':1,'beyond.vigil':0,'beyond.sanziana':0,'beyond.iovan':0,'beyond.parley':style%2,
			'valley.reunion':0,'valley.lucahome':0,'valley.oath':2,'valley.after':0})
	else: record['beyond.well']=0
	d.bells = {'active':true,'tracking':true,'events':record,'region':'beyond','floor':'village','anchor':'beyond.entry'}
	return check(Journey.valid(d) and fixture.save(Vector3.ZERO,SLOT),'write legacy fixture')

func reload() -> bool:
	game._title()
	game._begin()
	return check(game.valley.region != null and game.valley.nearby == 'beyond.entry','reload lands at entry, not on a board')

func board(id: String) -> Control:
	if not walk_to(Bells.event(id).at): return null
	press(KEY_E)
	for _page in Bells.page(game.story.data,id).get('lead_in',[]): press(KEY_E)
	if not check(game.mode=='bell_activity','mount board '+id): return null
	press(KEY_E)
	return game.ui.page.get_child(0)

func talk(id: String, answer := 0) -> bool:
	if not walk_to(Bells.event(id).at): return false
	press(KEY_E)
	for _page in Bells.page(game.story.data,id).get('lead_in',[]): press(KEY_E)
	if not check(game.mode=='dialogue','open dialogue '+id): return false
	press(KEY_1 + answer if Bells.event(id).has('choices') else KEY_E)
	for _line in Bells.REGIONS.beyond.story.reaction(id,answer,game.story.data): press(KEY_E)
	return check(game.mode=='walk' and game.story.data.bells.events.get(id,-1)==answer,'commit dialogue '+id)

func sample(sim: RefCounted, mask: int) -> Array:
	var row := []
	for i in Loom.WIDTH:
		var side := 1 if mask & (1<<i) else -1
		if sim.required(i) not in [0,side]: return []
		if i >= 2 and row[i-1]==side and row[i-2]==side: return []
		row.append(side)
	return row

func viable_picks() -> void:
	var sim := Loom.new()
	var rows := [[]]
	for row in Loom.PICKS.size():
		var outcomes := {}
		for previous: Array in rows:
			sim.cloth.resize(row)
			if row > 0: sim.cloth[row-1] = previous
			var options := 0
			for mask in range(1<<Loom.WIDTH):
				var candidate := sample(sim,mask)
				sim.pick = Array(range(Loom.WIDTH)).map(func(i: int): return 1 if mask & (1<<i) else -1)
				check(candidate.is_empty()==not sim.verdict().is_empty(),'loom constraints row %d mask %d'%[row,mask])
				if candidate.is_empty(): continue
				options += 1
				outcomes[candidate] = true
			check(options>1,'every reachable prefix keeps choice of stitches')
		rows = outcomes.keys()

func input_pick(view: Control, mouse: bool) -> void:
	var sim: RefCounted = view.sim
	var row: Array = []
	for mask in range(1<<Loom.WIDTH):
		row = sample(sim,mask)
		if not row.is_empty(): break
	for i in Loom.WIDTH:
		var column: int = sim.cursor
		var up: bool = row[column]==1
		if mouse: click(view.tabs[2*column+(0 if up else 1)])
		else: press(KEY_W if up else KEY_S)
	press(KEY_E)

func loom_route() -> bool:
	var view := board(LOOM)
	if view == null: return false
	press(KEY_E)
	check(view.sim.cloth.is_empty() and not view.sim.message.is_empty(),'empty pick rejected in place')
	for i in Loom.WIDTH: press(KEY_W)
	press(KEY_E)
	check(view.sim.cloth.is_empty() and view.sim.message.contains('firul'),'bad alignment rejected')
	press(KEY_U)
	check(view.sim.pick.back()==0,'undo only the last stitch')
	press(KEY_R)
	press(KEY_H)
	check(view.help_on and view.notice.text.contains('ochiurile'), 'keyboard toggles the loom hint')
	press(KEY_H)
	await process_frame
	check(view.tabs[0].size.x <= 82 and view.tabs[0].size.y <= 50, 'two-line stitches fit (%s)' % view.tabs[0].size)
	input_pick(view,true)
	check(view.sim.cloth.size()==1,'mouse stitches commit the first row locally')
	press(KEY_ESCAPE)
	var saved := Journey.new()
	check(saved.resume(SLOT) and not saved.data.bells.events.has(LOOM),'closed loom leaves the disk untouched')
	view = board(LOOM)
	if not check(view!=null and view.sim.cloth.is_empty(),'reopens from an unworked cloth'): return false
	for i in Loom.MAIN: input_pick(view,false)
	if not check(view.sim.finished() and not game.story.data.bells.events.has(LOOM),'five rows are ready but unsaved'): return false
	press(KEY_F)
	check(not view.sim.finished(),'open the optional eyelet')
	press(KEY_F)
	check(view.sim.finished(),'decline the optional eyelet without losing rows')
	press(KEY_F)
	input_pick(view,false)
	check(view.sim.finished() and view.sim.cloth.size()==6,'optional eyelet complete')
	press(KEY_E)
	return check(game.story.data.bells.events.get(LOOM,-1)==0 and resolved.count(LOOM)==1,'confirm loom once') and reload()

func trial(view: Control) -> void:
	press(KEY_C)
	check(not game.story.data.bells.events.has(PARLEY),'cannot confirm untested terms')
	press(KEY_D)
	press(KEY_D)
	press(KEY_D)
	press(KEY_D)
	check(view.sim.tokens[0]==Vector2i(4,1),'raised crossing blocks without a penalty')
	press(KEY_A)
	press(KEY_E)
	for i in 3: press(KEY_D)
	check(view.sim.waiting_choice() and view.sim.phase,'complete trial without the name-pin')

func move_keys(sequence: String) -> void:
	for symbol in sequence:
		press({'a':KEY_A,'d':KEY_D,'w':KEY_W,'s':KEY_S,'e':KEY_E,'q':KEY_Q}[symbol])

func parley_route(answer: int, block_save: bool) -> bool:
	var view := board(PARLEY)
	if view == null: return false
	move_keys('dde')
	press(KEY_ESCAPE)
	var cancelled := Journey.new()
	check(cancelled.resume(SLOT) and not cancelled.data.bells.events.has(PARLEY),'leave the model without touching the old save')
	view = board(PARLEY)
	if not check(view!=null and not view.sim.phase and view.sim.branch<0,'return to the model with the pin not yet drawn'): return false
	trial(view)
	await process_frame
	click(view.offers[0])
	if not check(view.sim.branch==0,'mouse chooses the aramă test'): return false
	move_keys('dde')
	press(KEY_S)
	check(view.sim.tokens[0]==Vector2i(3,1) and view.sim.weight==1,'load preserves weight after wrong bridge')
	press(KEY_U)
	check(view.sim.weight==0,'undo reverses a pickup')
	press(KEY_R)
	move_keys('dedess') # Lower I and take the weight across.
	move_keys('eddwwe') # Lower II, take the weight to the scale.
	move_keys('ssde') # Record the paid day in the open ledger.
	# Return from the ledger to the exit, using the same lowered bridge.
	move_keys('awwd')
	if not check(view.sim.done() and not game.story.data.bells.events.has(PARLEY),'paid terms tested, not committed'): return false
	if answer==1:
		press(KEY_N)
		check(view.sim.waiting_choice() and view.sim.tile(view.sim.tokens[0])=='e','return to the completed pin trial without writing the paid test')
		press(KEY_2)
		move_keys('ddd')
		check(view.sim.tokens[0]==Vector2i(3,1),'unmanned grinda is blocked')
		move_keys('qdwqdq')
		press(KEY_S)
		check(view.sim.tokens[1]==Vector2i(2,4),'cannot pull the bridge out from under Iovan')
		move_keys('qddeas') # Iovan lights his lamp, then holds the far pedal for Zmeul.
		move_keys('qsddddedw')
		# Zmeul lights his lamp at x6, then holds the far pedal at x7.
		if not check(view.sim.tokens[1]==Vector2i(7,4) and view.sim.lamps==[true,true],'partners exchange, both lamps lit'): return false
		move_keys('qwddddqsdd')
		if not check(view.sim.done(),'both volunteers reached their shelters'): return false
	if block_save:
		var pending := ProjectSettings.globalize_path(SLOT+'.new')
		check(DirAccess.make_dir_absolute(pending)==OK,'inject write failure in private slot')
		press(KEY_C)
		var saved := Journey.new()
		check(game.mode=='bell_retry' and saved.resume(SLOT) and not saved.data.bells.events.has(PARLEY),'failed atomic write preserves choice and old file')
		check(DirAccess.remove_absolute(pending)==OK,'remove owned blocker')
		press(KEY_ENTER)
	else: press(KEY_C)
	return check(game.story.data.bells.events.get(PARLEY,-1)==answer and resolved.count(PARLEY)==1,'confirm selected terms once') and reload()

func achim_shortcut() -> void:
	var crossing := Crossing.new(true)
	crossing.trial_done = true
	crossing.choose(0)
	for cell in [Vector2i(1,2),Vector2i(1,3),Vector2i(2,3)]: crossing.move(cell)
	crossing.use()
	check(crossing.plank,'heard Achim: can shore up the loose plank')
	for cell in [Vector2i(1,3),Vector2i(1,2),Vector2i(1,1),Vector2i(2,1),Vector2i(3,1)]: crossing.move(cell)
	crossing.use()
	for cell in [Vector2i(2,1),Vector2i(1,1),Vector2i(1,2),Vector2i(1,3),Vector2i(2,3)]: crossing.move(cell)
	check(crossing.tokens[0]==Vector2i(2,3) and crossing.weight==1 and not crossing.phase,'repaired plank opens a second loaded path without throwing the first lever')
	for cell in [Vector2i(3,3),Vector2i(4,3),Vector2i(5,3),Vector2i(5,2),Vector2i(5,1)]: crossing.move(cell)
	crossing.use()
	check(crossing.weight==2,'the shortcut reaches the scale')

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var style := int(args[0]) if not args.is_empty() else 0
	root.size = Vector2i(1280,720)
	viable_picks()
	achim_shortcut()
	if not write_fixture(style,false):
		quit(1)
		return
	game.slot = SLOT
	root.add_child(game)
	game.valley.set_physics_process(false)
	game._toggle_sound()
	game.bell_resolved.connect(func(id: String,_answer: int): resolved.append(id))
	game._begin()
	if not await loom_route():
		quit(1)
		return
	for id in ['beyond.name','beyond.promise','beyond.sanziana','beyond.iovan']:
		if not talk(id):
			quit(1)
			return
	# Stand-alone board probe: the real combat and choices are covered by the chapter walks.
	for id in ['beyond.sluice','beyond.life','beyond.pages','beyond.wall','beyond.death','beyond.bell']:
		var answer := 1 if Bells.event(id).has('combat') else 0
		if not check(game.story.resolve_bell(id,answer),'settle prerequisites to isolate parley: '+id):
			quit(1)
			return
	if not (game._save() and reload()) or not await parley_route(style%2,style!=0):
		quit(1)
		return
	check(Bells.Home.can_covenant(game.story.data),'selected terms still unlock Covenant')
	check(game.story.data.bells.events.get(LOOM,-1)==0 and game.story.data.bells.events.get(PARLEY,-1)==style%2,'both confirmed results persist after reload')
	check(game.story.data.choices['19']==style%2 and game.story.data.decisions['15']==style%2,'older choices preserved')
	if write_fixture(style,true) and reload():
		check(not Bells.available(game.story.data,LOOM) and not Bells.available(game.story.data,PARLEY),'completed legacy boards do not replay')
		if walk_to('beyond.home'):
			press(KEY_E)
			for frame in 300:
				if game.mode!='bell_loading': break
				await process_frame
			check(game.mode=='walk' and game.story.data.bells.region=='valley','old home route still works after the oath')
			press(KEY_E)
			for frame in 300:
				if game.mode!='bell_loading': break
				await process_frame
			check(game.mode=='walk' and game.story.data.bells.region=='beyond' and game.valley.nearby=='beyond.home','old home route still re-enters Beyond')
	print('BEYOND BOARDS style=%d checks=%d fails=%d keys=%d mouse=%d' % [style,checks,failures,keys,clicks])
	quit(int(failures>0))
