extends SceneTree

const Journey=preload('res://journey.gd')
const Game=preload('res://campaign.gd')
const SLOT:='user://test-forest.json'
var game:=Game.new()
var errors:=0

func _initialize() -> void:
	call_deferred('run')

func check(ok:bool,label:String) -> bool:
	if not ok:
		push_error(label)
		errors+=1
	return ok

func travel(id:String) -> bool:
	var valley:=game.valley
	game._route(id)
	for tick in 7500:
		if valley.route.is_empty(): break
		valley._physics_process(.0125)
		if tick%5==0: valley.legend.follow(valley.hero.position,.0625)
	return check(valley.nearby==id,'route '+id+' stopped at '+str(valley.hero.position))

func run() -> void:
	game.slot=SLOT
	if FileAccess.file_exists(SLOT): DirAccess.remove_absolute(SLOT)
	root.add_child(game)
	game._toggle_sound()
	var valley:=game.valley
	valley.set_physics_process(false)
	var endings:={}
	for variant in 4:
		game._create()
		var story:=game.story
		check(story.forest_task().is_empty(),'forest mystery starts at dawn')
		story.data.eve=Journey.Midsummer.STEPS.size()
		game._begin()
		var old:=story.data.duplicate(true)
		for k in ['forest','answers','woodland','talent']: old.erase(k)
		check(Journey.valid(old) and old.forest==0 and old.talent==-1,'migrate old saves')
		old.answers=[1]
		check(not Journey.valid(old),'reject premature decisions')
		check(not valley.can_walk(Vector3(110,0,-54)) and valley.can_walk(Vector3(113,0,-54)),'walk on the jetty but not through water')
		game._switch_forest()
		check(story.goal()=='glade' and not story.data.tracking,'forest objective')
		if variant==0:
			game._map()
			game._walk()
			check(not valley.route.is_empty(),'map preserves approach')
		for i in Journey.ForestTale.STEPS.size():
			var step:=story.forest_task()
			if not travel(step.at): break
			game._interact()
			var expected_mode := 'proof' if step.has('correct') else 'dialogue'
			if not check(game.mode==expected_mode and game.forest_page,'opens forest step '+str(i)): break
			if step.speaker in ['Vânătorul Petru','Ileana Ielelor']:
				check(valley.conversation.actor!=null,'speaker '+str(i))
			if step.has('correct'):
				var board := game.proof_board
				board.toggle_testimony()
				check(board.aid.text==step.words,'optional testimony has the exact subtitle')
				for index in 3: board.choose(index)
				board.submit()
				check(story.data.forest==i and board.selected==[1,1,1],'contradictory verdict stays')
				board.choose(1)
				board.submit()
			else:
				check(game.voice.stream!=null,'voiced step '+str(i))
			if i==9:
				game.ui.actions[0].pressed.emit()
				if not check(game.mode=='trial','song'): break
				var trial:=game.echoes
				for tick in 18: trial._process(1)
				for n in trial.sequence: trial.press(n)
				trial._process(1)
				check(valley.legend.escort,'Mihai follows the hero')
			elif not step.has('correct'): game._advance((variant>>story.data.answers.size())&1)
			var save:=Journey.new()
			if not check(save.resume(SLOT) and save.data.forest==i+1 and save.data.answers==story.data.answers,'restore step '+str(i)): break
			if i==5:
				game._inventory()
				game._talents()
				game._talent(variant%3)
				game._back_to_gear()
				game._close_inventory()
				check(save.resume(SLOT) and save.data.talent==variant%3 and save.data.x>100,'talent and position')
				story.data=save.data
				game._begin()
				check(story.goal()=='roots','resume at lake')
		check(story.goal()=='toader' and story.data.q==0 and story.data.forest==11,'main story restored')
		check(valley.legend.hearths.visible==(variant>=2) and valley.legend.spring.visible==(variant<2),'visible consequence')
		endings[Journey.ForestTale.ending(story.data.answers)]=true
		if variant==0: travel('toader')
	check(endings.size()==4,'four epilogues')
	game.queue_free()
	await process_frame
	DirAccess.remove_absolute(SLOT)
	print('Forest failures: ',errors)
	quit(int(errors>0))
