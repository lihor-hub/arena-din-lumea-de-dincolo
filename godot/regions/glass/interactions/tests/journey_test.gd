extends SceneTree
## Full campaign bridge with an isolated XDG_DATA_HOME.
## godot --headless -s regions/glass/interactions/tests/journey_test.gd -- <0|1|2>
## 0: high after the hospice. 1: play the hospice, then the mine. 2: a historical rescue.

const Game = preload('res://campaign.gd')
const Journey = preload('res://journey.gd')
const Bells = Journey.Bells
const Activities = preload('res://regions/glass/interactions.gd')
const Solutions = preload('res://regions/glass/interactions/tests/activity_test.gd')
const Fixture = preload('res://regions/glass/story/tests/fixture.gd')
const SLOT := 'user://test-glass-activities.json'
const DT := 1.0/120.0

var game := Game.new()
var failures:=0
var checks:=0
var resolved: Array[String] = []
var keys:=0
var walk_ticks:=0

func _initialize() -> void:
	call_deferred('run')

func check(ok: bool, label: String) -> bool:
	checks+=1
	if not ok:
		failures+=1
		push_error('FAIL '+label)
	return ok

func push(key: Key) -> void:
	keys+=1
	var ev:=InputEventKey.new()
	ev.keycode=key
	ev.pressed=true
	root.push_input(ev,true)
	ev.pressed=false
	root.push_input(ev,true)

func walk_to(site: String) -> bool:
	if game.valley.nearby==site: return true
	if not check(game.route_to(site),'plot '+site): return false
	for i in 12000:
		if game.valley.nearby==site: return true
		if game.valley.route.is_empty(): break
		game.valley._physics_process(DT)
		walk_ticks+=1
	return check(false,'reach '+site+' from '+game.valley.nearby)

func start(id: String) -> Control:
	if not walk_to(Bells.event(id).at): return null
	push(KEY_E)
	for i in 8:
		if game.mode!='dialogue': break
		push(KEY_E) # Any authored lead-in before the board.
	if not check(game.mode=='bell_activity','campaign opens '+id): return null
	for child in game.ui.page.get_children():
		if child.has_method('key_action') and child.get('sim')!=null:
			push(KEY_E) # Open the board after its intro; record still unchanged.
			return child
	check(false,'find simulated board '+id)
	return null

func solve_light(id: String, solutions: Array) -> bool:
	var view:=start(id)
	if view==null: return false
	push(KEY_E)
	check(not view.sim.message.is_empty() and not game.story.data.bells.events.has(id),'wrong circuit does not resolve '+id)
	for solution: Dictionary in solutions:
		for cell: Vector2i in solution:
			for i in absi(view.cursor.x-cell.x): push(KEY_D if view.cursor.x<cell.x else KEY_A)
			for i in absi(view.cursor.y-cell.y): push(KEY_S if view.cursor.y<cell.y else KEY_W)
			if not check(view.cursor==cell,'keyboard reaches the selected device'): return false
			for turns in 3:
				if view.sim.dirs[cell]==solution[cell]: break
				push(KEY_SPACE)
		if not check(view.sim.ready(),'all terminals lit '+id): return false
		push(KEY_E)
	check(view.sim.finished and not game.story.data.bells.events.has(id),'explicit seal still required '+id)
	push(KEY_E)
	while game.mode=='dialogue': push(KEY_E)
	return check(game.story.data.bells.events.get(id,-1)==0,'real journey recorded '+id)

func reload() -> bool:
	game._title()
	if not check(game.has_save,'slot reloads through Campaign and Journey'): return false
	push(KEY_ENTER)
	return check(game.mode=='walk' and game.story.data.bells.anchor=='glass.entry','returns to the saved landing')

func run() -> void:
	var args:=OS.get_cmdline_user_args()
	var route:=int(args[0]) if not args.is_empty() else 0
	if not check(not Bells.event(Activities.CLIMB).is_empty() and not Bells.event(Activities.HOSPICE).is_empty(),'register the activity events first; see README'):
		game.free()
		quit(1)
		return
	root.size=Vector2i(1280,720)
	var fixture:=Journey.new()
	fixture.data=Fixture.save({'style':route,'sealed':route%2==1,'fate':'legacy','married':false})
	fixture.travel_bells('copper.glass')
	var b: Dictionary=fixture.data.bells
	if route==2:
		b.events.merge({'glass.shelter':0,'glass.reflection':0,Activities.RESCUE:0})
	else:
		check(Fixture.prefix(fixture.data,Activities.HOSPICE if route==1 else Activities.CLIMB),'prepare the upstream Glass events')
	var gold: int=fixture.data.gold
	if not check(Journey.valid(fixture.data) and fixture.save(Vector3.ZERO,SLOT),'fixture record is valid'):
		game.free()
		quit(1)
		return
	game.slot=SLOT
	root.add_child(game)
	game.valley.set_physics_process(false)
	game._toggle_sound()
	game.bell_resolved.connect(func(id: String, _answer: int): resolved.append(id))
	push(KEY_ENTER)
	if route==2:
		check(not Bells.available(game.story.data,Activities.RESCUE),'an old rescue is not staged again')
		check(game.story.data.bells.events[Activities.RESCUE]==0 and game.story.data.choices==fixture.data.choices,'old result and choices preserved')
		check(not Activities.try_start(game,Activities.RESCUE),'direct hook also refuses an already-completed rescue')
		return finish()
	if route==1:
		if not solve_light(Activities.HOSPICE,Solutions.HOSPICE): return finish()
		if not prepare(Activities.CLIMB): return finish()
	var climb:=start(Activities.CLIMB)
	if climb==null: return finish()
	for key in [KEY_A,KEY_A,KEY_W]: push(key)
	check(climb.sim.slips==1,'failed step recovered inside board')
	push(KEY_ESCAPE)
	check(game.mode=='walk' and not game.story.data.bells.events.has(Activities.CLIMB),'escape returns without durable outcome')
	if not reload(): return finish()
	climb=start(Activities.CLIMB)
	if climb==null: return finish()
	check(climb.sim.at==climb.Ascent.START and climb.sim.hospice_lit and climb.sim.short_rope,'fresh climb gives the lit shelter and Veta’s shorter rope')
	check(play_climb(climb,route,push),'climb follows the route with its saved equipment')
	check(climb.sim.result()==route and not game.story.data.bells.events.has(Activities.CLIMB),'arrival still provisional')
	push(KEY_C)
	while game.mode=='dialogue': push(KEY_E)
	check(game.story.data.bells.events.get(Activities.CLIMB,-1)==route,'saved the chosen exit only')
	if not reload() or not prepare(Activities.RESCUE): return finish()
	if not solve_light(Activities.RESCUE,Solutions.RESCUE): return finish()
	if not reload(): return finish()
	check(game.story.data.bells.events.get(Activities.CLIMB,-1)==route and game.story.data.bells.events.get(Activities.RESCUE,-1)==0,'reloaded both outcomes')
	check(resolved.count(Activities.CLIMB)==1 and resolved.count(Activities.RESCUE)==1,'each result emitted once')
	check(game.story.data.gold==gold and game.story.data.style==route and game.story.data.choices==fixture.data.choices and game.story.data.decisions==fixture.data.decisions,'board outcomes did not change unrelated progress')
	finish()

static func play_climb(view: Control, route: int, press: Callable) -> bool:
	var sim = view.sim
	var high := [KEY_W,KEY_W,KEY_W,KEY_W,KEY_W]
	var low := [KEY_A,KEY_A,KEY_W,KEY_W,KEY_D,KEY_D,KEY_D,KEY_D,KEY_W,KEY_W]
	var moves := {KEY_W:Vector2i.UP,KEY_A:Vector2i.LEFT,KEY_D:Vector2i.RIGHT}
	for key in high if route==0 else low:
		if sim.in_fog():
			press.call(key)
			press.call(KEY_1+(sim.keepsake+1)%3)
			if not sim.in_fog(): return false
			press.call(KEY_1+sim.keepsake)
			if sim.in_fog(): return false
		if sim.TILES[sim.at][0]==3: press.call(KEY_E)
		var next: Vector2i=sim.at+moves[key]
		if not sim.TILES.has(next): return false
		for breath in 12:
			if sim.stress(next)<=sim.grip: break
			press.call(KEY_E)
		press.call(key)
		if sim.at!=next: return false
	return sim.result()==route

func prepare(id: String) -> bool:
	if not check(Fixture.prefix(game.story.data,id,{'glass.veta':0,'glass.pass_guard':2,'glass.guardian':2,'glass.mine_guard':2}),'prepare the intervening story before '+id): return false
	game.valley.region.restore(game.story.data)
	return check(game._save(),'write the scoped continuation fixture')

func finish() -> void:
	print('Glass campaign: %d checks, %d failures; %d viewport keys, %.1f simulated walking seconds'%[checks,failures,keys,walk_ticks*DT])
	quit(int(failures!=0))
