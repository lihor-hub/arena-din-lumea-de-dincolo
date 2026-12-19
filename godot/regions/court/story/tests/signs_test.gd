extends SceneTree
## Semnele pomelnicului. Logic always; add `-- --campaign` once Campaign._interact_bells calls
## CourtPuzzles.try_start, to play the board in the real game with key events and the real save.

const Signs = preload('res://regions/court/story/signs.gd')
const SignsView = preload('res://regions/court/story/signs_view.gd')
const Story = preload('res://regions/court/story.gd')
const Game = preload('res://campaign.gd')
const Journey = preload('res://journey.gd')
const Bells = Journey.Bells
const SLOT := 'user://test-court-signs.json'

var failures := 0

func _initialize() -> void:
	call_deferred('run')

func check(ok: bool, label: String) -> bool:
	if not ok:
		push_error('FAIL '+label)
		failures+=1
	return ok

func run() -> void:
	logic()
	if '--campaign' in OS.get_cmdline_user_args(): campaign()
	print('Court signs: failures=%d'%failures)
	quit(failures)

func logic() -> void:
	var b:=Signs.new()
	check(b.check()==-1 and b.checks==0,'an incomplete board is not checked')
	for i in 5: b.pin(i,(i+1)%5)
	check(b.complete() and b.check()==0 and not b.solved,'all wrong reports zero')
	check(not b.marks_wrong() and not b.can_ask_iana(),'no marks after one check')
	b.pin(0,0)
	check(b.pins[4]==1 and b.pins[0]==0,'pinning a held sign swaps it')
	check(b.check()==1 and b.marks_wrong() and b.wrong(1) and not b.wrong(0),'second check marks the wrong pins')
	check(not b.can_ask_iana(),'Iana waits for a third check')
	b.check()
	check(b.can_ask_iana(),'third failed check offers Iana')
	b.ask_iana()
	check(b.solved and b.right()==5,'Iana fills the board')
	var c:=Signs.new()
	for i in 5: c.pin(i,i)
	check(c.check()==5 and c.solved and not c.can_ask_iana(),'a right board solves on the first check')
	var shown:=SignsView.DISPLAY.duplicate()
	shown.sort()
	check(shown==[0,1,2,3,4] and SignsView.DISPLAY!=[0,1,2,3,4],'signs are shown out of order')
	for row in Signs.PEOPLE: check(row[1].length()<=120 and not row[2].is_empty(),'habit and hint for '+row[0])

func key(game: Node, code: Key) -> void:
	var event:=InputEventKey.new()
	event.keycode=code
	event.pressed=true
	game.get_viewport().push_input(event)

func campaign() -> void:
	var d:=Journey.new().data
	d.eve=Journey.Midsummer.STEPS.size()
	d.q=Journey.Tale.STEPS.size()
	for step in Journey.Tale.STEPS:
		if step.has('boss'): d.gold+=25
	d.choices={'9':0,'17':0,'19':0}
	d.decisions={'15':0}
	var events:={}
	for id in ['valley.wreath','valley.toader','valley.loom','valley.luca','valley.slate','court.guard','court.crier','court.mircea','court.costea','court.register','court.stroe','court.infirmary']:
		events[id]=0
	d.bells={'active':true,'tracking':true,'region':'court','floor':'market','anchor':'court.entry','events':events}
	check(Journey.valid(d.duplicate(true)),'fixture save is valid')
	var file:=FileAccess.open(SLOT,FileAccess.WRITE)
	file.store_string(JSON.stringify(d))
	file.close()
	var game:=Game.new()
	game.slot=SLOT
	root.add_child(game)
	game.valley.set_physics_process(false)
	game._toggle_sound()
	game._begin()
	check(game.valley.region!=null,'court floor loaded')
	if not check(game.route_to('court.beds'),'route to the beds'): return
	for i in 9000:
		if game.valley.nearby=='court.beds' or game.valley.route.is_empty(): break
		game.valley._physics_process(1.0/120.0)
	if not check(game.valley.nearby=='court.beds','reach the beds'): return
	key(game,KEY_E)
	if not check(game.mode=='court_story','E opens the board, not a one-click page'): return
	key(game,KEY_ESCAPE)
	check(game.mode=='walk' and not game.story.data.bells.events.has('court.habits'),'Esc leaves without solving')
	key(game,KEY_E)
	check(game.mode=='court_story','board reopens')
	# Wrong twice, then right through the shown hotkeys.
	var hotkeys:=SignsView.SIGN_KEYS
	for attempt in 2:
		for person in 5:
			key(game,KEY_1+person)
			key(game,hotkeys[SignsView.DISPLAY.find((person+1+attempt)%5)])
		key(game,KEY_E)
		check(game.mode=='court_story' and not game.story.data.bells.events.has('court.habits'),'wrong board stays open, attempt %d'%attempt)
	for person in 5:
		key(game,KEY_1+person)
		key(game,hotkeys[SignsView.DISPLAY.find(person)])
	key(game,KEY_E)
	check(game.mode=='walk' and game.story.data.bells.events.get('court.habits',-1)==0,'solving resolves court.habits')
	var saved:=Journey.new()
	check(saved.resume(SLOT) and saved.data.bells.events.has('court.habits'),'solution saved')
	check(Bells.available(game.story.data,'court.nae'),'chapter continues after the board')
