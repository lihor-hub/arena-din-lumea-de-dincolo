extends SceneTree
## Director probe for the recovered Cast House catalog (71 keys).
## Lookups on real actors across event states, face/prop geometry, bout rigs,
## alias spoilers, and H/Esc/keys/click/persistence for the twelve new identities.
## Args: -- <report.json>
const Game = preload('res://campaign.gd')
const Personal = Game.PersonalEncounters
const Journey = Game.Journey
const Layers = preload('res://atelier/cast_house/layers.gd')
const Index = Layers.Index
const Catalog = preload('res://regions/catalog.gd')
const RegionSpace = preload('res://regions/region_space.gd')
const Fighter = preload('res://fighter.gd')
const Bestiary = preload('res://enemies.gd')
const SLOT := 'user://cast-recovery.json'
const NEW := ['dobra','gavril','iovan','lazar','maica','oana','petru_taietor','sandu','serban','sima','smaranda','toma']
const REGIONS := ['court','copper','glass','beyond']
const BOUT_FORMS := ['duel','court_bout','copper_bout','glass_bout','beyond_bout']

var failures := 0
var report := {'lookups':{}, 'geometry':{}, 'bouts':{}, 'spoilers':[], 'interactions':{}, 'unreached':[], 'failures':[]}

func _initialize() -> void:
	call_deferred('_run')

func check(ok: bool, label: String) -> bool:
	if not ok:
		failures += 1
		report.failures.append(label)
		push_error('FAIL '+label)
	return ok

# ---------- state enumeration ----------
func _all_events() -> Array:
	var ids := []
	for region in ['valley']+REGIONS:
		for id in Catalog.events(region): ids.append(id)
	return ids

func _states() -> Array:
	var ids: Array = _all_events()
	var out := [{}]
	for k in range(1, ids.size()+1):
		for v in [0,1,2]:
			var s := {}
			for i in k: s[ids[i]] = v
			out.append(s)
		var mixed := {}
		for i in k: mixed[ids[i]] = 0
		mixed[ids[k-1]] = -1
		out.append(mixed)
	return out

var rich := false

func _data(region: String, events: Dictionary) -> Dictionary:
	var data := Journey.new().data
	if rich:
		data.decisions = {'15': 1}
		data.answers = [0, 0]
	data.bells.region = region
	data.bells.active = true
	data.bells.events = events.duplicate()
	return data

func _cast(region: String, data: Dictionary) -> Dictionary:
	var actors: Script = Catalog.REGIONS[region].people
	var cast: Dictionary = actors.staged_cast(data) if region == 'beyond' else actors.cast(data)
	if region == 'copper': cast.merge(RegionSpace.CopperCanon.cast(data))
	return cast

# ---------- geometry ----------
func _overlays(actor: Node) -> Array:
	return actor.find_children('CastHouseOverlay', 'Node3D', true, false)

func _tris(node: Node) -> Array:
	var out := []
	for mesh in node.find_children('*', 'MeshInstance3D', true, false) + ([node] if node is MeshInstance3D else []):
		var xf: Transform3D = mesh.global_transform
		for f in mesh.mesh.get_faces(): out.append(xf * f)
	return out

func _ray_hits(points: Array, from: Vector3, dir: Vector3, length: float) -> bool:
	for i in range(0, points.size(), 3):
		var hit = Geometry3D.ray_intersects_triangle(from, dir, points[i], points[i+1], points[i+2])
		if hit != null and from.distance_to(hit) < length: return true
	return false

func _near(points: Array, at: Vector3, radius: float) -> int:
	var n := 0
	for p in points:
		if p.distance_to(at) < radius: n += 1
	return n

func _folk_geometry(actor, id: String) -> Dictionary:
	var pts := []
	for layer in _overlays(actor): pts += _tris(layer)
	var fwd: Vector3 = actor.head.global_transform.basis.z.normalized()
	var res := {'vertices': pts.size(), 'eyes_clear': true, 'mouth_clear': true, 'eye_touch': 0, 'prop_overlap': 0}
	for eye in actor.eyes:
		var at: Vector3 = eye.global_position
		res.eye_touch += _near(pts, at, .018)
		if _ray_hits(pts, at, fwd, .35): res.eyes_clear = false
	if actor.mouth:
		if _ray_hits(pts, actor.mouth.global_position, fwd, .35): res.mouth_clear = false
	var prop: Node3D = actor.prop
	res.grip_touch = 0
	res.prop_contact = 0
	if prop and prop.get_child_count() > 0:
		res.grip_touch = _near(pts, prop.global_position, .03)
		var surface := _tris(prop)
		var step := maxi(1, surface.size() / 3000)
		var sample := []
		for i in range(0, surface.size(), step): sample.append(surface[i])
		for p in pts:
			for q in sample:
				if p.distance_squared_to(q) < .000009:
					res.prop_contact += 1
					break
	res.erase('prop_overlap')
	check(res.eyes_clear and res.eye_touch == 0, 'Ochi liberi: '+id)
	check(res.mouth_clear, 'Gură liberă: '+id)
	return res

func _expected(id: String, form: String) -> Dictionary:
	var visual: Dictionary = Index.ROLES.get(id, {}).get('visual', {})
	var fallback: Dictionary = {} if form in BOUT_FORMS else visual.get('folk', {})
	return fallback.merged(visual.get(form, {}), true)

func _mounted_ok(actor, id: String, form: String, sockets: Dictionary) -> int:
	var want: Dictionary = _expected(id, form)
	var meta: Array = actor.get_meta(Layers.TAG, ['', '', []])
	var layers: Array = meta[2]
	check(meta[0] == id and meta[1] == form, 'Meta %s/%s pe actor (%s/%s)' % [id, form, meta[0], meta[1]])
	check(layers.size() == want.size(), 'Piese %s/%s: %d din %d' % [id, form, layers.size(), want.size()])
	for socket in want:
		var parent: Node3D = sockets.get(socket)
		var found := false
		for layer in layers:
			if is_instance_valid(layer) and layer.get_parent() == parent: found = true
		check(found, 'Îmbinare %s/%s.%s' % [id, form, socket])
	for layer in layers:
		check(layer.find_children('*', 'CollisionObject3D', true, false).is_empty(), 'Fără coliziuni în strat '+id)
	return layers.size()

func _folk_sockets(actor) -> Dictionary:
	return {'head': actor.head, 'torso': actor.torso, 'hips': actor.hips,
		'upper_l': actor.arms[0], 'upper_r': actor.arms[1], 'elbow_l': actor.elbows[0], 'elbow_r': actor.elbows[1],
		'wrist_l': actor.wrists[0], 'wrist_r': actor.wrists[1], 'ankle_l': actor.ankles[0], 'ankle_r': actor.ankles[1]}

# ---------- regional lookups ----------
func _regional_lookups() -> void:
	var states: Array = _states()
	var plan := {}   # "id/region" -> [events, floor, speaker, count]
	for region in REGIONS:
		for floor in Catalog.REGIONS[region].world.FLOORS:
			rich = false
			for events in states + ['rich'] + states:
				if typeof(events) == TYPE_STRING:
					rich = true
					continue
				var data: Dictionary = _data(region, events)
				data.bells.floor = floor
				var cast: Dictionary = _cast(region, data)
				for speaker in cast:
					var id: String = Personal.speaker_id(speaker)
					if id.is_empty() or not Index.ROLES.has(id): continue
					var visual: Dictionary = Index.ROLES[id].visual
					if not (visual.has(region) or visual.has('folk')): continue
					var address: Array = Catalog.site_address(cast[speaker][1])
					if address.is_empty() or address[1] != floor: continue
					var key: String = '%s/%s' % [id, region]
					if not plan.has(key): plan[key] = [events, address[1], speaker, 0, {}, rich]
					plan[key][3] += 1
					plan[key][4][speaker] = true
	rich = false
	for id in Index.ROLES:
		for region in REGIONS:
			if Index.ROLES[id].visual.has(region) and not plan.has('%s/%s' % [id, region]):
				report.unreached.append('%s/%s' % [id, region])
				check(false, 'Formă regională fără actor găsit: %s/%s' % [id, region])
	for key in plan:
		var row: Array = plan[key]
		var id: String = key.get_slice('/', 0)
		var region: String = key.get_slice('/', 1)
		rich = row[5]
		var data: Dictionary = _data(region, row[0])
		rich = false
		data.bells.floor = row[1]
		var space := RegionSpace.new()
		root.add_child(space)
		await space.build(data)
		var actor = space.people.get(row[2])
		if check(actor != null, 'Actor construit pentru '+key):
			var n: int = _mounted_ok(actor, id, region, _folk_sockets(actor))
			var geo: Dictionary = _folk_geometry(actor, key)
			report.lookups[key] = {'floor': row[1], 'speaker': row[2], 'speakers': row[4].keys(), 'states_present': row[3], 'pieces': n,
				'events': row[0].size()}
			report.geometry[key] = geo
		space.free()
		await process_frame

# ---------- valley / interior lookups ----------
func _valley_lookups(game) -> void:
	var world = game.valley
	for slot in world.villagers:
		var actor = world.villagers[slot]
		var id: String = Personal.outdoor_id(slot, '')
		if id.is_empty() or not Index.ROLES.has(id): continue
		var form: String = 'vale' if Index.ROLES[id].visual.has('vale') else 'folk'
		if not (Index.ROLES[id].visual.has('vale') or Index.ROLES[id].visual.has('folk')): continue
		_mounted_ok(actor, id, 'vale', _folk_sockets(actor))
		report.lookups['%s/vale:%s' % [id, slot]] = {'pieces': _overlays(actor).size()}
		report.geometry['%s/vale' % id] = _folk_geometry(actor, id+'/vale')
	if Index.ROLES.has('mihai'):
		_mounted_ok(world.legend.mihai, 'mihai', 'vale', _folk_sockets(world.legend.mihai))
		report.geometry['mihai/vale'] = _folk_geometry(world.legend.mihai, 'mihai/vale')
	for room in ['toader', 'forge', 'manor']:
		world.enter(room)
		for speaker in world.residents:
			var id: String = Personal.speaker_id(speaker)
			if not Index.ROLES.has(id): continue
			var actor = world.residents[speaker]
			_mounted_ok(actor, id, 'interior', _folk_sockets(actor))
			report.lookups['%s/interior:%s' % [id, room]] = {'pieces': _overlays(actor).size()}
			report.geometry['%s/interior' % id] = _folk_geometry(actor, id+'/interior')
		world.leave(game.story)

# ---------- bouts ----------
func _fighter_sockets(rig) -> Dictionary:
	return {'head': rig.head, 'chest': rig.chest, 'upper_l': rig.arms[0], 'upper_r': rig.arms[3],
		'elbow_l': rig.arms[1], 'elbow_r': rig.arms[4], 'ankle_l': rig.legs[2], 'ankle_r': rig.legs[5]}

func _hurt_unchanged(rig) -> bool:
	rig.pose(0.0)
	var with_layers: Array = rig.hurt.duplicate()
	var layers: Array = _overlays(rig)
	var hidden := []
	for layer in layers:
		var parent: Node = layer.get_parent()
		parent.remove_child(layer)
		hidden.append([parent, layer])
	rig.pose(0.0)
	var without: Array = rig.hurt.duplicate()
	for pair in hidden: pair[0].add_child(pair[1])
	return with_layers == without

func _bouts() -> void:
	var expect := {'court/bell':['iovan','court_bout'], 'copper/mother':['maica','copper_bout'],
		'glass/keeper':['paznic_cioburi','glass_bout'], 'beyond/old':['zmeu_batran','beyond_bout'],
		'beyond/sluice:warden':['lazar','beyond_bout']}
	var seen := {}
	for region in REGIONS:
		var maker: Script = load('res://regions/%s/encounters.gd' % region)
		var cases: Dictionary = maker.Bout.CASES if region == 'court' else load('res://regions/%s/encounters/cases.gd' % region).CASES
		for kind in cases:
			var data: Dictionary = _data(region, {})
			var bout: Node3D = maker.make_bout('', data, kind)
			if bout == null: continue
			root.add_child(bout)
			bout.set_physics_process(false)
			if bout.has_method('begin'): bout.begin()
			for foe in bout.foes:
				var rig = foe.rig
				var layers: Array = _overlays(rig)
				var tag: String = '%s/%s' % [region, foe.role]
				var want: Array = expect.get('%s/%s:%s' % [region, kind, foe.role], expect.get(tag, []))
				if want.is_empty():
					check(layers.is_empty(), 'Rol generic fără strat: %s/%s' % [kind, foe.role])
					continue
				_mounted_ok(rig, want[0], want[1], _fighter_sockets(rig))
				check(_hurt_unchanged(rig), 'Volum de lovire neschimbat: '+want[0])
				seen[want[0]+'/'+want[1]] = true
				report.bouts['%s:%s/%s' % [want[0], kind, foe.role]] = {'pieces': layers.size()}
			bout.free()
			await process_frame
	for key in ['iovan/court_bout', 'maica/copper_bout', 'lazar/beyond_bout', 'paznic_cioburi/glass_bout', 'zmeu_batran/beyond_bout']:
		check(seen.has(key), 'Bout găsit: '+key)
	var rig := Fighter.new()
	root.add_child(rig)
	rig.build(true)
	for boss in [0, 1, 2, 4, 5]:
		Bestiary.dress(rig, boss, null)
		var id: String = Layers.BOSS_KEYS[boss]
		_mounted_ok(rig, id, 'duel', _fighter_sockets(rig))
		check(_hurt_unchanged(rig), 'Volum duel neschimbat: '+id)
		report.bouts['%s:duel' % id] = {'pieces': _overlays(rig).size()}
	rig.free()

# ---------- spoilers ----------
func _spoilers() -> void:
	var gated := {'Achim': ['achim'], 'Toma': ['toma'], 'Șoimu': ['soimu'], 'Lazăr': [], 'Smaranda': []}
	for id in Index.ROLES:
		var story: Dictionary = Layers.story(id)
		var texts: Array = [story.get('title', '')] + story.get('after', [])
		for text in texts:
			for name in gated:
				if text.contains(name) and id not in gated[name]:
					report.spoilers.append([id, name, text])
					check(false, 'Nume dezvăluit în %s: %s' % [id, name])
	check(not Personal._identity_known('toma', 'beyond', {}), 'Toma amânat până la file')
	check(not Personal._identity_known('achim', 'copper', {}), 'Achim amânat până la răboj')

# ---------- interactions ----------
func _press(game, key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	game._unhandled_key_input(event)

func _shows(game, words: String) -> bool:
	for label in game.ui.page.find_children('*', 'Label', true, false):
		if label.text == words: return true
	return false

func _find_state(id: String, region: String) -> Array:
	for events in _states():
		for floor in Catalog.REGIONS[region].world.FLOORS:
			var data: Dictionary = _data(region, events)
			data.bells.floor = floor
			var cast: Dictionary = _cast(region, data)
			for speaker in cast:
				if Personal.speaker_id(speaker) != id: continue
				if not Personal._identity_known(id, region, events): continue
				if region == 'glass' and id == 'gavril' and Personal.GlassFacts.gavril(events).is_empty(): continue
				if Catalog.site_address(cast[speaker][1]).size() < 2 or Catalog.site_address(cast[speaker][1])[1] != floor: continue
				return [events, cast[speaker][1], speaker]
	return []

func _interact(game, id: String) -> void:
	var res := {}
	var region := ''
	var trace: bool = Index.ROLES[id].visual.has('trace')
	for r in REGIONS:
		if Index.ROLES[id].visual.has(r): region = r
	var found := []
	if trace:
		region = 'court'
		found = [{}, 'court.iana', '']
	else:
		found = _find_state(id, region)
	if not check(not found.is_empty(), 'Stare de apariție pentru '+id): return
	var data: Dictionary = game.story.data
	data.erase(Personal.STATE)
	data.bells.merge({'region': region, 'floor': Catalog.site_address(found[1])[1], 'active': true, 'events': found[0].duplicate(), 'anchor': found[1]}, true)
	await game.valley.load_floor(game.story, found[1])
	game._walk()
	var target: Vector3
	if trace:
		var node: Node3D = game.valley.region.get_node_or_null('CastHouseTraces/'+id)
		if not check(node != null and node.get_child_count() > 0, 'Urmă montată în scenă: '+id): return
		target = node.position
		res.trace_tris = _tris(node).size() / 3
	else:
		var actor = game.valley.region.people.get(found[2])
		if not check(actor != null, 'Actor în scenă: '+id): return
		target = actor.position
	var offered := false
	for offset in [Vector3(0,0,1.25), Vector3(1.25,0,0), Vector3(-1.25,0,0), Vector3(0,0,-1.25), Vector3(.9,0,.9), Vector3(-.9,0,.9)]:
		game.valley.hero.position = target + offset
		for page in Personal.nearby(game.valley, game.story):
			if page.id == id: offered = true
		if offered: break
	res.offered = offered
	res.region = region
	res.site = found[1]
	res.speaker = found[2]
	if not check(offered, 'H oferă %s în scenă' % id):
		report.interactions[id] = res
		return
	game._update_personal_prompt()
	res.prompt = game.personal_button.text
	for pick in [0, 1]:
		data.erase(Personal.STATE)
		DirAccess.remove_absolute(SLOT)
		game.story.save(game.valley.hero.position, SLOT)
		var before: String = FileAccess.get_file_as_string(SLOT)
		_press(game, KEY_H)
		if game.mode == 'personal' and not game.personal_actions.is_empty() and Personal.answer(data, id) < 0 and not _shows(game, Personal.entry(id)[2]):
			var pages: Array = Personal.nearby(game.valley, game.story)
			for i in pages.size():
				if pages[i].id == id: game.personal_actions[i].pressed.emit()
		check(game.mode == 'personal' and _shows(game, Personal.entry(id)[1]), 'Titlu nou afișat: '+id)
		check(Personal.entry(id)[1] == Layers.story(id).get('title', Personal.entry(id)[1]), 'Titlul vine din catalog: '+id)
		_press(game, KEY_ESCAPE)
		check(game.mode != 'personal' and FileAccess.get_file_as_string(SLOT) == before, 'Esc nu scrie: '+id)
		_press(game, KEY_H)
		if game.mode == 'personal' and not _shows(game, Personal.entry(id)[2]):
			var pages2: Array = Personal.nearby(game.valley, game.story)
			for i in pages2.size():
				if pages2[i].id == id: game.personal_actions[i].pressed.emit()
		if pick == 0: _press(game, KEY_1)
		else: game.personal_actions[1].pressed.emit()   # click path
		check(Personal.answer(data, id) == pick, 'Alegere %d înregistrată: %s' % [pick, id])
		check(_shows(game, Personal.entry(id)[3+pick][1]), 'Răspuns canonic %d: %s' % [pick, id])
		var steps := 0
		while not _shows(game, Personal.observation(id, pick)) and steps < 4 and not game.personal_actions.is_empty():
			_press(game, KEY_ENTER)
			steps += 1
		check(_shows(game, Personal.observation(id, pick)), 'Observație %d afișată: %s' % [pick, id])
		check(game.voice.stream == null or not game.voice.index.has(Personal.observation(id, pick).sha256_text()), 'Observația e mută: '+id)
		check(game.personal_actions.is_empty(), 'Observația e ultimul cadru: '+id)
		_press(game, KEY_ESCAPE)
		var decoded = JSON.parse_string(FileAccess.get_file_as_string(SLOT))
		check(decoded is Dictionary and Personal.answer(decoded, id) == pick, 'Persistă %d în fișier: %s' % [pick, id])
		var disk := Journey.new()
		var loaded := disk.resume(SLOT)
		res['resume%d' % pick] = loaded
		if loaded:
			check(Personal.answer(disk.data, id) == pick, 'Persistă %d după reîncărcare: %s' % [pick, id])
			check(not Personal.record(disk.data, id, 1 - pick), 'Alegerea nu se suprascrie: '+id)
		res['pick%d' % pick] = 'ok'
	# coherent valley save with the answer, reloaded through Journey.resume
	var home := Journey.new()
	home.data.name = 'Probă'
	Personal.record(home.data, id, 1)
	check(home.save(Vector3.ZERO, SLOT) and home.resume(SLOT) and Personal.answer(home.data, id) == 1, 'Reîncărcare validă cu alegerea: '+id)
	# old save without personal_encounters, and a corrupt optional value
	var legacy := Journey.new()
	legacy.data.erase(Personal.STATE)
	check(Personal.answer(legacy.data, id) == -1 and Personal.record(legacy.data, id, 0), 'Salvare veche acceptă alegerea: '+id)
	legacy.data[Personal.STATE] = {id: 'x'}
	check(Personal.answer(legacy.data, id) == -1, 'Valoare greșită ignorată: '+id)
	report.interactions[id] = res

func _run() -> void:
	var game := Game.new()
	game.slot = SLOT
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	game._begin()
	game.story.data.name = 'Probă'
	game.valley.set_physics_process(false)
	_valley_lookups(game)
	await _regional_lookups()
	await _bouts()
	_spoilers()
	for id in NEW:
		await _interact(game, id)
	DirAccess.remove_absolute(SLOT)
	game.free()
	report.failure_count = failures
	report.keys = Index.ROLES.size()
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		var file := FileAccess.open(args[0], FileAccess.WRITE)
		file.store_string(JSON.stringify(report, '  ', true) + '\n')
	print('Cast recovery: ', Index.ROLES.size(), ' chei, ', report.lookups.size(), ' căutări, ', report.bouts.size(), ' rigs, ', failures, ' erori.')
	quit(1 if failures else 0)
