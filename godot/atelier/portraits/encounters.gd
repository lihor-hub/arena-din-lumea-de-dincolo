extends RefCounted

const CastHouse = preload('res://atelier/cast_house/layers.gd')
const ValleyStories = preload('res://atelier/portraits/valley.gd')
const RegionStories = preload('res://atelier/portraits/regions.gd')
const Journey = preload('res://journey.gd')
const Form = preload('res://form.gd')
const GlassFacts = preload('res://regions/glass/story/facts.gd')
const STATE := 'personal_encounters'
const RANGE := 2.8

const Voice = preload('res://voice.gd')

const OUTDOORS := {
	'child':'marioara', 'forge':'manea', 'toader':'toader', 'villager':'clopotar_vale',
	'luca':'luca', 'mill':'safta', 'ionut':'ionut', 'spring':'neagu', 'shrine':'ana',
	'watch':'dinu', 'sanziana_father':'dinu', 'costea':'costea', 'manor':'radu',
	'fort':'mircea', 'ilinca':'ilinca', 'hamlet':'dochia', 'market':'sima_negustor',
	'bailey':'oprea', 'sheep':'stana', 'hermit':'onufrie', 'abbey':'irina',
	'lodge':'petru', 'dance':'ileana', 'bells_sanziana':'sanziana',
}

# These replies are separate voiced beats. They apply where the listener can
# reasonably know the other character or where the traveler can show the work.
const CALLBACKS := {
	'sanda': ['marioara',
		'Văd un M strâmb și-un nod mic cât meiul. Îi seamănă mâinii mele de la început. Îi las lucrul așa cum a ieșit.',
		'A lăsat un M pe dos și a mai făcut unul pe față. Am întors și eu o pânză veche. Mi-am găsit prima cusătură.'],
	'safta': ['ionut',
		'Ionuț mi-a arătat ce simte din podea când merge roata. M-am descălțat și, drept să-ți spun, acum îl pun pe el să-mi spună când s-o opresc.',
		'Am păstrat cercul lui de făină pe scândură până la următorul măcinat. Știu unde să pun talpa când nu mai aud roata de atâta apă.'],
	'floarea': ['tudosia',
		'Îmi arăți cum a strâns Tudosia sculul? Uite, nodul aproape de capăt. Tot așa îl făceam și în serile când nu vedeam nimic.',
		'A prins firul de masă? Îmi arăți cum? S-o știu făcând un scul întreg, chiar și când n-are cine să-i țină de capăt.'],
	'sima': ['gavril',
		'Gavril a lăsat funia pentru următorul? Uite că știe și el să pună ceva pe masă fără să scrie în catastif.',
		'Gavril a măsurat piatra cu funia? Asta-i de la tata: dacă nu poți socoti frica omului, măsoară locul unde a stat.'],
}

static func catalog() -> Dictionary:
	return ValleyStories.STORIES.merged(RegionStories.STORIES)

static func entry(id: String) -> Array:
	var row: Array = ValleyStories.STORIES.get(id, RegionStories.STORIES.get(id, []))
	var title: String = CastHouse.story(id).get("title", "")
	if title.is_empty() or row.is_empty(): return row
	row = row.duplicate()
	row[1] = title
	return row

static func observation(id: String, choice: int) -> String:
	if choice not in [0, 1]: return ""
	return CastHouse.story(id).get("after", ["", ""])[choice]

static func speaker_id(speaker: String) -> String:
	return SPEAKERS.get(Voice.role(speaker), "")

static func outdoor_id(slot: String, task_speaker: String) -> String:
	if slot == "villager" and task_speaker == "Grăjdarul conacului": return "grajdar"
	return OUTDOORS.get(slot, "")

static func answer(data: Dictionary, id: String) -> int:
	var saved: Variant = data.get(STATE)
	if not saved is Dictionary: return -1
	var value: Variant = saved.get(id)
	if typeof(value) in [TYPE_INT, TYPE_FLOAT] and (value == 0 or value == 1):
		return int(value)
	return -1

static func record(data: Dictionary, id: String, choice: int) -> bool:
	if entry(id).is_empty() or choice not in [0, 1] or answer(data, id) >= 0:
		return false
	if not data.get(STATE) is Dictionary: data[STATE] = {}
	data[STATE][id] = choice
	return true

static func follow_up(data: Dictionary, id: String, choice: int) -> Array[String]:
	var row := entry(id)
	var lines: Array[String] = [row[3 + choice][1]]
	if CALLBACKS.has(id) and (id != 'sanda' or not data.bells.active or data.bells.events.has('valley.reunion')):
		var callback: Array = CALLBACKS[id]
		var related := answer(data, callback[0])
		if related >= 0: lines.append(callback[related + 1])
	return lines

static func scene(id: String, speaker := '', actor: Node3D = null, camera_key := '') -> Dictionary:
	var row := entry(id)
	return {'id': id, 'speaker': row[0] if speaker.is_empty() else speaker,
		'actor': actor, 'camera_key': camera_key}

static func nearby(world, journey) -> Array[Dictionary]:
	var cast: Dictionary = {}
	var by_speaker := world.region != null or world.room != null
	if world.region:
		cast = world.region.people
	elif world.room:
		cast = world.residents
	else:
		cast = world.villagers
	var results: Array[Dictionary] = []
	for key in cast:
		var actor: Node3D = cast[key]
		if not actor.visible: continue
		var id := speaker_id(key) if by_speaker else outdoor_id(key, journey.task().get('speaker', ''))
		if id.is_empty(): continue
		if world.region and not _identity_known(id, world.region.region, journey.data.bells.events): continue
		if world.region and world.region.region == 'glass':
			var events: Dictionary = journey.data.bells.events
			if id == 'gavril' and GlassFacts.gavril(events).is_empty(): continue
			if id == 'luca' and not events.has('glass.luca'): continue
		var speaker: String = key if by_speaker else _outdoor_speaker(key, id, journey)
		_offer(results, world, actor.position, scene(id, speaker, actor, '' if by_speaker else key))
	if not world.room:
		if not world.region and journey.data.forest >= Journey.ForestTale.STEPS.size():
			var child: Node3D = world.legend.mihai
			if child.visible: _offer(results, world, child.position, scene('mihai', '', child))
		var traces := _trace_points(world, journey.data)
		for id in traces:
			_offer(results, world, traces[id], scene(id))
	results.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.gap < b.gap)
	return results

static func _identity_known(id: String, region: String, events: Dictionary) -> bool:
	if id == 'achim' and region == 'copper': return events.has('copper.achim')
	if id in ['soimu', 'toma'] and region == 'beyond': return events.has('beyond.pages')
	return true

static func _outdoor_speaker(key: String, id: String, journey) -> String:
	match id:
		'toader': return 'Toader' if journey.data.bells.active else 'Judele Toader'
		'manea': return 'Manea' if journey.data.bells.active else 'Fierarul Manea'
		'costea': return 'Costea' if journey.data.bells.active else 'Vătaful Costea'
		'luca': return 'Luca, ucenicul' if journey.data.q < 18 and not journey.data.bells.active else 'Luca'
		'dinu': return 'Dinu' if key == 'sanziana_father' else 'Străjerul Dinu'
		'petru': return 'Vânătorul Petru'
	return ''

# Small belongings at existing stations give offstage characters and voices a
# playable scene. Completed duels keep their original availability and effects.
static func _trace_points(world, data: Dictionary) -> Dictionary:
	var sites := {}
	if world.region:
		var region = world.region
		if region.region == 'court':
			sites.petru_taietor = 'court.iana' if region.sites.has('court.iana') else 'court.infirmary'
		elif region.region == 'glass' and data.bells.events.has('glass.guardian'):
			sites.paznic_cioburi = 'glass.signal'
		var points := {}
		for id in sites:
			if region.sites.has(sites[id]): points[id] = region.point(sites[id])
		return points
	sites.sanda = 'hamlet'
	if data.q >= 2 and not world.villagers.ionut.visible: sites.ionut = 'mill'
	if data.q >= 6 and world.villagers.manor.visible: sites.grajdar = 'manor'
	if data.q >= 2: sites.zmeu_tanar = 'bridge'
	if data.q >= 5: sites.strigoi = 'grave'
	if data.q >= 8: sites.muma = 'cart'
	if data.q >= 13: sites.zgrip = 'nest'
	if data.q >= 16: sites.apa = 'ford'
	if data.q >= 17: sites.zmeu_batran = 'throne'
	if data.forest >= 4: sites.nefartatul = 'well'
	if data.forest >= 7: sites.fartatul = 'roots'
	for id in sites:
		sites[id] = world.ground.surface(Journey.SITES[sites[id]])
	return sites

static func stage_traces(world, data: Dictionary, parent: Node3D) -> void:
	var points := _trace_points(world, data)
	var group := parent.get_node_or_null("CastHouseTraces") as Node3D
	if group:
		if group.get_meta("points") == points: return
		group.free()
	group = Node3D.new()
	group.name = "CastHouseTraces"
	group.set_meta("points", points)
	for id in points:
		var layer := CastHouse.trace(id)
		if layer:
			layer.name = id
			group.add_child(layer)
			layer.position = points[id]
	if group.get_child_count() > 0: parent.add_child(group)
	else: group.free()

static func _offer(out: Array[Dictionary], world, point: Vector3, page: Dictionary) -> void:
	var from: Vector3 = world.hero.position
	var gap := from.distance_squared_to(point)
	if gap >= RANGE * RANGE: return
	if world.region:
		if not world.region._site_visible(from, point): return
	else:
		# Interior solids also contain the speaker. End the view ray at
		# arm's length so their own collision box can't hide their prompt.
		var end := point
		if world.room: end=point.move_toward(from,.55)
		for i in range(1, 8):
			var sample := from.lerp(end, i / 8.0) + Vector3.UP
			if world.room and not world.room.clear_view(sample): return
			if not world.room and not world.ground.clear_view(sample): return
	page.gap = gap
	out.append(page)

static func _speakers() -> Dictionary:
	var names := {}
	for id in catalog():
		names[Voice.role(entry(id)[0])] = id
	return names

static var SPEAKERS := _speakers()

static func collect_voice_lines(add: Callable) -> void:
	for id in catalog():
		var row := entry(id)
		var speaker: String = row[0]
		add.call(speaker, row[2])
		add.call(speaker, row[3][1])
		add.call(speaker, row[4][1])
		if CALLBACKS.has(id):
			add.call(speaker, CALLBACKS[id][1])
			add.call(speaker, CALLBACKS[id][2])

static func dress_children(world) -> void:
	# Two red stitches on Mărioara's hem, a pale green boot tie for Mihai,
	# and the three amber beads of Sânziana's valley outfit.
	var hem: Node3D = world.villagers.child.torso
	for side in [-1, 1]:
		var stitch := Form.box(hem, Vector3(side * .031, .07, .13),
			Vector3(.073, .014, .012), '8a2f28')
		stitch.rotation.z = side * .56
	var boot: Node3D = world.legend.mihai.ankles[0]
	Form.box(boot, Vector3(0, .018, .059), Vector3(.105, .021, .016), '9bb68a')
	var collar: Node3D = world.villagers.bells_sanziana.torso
	for i in 3:
		Form.round_part(collar, Vector3((i - 1) * .033, .285, .132),
			Vector3.ONE * .034, 'e2ae53')
