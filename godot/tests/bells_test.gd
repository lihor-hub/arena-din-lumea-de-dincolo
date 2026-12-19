extends SceneTree
## Run with a private XDG_DATA_HOME. Tests both pre-bells saves and the shipped four-event court record.
## Expanded regions have separate keyboard playthroughs under regions/*/story/tests/.
const Game = preload('res://campaign.gd')
const Journey = preload('res://journey.gd')
const Bells = Journey.Bells
const SLOT := 'user://test-three-bells.json'
const DT := 1.0/120.0

var game := Game.new()
var failures := 0
var resolved: Array[String] = []
var floors: Array[String] = []

func _initialize() -> void:
	call_deferred('run')

func check(ok: bool, label: String) -> bool:
	if not ok:
		push_error('FAIL '+label)
		failures+=1
	return ok

func press(key: Key) -> void:
	var event:=InputEventKey.new()
	event.keycode=key
	event.pressed=true
	root.push_input(event)
	var release:=InputEventKey.new()
	release.keycode=key
	root.push_input(release)

func walk_to(id: String) -> bool:
	if not check(game.route_to(id),'plot '+id): return false
	for i in 5600:
		if game.valley.nearby==id: return true
		if game.valley.route.is_empty(): break
		game.valley._physics_process(DT)
	return check(false,'reach %s from %s at %s'%[id,game.valley.nearby,game.valley.hero.position])

func interact(id: String, answer := 0) -> bool:
	var step:=Bells.event(id)
	if not walk_to(step.at): return false
	press(KEY_E)
	for _line in Bells.page(game.story.data,id).get('lead_in',[]): press(KEY_E)
	if id=='glass.luca':
		if not check(game.mode=='bell_activity','mounted workbench for '+id): return false
		var board=game.ui.page.get_child(0)
		press(KEY_E)
		press(KEY_3)
		check(board.phase==0 and not board.warning.is_empty(),'wrong move gives immediate feedback')
		press(KEY_ESCAPE)
		check(game.mode=='walk' and not game.story.data.bells.events.has(id),'cancelled workbench does not commit')
		press(KEY_E)
		board=game.ui.page.get_child(0)
		press(KEY_E)
		for key in [KEY_2,KEY_1,KEY_3,KEY_E]: press(key)
	else:
		if not check(game.mode=='dialogue' and game.bell_page==id,'dialogue '+id): return false
		var words: String = Bells.page(game.story.data,id).words
		var size := 20 if words.length()>220 else 22
		var box := game.ui.Title.get_multiline_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,915,size) as Vector2
		check(box.y<=131,'dialogue fits for %s (%d px)'%[id,box.y])
		if step.has('choices'): press(KEY_1+answer)
		else: press(KEY_E)
	return check(game.story.data.bells.events.get(id,-1)==answer and game.mode=='walk','resolved '+id)

func wait_for_floor() -> void:
	for frame in 300:
		if game.mode!='bell_loading': return
		await process_frame

func travel(site: String, landing: String) -> bool:
	if not walk_to(site): return false
	press(KEY_E)
	await wait_for_floor()
	return check(game.mode=='walk' and game.valley.nearby==landing,'enter '+landing)

func winter_board(id: String, result: int) -> bool:
	if not walk_to(Bells.event(id).at): return false
	press(KEY_E)
	if not check(game.mode=='bell_activity','winter board at '+id): return false
	press(KEY_E)
	var board: Control=game.ui.page.get_child(0)
	press(KEY_4)
	check(board.choice==-1 and board.done==0 and not board.feedback.is_empty(),'cannot seal an unprepared route')
	press(KEY_1)
	press(KEY_ESCAPE)
	check(game.mode=='walk' and not read_save().bells.events.has(id),'cancelled winter work does not write progress')
	press(KEY_E)
	press(KEY_E)
	for key in [KEY_1,KEY_2,KEY_3,KEY_4+result,KEY_E]: press(key)
	return check(game.mode=='walk' and read_save().bells.events.get(id,-1)==result,'sealed winter work survives reload')

func night_watch(result: int) -> bool:
	var id:='beyond.winter'
	if not walk_to(Bells.event(id).at): return false
	press(KEY_E)
	if not check(game.mode=='bell_activity','Iovan opens the playable watch'): return false
	press(KEY_E)
	var watch=game.ui.page.get_child(0)
	for key in [KEY_6,KEY_C,KEY_5,KEY_E]: press(key)
	check(watch.place_index==5 and watch.oil==3 and not read_save().bells.events.has(id),'cannot spend the wick on an unfinished route')
	if watch.oath==1: check(watch.done==0,'Death needs the written name before a signal')
	press(KEY_ESCAPE)
	check(game.mode=='walk' and not read_save().bells.events.has(id),'abandoned watch writes nothing')
	for key in [KEY_E,KEY_E,KEY_2,KEY_C,KEY_1,KEY_6,KEY_C]: press(key)
	watch=game.ui.page.get_child(0)
	check(watch.done==3,'both duties in the sworn watch are fulfilled')
	var route: Array=[KEY_1,KEY_2,KEY_3,KEY_4] if result==0 else [KEY_5]
	for key in route: press(key)
	press(KEY_E)
	return check(game.mode=='walk' and read_save().bells.events.get(id,-1)==result,'watch exit is sealed and survives reload')

func read_save() -> Dictionary:
	var resumed:=Journey.new()
	check(resumed.resume(SLOT),'valid disk save')
	return resumed.data

func invalid(field: String, value: Variant) -> void:
	var copy:=game.story.data.duplicate(true)
	copy.bells[field]=value
	check(not Journey.valid(copy),'reject invalid bells '+field)

func run() -> void:
	var args:=OS.get_cmdline_user_args()
	var style:=int(args[0]) if not args.is_empty() else 0
	var sealed:=style%2==1
	var ending:=int(args[1]) if args.size()>1 else style
	var pact:=int(args[2]) if args.size()>2 else 1
	var old:=Journey.new()
	var legacy:=old.data.duplicate(true)
	legacy.erase('bells')
	legacy.eve=Journey.Midsummer.STEPS.size()
	legacy.q=Journey.Tale.STEPS.size()
	legacy.style=style
	legacy.vow=style-1
	legacy.bronze=0 if sealed else -1
	if sealed: legacy.mountain=Journey.Mountain.STEPS.size()
	if style>0:
		legacy.forest=Journey.ForestTale.STEPS.size()
		legacy.answers=[int(sealed),0]
	if style==2:
		legacy.oath=Journey.Oath.STEPS.size()
		legacy.pledges=[1,0]
		legacy.hunts=[0,1,2]
	legacy.choices={'9':int(sealed),'17':int(sealed),'19':int(sealed)}
	legacy.decisions={'15':int(sealed)}
	for step in Journey.Tale.STEPS:
		if step.has('boss'): legacy.gold+=25
	var file:=FileAccess.open(SLOT,FileAccess.WRITE)
	file.store_string(JSON.stringify(legacy))
	file.close()
	game.slot=SLOT
	root.add_child(game)
	game.valley.set_physics_process(false)
	game._toggle_sound()
	game.bell_resolved.connect(func(id: String,_answer: int): resolved.append(id))
	game.floor_entered.connect(func(_region: String,_floor: String,anchor: String): floors.append(anchor))
	check(game.has_save and not game.story.data.bells.active,'legacy save opens unchanged')
	game._begin()
	press(KEY_L)
	if not walk_to('square'):
		quit(failures)
		return
	press(KEY_E)
	check(game.mode=='ending','original epilogue available')
	if game.mode!='ending':
		quit(failures)
		return
	game.ui.actions[0].pressed.emit()
	check(game.mode=='dialogue' and game.bell_page=='valley.wreath','epilogue leads directly into the next Sânziene')
	check(game.valley.summer.phase=='normal' and not game.valley.villagers.child.visible,'the old feast ends and Mărioara is absent')
	press(KEY_ESCAPE)
	check(not game.story.data.bells.events.has('valley.wreath'),'exiting dialogue leaves evidence unclaimed')
	var first:Array[String]=['valley.wreath','valley.toader']
	first.append_array(['valley.loom','valley.luca'] if sealed else ['valley.luca','valley.loom'])
	first.append('valley.slate')
	for id in first:
		if not interact(id):
			quit(failures)
			return
	check(not game.story.resolve_bell('valley.wreath',0),'no replay of collected evidence')
	check(Bells.route_to(game.story.data,'glass.luca').is_empty(),'unearned doorway stays locked')
	if not sealed:
		press(KEY_P)
		check(game.story.data.tracking and not game.story.data.bells.tracking,'mountain tracking remains independent')
		press(KEY_L)
		check(game.story.data.tracking and game.story.data.bells.tracking,'resume bells without rewriting mountain progress')
	if not walk_to('market'):
		quit(failures)
		return
	var departure:=game.valley.hero.position
	press(KEY_E)
	await wait_for_floor()
	if not check(game.valley.nearby=='court.entry','enter court.entry'):
		quit(failures)
		return
	check(not game.valley.ground.visible,'regional scene mounted')
	for speaker in ['Voievodul Mircea','Costea','Ilinca']:
		check(game.valley.region.people.has(speaker),'retained court resident '+speaker)
	check(game.valley.region.can_stand(game.valley.hero.position),'safe landing')
	check(not game.story.resolve_bell('beyond.name',0),'no future event resolution')
	invalid('anchor','court.mircea')
	invalid('floor','missing')
	invalid('events',{'court.register':0})
	invalid('events',{'valley.wreath':1})
	press(KEY_M)
	check(game.mode=='map' and game.ui.actions.size()>=game.valley.region.sites.size(),'local map lists destinations')
	press(KEY_J)
	game._bells_journal()
	check(game.mode=='bells_journal','regional journal opens')
	game._walk()

	# Serialize the exact old shape, intentionally without the new soft prerequisites.
	# A returning player must not have to replay the trial to keep an earned exit.
	check(not Bells.available(game.story.data,'court.mircea'),'fresh court hears Dinu and Marin first')
	var record: Dictionary=game.story.data.bells.events
	record.merge({'court.costea':0,'court.mircea':0,'court.register':0,'court.watch':int(sealed)})
	check(game._save(),'write foundation-era court save')
	var court_save:=read_save()
	check(court_save.bells.anchor=='court.entry' and court_save.bells.events['court.watch']==int(sealed),'safe anchor and decision persisted')
	check(is_equal_approx(court_save.x,departure.x) and is_equal_approx(court_save.z,departure.z),'valley coordinate retained inside region')
	var old_floor: Node3D = game.valley.region
	game._title()
	check(not is_instance_valid(old_floor),'title unloads local floor')
	game._begin()
	check(game.valley.region!=null and game.valley.nearby=='court.entry','continue loads floor at safe portal')
	check(not Bells.available(game.story.data,'court.guard') and not game.story.data.bells.events.has('court.verdict'),'completed foundation court does not replay or invent a verdict')
	if sealed:
		check(Bells.portal(game.story.data,'court.copper').is_empty(),'sealed choice keeps guide road closed')
		if not await travel('court.entry','market'):
			quit(failures)
			return
		check(Bells.route_to(game.story.data,'copper.names')=='well','sealed route points to clay well')
		if not await travel('well','copper.well'):
			quit(failures)
			return
	else:
		check(Bells.portal(game.story.data,'well').is_empty(),'open choice uses guide')
		if not await travel('court.copper','copper.entry'):
			quit(failures)
			return
	if not interact('copper.names'):
		quit(failures)
		return
	var forge: String = Bells.REGIONS.copper.encounter.page('copper.forge',game.story.data).words
	check(forge.contains('cântecul adus')==(style==2),'the returned song depends on the forest bargain and blood oath')
	if sealed:
		check(Bells.page(game.story.data,'copper.petru').words.contains('Nume rostit la lac'),'Petru’s name survives with the Iele')
	if not interact('copper.toll'):
		quit(failures)
		return
	check(Bells.available(game.story.data,'copper.ilinca'),'unfinished Copper save can continue into the expanded chapter')
	# A partial old chapter retains its forge choice and can continue into the new scenes.
	game.story.data.bells.events['copper.forge']=int(sealed)
	check(game._save(),'write partial old Copper record')
	var partial:=read_save()
	check(partial.bells.events['copper.forge']==int(sealed) and Bells.available(partial,'copper.ilinca') and not Bells.available(partial,'copper.forge'),'partial save keeps the old forge answer without skipping the new story')
	# A foundation-era player who already reached the ridge does not replay the flood.
	game.story.data.bells.events['copper.trail']=0
	check(game._save(),'write completed old Copper record')
	game._title()
	game._begin()
	check(not Bells.available(game.story.data,'copper.ilinca'),'completed old Copper does not invent new memories')
	if sealed and not interact('copper.petru'):
		quit(failures)
		return
	check(Bells.task(game.story.data).at=='copper.glass','optional evidence leaves the main route independent')
	if not await travel('copper.glass','glass.entry'):
		quit(failures)
		return
	if not interact('glass.shelter'):
		quit(failures)
		return
	check(Bells.available(game.story.data,'glass.ruxandra') and not Bells.available(game.story.data,'glass.reflection'),'shelter-only saves start the expansion')
	# Model a save from the previous release, already past the reflection, then load it.
	game.story.data.bells.events['glass.reflection']=0
	check(game._save(),'write old partial Glass record')
	game._title()
	game._begin()
	check(not Bells.available(game.story.data,'glass.ruxandra') and Bells.available(game.story.data,'glass.luca'),'old reflection continues to the old rescue')
	for id in ['glass.luca','glass.brothers']:
		if not interact(id,int(sealed) if id=='glass.brothers' else 0):
			quit(failures)
			return
	if not await travel('glass.beyond','beyond.entry'):
		quit(failures)
		return
	# The original player had finished the old dialogue at the loom. Reload that
	# partial chapter, not a new game with the mirror well cleared.
	game.story.data.bells.events.merge({'beyond.threshold':0,'beyond.table':0})
	check(game._save(),'write partial original Beyond record')
	game._title()
	game._begin()
	check(not Bells.available(game.story.data,'beyond.well'),'old loom does not restart Beyond')
	for id in ['beyond.name','beyond.vigil']:
		if not interact(id,int(sealed)):
			quit(failures)
			return
	if not await travel('beyond.home','square'):
		quit(failures)
		return
	check(game.valley.region==null and game.valley.ground.visible,'return restores valley')
	var final:=read_save()
	for key in ['q','eve','vow','choices','decisions','style','gold','bronze','mountain','forest','answers','oath','pledges','hunts']:
		check(final[key]==legacy[key],'retained original '+key)
	check(final.bells.events.size()==21+int(sealed) and resolved.size()==12+int(sealed),'retained old court state and signalled all newly played events once')
	check(floors.back()=='square','scene lifecycle signal on ending return')
	# Reload the shipped end state with no added valley ending rows.
	game._title()
	game._begin()
	check(game.valley.villagers.child.visible and game.valley.villagers.luca.visible,'both children are present after coming home')
	for id in ['valley.reunion','valley.lucahome']:
		if not interact(id):
			quit(failures)
			return
	if style==1: check(interact('valley.sanda'),'Sanda recalls her own history after return')
	var before_parley: Dictionary =game.story.data.bells.events.duplicate(true)
	check(not game.story.resolve_bell('valley.oath',2),'oath requires the Zmeu’s agreement')
	check(before_parley==game.story.data.bells.events,'blocked oath leaves state untouched')
	if ending==2:
		if not await travel('square','beyond.home'):
			quit(failures)
			return
		for id in ['beyond.sanziana','beyond.smaranda','beyond.iovan','beyond.fartatul','beyond.nefartatul','beyond.parley']:
			if not interact(id,pact if id=='beyond.parley' else 0):
				quit(failures)
				return
		if not await travel('beyond.home','square'):
			quit(failures)
			return
	if not interact('valley.oath',ending) or not interact('valley.after'):
		quit(failures)
		return
	check(read_save().bells.events['valley.oath']==ending,'chosen ending survives validation and reload')
	game._title()
	game._begin()
	check(Bells.task(game.story.data).title==Bells.Home.ENDS[ending],'completed tracker shows distinct ending')
	check(game.valley.villagers.child.visible and game.valley.villagers.luca.visible==(ending!=1),'ending updates the village cast')
	check(game.valley.villagers.costea.visible==not sealed,'Costea honors the choice about his place at the assembly')
	if await travel('square','beyond.home'):
		check(game.valley.region.people.has('Luca')==(ending==1),'Luca moves across the threshold only if he pays the name')
		if ending==1: check(interact('beyond.lucaafter'),'Death keeps Luca reachable in the forgotten village')
		check(await travel('beyond.home','square'),'shortcut supports later re-entry')
	if winter_board('valley.winter',style%2):
		game._title()
		game._begin()
		check(Bells.task(game.story.data).at=='square','partial winter story tracks the portal after reload')
		if await travel('square','beyond.home'):
			if night_watch(ending%2):
				if await travel('beyond.home','square'):
					check(interact('valley.winter_done'),'reports work to Toader')
					var hearth:=style%2
					if interact('valley.winter_yard',hearth):
						var rows:=Bells.Winter.props(game.story.data.bells.events,Journey.SITES)
						check(not rows.is_empty() and rows[0][0].distance_to(Journey.SITES['mill' if hearth==0 else 'watch'])<2.0,'village builds the chosen hearth')
						game._title()
						game._begin()
						check(game.story.data.bells.events['valley.winter_yard']==hearth,'hearth decision survives reload')
						var home: Script=Bells.REGIONS.beyond.story.Homecoming
						var dress: Array=home.props(game.story.data) if not home.ending(game.story.data).is_empty() else []
						check(game.valley.homecoming_art.get_child_count()==dress.size()+rows.size(),'the hearth and bench are staged in the reloaded valley')
						check(interact('valley.winter_witness'),'Safta recounts the first watch without the bell')
	check(read_save().bells.events.get('valley.oath')==ending,'winter honors the oath, including a forgotten Luca')
	if sealed:
		if not await travel('well','copper.well'):
			quit(failures)
			return
	else:
		if not await travel('market','court.entry') or not await travel('court.copper','copper.entry'):
			quit(failures)
			return
	var reentry:=read_save()
	check(reentry.bells.events.get('valley.oath')==ending and not Bells.available(reentry,'copper.ilinca'),'returning oath retains the completed old Copper chapter')
	check(Bells.portal(reentry,'copper.glass')=='glass.entry','old Copper still exits to the ridge after the oath')
	if walk_to('copper.forge'):
		var words: String=Bells.REGIONS.copper.people.ambient_page('copper.forge',reentry).words
		press(KEY_E)
		check(game.mode=='dialogue' and game.bell_page.is_empty() and (ending!=1 or not words.contains('Luca')),'the turnător greets the returning hero without replaying the forge or remembering the paid name')
		press(KEY_ESCAPE)
	var fork:='user://test-copper-replay.json'
	var source:=FileAccess.get_file_as_string(SLOT)
	check(not game.story.copy_for_copper(SLOT),'replay cannot replace an occupied slot')
	var copied:=game.story.copy_for_copper(fork)
	check(copied,'old campaign can copy into a free replay slot')
	check(FileAccess.get_file_as_string(SLOT)==source,'the original slot remains byte-for-byte identical')
	var replay:=Journey.new()
	if check(replay.resume(fork),'copied save loads'):
		check(replay.data.bells.anchor==reentry.bells.anchor and Bells.available(replay.data,'copper.ilinca'),'copy enters the expanded floodplain on the original route')
		check(replay.data.bells.events['copper.forge']==reentry.bells.events['copper.forge'],'old forge choice carries over')
		check(replay.data.choices==reentry.choices and replay.data.decisions==reentry.decisions and replay.data.style==style,'earlier choices and class carry over')
		check(not replay.data.bells.events.has('valley.oath') and Bells.portal(replay.data,'copper.glass').is_empty(),'copy must finish the expanded chapter before advancing')
	if await travel('copper.glass','glass.entry'):
		check(not Bells.available(game.story.data,'glass.ruxandra'),'legacy re-entry does not add Glass events after the oath')
		if await travel('glass.beyond','beyond.entry'): check(await travel('beyond.entry','glass.beyond'),'legacy Glass and Beyond remain connected after the oath')
	if copied: DirAccess.remove_absolute(fork)
	print('Bells integration class=%d sealed=%s ending=%s events=%d floor_changes=%d failures=%d'%[style,sealed,Bells.Home.ENDS[ending],resolved.size(),floors.size(),failures])
	quit(failures)
