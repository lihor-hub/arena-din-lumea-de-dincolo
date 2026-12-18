extends SceneTree

const Journey=preload('res://journey.gd')
const Game=preload('res://campaign.gd')
const SLOT:='user://test-mountain.json'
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
	var world:=game.valley
	game._route(id)
	for tick in 6800:
		if world.route.is_empty(): break
		var before:=world.hero.position
		world._physics_process(1.0/120)
		var p:=world.hero.position
		if not check(absf(p.y-before.y)<.045 and is_equal_approx(p.y,world.ground.height(p)),'ground contact '+str(p)): return false
	return check(world.nearby==id,'route to '+id+' stopped at '+str(world.hero.position))

func run() -> void:
	game.slot=SLOT
	if FileAccess.file_exists(SLOT): DirAccess.remove_absolute(SLOT)
	root.add_child(game)
	game._toggle_sound()
	var valley:=game.valley
	valley.set_physics_process(false)
	for choice in 2:
		game._create()
		var story:=game.story
		check(story.mountain_task().is_empty(),'wait until dawn')
		story.data.eve=Journey.Midsummer.STEPS.size()
		story.data.q=1
		story.data.arc=Journey.Threads.ARCS[1].size()
		game._begin()
		var old:=story.data.duplicate(true)
		for key in ['mountain','bronze','tracking']: old.erase(key)
		check(Journey.valid(old) and not old.tracking and old.mountain==0,'old save migration')
		old.x=-72
		old.z=1
		check(not Journey.valid(old),'reject missing southwest terrain')
		game._journal()
		game._switch_path()
		check(story.goal()=='pass' and valley.guardian.position.x> -2,'boss stays on bridge')
		while story.data.tracking:
			var id:=story.goal()
			if not travel(id): break
			if id=='crest': check(valley.hero.position.y>6,'climb to summit')
			game._interact()
			if not check(game.mode=='dialogue' and game.mountain_page,'dialogue '+id): break
			if id in ['sheep','hermit','abbey']:
				check(valley.conversation.actor==valley.villagers[id],'speaker '+id)
				check(absf(valley.lens.position.y-valley.villagers[id].head.global_position.y)<.5,'eye height '+id)
			game._advance(choice)
			if id=='hollow': check(valley.bronze.visible==(story.data.bronze==1),'bronze pickup or return')
			var saved:=Journey.new()
			if not check(saved.resume(SLOT) and saved.data.mountain==story.data.mountain and saved.data.bronze==story.data.bronze,'save at '+id): break
			if id=='abbey':
				var position:=valley.hero.position
				story.data=saved.data
				game._begin()
				check(position.is_equal_approx(valley.hero.position),'restore altitude')
				check(story.goal()==('sheep' if choice==0 else 'hollow'),'branch route')
		check(story.data.mountain==Journey.Mountain.STEPS.size() and story.data.bronze==choice,'side quest completed')
		check(story.goal()=='bridge' and story.data.q==1 and story.data.gold==0,'main quest unchanged')
		check(valley.ground.flock.visible==(choice==1),'the herd stays only if sheltered')
		var pen:Vector3=valley.ground.flock.position+valley.ground.Flock.ANIMALS[0][0]
		check(valley.can_walk(pen)==(choice==0),'sheep collision follows the flock')
		travel('bridge')
	game.queue_free()
	await process_frame
	DirAccess.remove_absolute(SLOT)
	print('Mountain failures: ',errors)
	quit(int(errors>0))
