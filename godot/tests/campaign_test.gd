extends SceneTree

const Game = preload('res://campaign.gd')
const Journey = preload('res://journey.gd')
const Tale = preload('res://tale.gd')
const Driver = preload('res://tests/duel_driver.gd')
const DT := 1.0/120
var SLOT := 'user://test-campaign.json'
var game := Game.new()
var errors := 0

func _initialize() -> void:
	call_deferred('run')

func check(ok:bool, label:String) -> bool:
	if not ok:
		push_error('FAIL '+label)
		errors+=1
	return ok

func press(key: Key) -> void:
	var input:=InputEventKey.new()
	input.keycode=key
	input.pressed=true
	root.push_input(input)
	input.pressed=false
	root.push_input(input)

func solve_proof() -> bool:
	if game.mode!='proof': return false
	var proof: Array=game.proof_board.case_data.proof
	var objective := game.story.task()
	for key in [KEY_1+proof[0],KEY_3+1-proof[1],KEY_E]: press(key)
	check(game.mode=='proof' and game.story.task()==objective,'mismatch retains current objective')
	for key in [KEY_3+proof[1],KEY_E]: press(key)
	return game.mode=='walk'

func run() -> void:
	var chain:=OS.get_cmdline_user_args().has('chain')
	if chain: SLOT='user://test-full-campaign.json'
	game.slot=SLOT
	if FileAccess.file_exists(SLOT):
		if chain:
			push_error('The full campaign test requires a fresh XDG_DATA_HOME.')
			quit(1)
			return
		DirAccess.remove_absolute(SLOT)
	root.add_child(game)
	game._toggle_sound()
	game._create()
	var args:=OS.get_cmdline_user_args()
	var style:=clampi(int(args[0]),0,2) if not args.is_empty() else 0
	for i in style: game._cycle_style()
	game._feature('hair')
	game._feature('skin')
	game._cycle_coat(2)
	var valley:=game.valley
	var front:=valley.lens.position
	valley.orbit(Vector2(PI,.15))
	valley._update_camera(1)
	check(valley.lens.position.distance_to(front)>5,'portrait rear view')
	game._begin()
	valley.set_physics_process(false)
	valley.orbit(Vector2(PI,.25))
	valley.dolly(-1)
	valley._update_camera(1)
	check(valley.lens.position.z<valley.hero.position.z and valley.lens.position.y>3,'orbit and pitch')
	valley.recenter()
	valley._process(1)
	valley.click(valley.lens.unproject_position(valley.marker.position))
	check(valley.destination==Journey.SITES.square and not valley.route.is_empty(),'click visible objective')
	var remaining:=valley.route.size()
	game._map()
	game._walk()
	check(valley.route.size()==remaining,'map keeps active route')
	var play := game.story
	var restored := Journey.new()
	check(not play.equip(0,true),'insufficient gold')
	for index in Journey.Midsummer.STEPS.size():
		var page:=play.task()
		game._route(page.at)
		for tick in 2400:
			if valley.nearby==page.at: break
			valley._physics_process(DT)
		if not check(valley.nearby==page.at,'reach prologue '+page.at): break
		game._interact()
		if page.has('omen'):
			check(game.mode=='omen' and valley.summer.active,'bell sequence starts')
			game._process(3.1)
			check(valley.summer.phase=='silence' and valley.ground.brook.get_shader_parameter('reversed'),'river reverses')
			if style==1: game._finish_omen()
			else:
				game._process(2.8)
				check(valley.summer.phantom.visible,'bridge apparition')
				game._process(1.3)
			check(valley.hero.visible and not valley.summer.active,'camera restored')
			valley.summer.set_phase('feast')
			valley.summer.restore(valley,play)
			var festival:=valley.summer.festival
			check(valley.summer.phase=='silence' and festival.stutter==0 and festival.lamp==0 and festival.fire==0,'reload without relighting the square')
		else:
			check(game.mode=='dialogue' and valley.conversation.actor!=null,'speaker '+page.speaker)
			game._advance(style%2)
		check(restored.resume(SLOT) and restored.data.eve==index+1 and restored.data.q==0 and restored.data.vow==play.data.vow,'prologue save '+str(index))
	check(valley.summer.phase=='normal' and play.data.vow==style%2 and play.goal()=='toader','dawn and promise')
	var old_save:=play.data.duplicate(true)
	old_save.erase('eve')
	old_save.erase('vow')
	check(Journey.valid(old_save) and old_save.eve==Journey.Midsummer.STEPS.size() and old_save.vow==-1,'older heroes keep their objective without a wreath choice')
	for q in Tale.STEPS.size():
		if not check(play.data.q==q,'progress at '+str(q)): break
		if play.in_arc():
			var legacy:=play.data.duplicate(true)
			legacy.erase('arc')
			legacy.erase('decisions')
			check(Journey.valid(legacy) and legacy.arc==Journey.Threads.ARCS[q].size(),'legacy objective preserved')
		for index in Journey.Threads.ARCS.get(q,[]).size():
			var step:=play.task()
			game._route(step.at)
			for tick in 5200:
				if game.valley.nearby==step.at: break
				game.valley._physics_process(DT)
			if not check(game.valley.nearby==step.at,'reach '+step.at): break
			game._interact()
			if step.get('trial','') in ['wheel','fire']:
				game.ui.actions[0].pressed.emit()
				check(game.mode=='bell_activity','physical trial '+step.trial)
				press(KEY_E)
				check(play.data.arc==index,'trial requires a successful probe')
				press(KEY_ESCAPE)
				check(game.mode=='walk' and play.data.arc==index,'leaving work retains the same objective')
				game._interact()
				game.ui.actions[0].pressed.emit()
				for key in [KEY_1,KEY_2,KEY_3,KEY_E,KEY_E]: press(key)
				if q==1: check(game.valley.ground.mill_running,'the trial restores water to the wheel')
			elif step.has('trial'):
				game.ui.actions[0].pressed.emit()
				var trial:=game.echoes
				for tick in 18: trial._process(1)
				trial.press(1 if trial.sequence[0]!=1 else 2)
				check(trial.progress==0 and not trial.playing,'retry trial')
				trial.reveal()
				for n in trial.sequence: trial.press(n)
				var escape:=InputEventKey.new()
				escape.keycode=KEY_ESCAPE
				escape.pressed=true
				game._unhandled_key_input(escape)
				check(game.mode=='trial' and trial.back.disabled,'cannot lose solved trial')
				trial._process(1)
			elif step.has('correct'):
				check(solve_proof(),'riddle opens a proof board')
				check(play.data.arc==index+1,'riddle advances exactly one step')
			else: game._advance(style%2)
			if not check(restored.resume(SLOT) and restored.data.arc==index+1 and restored.data.decisions==play.data.decisions,'arc save '+step.title): break
		if play.task().has('correct'):
			var clue := play.task()
			game._route(clue.at)
			for tick in 2400:
				game.valley._physics_process(DT)
				if game.valley.nearby==clue.at: break
			if not check(game.valley.nearby==clue.at,'reach clue '+clue.at): break
			game._interact()
			check(solve_proof(),'clue opens a proof board')
			check(restored.resume(SLOT) and restored.data.clue,'solved clue persists')
		var id := play.goal()
		if game.valley.nearby!=id:
			game._route(id)
			for tick in 5200:
				game.valley._physics_process(DT)
				if game.valley.nearby==id or game.valley.route.is_empty(): break
		if not check(game.valley.nearby==id,'route to '+id+' from '+str(game.valley.hero.position)): break
		game._interact()
		if not check(game.mode=='dialogue','interact at '+id): break
		if play.task().has('boss'):
			game._fight()
			var duel = game.duel
			duel.set_physics_process(false)
			check(not duel.challenge.visible and not duel.prompt_panel.visible,'single confirmation starts campaign duel')
			if duel.RIPOSTE_TELLS.has(duel.boss):
				Driver.play(duel,1.68,false)
				check(duel.finished and duel.hero.hp==0 and duel.foe.hp>0,'ward and quick-cut spam loses at '+id)
				duel.restart()
			var parries:=Driver.play(duel,1.51 if duel.RIPOSTE_TELLS.has(duel.boss) else 1.68)
			if duel.RIPOSTE_TELLS.has(duel.boss):
				check(duel.ripostes_cleared>=1,'a telegraphed counter was answered at '+id)
				if duel.boss==1: check(parries>0,'the graveyard counter can be parried')
			print('DUEL ',id,' hp ',duel.hero.hp,' : ',duel.foe.hp)
			if not check(duel.finished and duel.hero.hp>0,'victory at '+id): break
			for tick in 62: duel._physics_process(DT)
			var enter:=InputEventKey.new()
			enter.keycode=KEY_ENTER
			enter.pressed=true
			duel._unhandled_key_input(enter)
			await process_frame
			if game.mode=='duel': await process_frame
			game.valley.set_physics_process(false)
		elif q==18:
			game.ui.actions[0].pressed.emit()
			if not check(game.mode=='bell_activity','bell fitting opens in the square'): break
			var fitting=game.ui.page.get_child(0)
			fitting.act()
			check(fitting.phase==0 and play.data.q==q,'loose fitting does not advance')
			for key in [KEY_1,KEY_2,KEY_E,KEY_3,KEY_E,KEY_1,KEY_E,KEY_E]: fitting.key_action(key)
		else:
			game._advance((int(q==9)+style)%2)
		if q==3:
			check(game.mode=='inventory' and game.forging,'forge after rescue')
			game._equip(0)
			check(play.data.gold==0 and play.data.weapon==1,'first weapon')
			game._close_inventory()
		check(restored.resume(SLOT) and restored.data.q==q+1 and restored.data.coat==2 and restored.data.hair==1 and restored.data.skin==1 and restored.data.style==style,'save at '+str(q))
		print('STEP ',q,' ',id,' -> ',play.data.q)
	check(game.mode=='ending' and play.data.gold==125,'ending and ledger')
	check(play.data.decisions.size()==4,'four additional choices')
	var alternate := {'9':0,'17':1,'19':1} if style!=1 else {'9':1,'17':0,'19':0}
	check(Tale.ending(play.data.choices)!=Tale.ending(alternate),'different ending')
	check(Tale.ending(play.data.choices)==Tale.ending(restored.data.choices),'ending survives reload')
	game._walk()
	game._inventory()
	game._equip(0)
	check(play.data.gold==125 and play.data.weapon==0,'unequip without charge')
	game._equip(0)
	check(play.data.gold==125 and play.data.weapon==1,'re-equip without charge')
	game._close_inventory()
	var invalid := play.data.duplicate(true)
	invalid.gold=999
	check(not Journey.valid(invalid),'reject bad balance')
	invalid=play.data.duplicate(true)
	invalid.q=999
	check(not Journey.valid(invalid),'reject unknown task')
	if not chain: DirAccess.remove_absolute(SLOT)
	print('Campaign failures: ',errors)
	quit(errors)
