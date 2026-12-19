extends SceneTree
## Run with a private XDG_DATA_HOME and the Campaign hook documented in CONTRACT.md.

const Game = preload('res://campaign.gd')
const Journey = preload('res://journey.gd')
const Activity = preload('res://regions/copper/interactions.gd')
const SLOT := 'user://test-copper-interactions.json'
const DT := 1.0/120.0

var game := Game.new()
var failures := 0
var checks := 0
var ticks := 0
var presses := 0
var clicks := 0
var resolutions: Dictionary

func _initialize() -> void:
	call_deferred('run')

func check(ok: bool, label: String) -> bool:
	checks+=1
	if not ok:
		failures+=1
		push_error('FAIL '+label)
	return ok

func key(code: Key) -> void:
	presses+=1
	var event:=InputEventKey.new()
	event.keycode=code
	event.pressed=true
	root.push_input(event,true)
	var up:=InputEventKey.new()
	up.keycode=code
	root.push_input(up,true)

func click(button: Button) -> void:
	clicks+=1
	var location := button.get_global_rect().get_center()
	for down in [true,false]:
		var tap:=InputEventMouseButton.new()
		tap.pressed=down
		tap.position=location
		tap.global_position=location
		tap.button_index=MOUSE_BUTTON_LEFT
		root.push_input(tap,true)

func walk(site: String) -> bool:
	if not check(game.route_to(site),'plot '+site): return false
	for i in 5600:
		if game.valley.nearby==site: return true
		if game.valley.route.is_empty(): break
		game.valley._physics_process(DT)
		ticks+=1
	return check(false,'reach '+site)

func board(id: String) -> Control:
	var event:=Journey.Bells.event(id)
	if not check(not event.is_empty(),'registered '+id): return null
	if not walk(event.at): return null
	key(KEY_E)
	if not check(game.mode=='bell_activity','activity intercept %s (got %s %s)'%[id,game.mode,game.bell_page]): return null
	var view:=game.ui.page.get_child(0)
	key(KEY_E)
	return view

func reload() -> bool:
	var old: Dictionary=game.story.data.bells.events.duplicate()
	var anchor: String=game.story.data.bells.anchor
	game._title()
	if not check(game.has_save,'disk reload available'): return false
	game._begin()
	return check(game.story.data.bells.events==old and game.valley.nearby==anchor,'reload preserves decisions and safe arrival '+anchor)

func check_landscape(convoy: int, sluice: int) -> void:
	if not game.valley.region.spec.has('scene'): return # A plain floor is enough for the event fixture.
	var floodplain: Node=game.valley.region.find_child('CampiaDeArama',true,false)
	if not check(floodplain!=null and floodplain.get_script()!=null,'authored floodplain mounted'): return
	check(floodplain.get('convoy')==convoy and floodplain.get('sluice')==sluice,'world reads both decisions')
	if sluice>=0:
		check(floodplain.has_node('Water among the reeds')==(sluice==1),'reedbed water matches repaired or diverted route')

func water(id: String, result: int, waves: Array) -> bool:
	var view=board(id)
	if view==null: return false
	var is_sluice:=id=='copper.sluice'
	if is_sluice: click(view.plans[result])
	key(KEY_H)
	check(not view.notice.text.is_empty(),'independent textual hint')
	key(KEY_E)
	check(view.sim.pulse()==0 and not view.sim.warning.is_empty(),'unsafe wave stopped before commitment')
	key(KEY_R)
	if is_sluice: check(view.sim.plan==result,'click changed the reinforcement plan')
	for stroke: Vector3i in waves:
		for i in 3:
			while view.sim.gate[i]!=stroke[i]:
				var prior: int=view.sim.gate[i]
				key(KEY_1+i)
				if not check(view.sim.gate[i]!=prior,'gate accepts keyboard'): return false
		var old_pulse: int=view.sim.pulse()
		key(KEY_E)
		if not check(view.sim.pulse()==old_pulse+1,'accepted wave %d: %s'%[old_pulse,view.sim.warning]): return false
	check(view.sim.answer()==result and not game.story.data.bells.events.has(id),'seal not written yet')
	key(KEY_U)
	key(KEY_E)
	click(view.seal)
	return check(game.mode=='walk' and resolutions.get(id,-1)==result,'mouse seals '+id)

func forge(result: int) -> bool:
	var view=board('copper.forge')
	if view==null: return false
	click(view.tiles[Vector2i(4,0)])
	check(view.sim.current.at==Vector2i(1,1) and not view.sim.notice.is_empty(),'non-adjacent click cannot teleport')
	click(view.tiles[Vector2i(0,1)])
	click(view.action)
	check(view.sim.current.closed,'clicks drive the trolley and tool')
	key(KEY_ESCAPE)
	if not check(game.mode=='walk' and not game.story.data.bells.events.has('copper.forge'),'closing workshop leaves forge unresolved'): return false
	view=board('copper.forge')
	if view==null: return false
	check(not view.sim.current.closed,'reopen a fresh workshop')
	for code in [KEY_A,KEY_E,KEY_W,KEY_E,KEY_D,KEY_D,KEY_E]: key(code)
	check(view.sim.balanced() and view.sim.current.closed,'table calibrated from viewport keys')
	if result==0:
		for code in [KEY_S,KEY_E,KEY_S,KEY_E,KEY_F]: key(code)
		if view.sim.wet:
			key(KEY_A)
			check(view.sim.current.at==Vector2i(2,2),'wet crossing stopped the sheet')
			for code in [KEY_U,KEY_U,KEY_U,KEY_U,KEY_A,KEY_S,KEY_S,KEY_E,KEY_W,KEY_D,KEY_E,KEY_S,KEY_E]: key(code)
		for code in [KEY_A,KEY_A,KEY_E]: key(code)
	else:
		for code in [KEY_D,KEY_D,KEY_S,KEY_E,KEY_S,KEY_E,KEY_W,KEY_A,KEY_E,KEY_W,KEY_D,KEY_E]: key(code)
	check(view.sim.current.result==result and not game.story.data.bells.events.has('copper.forge'),'unsealed foundry result')
	key(KEY_E)
	return check(game.mode=='walk' and resolutions.get('copper.forge',-1)==result,'legacy forge answer saved')

func legacy_data(style: int) -> Dictionary:
	var data:=Journey.new().data
	var sealed:=style%2
	data.eve=Journey.Midsummer.STEPS.size()
	data.q=Journey.Tale.STEPS.size()
	data.style=style
	data.vow=style-1
	data.choices={'9':sealed,'17':sealed,'19':sealed}
	data.decisions={'15':sealed}
	for step in Journey.Tale.STEPS:
		if step.has('boss'): data.gold+=25
	data.bells.merge({'active':true,'tracking':true,'region':'copper','floor':'foundry','anchor':'copper.entry' if sealed==0 else 'copper.well'},true)
	data.bells.events={'valley.wreath':0,'valley.toader':0,'valley.loom':0,'valley.luca':0,'valley.slate':0,'court.costea':0,'court.mircea':0,'court.register':0,'court.watch':sealed,'copper.names':0,'copper.toll':0}
	seed_prerequisites(data.bells.events,{'copper.ilinca':0,'copper.tally':0,'copper.serban':0,'copper.lucanote':0,'copper.lina':0,'copper.tracks':0,'copper.convoy_guard':2})
	return data

func seed_prerequisites(record: Dictionary, steps: Dictionary) -> void:
	# These dialogue/encounter outcomes are setup for the mechanical tests, not exercised here.
	for id in steps:
		if not Journey.Bells.event(id).is_empty(): record[id]=steps[id]

func earlier_ending(legacy: Dictionary, ending: int) -> void:
	var old:=legacy.duplicate(true)
	for id in old.bells.events.keys():
		if id.begins_with('copper.') and id not in ['copper.names','copper.toll']:
			old.bells.events.erase(id)
	old.bells.events.merge({'copper.forge':1,'copper.trail':0,'glass.shelter':0,'glass.reflection':0,'glass.luca':0,'glass.brothers':0,
		'beyond.threshold':0,'beyond.table':0,'beyond.name':0,'beyond.vigil':0,'valley.reunion':0,'valley.lucahome':0,'valley.oath':ending,'valley.after':0})
	if ending==2: old.bells.events.merge({'beyond.sanziana':0,'beyond.iovan':0,'beyond.parley':1})
	check(Journey.valid(old),'earlier final oath still validates on Copper re-entry')
	check(not Journey.Bells.available(old,'copper.convoy') and not Journey.Bells.available(old,'copper.sluice'),'earlier ending does not replay the flood')
	check(Journey.Bells.portal(old,'copper.glass')=='glass.entry','earlier onward exit stays open')

func chapter(style: int) -> void:
	var legacy:=legacy_data(style)
	if not check(Journey.valid(legacy),'fixture is a valid pre-interactions save'): return
	earlier_ending(legacy,style)
	var file:=FileAccess.open(SLOT,FileAccess.WRITE)
	file.store_string(JSON.stringify(legacy))
	file.close()
	game.slot=SLOT
	root.size=Vector2i(1280,720)
	root.add_child(game)
	game.valley.set_physics_process(false)
	game._toggle_sound()
	game.bell_resolved.connect(func(id: String, answer: int): resolutions[id]=answer)
	game._begin()
	if not check(game.valley.region!=null and game.valley.nearby==legacy.bells.anchor,'loaded copper floor from old save'): return
	var across := Journey.Bells.portal(game.story.data,legacy.bells.anchor)
	key(KEY_E)
	for frame in 300:
		if game.mode!='bell_loading': break
		await process_frame
	if not check(game.mode=='walk' and game.valley.nearby==across,'old route returns through '+across): return
	key(KEY_E)
	for frame in 300:
		if game.mode!='bell_loading': break
		await process_frame
	if not check(game.mode=='walk' and game.valley.nearby==legacy.bells.anchor,'old route re-enters Copper'): return
	check(not Activity.try_start(game,'copper.sluice'),'cannot start activity away from site')
	var convoy:=int(style>0)
	var slew:=style%2
	var first: Array = [Vector3i(1,2,1),Vector3i(1,2,1),Vector3i(2,2,1),Vector3i(2,1,1)] if convoy==0 else [Vector3i(1,2,1),Vector3i(1,2,1)]
	if not water('copper.convoy',convoy,first) or not reload(): return
	check_landscape(convoy,-1)
	seed_prerequisites(game.story.data.bells.events,{'copper.stranger':0,'copper.plate':0,'copper.halves':0,'copper.join':0,'copper.achim':0,'copper.copies':0,'copper.quarrel':0})
	if convoy==0: seed_prerequisites(game.story.data.bells.events,{'copper.braces':0})
	var reinforced := [Vector3i(3,0,1),Vector3i(3,1,1),Vector3i(2,3,0),Vector3i(3,0,0),Vector3i(3,0,1)]
	var flood := [Vector3i(2,2,0),Vector3i(2,3,0),Vector3i(1,3,0),Vector3i(2,3,0),Vector3i(2,2,0)]
	if not water('copper.sluice',slew,reinforced if slew==0 else flood): return
	check_landscape(convoy,slew)
	if not reload(): return
	check_landscape(convoy,slew)
	seed_prerequisites(game.story.data.bells.events,{'copper.guardian':2})
	if not forge(int(style==2)) or not reload(): return
	if walk('copper.forge'):
		check(not Activity.try_start(game,'copper.forge'),'completed forge cannot reopen and rewrite the result')
	for old_key in ['choices','decisions','style','vow','q','eve']:
		check(game.story.data[old_key]==legacy[old_key],'legacy value '+old_key)
	print('Copper integration style=',style,' outcomes=',resolutions,' anchor=',game.story.data.bells.anchor,' travel_sim_seconds=',ticks*DT,' keys=',presses,' clicks=',clicks)

func run() -> void:
	var args:=OS.get_cmdline_user_args()
	chapter(int(args[0]) if not args.is_empty() else 0)
	print('%d integration checks, %d failures'%[checks,failures])
	quit(int(failures>0))
