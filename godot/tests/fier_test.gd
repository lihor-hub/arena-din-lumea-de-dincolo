extends SceneTree

const Game=preload('res://campaign.gd')
const Journey=preload('res://journey.gd')
const Fighter=preload('res://fighter.gd')
const Smith=preload('res://smith.gd')
const Workshop=preload('res://workshop.gd')
const SLOT:='user://test-fier.json'
var game:=Game.new()
var errors:=0

func _initialize() -> void: call_deferred('run')

func check(ok:bool,label:String) -> bool:
	if not ok:
		push_error(label)
		errors+=1
	return ok

func travel(id:String) -> bool:
	var world:=game.valley
	game._route(id)
	for tick in 7500:
		if world.route.is_empty(): break
		world._physics_process(.0125)
	return check(world.nearby==id,'route '+id+' stopped at '+str(world.hero.position))

func fight(id:int) -> bool:
	var v:=game.valley
	var h:=v.hunt
	game._interact()
	if not check(game.mode=='walk','hunt gate'): return false
	game._draw_weapon()
	game._rest_hunt()
	game._hunt_screen()
	if not check(h.drawn and h.foes[id].visible,'draw after pause'): return false
	for tick in 3000:
		if id in game.story.data.hunts or not h.drawn: break
		var delta:Vector3=h.foes[id].global_position-v.hero.global_position
		delta.y=0
		var move:=delta.normalized() if delta.length()>1.35 else Vector3.ZERO
		var action:=Fighter.QUICK if delta.length()<1.7 and h.held.can_act(.00833) else 0
		h.simulate(1./120,move,action)
		if tick%12==0 and h.drawn: game._process(.1)
	if not check(id in game.story.data.hunts,'hunt %d at %s vs %s'%[id,v.hero.position,h.foes[id].position]): return false
	check(not h.set_drawn(false),'sheathe')
	game._walk()
	return true

func run() -> void:
	game.slot=SLOT
	if FileAccess.file_exists(SLOT): DirAccess.remove_absolute(SLOT)
	root.add_child(game)
	game._toggle_sound()
	game.valley.set_physics_process(false)
	game._create()
	var story:=game.story
	var d:=story.data
	d.eve=Journey.Midsummer.STEPS.size()
	d.forest=Journey.ForestTale.STEPS.size()
	d.answers=[0,1]
	var old:=d.duplicate(true)
	for key in ['oath','pledges','hunts','skills','arm','forged']: old.erase(key)
	check(Journey.valid(old) and old.forged==1 and old.hunts==[],'Codrul save migration')
	for bad in [{'hunts':[1,1]},{'oath':3},{'skills':[3,0,0]},{'forged':31},{'arm':1},{'pledges':[1]}]:
		var corrupt:=old.duplicate(true)
		corrupt.merge(bad,true)
		check(not Journey.valid(corrupt),'reject '+str(bad))
	game._begin()
	check(not Smith.choose(d,4,false),'forge required')
	if travel('forge'):
		var at_forge:=game.valley.hero.position
		game._inventory(true)
		Workshop.weapons(game,4)
		Workshop._choose(game,4)
		check(d.arm==4 and Smith.iron(d)==0,'craft one long sword')
		check(Smith.choose(d,0,false) and Smith.choose(d,4,false) and Smith.iron(d)==0,'free swap')
		Workshop._learn(game,0)
		Workshop._learn(game,0)
		Workshop._learn(game,1)
		check(d.skills==[2,0,0],'spend only earned skill points')
		game._back_to_gear()
		game._close_inventory()
		var restored:=Journey.new()
		check(game.valley.hero.position.is_equal_approx(at_forge) and restored.resume(SLOT) and is_equal_approx(restored.data.x,at_forge.x) and is_equal_approx(restored.data.z,at_forge.z),'crafting preserves position and save')
	game._switch_forest()
	for i in Journey.Oath.STEPS.size():
		var page:=story.oath_task()
		if not check(story.goal()==page.at,'track oath') or not travel(page.at): break
		if page.has('hunt'):
			if not fight(page.hunt) or not travel(page.at): break
		game._interact()
		if not check(game.oath_page,'oath dialogue '+str(i)): break
		game._advance(i%2)
		var save:=Journey.new()
		if not check(save.resume(SLOT) and save.data.oath==i+1 and save.data.hunts==d.hunts and save.data.arm==4 and save.data.skills==[2,0,0],'reload step '+str(i)): break
	check(d.hunts.size()==3 and d.oath==11 and not d.woodland and story.goal()=='toader','back to valley')
	check(Smith.iron(d)==6,'hunt reward ledger')
	game._forest_notes()
	game._ending()
	game.queue_free()
	await process_frame
	DirAccess.remove_absolute(SLOT)
	print('Fier failures: ',errors)
	quit(errors)
