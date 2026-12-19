extends SceneTree
## Run after importing a private copy. No player save or test fixture needed.
const Game = preload('res://campaign.gd')
const Bells = Game.Bells
const Water = preload('res://regions/copper/interactions/water.gd')
const Ascent = preload('res://regions/glass/interactions/ascent.gd')
const RegionSpace = preload('res://regions/region_space.gd')
const CourtBout = preload('res://regions/court/encounters/bout.gd')
const BeyondBout = preload('res://regions/beyond/encounters/bout.gd')
const CopperBout = preload('res://regions/copper/encounters/bout.gd')
const GlassBout = preload('res://regions/glass/encounters/bout.gd')
const Fighter = preload('res://fighter.gd')
const INVESTIGATIONS := {
	'court.selvedge':[KEY_1,KEY_2,KEY_3],
	'copper.flour':[KEY_1,KEY_2,KEY_3],
	'glass.rime':[KEY_1,KEY_E,KEY_1,KEY_2,KEY_3],
	'beyond.post':[KEY_1,KEY_2,KEY_3,KEY_3],
}

var failures := 0

func _initialize() -> void:
	call_deferred('run')

func check(condition: bool, message: String) -> void:
	if condition: return
	push_error(message)
	failures+=1

func run() -> void:
	var game:=Game.new()
	game.slot='user://release-depth-unused.json'
	root.add_child(game)
	var slots: Dictionary=game.story.data.bells
	slots.active=true
	for id in Bells.Cases.CASES:
		var step:=Bells.event(id)
		var region: String=id.get_slice('.',0)
		slots.region=region
		slots.events={Bells.Cases.INTRO[region]:0}
		check(not Bells.available(game.story.data,id),id+' requires evidence')
		var proofs: Array=step.needs
		check(Bells.available(game.story.data,proofs[0]) and Bells.available(game.story.data,proofs[1]),id+' evidence independent')
		for proof in [proofs[1],proofs[0]]:
			var address:=Bells.site_address(Bells.event(proof).at)
			check(not address.is_empty(),proof+' has a map site')
			if address.is_empty(): continue
			slots.floor=address[1]
			check(game.story.resolve_bell(proof,0),proof+' collected via campaign API')
		check(Bells.available(game.story.data,id),id+' ready for ruling')
		var addresses:=Bells.site_address(step.at)
		check(not addresses.is_empty(),id+' has a witness site')
		if addresses.is_empty(): continue
		slots.floor=addresses[1]
		if INVESTIGATIONS.has(id):
			game._open_bell_event(id)
			var board=game.ui.page.get_child(0)
			board.act()
			check(game.mode=='bell_activity' and not board.proof and not slots.events.has(id),id+' cannot rule without trying the evidence')
			for key in INVESTIGATIONS[id]: board.key_action(key)
			board.act()
			check(board.proof and not slots.events.has(id),id+' proof is not a ruling')
			board.act()
			check(game.mode=='dialogue' and game.bell_page==id,id+' successful probe opens the witness’s ruling')
		else:
			game._open_bell_event(id)
			var board=game.ui.page.get_child(0)
			for prompt: Array in Game.Deduction.TESTS[id]:
				var phase: int=board.phase
				board.key_action(KEY_1+(int(prompt[2])+1)%3)
				board.act()
				check(board.phase==phase and not slots.events.has(id),id+' wrong inference cannot advance')
				board.key_action(KEY_1+int(prompt[2]))
				board.act()
				check(board.phase==phase+1,id+' evidence supports the inference')
			board.act()
			check(game.mode=='dialogue' and game.bell_page==id,id+' both inferences open the ruling')
		for answer in 2:
			slots.events.erase(id)
			check(game.story.resolve_bell(id,answer),id+' records either ruling')
			check(not game.story.resolve_bell(id,answer),id+' cannot decide twice')
			var pages:=Bells.Cases.hearing(Bells.Cases.CASES[id][4],slots.events)
			check(pages.has(Bells.Cases.report(id,answer)),id+' changes later testimony')

	for region in Bells.REGIONS:
		var entry: String=region+'.entry'
		var address:=Bells.site_address(entry)
		slots.region=region
		slots.floor=address[1]
		slots.events={Bells.Cases.INTRO[region]:0}
		var map:=RegionSpace.new()
		root.add_child(map)
		map.build(game.story.data)
		for id in Bells.Cases.events.merged(Bells.Relay.EVENTS):
			if not id.begins_with(region+'.'): continue
			var at: String=Bells.event(id).at
			check(not map.path(map.point(entry),map.point(at)).is_empty(),'work site can be reached from the landing: '+at)
		map.free()

	for id in Bells.Relay.BOARDS:
		var spec:=Bells.event(id)
		var result_id: String=id+'_done'
		var address:=Bells.site_address(spec.at)
		slots.region=address[0]
		slots.floor=address[1]
		for branch in (2 if id=='glass.beacons' else 1):
			slots.events={spec.needs[0]:branch}
			check(Bells.available(game.story.data,id) and not Bells.available(game.story.data,result_id),id+' handoff needs completed work')
			game._screen('bell_activity')
			var board:=Bells.Relay.board(id,slots.events)
			board.build(game.ui,func(_answer: int): check(game.story.resolve_bell(id,0),id+' seals using the chapter event API'),game._walk,'Test')
			board.act()
			check(not slots.events.has(id),id+' wrong initial state cannot seal')
			_solve_relay(id,board,branch)
			check(not slots.events.has(id),id+' solving does not write until sealed')
			board.act()
			check(slots.events.has(id) and Bells.available(game.story.data,result_id),id+' permits handoff after seal')
			var dest:=Bells.site_address(Bells.event(result_id).at)
			check(not dest.is_empty() and spec.at!=Bells.event(result_id).at,id+' has a distinct handoff landmark')
			slots.floor=dest[1]
			for answer in 2:
				slots.events.erase(result_id)
				check(game.story.resolve_bell(result_id,answer),id+' records either destination')
				for target in Bells.Relay.DELIVERY:
					if Bells.Relay.DELIVERY[target][0]!=result_id: continue
					var pages:=Bells.Relay.lead(target,slots.events)
					check(pages[0].words==Bells.Relay.DELIVERY[target][2+answer],id+' later chapter carries the chosen consequence')

	var normal:=Water.new(Water.SLUICE)
	var moved:=Water.new(Water.SLUICE,true)
	normal.choose_plan(0)
	moved.choose_plan(0)
	check(moved.reeds_limit()==normal.reeds_limit()+2,'relocated supplies change sluice capacity')
	check(Ascent.new(false,false,false,0,true).rope_hold()>Ascent.new().rope_hold(),'ridge rigging changes strain')
	var court:=CourtBout.new()
	slots.events={'court.measure':1}
	court.configure('bell',game.story.data)
	root.add_child(court)
	court.state='play'
	court.hero.position=court.marks[0].position+Vector3(.65,0,0)
	check(court.interact() and court.secured[0] and not court.secured[1],'the night watch key opens only the west latch')
	court.free()
	var beyond:=BeyondBout.new()
	slots.events={'beyond.flats':1}
	beyond.configure('sluice',game.story.data)
	root.add_child(beyond)
	beyond.state='play'
	beyond.hero.position=beyond.stations[0].position+Vector3(.65,0,0)
	check(beyond.interact() and beyond.secured[0] and not beyond.secured[1],'drainage releases the left nail without solving the other')
	beyond.free()

	for spec in [[CopperBout,'levee'],[GlassBout,'pass'],[BeyondBout,'ledger']]:
		var bout=spec[0].new()
		bout.configure(spec[1],game.story.data)
		root.add_child(bout)
		var foe=bout.foes[0]
		var hero=bout.hero
		bout._wind_cut(foe)
		bout._tell(foe)
		check(foe.tell.text.contains(bout.spec.riposte),spec[1]+' advertises the counter')
		var cut: Dictionary={'at':Vector3.ZERO,'guard':false}
		var hp: int=foe.rig.hp
		bout._hit(hero,foe,cut)
		check(foe.rig.hp==hp and hero.rig.state=='parried',spec[1]+' counters an attack into the tell')
		foe.rig.strike(Fighter.COMMITTED)
		hero.rig.ward_left=1.0
		hp=hero.rig.hp
		bout._hit(foe,hero,cut)
		check(hero.rig.ward_left==0.0 and hero.rig.hp==hp-foe.rig.cut_damage(),spec[1]+' pierces the magic shield')
		hp=hero.rig.hp
		bout._hit(foe,hero,{'at':Vector3.ZERO,'guard':true})
		check(hero.rig.hp==hp and foe.rig.state=='parried',spec[1]+' can be parried with a blade')
		foe.intent=0
		hp=foe.rig.hp
		bout._hit(hero,foe,cut)
		check(foe.rig.hp<hp,spec[1]+' can be punished after the parry')
		bout.free()

	var container:=SubViewportContainer.new()
	root.add_child(container)
	var viewport:=SubViewport.new()
	container.add_child(viewport)
	var camera:=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=10.0
	viewport.add_child(camera)
	camera.make_current()
	var stage:=Node3D.new()
	viewport.add_child(stage)
	var at:=Vector3(0,0,-5)
	var caption:=CourtBout.Stage.signpost(stage,at,'Frâna convoiului','fff3d4',21)
	var threat:=CourtBout.Stage.signpost(stage,at,'Pregătește tăietura','fff3d4',21,true)
	for height in [360,720]:
		viewport.size=Vector2i(roundi(height*16.0/9.0),height)
		caption._process(0.)
		var projection:=viewport.get_screen_transform()
		var pixels: float=(projection*camera.unproject_position(at)).distance_to(projection*camera.unproject_position(at+Vector3.UP))
		check(pixels>0.0 and pixels*caption.pixel_size*caption.font_size>=14.99,'caption maintains 15px em at %d px height'%height)
		check(threat.position.is_equal_approx(at) and (caption.position.y-at.y)*pixels>=18.99,'station stacks clear without displacing the combat tell')
	container.free()

	var symbols: String='←↑→↓−┼╱╲▪▰▶◀◆◇◎●◫✓'
	var fonts: Array[Font]=[game.ui.Title,ThemeDB.get_default_theme().get_font('font','Label'),ThemeDB.fallback_font]
	for font in fonts:
		check(game.ui.Symbols in font.fallbacks,'explicit font fallback independent of OS')
	for glyph in symbols:
		check(game.ui.Symbols.has_char(glyph.unicode_at(0)),'exported symbol glyph '+glyph)

	game.story.data.bells=Bells.fresh()
	game.story.data.decisions={'1':0,'6':0}
	game._ending()
	check(game.ending_page==0,'old epilogue opens at first page')
	var forward: Button=game.ui.actions.back()
	forward.pressed.emit()
	check(game.ending_page==1 and game.ui.actions[0].text.begins_with('A treia bătaie'),'paging leaves next campaign entry available')
	game.queue_free()
	await process_frame
	print('Release depth: %d independent cases; failures=%d'%[Bells.Cases.CASES.size(),failures])
	quit(failures)

func _solve_relay(id: String, board: Control, branch: int) -> void:
	match id:
		'court.press':
			for key in [KEY_2,KEY_3,KEY_E,KEY_1,KEY_2,KEY_3,KEY_E]: board.key_action(key)
		'copper.flume':
			for key in [KEY_1,KEY_1,KEY_2,KEY_3,KEY_E,KEY_2,KEY_2,KEY_3,KEY_3,KEY_3,KEY_E,KEY_2,KEY_2,KEY_E]: board.key_action(key)
		'glass.beacons':
			board.turn_at(Vector2i(3,0))
			board.turn_at(Vector2i(2,3))
			board.act()
			if branch==0:
				check(board.sim.tile(Vector2i(5,3))=='.','Fârtatul holds the lower aperture open')
				board.turn_at(Vector2i(2,1))
				board.turn_at(Vector2i(5,1))
				board.turn_at(Vector2i(5,1))
			else:
				check(board.sim.tile(Vector2i(6,1))=='s','the brothers leaving exposes the other shutter')
				board.turn_at(Vector2i(3,1))
				board.turn_at(Vector2i(6,1))
			board.act()
		'beyond.fallcloth':
			for row in [[1,-1,1,-1,1,-1,1],[-1,1,1,-1,1,-1,-1],[1,-1,-1,1,-1,1,1],[-1,1,1,-1,1,-1,-1]]:
				for i in row.size(): board.stitch(i,row[i])
				board.act()
