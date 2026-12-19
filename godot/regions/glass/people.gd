extends RefCounted

const Actor = preload("res://regions/glass/people/actor.gd")
const Profiles = preload("res://regions/glass/people/profiles.gd")
const Voices = preload("res://regions/glass/people/voices.gd")
const World = preload("res://regions/glass/world.gd")
const Story = preload("res://regions/glass/story.gd")
const Facts = Story.Facts

static func cast(data: Dictionary) -> Dictionary:
	var record := _events(data)
	var sites: Dictionary = World.FLOORS.get(data.get("bells",{}).get("floor","ridge"),{}).get("sites",{})
	var people := {}
	var rescued := record.has("glass.luca")
	var after := record.has("beyond.vigil")
	var legacy := Facts.legacy(record)
	var brothers: int = record.get("glass.brothers",-1)
	if rescued:
		_place(people,sites,Profiles.GUIDE,"glass.cairn",Vector3(-1.22,0,-.17))
	elif record.has("glass.reflection"):
		_place(people,sites,Profiles.GUIDE,"glass.reflection",Vector3(1.3,0,.68))
	elif record.has("glass.shelter") or record.has("glass.pass_guard"):
		_place(people,sites,Profiles.GUIDE,"glass.shelter",Vector3(-1.18,0,.38))
	else:
		_place(people,sites,Profiles.GUIDE,"glass.infirmary",Vector3(-1.20,0,.30),"glass.shelter")
	if record.has("glass.pass_guard"):
		_place(people,sites,Profiles.KEEPER,"glass.infirmary",Vector3(-1.20,0,.30))
		_place(people,sites,Profiles.RESCUED,"glass.hearth",Vector3(-.25,0,-1.13))
	else:
		_place(people,sites,Profiles.KEEPER,"glass.hearth",Vector3(.22,0,-1.13))
	if record.has("glass.mine_guard"):
		_place(people,sites,Profiles.MINER,"glass.mine_exit",Vector3(1.25,0,-.31))
	else:
		_place(people,sites,Profiles.MINER,"glass.mine",Vector3(-1.30,0,-.47))

	if not after:
		if rescued:
			_place(people,sites,"Luca","glass.signal",Vector3(-1.25,0,.39),"glass.luca")
		elif legacy:
			_place(people,sites,"Luca","glass.luca",Vector3(1.17,0,-.72))
	if brothers == 0 or legacy and brothers < 0:
		_place(people,sites,"Fârtatul","glass.brothers",Vector3(-1.45,0,-.23))
		var station := "glass.ledge" if brothers == 0 else "glass.brothers"
		_place(people,sites,"Nefârtatul",station,Vector3(1.40,0,-.19),"glass.brothers")
	if record.has("court.watch") and not after:
		_place(people,sites,"Ilinca","glass.ledger",Vector3(1.10,0,.23))
	if record.has("copper.petru") and not after:
		_place(people,sites,Profiles.PETRU,"glass.cloister",Vector3(-1.20,0,.32))
	if data.get("decisions",{}).get("15",-1) == 1 and record.has("copper.trail") and not record.has("beyond.threshold"):
		if record.has("glass.mine_guard"):
			_place(people,sites,"Costea","glass.winch",Vector3(1.17,0,.26))
		else:
			_place(people,sites,"Costea","glass.mine_exit",Vector3(-1.22,0,.37))
	if record.has(Story.MARKER): _stage_chapter(people,sites,data,record)
	return people

static func _stage_chapter(people: Dictionary, sites: Dictionary, data: Dictionary, record: Dictionary) -> void:
	if Facts.gavril(record)=="":
		_place(people,sites,Profiles.RESCUED,"glass.ledge",Vector3(.34,0,1.15))
	else:
		_place(people,sites,Profiles.RESCUED,"glass.hearth",Vector3(-1.04,0,.42))
		var at_hearth := Story.ready(data,"glass.lamp")
		_place(people,sites,Profiles.KEEPER,"glass.hearth" if at_hearth else "glass.infirmary",
			Vector3(.22,0,-1.13) if at_hearth else Vector3(-1.20,0,.30))
	if Facts.route(record)=="horn" and not record.has("glass.pass_guard"):
		if Facts.guided(record):
			_place(people,sites,Profiles.GUIDE,"glass.ledge",Vector3(-1.06,0,.7))
		else:
			_place(people,sites,Profiles.GUIDE,"glass.signal",Vector3(1.15,0,.45))
	if record.has("glass.pass_guard") and not record.has("glass.luca") or Facts.guided(record) and Story.ready(data,"glass.signal"):
		_place(people,sites,Profiles.GUIDE,"glass.signal",Vector3(1.15,0,.45))
	if record.has("glass.nistor") and not record.has("glass.mine_guard"):
		_place(people,sites,Profiles.MINER,"glass.winch",Vector3(1.17,0,.26))
	if record.has("glass.luca") and Facts.route(record)=="horn":
		_place(people,sites,Profiles.MINER,"glass.mine_exit",Vector3(1.25,0,-.31))
	if record.has("glass.brothers"):
		if Story.ready(data,"glass.petru"):
			_place(people,sites,Profiles.PETRU,"glass.cloister",Vector3(-1.20,0,.32))
		for speaker in ["Ilinca","Luca","Costea"]: people.erase(speaker)
		return
	if record.has("glass.costea"):
		_place(people,sites,"Costea","glass.beyond",Vector3(.95,0,.4))
		_place(people,sites,"Luca","glass.brothers",Vector3(.12,0,2.4))
		_place(people,sites,"Fârtatul","glass.brothers",Vector3(-1.45,0,-.23))
		_place(people,sites,"Nefârtatul","glass.brothers",Vector3(1.40,0,-.19))
	elif record.has("glass.luca") or Story.ready(data,"glass.luca"):
		_place(people,sites,"Costea","glass.luca",Vector3(-1.3,0,-.35))
		_place(people,sites,"Luca","glass.luca",Vector3(1.17,0,-.72))
	if not record.has("glass.hospice"):
		_place(people,sites,"Ilinca","glass.infirmary",Vector3(.68,0,.49))
	elif record.has("glass.veta") and not record.has("glass.keepsake"):
		_place(people,sites,"Ilinca","glass.hearth",Vector3(1.17,0,.55))
	elif record.has("glass.ascent"):
		for id in ["glass.cairn","glass.shift","glass.luca","glass.costea","glass.brothers"]:
			if not Story.ready(data,id): continue
			_place(people,sites,"Ilinca",Story.EVENTS[id].at,Vector3(.25,0,1.3))
			break
	if record.has("glass.keepsake") and not record.has("glass.reflection"):
		_place(people,sites,"Fârtatul","glass.reflection",Vector3(-.9,0,1.4))
		_place(people,sites,"Nefârtatul","glass.reflection",Vector3(.65,0,1.45))

static func create_actor(speaker: String, data: Dictionary) -> Node3D:
	if not Profiles.CAST.has(speaker): return null
	var actor := Actor.new()
	actor.dress(speaker,data)
	return actor

static func page(id: String, data: Dictionary) -> Dictionary:
	if id != "glass.brothers": return {}
	return Voices.brothers(data,_events(data))

static func ambient_page(site: String, data: Dictionary) -> Dictionary:
	if site.is_empty(): return {}
	var record := _events(data)
	var people := cast(data)
	for speaker in people:
		if people[speaker][1] == site:
			if speaker==Profiles.RESCUED and record.has(Story.MARKER) and Facts.gavril(record)=="": continue
			var words := Voices.ambient(speaker,data,record,site)
			if not words.is_empty(): return Voices.line(speaker,words)
	return {}

static func _place(people: Dictionary, sites: Dictionary, speaker: String, site: String,
		offset: Vector3, fallback := "") -> void:
	if not sites.has(site): site = fallback
	if not sites.has(site): return
	people[speaker] = [Profiles.CAST[speaker].base,site,offset]

static func _events(data: Dictionary) -> Dictionary:
	return data.get("bells",{}).get("events",{})
