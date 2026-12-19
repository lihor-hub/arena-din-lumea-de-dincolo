extends SceneTree
## Run in a private imported Godot copy:
## godot --headless -s regions/court/people/test_people.gd

const People = preload('res://regions/court/people.gd')
const Space = preload('res://regions/region_space.gd')
const Conversation = preload('res://conversation.gd')
const Game = preload('res://campaign.gd')

var failures := 0
var checks := 0
var pose_samples := 0

class ShotHero extends Node3D:
	var body := Node3D.new()

	func _ready() -> void:
		add_child(body)

class ShotFixture:
	var region: Node3D
	var hero := ShotHero.new()
	var lens := Camera3D.new()
	var marker := Node3D.new()
	var residents := {}
	var villagers := {}
	var room: Node3D
	var show_marker := true

	func _update_camera(_speed: float) -> void:
		pass

func _initialize() -> void:
	call_deferred('run')

func check(ok: bool, label: String) -> void:
	checks += 1
	if ok: return
	failures += 1
	push_error(label)

func record(decision: int, copies: int) -> Dictionary:
	return {
		'choices':{'9':decision,'17':decision,'19':decision},
		'decisions':{'15':decision},
		'bells':{'region':'court','floor':'market','active':true,'tracking':true,
			'events':{'valley.slate':0,'court.watch':copies}},
	}

func bounds_of(parent: Node3D, meshes: Array[Node]) -> AABB:
	var bounds := AABB()
	for part: MeshInstance3D in meshes:
		var pose := parent.global_transform.affine_inverse() * part.global_transform
		var shape := pose * part.get_aabb()
		bounds = shape if bounds.size==Vector3.ZERO else bounds.merge(shape)
	return bounds

func inspect_actor(actor: Node3D, speaker: String) -> void:
	check(actor.arms.size()==2 and actor.legs.size()==2 and actor.soles.size()==4,'articulated joints: '+speaker)
	check(actor.wrists[1].get_node_or_null('Hand') is MeshInstance3D,'tool hand is tailored: '+speaker)
	check(actor.prop.get_parent()==actor.grip_anchor,'prop attached at grip: '+speaker)
	check(actor.grip_anchor.get_parent()==actor.wrists[1],'grip attached to wrist: '+speaker)
	check(actor.head.get_node_or_null('SculptedHead') is MeshInstance3D,'sculpted face: '+speaker)
	check(actor.eyes.size()==2 and actor.brows.size()==2 and actor.opening!=null,'gaze and lips: '+speaker)
	var meshes: Array[Node] = actor.authored_prop.find_children('*','MeshInstance3D',true,false)
	check(meshes.size()>=3,'tool geometry: '+speaker)
	for part: MeshInstance3D in meshes:
		for i in part.mesh.get_surface_count():
			var material := part.get_active_material(i) as StandardMaterial3D
			check(material!=null and material.transparency==BaseMaterial3D.TRANSPARENCY_DISABLED,
				'opaque imported tool surface: '+speaker)
	var grip_box := bounds_of(actor.prop,meshes)
	check(grip_box.grow(.042).has_point(Vector3.ZERO) and grip_box.size.length()<.45,'grip and metre scale: '+speaker)

	var work_min := INF
	var work_max := 0.0
	var talk_max := 0.0
	var talk_min := INF
	var worst_floor_error := 0.0
	var lowest_tool := INF
	var largest_foot_lift := 0.0
	# Sample the entire longest idle cycle, then a speaking beat and recovery.
	for frame in 1100:
		if frame==790:
			actor.react(true)
			actor.speak(true)
		elif frame==1030:
			actor.speak(false)
			actor.react(false)
		actor._process(1.0/60)
		pose_samples += 1
		var low := INF
		for sole in actor.soles:
			var foot_y := actor.to_local(sole.global_position).y
			low = minf(low,foot_y)
			largest_foot_lift = maxf(largest_foot_lift,foot_y)
		worst_floor_error = maxf(worst_floor_error,absf(low))
		var tool_bounds: AABB = (actor.global_transform.affine_inverse()*actor.prop.global_transform)*grip_box
		lowest_tool = minf(lowest_tool,tool_bounds.position.y)
		if frame<790:
			work_min = minf(work_min,actor.routine_strength)
			work_max = maxf(work_max,actor.routine_strength)
		else:
			talk_max = maxf(talk_max,actor.opening.scale.y)
			talk_min = minf(talk_min,actor.opening.scale.y)
	check(work_min<.05 and work_max>.8,'routine has a pause and a full stroke: '+speaker)
	check(talk_max-talk_min>.012 and actor.voice<.01,'mouth varies then closes: '+speaker)
	check(worst_floor_error<.002 and largest_foot_lift<.07,'feet stay planted: '+speaker)
	check(lowest_tool>.43,'tool clears ground throughout poses: '+speaker)
	actor.rotation.y = 1.8
	actor.react(true)
	actor.react(false)
	check(is_equal_approx(actor.rotation.y,actor.station_yaw),'resident returns to work facing: '+speaker)

func inspect_floor(data: Dictionary) -> void:
	var floor := Space.new()
	root.add_child(floor)
	floor.build(data)
	var cast := People.cast(data)
	var landing := floor.point('court.entry')
	var approaches := ['court.entry','court.copper','court.register']
	for row in cast.values():
		if row[1] not in approaches: approaches.append(row[1])
	if '--all-sites' in OS.get_cmdline_user_args(): approaches = floor.sites.keys()
	for id in approaches:
		if not floor.sites.has(id): continue
		check(floor.can_stand(floor.point(id)),'free approach: '+id)
		check(not floor.path(landing,floor.point(id)).is_empty(),'connected approach: '+id)
	for speaker in cast:
		var row: Array = cast[speaker]
		if not floor.sites.has(row[1]): continue
		var origin: Vector3 = floor.people[speaker].position
		if '--factory' in OS.get_cmdline_user_args():
			check(floor.people[speaker].get('authored_prop') is Node3D,'floor mounts custom actor: '+speaker)
		check(floor.bounds.has_point(Vector2(origin.x,origin.z)),'resident inside market: '+speaker)
		for obstacle: AABB in floor.solids:
			if obstacle.size==Vector3(.52,1.68,.52): continue
			check(not obstacle.grow(.14).has_point(origin+Vector3.UP*.18),'station avoids scenery: '+speaker)
	var fixture := ShotFixture.new()
	fixture.region = floor
	for node in [fixture.hero,fixture.lens,fixture.marker]: floor.add_child(node)
	for speaker in cast:
		var row: Array = cast[speaker]
		if not floor.sites.has(row[1]): continue
		fixture.hero.position = floor.point(row[1])
		var shot := Conversation.new()
		shot.begin(fixture,speaker,row[1])
		check(shot.actor==floor.people[speaker],'conversation finds the resident by display name: '+speaker)
		shot.finish(fixture)
		check(not floor.people[speaker].speaking,'conversation restores silent idle: '+speaker)
	floor.free()

func inspect_ambient(data: Dictionary) -> void:
	var game := Game.new()
	game.slot = 'user://test-court-people.json'
	root.add_child(game)
	if not game.muted: game._toggle_sound()
	game.valley.set_physics_process(false)
	game.story.data.bells = data.bells.duplicate(true)
	game.story.data.bells.anchor = 'court.entry'
	for id in game.Bells.events('court'):
		if game.Bells.event(id).at=='court.anica':
			game.story.data.bells.events[id] = 0
	var before: Dictionary = game.story.data.bells.duplicate(true)
	game.valley.load_floor(game.story,'court.entry')
	game._walk()
	var floor: Node3D = game.valley.region
	if not floor.sites.has('court.anica'):
		check(false,'ambient integration fixture needs the expanded market')
		game.free()
		return
	game.valley.hero.position = floor.point('court.anica')
	game.valley._navigate(false)
	var talk := InputEventKey.new()
	talk.keycode = KEY_E
	talk.pressed = true
	game._unhandled_key_input(talk)
	check(game.mode=='dialogue' and game.bell_page.is_empty(),'E opens a repeatable, non-event conversation')
	check(game.valley.conversation.actor==floor.people['Anica, brutăreasa'],'ambient baker is visible in the close shot')
	if game.mode=='dialogue': game.ui.actions[0].pressed.emit()
	check(game.mode=='walk' and game.story.data.bells==before,'closing ambient conversation preserves the save record')
	game.free()

func run() -> void:
	var confined := record(0,0)
	var working := record(1,1)
	var old := {'bells':{}}
	check(People.page('court.costea',old).words.contains('drugi'),'unknown old decision uses custody default')
	check(People.page('court.costea',working).words.contains('cărat piatră'),'work sentence gets a distinct account')
	check(People.page('court.mircea',confined).words.contains('Toader'),'public Radu testimony acknowledged')
	check(People.page('court.mircea',working).words.contains('păstrare'),'private Radu testimony acknowledged')
	check(People.page('court.ilinca',confined).words.contains('Dă-mi mâna'),'romance remembered')
	check(People.page('court.ilinca',working).words.contains('Ține colțul'),'friendship remembered')
	check(People.page('court.ilinca',old).words.contains('Ajută-mă să țin fila'),'missing relationship stays unspecified')
	check(People.page('court.unused',old).is_empty(),'unknown event does not reuse another speaker')
	check(People.ambient_page('',old).is_empty(),'empty ground has no ambient speaker')
	check(People.create_actor('absent',old)==null,'generic fallback remains possible')
	var trial_replies := {}
	for verdict in 3:
		var after := record(0,0)
		after.bells.events['court.verdict'] = verdict
		var reaction := People.ambient_page('court.stanca',after)
		check(reaction.speaker=='Jupâneasa Stanca','Stanca responds to the verdict')
		trial_replies[reaction.words] = true
	check(trial_replies.size()==3,'every verdict has a different Stanca reaction')
	confined.bells.events['court.cantor']=0
	var cast := People.cast(confined)
	var props := {}
	var heights := {}
	var faces := {}
	for speaker in cast:
		var actor := People.create_actor(speaker,confined)
		root.add_child(actor)
		actor.set_process(false)
		inspect_actor(actor,speaker)
		props[actor.look.prop] = true
		heights[actor.look.height] = true
		faces[actor.head.get_node('SculptedHead').mesh] = true
		actor.free()
	check(props.size()==10 and heights.size()>=9 and faces.size()==cast.size(),'prop, stature and face variety')
	var costea := People.create_actor('Costea',working)
	root.add_child(costea)
	costea.set_process(false)
	check(not costea.in_custody and costea.look.hat=='none','Costea work costume visible')
	inspect_actor(costea,'Costea at work')
	costea.free()
	inspect_floor(confined)
	inspect_floor(working)
	if '--ambient' in OS.get_cmdline_user_args(): inspect_ambient(confined)
	await process_frame
	print('Court people: %d cast, %d tool designs, %d pose samples, %d checks, %d failures' %
		[cast.size(),props.size(),pose_samples,checks,failures])
	quit(1 if failures>0 else 0)
