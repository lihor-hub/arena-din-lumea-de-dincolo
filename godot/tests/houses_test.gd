extends SceneTree

const Game=preload('res://campaign.gd')
const Journey=preload('res://journey.gd')
const SLOT:='user://test-houses.json'
var game:=Game.new()
var world:=game.valley
var errors:=0

func _initialize() -> void:
	call_deferred('run')

func check(ok:bool, why:String) -> bool:
	if not ok:
		push_error(why)
		errors+=1
	return ok

func walk() -> void:
	for tick in 2400:
		if world.route.is_empty(): return
		world._physics_process(1.0/120)

func run() -> void:
	game.slot=SLOT
	if FileAccess.file_exists(SLOT): DirAccess.remove_absolute(SLOT)
	root.add_child(game)
	game._toggle_sound()
	game._create()
	game._begin()
	world.set_physics_process(false)
	var saved:=Journey.new()
	var legacy:=game.story.data.duplicate(true)
	legacy.erase('secrets')
	legacy.erase('eve')
	legacy.erase('vow')
	check(Journey.valid(legacy) and legacy.secrets.clues.is_empty(),'old save migration')
	game.story.data=legacy
	game._walk()
	check(game.story.goal()=='toader' and game.story.data.vow==-1 and world.summer.phase=='normal','old save skips prologue')
	var rig:=world.hero.body.get_node_or_null('TailoredBody')
	check(rig!=null and rig.skeleton.get_bone_count()>=13,'skinned hero')
	game._route('toader')
	walk()
	game._interact()
	check(world.conversation.actor==world.villagers.toader and not world.marker.visible,'Toader close-up')
	game._walk()
	check(world.hero.visible and world.marker.visible,'camera restored')
	for id in ['forge','manor','toader']:
		check(world.doors.has(id),'door at '+id)
		game._route(id)
		walk()
		if not check(world.entrance()==id,'travel to '+id): break
		var outside:=world.hero.transform
		game._enter()
		check(game.mode=='room' and not world.ground.visible,'enter '+id)
		check(world.lens.position.z>5,'camera through front wall')
		if id=='toader':
			var floor_point:=Vector3(-4.4,0,4.6)
			if world.plot(floor_point):
				walk()
				check(world.hero.position.distance_to(floor_point)<.45,'floor click must reach target')
		for i in world.objects.size():
			var item:String=world.objects.keys()[i]
			game._approach(i)
			walk()
			if not check(world.nearby==item,'reach %s/%s at %s'%[id,item,world.hero.position]): continue
			game._process(.01)
			game.inspect_button.pressed.emit()
			check(game.mode=='inspect' and world.conversation.actor!=null,'inspect '+item)
			game._record()
			check(saved.resume(SLOT) and is_equal_approx(float(saved.data.x),outside.origin.x) and is_equal_approx(float(saved.data.z),outside.origin.z),'save outdoors')
		game._journal()
		game._room()
		if id=='toader':
			game._approach(world.objects.keys().find('masa'))
			walk()
			game._inspect()
			if not check(game.mode=='proof','tally opens proof board'): break
			var board := game.proof_board
			board.choose(1)
			board.choose(2)
			board.submit()
			check(game.mode=='proof' and not game.story.data.secrets.get('solved',false),'wrong tool keeps evidence open')
			board.choose(3)
			board.submit()
			check(game.mode=='inspect' and game.choice_page,'confession')
			game._record(1)
			check(saved.resume(SLOT) and saved.data.secrets.choice==1 and saved.data.q==0,'optional decision persists independently')
		game._leave()
		check(world.ground.visible and world.hero.transform.is_equal_approx(outside),'return '+id)
	for id in Journey.DYES:
		game._route(id)
		walk()
		if not check(world.nearby==id,'reach '+id): continue
		game._interact()
		game.ui.actions[0].pressed.emit()
		check(saved.resume(SLOT) and saved.data.coat==Journey.DYES[id] and saved.data.gold==0,'learn '+id)
	check(saved.data.dyes==7,'three settlement dyes')
	var invalid:=saved.data.duplicate(true)
	invalid.dyes=0
	check(not Journey.valid(invalid),'reject locked dye')
	DirAccess.remove_absolute(SLOT)
	print('House failures: ',errors)
	quit(errors)
