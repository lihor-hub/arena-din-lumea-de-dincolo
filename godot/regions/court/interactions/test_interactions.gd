extends SceneTree
## XDG_DATA_HOME must be private. --campaign also exercises both boards from a saved campaign.

const Court = preload('res://regions/court/interactions.gd')
const Breach = preload('res://regions/court/interactions/breach.gd')
const Hearing = Court.Hearing
const Folio = preload('res://folio.gd')
const Game = preload('res://campaign.gd')
const Journey = preload('res://journey.gd')
const SAVE := 'user://test-court-activities.json'
const MOVE := {Vector2i.LEFT:KEY_A,Vector2i.RIGHT:KEY_D,Vector2i.UP:KEY_W,Vector2i.DOWN:KEY_S,Vector2i.ZERO:KEY_E}

var failures := 0
var answers: Array[int] = []
var exits := 0
var ui: CanvasLayer

func _initialize() -> void:
	call_deferred('run')

func check(ok: bool, subject: String) -> bool:
	if not ok:
		failures+=1
		push_error(subject)
	return ok

static func solution(index: int, state: Dictionary, goal: Callable) -> Array:
	var queue := [[state,[]]]
	var seen := {}
	var head := 0
	var period := 6 if index==0 else 8
	while head<queue.size():
		var state_path: Array=queue[head]
		head+=1
		var current: Dictionary=state_path[0]
		if goal.call(current): return state_path[1]
		if current.out or current.caught: continue
		# Search without wait commands: a mandatory sit in a recess would fail this test.
		for move in MOVE:
			if move==Vector2i.ZERO and Breach.tile(index,current.at)==',': continue
			var next:=Breach.step(index,current,current.at+move,move==Vector2i.ZERO)
			if next==current: continue
			var signature:=str([next.at,next.beat%period,next.latched,next.felt,next.page,next.proof,next.caught,next.out])
			if seen.has(signature): continue
			seen[signature]=true
			queue.append([next,state_path[1]+[move]])
	return []

func key(value: Key) -> void:
	var event:=InputEventKey.new()
	event.keycode=value
	event.pressed=true
	root.push_input(event)
	event=InputEventKey.new()
	event.keycode=value
	root.push_input(event)

func mouse_button(point: Vector2, down: bool) -> void:
	var event:=InputEventMouseButton.new()
	event.position=point
	event.button_index=MOUSE_BUTTON_LEFT
	event.pressed=down
	root.push_input(event,true)

func mouse_motion(point: Vector2, relative := Vector2.ZERO, down := false) -> void:
	var event:=InputEventMouseMotion.new()
	event.position=point
	event.relative=relative
	event.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
	root.push_input(event,true)

func click(button: Button) -> void:
	var point:=button.get_global_rect().get_center()
	mouse_motion(point)
	mouse_button(point,true)
	mouse_button(point,false)

func drag(card: Button, slot: Button) -> void:
	var start:=card.get_global_rect().get_center()
	var end:=slot.get_global_rect().get_center()
	mouse_motion(start)
	mouse_button(start,true)
	mouse_motion(start+Vector2(12,0),Vector2(12,0),true)
	mouse_motion(end,end-start-Vector2(12,0),true)
	mouse_button(end,false)

func play_breach(view, use_mouse: bool, proof: bool, felt: bool) -> void:
	var catch_route:=solution(0,view.state,func(s): return s.caught)
	check(not catch_route.is_empty(),'a projected threat is reachable')
	for move in catch_route: key(MOVE[move])
	check(view.state.caught and not view.home,'sentry stops play without resolving')
	key(KEY_H)
	check(view.notice.text.begins_with('Indiciu:'),'help works after capture')
	key(KEY_H)
	key(KEY_D)
	check(view.state.caught,'caught board cannot advance')
	key(KEY_R)
	check(not view.state.caught and view.state.beat==0,'R recovers from capture on the same board')
	var counts := []
	for index in Breach.ROOMS.size():
		var path:=solution(index,view.state,func(s): return s.out and s.proof==(proof and index>0) and s.felt==(felt and index==2))
		counts.append(path.size())
		if not check(not path.is_empty(),'room %d solvable with proof=%s felt=%s'%[index,proof,felt]): return
		for move in path:
			if use_mouse: click(view.tiles[view.state.at+move])
			else: key(MOVE[move])
			if not check(not view.state.caught,'forecast path never takes a hit'): return
		check(view.room==mini(index+1,2),'kit opens the next checkpoint, not a campaign event')
		if index==1 and proof:
			key(KEY_R)
			check(view.room==2 and view.state.proof,'third checkpoint retains the optional receipt after retry')
	check(view.home,'the borrowed key gets the player to the cell unseen')
	if use_mouse: click(view.action)
	else: key(KEY_E)
	print('Breach input=%s proof=%s felt=%s shortest move/action counts=%s'%['mouse' if use_mouse else 'keyboard',proof,felt,counts])

func play_hearing(view, verdict: int, use_mouse: bool, second_chain: bool) -> void:
	if use_mouse: click(view.action)
	else: key(KEY_E)
	check('gol' in view.warning and view.round_index==0,'empty hearing fails without progress')
	key(KEY_H)
	check(view.notice.text.begins_with('Indiciu:'),'help works after a rejected chain')
	key(KEY_H)
	var path: Array=[1,3,5,7] if second_chain else [0,2,4,6]
	var slots_keys: Array=[KEY_Z,KEY_X,KEY_C,KEY_V]
	for index in Hearing.ROUNDS.size():
		check(view.round_index==index and not view.cross,'new witness has an uncluttered board')
		# Start with a documentary contradiction, not an empty slot.
		for i in 3:
			key(KEY_1+view.ORDER[index].find((path[i]^1) if i==1 else path[i]))
			key(slots_keys[i])
		key(KEY_E)
		check('Nu se leagă' in view.warning and not view.cross,'mismatched paper cannot pass first evidence gate')
		for i in 3:
			if use_mouse and i==1:
				drag(view.card_buttons[path[i]],view.slot_buttons[i])
				check(view.slots[i]==path[i],'drag-and-drop puts a slip in the intended pocket')
			elif use_mouse:
				click(view.card_buttons[path[i]])
				click(view.slot_buttons[i])
			else:
				key(KEY_1+view.ORDER[index].find(path[i]))
				key(slots_keys[i])
		key(KEY_E)
		if not check(view.cross,'three corroborating pieces trigger cross-examination'): return
		key(KEY_E)
		check('gol' in view.warning and view.round_index==index,'unanswered objection blocks the decision')
		key(KEY_1+view.ORDER[index].find(path[3]))
		key(KEY_V)
		key(KEY_E)
		check(view.round_index==index+1,'independent verifying slip sustains the conclusion')
	key(KEY_E)
	check(view.verdict<0,'no default testimony without choosing which proof leads')
	if use_mouse: click(view.terms[verdict])
	else: key(KEY_1+verdict)
	check(view.verdict==verdict and view.detail.text==Hearing.TERMS[verdict][2],'verdict gives a distinct, readable consequence before sealing')
	if use_mouse: click(view.action)
	else: key(KEY_E)
	print('Hearing input=%s chain=%s verdict=%d'%['mouse+keyboard' if use_mouse else 'keyboard',path,verdict])

func mount_breach():
	var view:=Court.BreachView.new()
	view.build(ui,func(answer): answers.append(answer); ui.clear(),func(): exits+=1; ui.clear())
	return view

func mount_hearing(proof: bool):
	var view:=Court.HearingView.new()
	view.data={'bells':{'events':{'court.passage':0 if proof else 1}},'choices':{'9':int(proof)},'decisions':{'15':int(proof)}}
	view.build(ui,func(answer): answers.append(answer); ui.clear(),func(): exits+=1; ui.clear())
	return view

func run() -> void:
	if '--campaign' in OS.get_cmdline_user_args():
		await campaign()
	else:
		ui=Folio.new()
		root.add_child(ui)
		var abandoned=mount_breach()
		key(KEY_ESCAPE)
		check(not abandoned.is_inside_tree() and exits==1 and answers.is_empty(),'Esc unmounts without a save result')
		for proof in [false,true]:
			var view=mount_breach()
			await process_frame
			play_breach(view,proof,proof,not proof)
		for verdict in 3:
			var view=mount_hearing(verdict==2)
			await process_frame
			play_hearing(view,verdict,verdict==1,verdict==0)
		var spotted=mount_breach()
		for move in solution(0,spotted.state,func(s): return s.caught): key(MOVE[move])
		check(spotted.state.caught and spotted.surrender.visible,'capture opens the seen branch without forcing it')
		click(spotted.surrender)
		var receipt=mount_hearing(true)
		check(Hearing.deck(2,receipt.data)[7][0]=='Condica de chei','unseen entry contributes the record found in the passage')
		check(Hearing.deck(2,{'bells':{'events':{}}})[7][0]!='Condica de chei','entry without the record never shows the record')
		key(KEY_ESCAPE)
		check(answers==[0,0,0,1,2,1] and exits==2,'only committed activity outcomes reach callbacks')
	print('Court activities: %s (%d failures)'%['PASS' if failures==0 else 'FAIL',failures])
	quit(int(failures>0))

func fixture(style: int, legacy_watch: bool) -> RefCounted:
	var story:=Journey.new()
	var sealed:=style==1
	var d: Dictionary=story.data
	d.eve=Journey.Midsummer.STEPS.size()
	d.q=Journey.Tale.STEPS.size()
	d.style=style
	d.choices={'9':int(sealed),'17':int(sealed),'19':int(sealed)}
	d.decisions={'15':int(sealed)}
	for step in Journey.Tale.STEPS:
		if step.has('boss'): d.gold+=25
	story.start_bells()
	for id in ['valley.wreath','valley.toader','valley.loom','valley.luca','valley.slate']: story.resolve_bell(id,0)
	story.travel_bells('market')
	if legacy_watch:
		# That saved file predates the chapter's soft ordering.
		for id in ['court.mircea','court.costea','court.register','court.watch']: d.bells.events[id]=0
	else:
		prime_events(story,['court.guard','court.crier','court.mircea','court.costea','court.register','court.stroe','court.infirmary','court.nae'])
	return story

func prime_events(story, ids: Array) -> void:
	for id in ids:
		if not Journey.Bells.event(id).is_empty():
			check(story.resolve_bell(id,1 if id in ['court.nae','court.belfry'] else 0),'prepare fixture '+id)

func walk_to(game, site: String) -> bool:
	if not check(game.route_to(site),'route to '+site): return false
	for tick in 5600:
		if game.valley.nearby==site: return true
		if game.valley.route.is_empty(): break
		game.valley._physics_process(1.0/120.0)
	return check(false,'reach '+site)

func campaign() -> void:
	var catalog := Journey.Bells
	for id in Court.ANSWERS:
		if not check(catalog.choices(catalog.event(id))==Court.ANSWERS[id],'register activity in court/story.gd: '+id): return
	var old:=fixture(0,true)
	if not check(old.data.bells.events.get('court.watch',-1)==0 and old.save(Journey.START,SAVE),'legacy fixture has completed register and watch'): return
	var read:=Journey.new()
	check(read.resume(SAVE) and read.data.bells.events.get('court.register',-1)==0,'pre-activity record validates and reloads')
	for style in 3:
		var story:=fixture(style,false)
		if not check(story.save(Journey.START,SAVE),'save court arrival fixture'): return
		var game:=Game.new()
		game.slot=SAVE
		root.add_child(game)
		game.valley.set_physics_process(false)
		game._toggle_sound()
		game._begin()
		if not check(game.mode=='walk' and game.story.data.style==style,'completed campaign resumes in chosen class'): return
		if not walk_to(game,catalog.event('court.passage').at): return
		key(KEY_E)
		if not check(game.mode=='court_activity','regional E mounts breach through Campaign'): return
		key(KEY_ESCAPE)
		check(game.mode=='walk' and not game.story.data.bells.events.has('court.passage'),'escape aborts without granting entry')
		key(KEY_E)
		await process_frame
		var unseen:=style!=1
		var breach=game.ui.page.get_child(0)
		check('Iana' in breach.intro.get('words','') and 'oala cu zeamă' in breach.intro.get('words',''),'Iana’s cover story is shown before the patrol board')
		key(KEY_E)
		if unseen: play_breach(breach,false,style==2,style==0)
		else: key(KEY_C)
		check(game.mode=='walk' and read.resume(SAVE) and read.data.bells.events.get('court.passage',-1)==int(not unseen),'unseen and seen routes survive disk reload')
		game._title()
		game._begin()
		prime_events(game.story,['court.font','court.cradle','court.habits','court.vochita','court.mother','court.bargain','court.ilinca','court.cantor','court.belfry','court.pen','court.hearing'])
		if not walk_to(game,catalog.event('court.testimony').at): return
		key(KEY_E)
		if not check(game.mode=='court_activity','regional E mounts hearing after reload'): return
		var trial=game.ui.page.get_child(0)
		check('Vochița' in trial.intro.get('words','') and 'Ilinca' in trial.intro.get('words',''),'the canonical testimony opening preserves the witnesses and Ilinca’s stance')
		key(KEY_E)
		check(Hearing.deck(2,trial.data)[7][0]==('Condica de chei' if unseen else 'Oferta amintită de Costea'),'reloaded entry route affects testimony evidence')
		await process_frame
		play_hearing(trial,style,false,style==0)
		check(game.mode=='walk' and read.resume(SAVE) and read.data.bells.events.get('court.testimony',-1)==style,'testimony write and read use the ordinary Journey event transaction')
		check(read.data.choices==story.data.choices and read.data.decisions==story.data.decisions,'old gate, Ilinca and Costea choices unchanged')
		check(Court.page('court.testimony',read.data).words==Hearing.TERMS[style][2],'reloaded aftermath reads the actual leading testimony')
		prime_events(game.story,['court.rebuttal','court.verdict','court.ledger_guard'])
		if not walk_to(game,catalog.event('court.watch').at): return
		key(KEY_E)
		key(KEY_2 if style==1 else KEY_1)
		check(game.story.data.bells.events.get('court.watch',-1)==int(style==1),'Ilinca still decides where her copies go')
		if style==1:
			check(catalog.portal(game.story.data,'court.copper').is_empty(),'a sealed gate stays sealed after both court outcomes')
			if not walk_to(game,'court.entry'): return
			key(KEY_E)
			check(game.valley.nearby=='market' and catalog.portal(game.story.data,'well')=='copper.well','old well route remains available after walking back to the valley')
		else:
			if not walk_to(game,'court.copper'): return
			key(KEY_E)
			check(game.valley.nearby=='copper.entry','old guide route remains open')
			key(KEY_E)
			check(game.valley.nearby=='court.copper' and game.story.data.bells.events.get('court.testimony',-1)==style,'court re-entry keeps testimony')
		game.queue_free()
		await process_frame
