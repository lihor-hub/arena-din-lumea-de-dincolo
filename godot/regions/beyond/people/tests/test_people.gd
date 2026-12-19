extends SceneTree
## Run in a private Godot copy with a private XDG_DATA_HOME.

const People = preload("res://regions/beyond/people.gd")
const Profiles = People.Profiles
const Space = preload("res://regions/region_space.gd")
const Conversation = preload("res://conversation.gd")
const DT := 1.0/60.0

var failures := 0
var checks := 0
var contacts := 0
var samples := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, issue: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr(issue)

func _data(paid := true, invited := true) -> Dictionary:
	return {
		"bells":{"active":true,"floor":"village","region":"beyond","anchor":"beyond.entry",
			"events":{"glass.brothers":int(invited),"glass.luca":0,"glass.ledger":0,
			"glass.gavril":0,"glass.veta":2,"copper.petru":0,"copper.trail":0,"copper.sheet":0,
			"copper.obste":0 if paid else 1,"copper.achim":0,"court.watch":1}},
		"choices":{"17":1,"19":1},"decisions":{"15":1},"answers":[1],
	}

func _run() -> void:
	_story()
	var data := _data()
	var stage := Node3D.new()
	root.add_child(stage)
	for speaker in Profiles.CAST:
		var actor := People.create_actor(speaker,data) as People.Actor
		check(actor != null,"mounted rig for "+speaker)
		if actor == null: continue
		stage.add_child(actor)
		actor.set_process(false)
		_pose(actor,speaker)
		actor.free()
	stage.free()
	_mounted(data)
	print("Beyond people: %d checks, %d sampled poses, %d full two-hand contacts, %d failures." %
		[checks,samples,contacts,failures])
	quit(1 if failures else 0)

func _story() -> void:
	var legacy := {"bells":{"events":{"glass.brothers":0}}}
	var letters := People.cast(legacy)
	check(not letters.has("Fârtatul") and not letters.has("Nefârtatul"),"Letters do not summon either brother")
	check(People.page("beyond.fartatul",legacy).words.begins_with("Citești foaia"),"Fârtatul's letter is readable")
	check(People.page("unknown",{}).is_empty(),"Unknown event doesn't fall through to Costea")
	check(People.create_actor("unknown",{}) == null,"Unknown model preserves the Folk fallback")
	var data := _data()
	var record: Dictionary = data.bells.events
	var before := data.duplicate(true)
	var cast := People.cast(data)
	check(cast.has("Achim") and cast.has("Veta") and cast.has("Sima"),"Paid and recorded witnesses are present")
	check(cast.has(Profiles.PETRU) and cast.has("Ilinca") and cast.has("Luca"),"Earlier travelling companions present")
	check(not cast.has("Mărioara"),"Mărioara appears after the loom clue")
	var petru: Dictionary = People.page("beyond.threshold",data).lead_in.front()
	check(petru.speaker == Profiles.PETRU and petru.words.contains("Mihai"),"Petru carries his own stake into the crossing")
	data.answers[0] = 0
	check(People.page("beyond.threshold",data).lead_in.front().words != petru.words,"Petru remembers the lake answer")
	data.answers[0] = 1
	check(People.page("beyond.sanziana",data).lead_in.front().speaker == Profiles.TECLA,"Tecla and Sânziana disagree about the gutter")
	check(People.page("beyond.veta",data).words.begins_with("Lasă-i strachina"),"Veta respects Dobra's silence")
	check(People.ambient_page("beyond.table",data).is_empty(),"The new chapter does not speak with Ilinca after she went home")
	record["beyond.table"] = 0
	var bond := People.ambient_page("beyond.table",data)
	data.choices["19"] = 0
	check(People.ambient_page("beyond.table",data).get("words","") != bond.get("words",""),"The old chapter preserves marriage and friendship as separate histories")
	data.choices["19"] = 1
	record.erase("beyond.table")
	check(data == before,"Rendering cast and pages leaves save records intact")

	record.merge({"beyond.table":0,"beyond.name":1,"beyond.smaranda":0})
	cast = People.cast(data)
	check(cast["Mărioara"][1] == "beyond.home","Mărioara walks to the threshold only if asked")
	check(cast["Smaranda"][1] == "beyond.vigil","Smaranda goes to the wake after speaking at the wheel")
	check(People.page("beyond.vigil",data).lead_in.front().speaker == "Smaranda","Wake has its prepared witness")
	record.merge({"beyond.vigil":1,"valley.reunion":0,"valley.oath":1})
	data.bells.kept_achim_payment = true
	cast = People.cast(data)
	check(cast.has("Achim") and not cast.has("Luca"),"Death can preserve the existing payment")
	check(not cast.has("Mărioara") and not cast.has("Ilinca") and not cast.has(Profiles.PETRU),"Homecoming moves the living cast")
	check(cast["Costea"][1] == "beyond.smaranda","Costea stayed with his mother")
	check(People.ambient_page("beyond.achim",data).words.contains("răboj"),"Achim comments on the kept term")
	data.bells.erase("kept_achim_payment")
	record["beyond.vigil"] = 0
	record["copper.obste"] = 1
	cast = People.cast(data)
	check(not cast.has("Achim") and cast.has("Luca") and not cast.has("Costea"),"Luca pays and Costea goes to the assembly")
	check(People.ambient_page("beyond.achim",data).is_empty(),"No ghost dialogue at an unused site")
	check(People.ambient_page("beyond.table",data).speaker == "Luca","Paid Luca has a repeatable visit")
	var teclei := []
	for oath in 3:
		record["valley.oath"] = oath
		teclei.append(People.ambient_page("beyond.threshold",data).words)
	check(teclei[0] != teclei[1] and teclei[1] != teclei[2] and teclei[0] != teclei[2],
		"Tecla has different plans under each oath")

func _pose(actor: People.Actor, speaker: String) -> void:
	var prefix := speaker+": "
	var points: Array[Vector3] = []
	if actor.tool != "none":
		var models := actor.prop.find_children("*","MeshInstance3D",true,false)
		check(models.size() == 1,prefix+"one palm-mounted mesh")
		for model: MeshInstance3D in models:
			var mesh: Mesh = model.mesh
			for i in mesh.get_surface_count():
				var material := mesh.surface_get_material(i) as StandardMaterial3D
				check(material != null and material.roughness > 0.0 and material.albedo_color.a > .99,
					prefix+"opaque authored material")
			for point in mesh.get_faces():
				points.append(actor.prop.to_local(model.to_global(point)))
		check(_edge_gap(points,Vector3.ZERO) < .034,prefix+"mesh has geometry near palm")
		if actor.contact:
			check(_edge_gap(points,actor.contact.position) < .034,prefix+"left marker lies on work surface")
	var rest_footprint := actor.position
	var rest_hand := actor.prop.position
	var highest := 0.0
	var max_gap := 0.0
	var active_contacts := 0
	var max_work := 0.0
	var blink_seen := false
	for frame in range(0,1080):
		actor._process(DT)
		if frame % 3 != 0: continue
		samples += 1
		max_work = maxf(max_work,actor.work)
		highest = maxf(highest,actor.prop.global_position.y)
		blink_seen = blink_seen or actor.eyes[0].scale.y < .30
		var floor := INF
		for sole in actor.soles: floor = minf(floor,sole.global_position.y)
		check(absf(floor) < .010,prefix+"feet stay planted")
		check(actor.position == rest_footprint and actor.prop.position == rest_hand,prefix+"footprint and grip stay fixed")
		for i in 2:
			var upper: Node3D = actor.arms[i]
			var elbow: Node3D = actor.elbows[i]
			var wrist: Node3D = actor.wrists[i]
			check(wrist.global_transform.is_finite() and upper.global_transform.is_finite(),prefix+"finite arm pose")
			check(absf(wrist.global_position.distance_to(elbow.global_position)
				+ wrist.position.y*actor.body.scale.y) < .001,prefix+"forearm length under articulation")
			check(actor.torso.to_local(wrist.global_position).z > -.02,prefix+"hand remains in front of torso")
		if actor.contact and actor.contact_weight > .999:
			var left := actor.wrists[0].to_global(actor._palm_offset(actor.FREE_PALM))
			max_gap = maxf(max_gap,left.distance_to(actor.contact.global_position))
			active_contacts += 1
			contacts += 1
	check(max_work > .96 and blink_seen and highest > .62,prefix+"work and blinking occur")
	if actor.contact:
		check(active_contacts > 0 and max_gap < .021,prefix+"two-hand contact at full hold (gap %.3f m)" % max_gap)
	actor.react(true)
	actor.speak(true)
	var open_seen := false
	var change := 0.0
	var first := Vector3.ZERO
	for frame in 120:
		actor._process(DT)
		open_seen = open_seen or actor.opening.scale.y > .018
		if frame == 33: first = actor.torso.to_local(actor.wrists[0].global_position)
		if frame > 33: change = maxf(change,first.distance_to(actor.torso.to_local(actor.wrists[0].global_position)))
	check(maxf(actor.work,actor.contact_weight) < .001 and open_seen and actor.voice > .96,
		prefix+"approach interrupts work and animates the mouth")
	check(change > .01,prefix+"speaking changes the free-hand pose")
	actor.speak(false)
	actor.react(false)
	for frame in 60: actor._process(DT)
	check(actor.voice < .001 and actor.warmth < .001 and is_equal_approx(actor.rotation.y,actor.station_yaw),
		prefix+"returns to station heading and listener expression")

func _edge_gap(faces: Array[Vector3], p: Vector3) -> float:
	var gap := INF
	for i in range(0,faces.size(),3):
		for edge in 3:
			var a := faces[i+edge]
			var b := faces[i+(edge+1)%3]
			if a.distance_squared_to(b) > .000000001:
				var nearest := Geometry3D.get_closest_point_to_segment(p,a,b)
				gap = minf(gap,p.distance_to(nearest))
	return gap

func _mounted(data: Dictionary) -> void:
	# Use the actual floor builder rather than duplicating scenery or camera
	# collision in the fixture. The story record is injected for coverage.
	var floor := Space.new()
	root.add_child(floor)
	floor.build(data)
	var record: Dictionary = data.bells.events
	_check_floor(floor,data)
	record.merge({"beyond.threshold":0,"beyond.table":0,"beyond.name":0,"beyond.smaranda":0})
	floor.restore(data)
	_check_floor(floor,data)
	record["beyond.name"] = 1
	record.merge({"beyond.vigil":1,"beyond.parley":1,"valley.reunion":0,"valley.oath":1})
	floor.restore(data)
	_check_floor(floor,data)
	floor.free()

class ShotHero extends Node3D:
	var body := Node3D.new()

class ShotFixture extends RefCounted:
	var region: Node3D
	var hero := ShotHero.new()
	var lens := Camera3D.new()
	var marker := Node3D.new()
	var residents := {}
	var villagers := {}
	var room: Node3D
	var show_marker := false

	func _init(floor: Node3D) -> void:
		region = floor
		floor.add_child(hero)
		hero.add_child(hero.body)
		floor.add_child(lens)
		floor.add_child(marker)

	func _update_camera(_dt: float) -> void:
		pass

func _check_floor(floor: Node3D, data: Dictionary) -> void:
	var fixture := ShotFixture.new(floor)
	var stations := People.staged_cast(data)
	for speaker in stations:
		var site: String = stations[speaker][1]
		if site.is_empty():
			check(not floor.people.has(speaker),speaker+" is off the floor")
			continue
		check(floor.people.has(speaker),"floor mounts "+speaker)
		if not floor.people.has(speaker): continue
		var at: Vector3 = floor.point(site)
		var who: Node3D = floor.people[speaker]
		check(at.distance_to(who.position) < 2.2,speaker+" stays near the conversation point")
		check(floor.can_stand(at),"stand at "+site)
		var footprint := AABB(who.position-Vector3(.28,0,.28),Vector3(.56,1.66,.56))
		for i in floor.solids.size()-floor.people.size():
			check(not floor.solids[i].intersects(footprint),speaker+" stands clear of scenery at "+site)
		check(not floor.path(floor.point("beyond.entry"),at).is_empty(),"walk to "+site)
		check(_can_frame(fixture,site,speaker),"conversation camera can reach "+speaker+" at "+site)
		var reply := People.ambient_page(site,data)
		if not reply.is_empty():
			check(floor.people.has(reply.speaker),"ambient speaker is mounted at "+site)
	fixture.hero.free()
	fixture.lens.free()
	fixture.marker.free()

func _can_frame(fixture: ShotFixture, site: String, speaker: String) -> bool:
	var floor := fixture.region
	var at: Vector3 = floor.point(site)
	for i in 16:
		var step := Vector3(.84,0,0).rotated(Vector3.UP,TAU*i/16.0)
		var spot := at+step
		if not floor.can_stand(spot) or floor.nearest(spot) != site: continue
		fixture.hero.position = spot
		var shot := Conversation.new()
		shot.begin(fixture,speaker,site)
		if shot.actor != null:
			shot.finish(fixture)
			return true
	return false
