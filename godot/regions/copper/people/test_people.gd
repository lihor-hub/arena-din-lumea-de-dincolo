extends SceneTree
## Run from a private imported Godot copy: godot --headless -s regions/copper/people/test_people.gd
## Add -- --factory to require the shared actor factory and Campaign dialogue hook.
const People = preload('res://regions/copper/people.gd')
const Actor = People.Actor
const Profiles = People.Profiles
const Region = preload('res://regions/region_space.gd')
const Conversation = preload('res://conversation.gd')
const TITLE = preload('res://fonts/LiberationSerif-Bold.ttf')
const DT := 1.0 / 60.0
const ARRIVAL := 'copper.entry'

var failures := 0
var checks := 0
var max_contact := 0.0
var min_tool_floor := INF
var messages: Dictionary = {}

func _initialize() -> void:
	call_deferred('run')

func check(ok: bool, label: String) -> void:
	checks += 1
	if ok: return
	failures += 1
	# Pose tests sample hundreds of frames per actor. Print each distinct issue once.
	if not messages.has(label):
		messages[label] = true
		push_error(label)

func run() -> void:
	var before := {
		'choices':{'17':0,'19':1}, 'decisions':{'15':1}, 'answers':[],
		'bells':{'region':'copper','floor':'foundry','active':true,'events':{'court.watch':0}},
	}
	var after := before.duplicate(true)
	var events: Dictionary = after.bells.events
	events.merge({'copper.names':0,'copper.toll':0,'copper.forge':1,'copper.trail':0,
		'copper.petru':0,'copper.petruvoice':0,'copper.convoy':1,'copper.sluice':1})
	after.answers = [1,0]
	check(not People.cast(before).has(Profiles.PETRU),'Petru stays out of pre-forest saves')
	check(not People.cast(before).has('Costea'),'Costea does not precede the trail')
	check(People.page('copper.petruvoice',before).is_empty(),'legacy Petru page has no invalid answer lookup')
	check(People.create_actor('absent',before) == null,'unknown names go to Folk fallback')
	check(People.page('unknown',before).is_empty(),'unknown event has no accidental witness')
	check(People.cast({}).has(Profiles.RADA),'missing bells dictionary has a safe cast')
	var both := after.duplicate(true)
	both.answers = [0,1]
	both.choices['17'] = 1
	both.choices['19'] = 0
	both.decisions['15'] = 0
	both.bells.events['court.watch'] = 1
	both.bells.events['copper.convoy'] = 0
	both.bells.events['copper.sluice'] = 0
	both.bells.events['copper.forge'] = 0
	both.bells.events['court.costea'] = 0
	check(not People.cast(both).has('Costea'),'earlier custody still applies')
	check(People.page('copper.petruvoice',after).words.contains('numele meu, Petru'),'kept name reaches Petru page')
	check(People.page('copper.petruvoice',both).words.contains('cântecul pentru Mihai'),'kept song reaches Petru page')
	check(People.page('copper.petruvoice',both).words.contains('a primit Nefârtatul lutul'),'clay choice reaches Petru page')
	check(People.ambient_page('copper.names',after).words != People.ambient_page('copper.names',both).words,'Ilinca keeps each route')
	for id in ['copper.forge','copper.wheel','copper.watch','copper.silt']:
		check(People.ambient_page(id,after).words != People.ambient_page(id,both).words,'changed reply at '+id)
	var legacy := after.duplicate(true)
	legacy.bells.events.erase('copper.convoy')
	legacy.bells.events.erase('copper.sluice')
	check(People.ambient_page('copper.wheel',legacy).is_empty(),'old record does not invent sluice work')
	check(People.ambient_page('copper.watch',legacy).is_empty(),'old record does not invent convoy rescue')
	for state in [before,after,both,legacy]:
		check_stations(state)
	for ending in 3:
		var returned := after.duplicate(true)
		returned.bells.events.merge({'glass.luca':0,'beyond.threshold':0,'valley.oath':ending,'beyond.parley':1})
		check(not People.cast(returned).has('Costea'),'Costea leaves the trail once he reaches Tărâmul')
		check(People.ambient_page('copper.trail',returned).is_empty(),'no outdated greeting from Costea')
		check(People.ambient_page('copper.toll',returned).words != People.ambient_page('copper.toll',after).words,'re-entry reflects the oath')
		if ending == 1:
			check(not People.ambient_page('copper.forge',returned).words.contains('Luca'),'Șerban cannot recall the paid name')
		check_stations(returned)
	check_reload(before,after)
	if '--factory' in OS.get_cmdline_user_args(): check_campaign(after)

	var all: Dictionary = People.cast(after)
	check(all.size() == Profiles.ALL.size(),'completed record has nine characters')
	var face_meshes: Dictionary = {}
	for speaker in all:
		var actor: Node3D = People.create_actor(speaker,after)
		root.add_child(actor)
		actor.set_process(false)
		var face: Mesh = actor.head.get_node('SculptedHead').mesh
		check(not face_meshes.has(face),'distinct face kit for '+speaker)
		face_meshes[face] = true
		check_rig(actor,speaker)
		actor.free()
	print('Copper people · %d checks · %d pose and continuity failures · %d profiles · max second-hand miss %.1f mm · lowest rigid prop %.1f cm above floor' %
		[checks,failures,all.size(),max_contact*1000,min_tool_floor*100])
	quit(1 if failures else 0)

func check_stations(data: Dictionary) -> void:
	var copy := data.duplicate(true)
	var space := Region.new()
	root.add_child(space)
	space.build(data)
	var rows: Dictionary = People.cast(data)
	var landing := 'copper.well' if data.choices['17'] == 1 else ARRIVAL
	for id in space.sites:
		var reply := People.ambient_page(id,data)
		if reply.is_empty(): continue
		check(rows.has(reply.speaker),'ambient speaker present at '+id)
		if rows.has(reply.speaker):
			check(rows[reply.speaker][1] == id,'ambient speaker staged at '+id)
		check_page(reply,id)
	for id in ['copper.toll','copper.petruvoice']:
		var reply := People.page(id,data)
		if not reply.is_empty(): check_page(reply,id)
	for speaker in rows:
		var row: Array = rows[speaker]
		var id: String = row[1]
		check(space.people.has(speaker),'region mounted '+speaker)
		var actor: Node3D = space.people[speaker]
		var point := space.point(id)
		check(point.distance_to(actor.position) >= .9,'useable approach clearance for '+speaker)
		check(point.distance_to(actor.position) < 1.6,'spoken range for '+speaker)
		check(not space.path(space.point(landing),point).is_empty(),'reachable station '+id)
		for i in space.solids.size() - space.people.size():
			var box := space.solids[i]
			var feet := AABB(actor.position-Vector3(.22,0,.24),Vector3(.44,1.58,.48))
			check(not box.intersects(feet),'clear actor footprint for '+speaker)
		if '--factory' in OS.get_cmdline_user_args():
			check(actor is Actor,'shared factory installs Copper actor at '+id)
			check_camera(space,id,speaker)
	check(copy == data,'cast and conversations keep input data intact')
	space.free()

func check_page(reply: Dictionary, id: String) -> void:
	var words: String = reply.words
	var size := 20 if words.length() > 220 else 22
	var box := TITLE.get_multiline_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,915,size)
	check(box.y <= 131,'subtitle fits at '+id)

func check_reload(before: Dictionary, after: Dictionary) -> void:
	var space := Region.new()
	root.add_child(space)
	space.build(before)
	var old := space.people[Profiles.LINA].position as Vector3
	space.restore(after)
	var new := space.people[Profiles.LINA].position as Vector3
	check(old.distance_to(new) > 2.0,'Lina changes station after sluice result')
	space.free()
	var reloaded := Region.new()
	root.add_child(reloaded)
	reloaded.build(after.duplicate(true))
	check(reloaded.people[Profiles.LINA].position == new,'save reload reconstructs Lina station')
	reloaded.free()

func check_camera(space: Node3D, id: String, speaker: String) -> void:
	var world := CameraFixture.new()
	root.add_child(world)
	world.region = space
	world.hero.position = space.point(id)
	var conversation := Conversation.new()
	conversation.begin(world,speaker,id)
	check(conversation.actor == space.people[speaker],'unobstructed close-up at '+id)
	conversation.finish(world)
	check(world.hero.visible,'dialogue restores hero visibility at '+id)
	world.free()

func check_campaign(data: Dictionary) -> void:
	var script: Script = load('res://campaign.gd')
	var game: Node = script.new()
	game.slot = 'user://test-copper-cast.json'
	root.add_child(game)
	game.story.data.merge(data.duplicate(true),true)
	var record: Dictionary = game.story.data.bells
	record.tracking = true
	record.anchor = ARRIVAL
	game.valley.load_floor(game.story,ARRIVAL)
	game._walk()
	game.valley.hero.position = game.valley.region.point('copper.forge')
	game.valley._navigate(false)
	check(game._bell_hint().contains(Profiles.SERBAN),'walk hint names the Copper resident')
	var snapshot: Dictionary = record.duplicate(true)
	var key := InputEventKey.new()
	key.keycode = KEY_E
	key.pressed = true
	root.push_input(key)
	check(game.mode == 'dialogue' and game.bell_page.is_empty(),'E opens the repeatable Copper dialogue')
	check(game.valley.conversation.actor == game.valley.region.people[Profiles.SERBAN],'Campaign frames the authored turnător')
	if game.mode == 'dialogue':
		game.ui.actions[0].pressed.emit()
	check(game.mode == 'walk' and record == snapshot,'closing ambient dialogue never records an event')
	game.free()

func check_rig(actor: Node3D, speaker: String) -> void:
	var first: Vector3 = actor.prop.position
	var worked := false
	var contact_samples := 0
	var best := 0.0
	var initial_open: float = actor.opening.scale.y
	var tool_meshes: Array[Node] = actor.prop.find_children('*','MeshInstance3D',true,false)
	var distinct_materials: Dictionary = {}
	for mesh in tool_meshes:
		for surface in mesh.mesh.get_surface_count():
			var paint: Material = mesh.get_active_material(surface)
			check(paint != null,'every tool surface painted for '+speaker)
			distinct_materials[paint] = true
	check(distinct_materials.size() >= 2,'multiple intentional tool materials for '+speaker)
	for i in ceili((actor.profile.period+1.0)/DT):
		actor._process(DT)
		worked = worked or actor.work_weight > .95
		check_contacts(actor,speaker)
		for mesh in tool_meshes:
			var y: float = (mesh.global_transform * mesh.get_aabb()).position.y
			min_tool_floor = minf(min_tool_floor,y)
			check(y > .05,'prop clears ground for '+speaker)
		if actor.touch and actor.touch_weight > .99:
			var free_palm: Vector3 = actor.wrists[0].to_global(actor.PALM)
			var miss: float = free_palm.distance_to(actor.touch.global_position)
			max_contact = maxf(max_contact,miss)
			contact_samples += 1
			check(miss < .020,'second hand reaches its contact for '+speaker)
	check(worked,'routine has a full work beat for '+speaker)
	check(not actor.touch or contact_samples > 20,'second hand holds a visible contact for '+speaker)
	check(actor.prop.position == first,'tool grip anchor stays fixed for '+speaker)
	actor.react(true)
	actor.speak(true)
	for i in 180:
		actor._process(DT)
		best = maxf(best,actor.opening.scale.y)
		check_contacts(actor,speaker)
	check(best > initial_open+.012,'subtitled speech animates the mouth for '+speaker)
	check(actor.work_weight < .001,'speech suspends work for '+speaker)
	actor.speak(false)
	actor.react(false)
	for i in 60: actor._process(DT)
	check(actor.voice == 0.0 and is_equal_approx(actor.rotation.y,actor.station_yaw),'speech releases pose and station yaw for '+speaker)

func check_contacts(actor: Node3D, speaker: String) -> void:
	var low := INF
	var high := 0.0
	for sole in actor.soles:
		var y: float = sole.global_position.y
		low = minf(low,y)
		high = maxf(high,y)
	check(absf(low) < .001,'planted feet for '+speaker)
	check(high < .076,'limited heel rise for '+speaker)
	for i in 2:
		var elbow: Node3D = actor.elbows[i]
		var wrist: Node3D = actor.wrists[i]
		check(elbow.global_position.is_finite() and wrist.global_position.is_finite(),'finite articulated joints for '+speaker)
		check(is_equal_approx(elbow.global_position.distance_to(wrist.global_position),-wrist.position.y*actor.body.scale.y),
			'forearm length preserved during pose for '+speaker)

class CameraFixture extends Node3D:
	var region: Node3D
	var room := false
	var hero := Node3D.new()
	var marker := Node3D.new()
	var lens := Camera3D.new()
	var villagers := {}
	var residents := {}
	var show_marker := false

	func _ready() -> void:
		add_child(hero)
		add_child(marker)
		add_child(lens)

	func _update_camera(_delta: float) -> void:
		pass
