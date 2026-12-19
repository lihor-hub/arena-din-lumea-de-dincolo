extends SceneTree
## Run in a private Godot 4.5.1 import. --factory also checks the shared runtime hooks.
const People = preload("res://regions/glass/people.gd")
const Profiles = People.Profiles
const Actor = People.Actor
const Region = preload("res://regions/region_space.gd")
const Fixture = preload("res://regions/glass/story/tests/fixture.gd")
const Conversation = preload("res://conversation.gd")
const FontAsset = preload("res://fonts/LiberationSerif-Bold.ttf")
const DT := 1.0/60.0
const LANDING := "glass.entry"

var checks := 0
var failures := {}
var max_contact := 0.0
var min_prop_y := INF
var max_heel := 0.0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if ok: return
	if not failures.has(label): push_error(label)
	failures[label] = failures.get(label,0)+1

func run() -> void:
	var early := {
		"choices":{"17":0,"19":1},"decisions":{"15":1},"answers":[1,0],"bronze":0,
		"bells":{"active":true,"tracking":true,"region":"glass","floor":"ridge","anchor":LANDING,
			"events":{"court.watch":0,"copper.trail":0,"copper.petru":0,"copper.forge":0}},
	}
	var rescued := early.duplicate(true)
	rescued.bells.events.merge({
		"glass.shelter":0,"glass.reflection":0,"glass.pass_guard":1,"glass.mine_guard":0,"glass.luca":0,
	})
	var letters := rescued.duplicate(true)
	letters.bells.events["glass.brothers"] = 0
	var invited := rescued.duplicate(true)
	invited.bells.events.merge({"glass.brothers":1,"beyond.threshold":0})
	var returned := invited.duplicate(true)
	returned.bells.events.merge({"beyond.vigil":0,"valley.oath":1})
	var legacy := early.duplicate(true)
	legacy.bells.events = {"court.watch":0,"copper.trail":0}
	legacy.bells.events.merge({"glass.shelter":0,"glass.reflection":0})
	legacy.erase("decisions")
	legacy.erase("answers")
	var earlier_choices := early.duplicate(true)
	earlier_choices.choices["17"] = 1
	earlier_choices.choices["19"] = 0
	earlier_choices.decisions["15"] = 0
	earlier_choices.bells.events["court.watch"] = 1
	earlier_choices.bronze = 1

	var initial := People.cast(early)
	var post := People.cast(rescued)
	check(not initial.has(Profiles.RESCUED) and post.has(Profiles.RESCUED),"rescued climber appears after report")
	check(initial[Profiles.KEEPER][1] == "glass.hearth" and post[Profiles.KEEPER][1] == "glass.infirmary",
		"keeper moves to the beds after rescue")
	check(not People.cast(earlier_choices).has("Costea"),"custody excludes Costea")
	check(not People.cast(invited).has("Costea"),"Costea leaves when he reaches Tărâmul")
	check(not People.cast(invited).has("Fârtatul") and not People.cast(invited).has("Nefârtatul"),
		"invited brothers leave the ridge")
	check(People.cast(letters).has("Fârtatul") and People.cast(letters).has("Nefârtatul"),
		"written testimony leaves the brothers on the ridge")
	check(not People.cast(returned).has("Luca"),"Luca leaves for the later chapter even on re-entry")
	check(People.cast(legacy).has("Luca") and not People.cast(legacy).has(Profiles.PETRU),
		"legacy trails resume without inventing a meeting with Petru")
	check(not initial.has("Luca") and not initial.has("Fârtatul"),"a new arrival does not stage the summit early")
	check(not People.cast({}).is_empty(),"incomplete record has safe defaults")
	check(People.create_actor("absent",early) == null,"unknown speakers preserve the stock fallback")
	check(People.page("unknown",early).is_empty(),"unknown event has no accidental witness")
	check(People.ambient_page("glass.ledger",early).words != People.ambient_page("glass.ledger",earlier_choices).words,
		"Ilinca retains the relationship and copies decisions")
	check(People.ambient_page("glass.infirmary",early).words != People.ambient_page("glass.infirmary",earlier_choices).words,
		"guide distinguishes bronze from the restored beech")
	check(People.ambient_page("glass.cloister",early).words.contains("numele meu"),
		"Petru reacts to the kept name")
	var sworn := People.page("glass.brothers",rescued)
	check(sworn.lead_in.size() == 2 and sworn.lead_in[1].speaker == "Nefârtatul","both brothers speak")
	check_caption(sworn)
	for reply in sworn.lead_in: check_caption(reply)
	var paid := rescued.duplicate(true)
	paid.bells.events.merge({"copper.sheet":0,"copper.obste":0})
	var watch := paid.duplicate(true)
	watch.bells.events["copper.obste"] = 2
	var paid_words: String = People.page("glass.brothers",paid).lead_in[1].words
	var watch_words: String = People.page("glass.brothers",watch).lead_in[1].words
	check(paid_words.contains("căruțaș") and not paid_words.contains("Achim"),"living witness leaves the erased name unspoken")
	check(watch_words.contains("schimbul") and watch_words != paid_words,"voluntary watch has its own testimony")

	for state in [early,rescued,letters,invited,returned,legacy,earlier_choices]:
		check_floor(state)
	check_station_change(early,rescued)
	for stage in ["glass.keepsake","glass.reflection","glass.pass_guard","glass.mine_guard","glass.costea","glass.brothers"]:
		var state := Fixture.save({"petru":true,"fate":"legacy"})
		state.bells.merge({"region":"glass","floor":"ridge","anchor":LANDING},true)
		var branch := 1 if stage in ["glass.mine_guard","glass.costea"] else 0
		check(Fixture.prefix(state,stage,{"glass.ascent":branch}),"prepare expanded cast at "+stage)
		check_floor(state)

	var faces := {}
	for speaker in Profiles.CAST:
		var actor := People.create_actor(speaker,rescued)
		root.add_child(actor)
		actor.set_process(false)
		var face: Mesh = actor.head.get_node("SculptedHead").mesh
		check(not faces.has(face),"distinct facial mesh for "+speaker)
		faces[face] = true
		check_rig(actor,speaker)
		actor.free()
	var luca := People.create_actor("Luca",legacy)
	root.add_child(luca)
	luca.set_process(false)
	check(luca.reflection and luca.tool == "none","trapped Luca searches with empty hands")
	check(faces.has(luca.head.get_node("SculptedHead").mesh),"Luca keeps his own face across the rescue")
	check_rig(luca,"Luca în oglindă")
	luca.free()
	if "--factory" in OS.get_cmdline_user_args():
		for style in 3: check_campaign(rescued,style)
	print("Glass cast · %d checks · %d distinct failures · %d profiles + trapped Luca · max second-hand miss %.1f mm · min prop floor %.1f cm · max sole lift %.1f mm" %
		[checks,failures.size(),Profiles.CAST.size(),max_contact*1000,min_prop_y*100,max_heel*1000])
	quit(0 if failures.is_empty() else 1)

func check_floor(data: Dictionary) -> void:
	var snapshot := data.duplicate(true)
	var floor := Region.new()
	root.add_child(floor)
	floor.build(data)
	var rows := People.cast(data)
	var site_claims := {}
	for speaker in rows:
		var site: String = rows[speaker][1]
		var position: Vector3 = floor.point(site)+rows[speaker][2]
		check(floor.people.has(speaker),"mounted actor "+speaker)
		if "--factory" in OS.get_cmdline_user_args():
			check(floor.people.get(speaker) is Actor,"shared factory mounts the dressed actor "+speaker)
		check(floor.people[speaker].position.is_equal_approx(position),"station placement "+speaker)
		check(floor.point(site).distance_to(position) >= .9,"approach clearance "+speaker)
		check(not floor.path(floor.point(LANDING),floor.point(site)).is_empty(),"reachable station "+site)
		var feet := AABB(position-Vector3(.22,0,.24),Vector3(.44,1.58,.48))
		for i in floor.solids.size()-floor.people.size():
			check(not floor.solids[i].intersects(feet),"clear floor volume for "+speaker+" at "+site)
		if not site_claims.has(site): site_claims[site] = []
		site_claims[site].append(speaker)
		check_camera(floor,site,speaker)
	for site in site_claims:
		var reply := People.ambient_page(site,data)
		if reply.is_empty(): continue
		check(reply.speaker in site_claims[site],"ambient uses same speaker as its station "+site)
		check_caption(reply)
	floor.restore(data.duplicate(true))
	for speaker in rows:
		check(floor.people[speaker].position == floor.point(rows[speaker][1])+rows[speaker][2],
			"same saved record restores same person and station "+speaker)
	check(data == snapshot,"cast and conversation leave the record intact")
	floor.free()

func check_caption(reply: Dictionary) -> void:
	var words: String = reply.words
	var size := 20 if words.length() > 220 else 22
	var box := FontAsset.get_multiline_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,915,size)
	check(box.y <= 131,"caption fits for "+reply.speaker)

func check_station_change(before: Dictionary, after: Dictionary) -> void:
	var floor := Region.new()
	root.add_child(floor)
	floor.build(before)
	var first: Vector3 = floor.people[Profiles.KEEPER].position
	floor.restore(after)
	var next: Vector3 = floor.people[Profiles.KEEPER].position
	check(next.distance_to(first) > 2.0 and floor.people.has(Profiles.RESCUED),
		"the rescue moves Dobra and brings Gavril to the hearth on the mounted floor")
	floor.free()

func check_camera(floor: Node3D, site: String, speaker: String) -> void:
	var world := CameraFixture.new()
	root.add_child(world)
	world.region = floor
	world.hero.position = floor.point(site)
	var conversation := Conversation.new()
	var yaw: float = floor.people[speaker].rotation.y
	conversation.begin(world,speaker,site)
	check(conversation.actor == floor.people[speaker],"unobstructed close-up "+speaker+" "+site)
	conversation.finish(world)
	check(world.hero.visible and is_equal_approx(floor.people[speaker].rotation.y,yaw),
		"conversation restores facing and hero visibility "+speaker)
	world.free()

func check_campaign(data: Dictionary, style: int) -> void:
	var game: Node = load("res://campaign.gd").new()
	game.slot = "user://test-glass-cast.json"
	root.add_child(game)
	game.story.create("Drumeț",style,0)
	game.story.data.merge(data.duplicate(true),true)
	var site := "glass.hearth"
	for event in game.Bells.events("glass"):
		if game.Bells.event(event).at == site and game.Bells.available(game.story.data,event):
			game.story.data.bells.events[event] = 0
	game.valley.load_floor(game.story,LANDING)
	game._walk()
	game.valley.hero.position = game.valley.region.point(site)
	game.valley._navigate(false)
	var snapshot: Dictionary = game.story.data.bells.duplicate(true)
	check(game._bell_hint().contains(Profiles.RESCUED),"walk hint names the rescued resident")
	var key := InputEventKey.new()
	key.keycode = KEY_E
	key.pressed = true
	root.push_input(key)
	check(game.mode == "dialogue" and game.bell_page.is_empty(),"E opens repeatable dialogue")
	check(game.valley.conversation.actor == game.valley.region.people[Profiles.RESCUED],
		"dialogue frames the rescued resident")
	if game.mode == "dialogue": game.ui.actions[0].pressed.emit()
	check(game.mode == "walk" and game.story.data.bells == snapshot,"ambient interaction records no event")
	game.free()

func check_rig(actor: Node3D, speaker: String) -> void:
	check(actor.has_node("TailoredClothes"),"fitted clothing for "+speaker)
	for joint in actor.arms+actor.elbows+actor.legs+actor.knees:
		var painted := false
		for mesh in joint.get_children():
			if mesh is MeshInstance3D and mesh.visible and mesh.mesh:
				painted = painted or mesh.get_active_material(0) != null
		check(painted,"visible painted articulated limb for "+speaker)
	var mesh_nodes: Array[Node] = actor.prop.find_children("*","MeshInstance3D",true,false)
	var paints := {}
	for mesh in mesh_nodes:
		for surface in mesh.mesh.get_surface_count():
			var paint: Material = mesh.get_active_material(surface)
			check(paint != null,"prop surface has a material for "+speaker)
			if paint is StandardMaterial3D:
				check(paint.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED,"opaque prop paint for "+speaker)
			paints[paint] = true
	if actor.tool != "none": check(paints.size() >= 2,"distinct tool finishes for "+speaker)
	var contacts := 0
	var worked := false
	for i in ceili((float(actor.profile.period)+1.0)/DT):
		actor._process(DT)
		check_joints(actor,speaker)
		worked = worked or actor.work > .98
		for mesh in mesh_nodes:
			var low: float = (mesh.global_transform*mesh.get_aabb()).position.y
			check(low > .04,"tool keeps clear of floor for "+speaker)
			min_prop_y = minf(min_prop_y,low)
		if actor.grip:
			var palm: Vector3 = actor.wrists[1].to_global(Actor.GRIP)
			check(palm.distance_to(actor.prop.global_position) < .001,"primary palm holds tool for "+speaker)
		if actor.touch and actor.touch_weight > .99:
			var free_palm: Vector3 = actor.wrists[0].to_global(Actor.LEFT_PALM)
			var miss: float = free_palm.distance_to(actor.touch.global_position)
			contacts += 1
			max_contact = maxf(miss,max_contact)
			check(miss < .020,"support palm reaches tool for "+speaker)
	check(worked,"complete work cycle for "+speaker)
	check(not actor.touch or contacts >= 20,"sustained second palm contact for "+speaker)
	actor.react(true)
	actor.speak(true)
	var peak := 0.0
	var gesture := 0.0
	for i in 180:
		actor._process(DT)
		check_joints(actor,speaker)
		peak = maxf(peak,actor.opening.scale.y)
		gesture = minf(gesture,actor.elbows[0].rotation.x)
	check(peak > .019 and gesture < -.48,"subtitled speech articulates mouth and free arm for "+speaker)
	check(actor.work < .001,"work yields to dialogue for "+speaker)
	actor.speak(false)
	actor.react(false)
	for i in 60: actor._process(DT)
	check(actor.voice == 0.0 and is_equal_approx(actor.rotation.y,actor.station_yaw),
		"voice settles and actor returns to station-facing pose for "+speaker)

func check_joints(actor: Node3D, speaker: String) -> void:
	var low := INF
	var high := 0.0
	for sole in actor.soles:
		low = minf(low,sole.global_position.y)
		high = maxf(high,sole.global_position.y)
	max_heel = maxf(max_heel,high)
	check(absf(low) < .001 and high < .084,"planted soles for "+speaker)
	for i in 2:
		var elbow: Node3D = actor.elbows[i]
		var wrist: Node3D = actor.wrists[i]
		check(wrist.global_position.is_finite() and is_equal_approx(elbow.global_position.distance_to(wrist.global_position),
			-wrist.position.y*actor.body.scale.y),"forearm preserves length for "+speaker)
		var shoulder: Node3D = actor.arms[i]
		check(is_equal_approx(shoulder.global_position.distance_to(elbow.global_position),
			-elbow.position.y*actor.body.scale.y),"upper arm preserves length for "+speaker)

class CameraFixture extends Node3D:
	var region: Node3D
	var room := false
	var hero := HeroFixture.new()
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

class HeroFixture extends Node3D:
	var body := Node3D.new()

	func _ready() -> void:
		add_child(body)
