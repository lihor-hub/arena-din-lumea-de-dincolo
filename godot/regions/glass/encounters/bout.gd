extends 'res://regions/copper/encounters/bout.gd'
## Reuse the campaign fighter, controls, spacing, arrow sweep and result screens.

const Form = preload('res://form.gd')
const GlassCases = preload('res://regions/glass/encounters/cases.gd')
const GlassStage = preload('res://regions/glass/encounters/stage.gd')
const GlassHud = preload('res://regions/glass/encounters/hud.gd')
const Rays = preload('res://regions/glass/encounters/rays.gd')
const RANGE := 1.12
const MIRROR_CLEARANCE := .68
const PHASE_HP := [72, 36, 0]

var rays: Rays
var rope: MeshInstance3D
var opened := false
var turned := -1
var assisted := false

func configure(kind: String, data: Dictionary) -> void:
	key = kind
	spec = GlassCases.CASES[kind]
	equipment = {'style':0, 'coat':0, 'weapon':0, 'armor':0, 'charm':0, 'skills':[0,0,0]}
	equipment.merge(data, true)
	style = clampi(int(equipment.style), 0, 2)
	equipment.style = style

func _ready() -> void:
	GlassStage.build(self, key)
	hero = _actor('', Vector3(2.65 if key == 'mine' else .35, 0, 2.95))
	_equip_hero()
	for i in spec.foes.size():
		foes.append(_actor(spec.foes[i], spec.homes[i]))
	for i in spec.stations.size():
		stations.append(GlassStage.station(self, spec.stations[i][0], spec.stations[i][1], key, i))
	if key == 'guardian':
		rays = Rays.new()
		rays.build(self, stations)
	if key == 'pass':
		rope = Form.box(self, Vector3.ZERO, Vector3(.035, .035, 1.), 'd9b588')
	var camera := Camera3D.new()
	add_child(camera)
	camera.position = Vector3(0, 10.1, 9.85)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 10.7
	camera.look_at(Vector3(0, .05, -.26))
	camera.make_current()
	screen = GlassHud.new()
	add_child(screen)
	screen.build(self)
	restart()
	state = 'ready'
	screen.refresh()

func _actor(role: String, at: Vector3) -> Combatant:
	var unit := Combatant.new()
	add_child(unit)
	unit.position = at
	unit.home = at
	unit.role = role
	unit.rig = Fighter.new()
	unit.add_child(unit.rig)
	unit.rig.build(not role.is_empty())
	if role.is_empty(): return unit
	unit.profile = GlassCases.ROLES[role]
	var rig := unit.rig
	rig.max_hp = unit.profile.hp
	rig.damage = unit.profile.damage
	rig.wind_scale = unit.profile.wind
	rig.recovery_scale = unit.profile.recover
	rig.equip_power({'cut':Fighter.COMMITTED, 'timing':Vector3(.80,.24,.84),
		'cost':17, 'cooldown':2.6, 'damage':unit.profile.damage.y, 'guard':30.,
		'color':'b7f4f3', 'lunge':4.45, 'retreat':.22})
	GlassStage.dress(rig, role)
	if role == "keeper": CastHouse.fighter(rig, "paznic_cioburi", "glass_bout")
	unit.tell = Trim.signpost(unit, Vector3.UP*2.08, unit.profile.name, 'fff3d4', 21, true)
	unit.ring = Trim.ring(unit, Vector3.UP*.036, .52, 'ffb569')
	return unit

func restart() -> void:
	if sent: return
	opened = false
	turned = -1
	if rays: rays.reset()
	if rope: rope.hide()
	super.restart()
	if assisted:
		match key:
			'pass': beat = 1.6
			'mine': opened = true
			'guardian':
				phase = 2
				foes[0].rig.hp = PHASE_HP[0]
		_update_stations()

func _crowds(unit: Combatant, at: Vector3) -> bool:
	if rays:
		for mirror in stations:
			var distance := at.distance_squared_to(mirror.position)
			if distance < MIRROR_CLEARANCE*MIRROR_CLEARANCE and distance < unit.position.distance_squared_to(mirror.position):
				return true
	return super._crowds(unit, at)

func introduction() -> String:
	if assisted:
		match key:
			'pass': return 'Ruxandra ține lumina pe muchie. Umbrele se feresc o clipă. Ia frânghia de lângă omul de pe poliță și prinde-o la belciug cu E.'
			'mine': return 'Nistor scoate pana și ține greutatea. Traversează galeria pe lângă urma cu ciocan și trage maneta cu E. Urma își vestește lovitura.'
			'guardian': return 'La numele Vetei, paznicul lasă întâia oglindă să se stingă. Ferește-te de celelalte raze și întoarce lumina cu E din ramele care rămân aprinse.'
	return spec.intro

func farewell() -> String:
	if result == 'arms': return spec.arms
	if assisted and key == 'guardian':
		return 'La lumina din prag, paznicul deschide ușa către bolniță. Rămâne cu palma pe clanță. „Spune-l iar. Acum am cui să-i țin ușa.”'
	return spec.alternative

func _station_index() -> int:
	for i in stations.size():
		if hero.position.distance_squared_to(stations[i].position) <= RANGE*RANGE: return i
	return -1

func interact() -> bool:
	if state != 'play' or not hero.rig.state in ['ready', 'guard']: return false
	var station := _station_index()
	if station < 0: return false
	match key:
		'pass':
			if station == 0 and not secured[0]:
				secured[0] = true
				cue.emit('select')
				report('Ai capătul bun. Treci cu el la belciug.')
			elif station == 1 and secured[0]:
				secured[1] = true
				_end('counterplay')
			else: return false
		'mine':
			if station != 1 or not opened: return false
			_end('counterplay')
		'guardian':
			if rays.open_for <= 0. or station != rays.exposed: return false
			turned = station
			foes[0].rig.hp = PHASE_HP[phase-1]
			if phase == 3: _end('counterplay')
			else: _next_phase('Lumina i-a găsit mâna.')
			rays.redirect(station, foes[0].position)
	_update_stations()
	return true

func objective_text() -> String:
	var station := _station_index()
	match key:
		'pass':
			if secured[0]:
				return 'E · Prinde frânghia la belciug.' if station == 1 else 'Du capătul frânghiei la belciugul din vale.'
			if station == 0: return 'E · Prinde capătul frânghiei.'
		'mine':
			if opened:
				if station == 1: return 'E · Trage maneta.'
				return 'Nistor ține greutatea. Du-te la manetă.' if assisted else 'Pana a sărit. Du-te la maneta troliului.'
		'guardian':
			if rays.open_for > 0.:
				if station == rays.exposed: return 'E · Întoarce oglinda spre paznic.'
				return 'Încearcă oglinda luminată sau lovește paznicul cât ține ochii închiși.'
			if rays.active and rays.index == rays.order.size()-1:
				return 'Ferește ultima dâră. Oglinda rămâne aprinsă după bătaie.'
			if rays.active: return 'Ieși în lături din dâra de pe jos.'
	return spec.objective

func _update_stations() -> void:
	if stations.is_empty(): return
	if rope: rope.visible = secured[0]
	if rope and rope.visible:
		var start := stations[0].position+Vector3.UP*.36
		var end := (stations[1].position if secured[1] else hero.position)+Vector3.UP*.21
		rope.position = (start+end)*.5
		var up := Vector3.RIGHT if absf((end-start).normalized().y) > .95 else Vector3.UP
		rope.look_at(end,up)
		rope.scale.z = start.distance_to(end)
	for i in stations.size():
		var marker := false
		var last_source := false
		var caption: String = spec.stations[i][1]
		var handle: Node3D = stations[i].get_node('Handle')
		match key:
			'pass':
				marker = i == int(secured[0]) and not secured[1]
			'mine':
				marker = i == int(opened)
				if i == 0:
					handle.rotation.z = .65 if opened else 0.
					handle.position.y = -.31 if opened else 0.
			'guardian':
				marker = rays.open_for > 0. and rays.exposed == i
				last_source = rays.active and rays.index == rays.order.size()-1 and rays.order.back() == i
				if marker: caption = 'Întoarce lumina'
				elif last_source: caption = 'Lumina rămâne aici'
				handle.rotation.y = (-.56 if i == 0 else .60)+(PI if i == 2 else 0.)
				if i == turned: handle.rotation.y += PI*.48
		stations[i].get_node('Rim').visible = marker
		var label: Label3D = stations[i].get_node('Caption')
		label.text = caption
		label.visible = marker or last_source

func _schedule(dt: float) -> void:
	if not rays:
		super._schedule(dt)
		return
	if rays.active: return
	if rays.open_for <= 0. and not (attacker and (attacker.intent or attacker.rig.state == 'swing')):
		attacker = null
		beat = maxf(0., beat-dt)
		if beat > 0.: return
		turned = -1
		rays.start(phase, hero.position)
		report('Sticla prinde lumină. Ieși din dâră.')
		cue.emit('bell')
		return
	if rays.open_for < Rays.WINDOW-.92: super._schedule(dt)

func _tick_foe(foe: Combatant, dt: float) -> void:
	if rays: foe.rig.head.get_node('GlassEyes').visible = rays.open_for <= 0.
	if rays and rays.active:
		_advance(foe, Vector3.ZERO, 0, false, dt)
		foe.ring.hide()
		foe.tell.text = 'Luminează oglinda'
		return
	super._tick_foe(foe, dt)
	if rays and rays.open_for > 0. and foe.rig.state in ['ready', 'stun']:
		foe.tell.text = 'Cu ochii închiși'

func simulate(dt: float, movement: Vector3, action := 0, guard := false, hold := false) -> void:
	super.simulate(dt, movement, action, guard, hold)
	if state != 'play' or dt <= 0.: return
	if key == 'mine' and not opened: _test_pin()
	if rays:
		var was_open := rays.open_for > 0.
		var old_ray := rays.index
		var hit := rays.tick(dt, hero)
		if hit:
			_hit(foes[0], hero, hit, 12+phase*2)
			if hero.rig.hp <= 0:
				_end('defeat')
				return
		if rays.active and old_ray != rays.index: cue.emit('bell')
		if not was_open and rays.open_for > 0.:
			report('Oglinda de la ultima bătaie încă lucește.', 2.6)
			cue.emit('select')
	_update_stations()

func _test_pin() -> void:
	var rig := foes[0].rig
	if not rig.live(): return
	var pin := stations[0].position+Vector3.UP*GlassStage.PIN_HEIGHT
	var half := Vector3.RIGHT*GlassStage.PIN_HALF
	var travel := maxf(rig.last_edge[0].distance_to(rig.edge[0]), rig.last_edge[1].distance_to(rig.edge[1]))
	var samples := maxi(1, ceili(travel/.03))
	for sample in range(1, samples+1):
		var t := float(sample)/samples
		var a := rig.last_edge[0].lerp(rig.edge[0], t)
		var b := rig.last_edge[1].lerp(rig.edge[1], t)
		if not _pin_contact(a, b, pin, half): continue
		opened = true
		rig.spent = true
		report('Ciocanul a scos pana. Maneta e liberă.', 2.4)
		cue.emit('impact')
		break

static func _pin_contact(a: Vector3, b: Vector3, pin: Vector3, across: Vector3) -> bool:
	for level in [-1, 0, 1]:
		var bar: Vector3 = pin+Vector3.UP*float(level)*(GlassStage.PIN_PANEL*.32)
		if Duel.near_segment(a, b, bar-across, bar+across, .095) != null: return true
	return false

func _hit(source: Combatant, target: Combatant, contact: Dictionary, projectile := 0) -> void:
	if target.role != 'keeper':
		super._hit(source, target, contact, projectile)
		return
	if rays.open_for <= 0.:
		if projectile == 0: source.rig.spent = true
		report('Cioburile închid tăietura. Ferește-te de lumină.')
		cue.emit('guard')
		return
	var before := target.rig.hp
	super._hit(source, target, contact, projectile)
	var floor_hp: int = PHASE_HP[phase-1]
	if phase < 3 and before > floor_hp and target.rig.hp <= floor_hp:
		target.rig.hp = floor_hp
		_next_phase('Paznicul întoarce alt ciob spre lumină.')

func _next_phase(words: String) -> void:
	phase += 1
	rays.close()
	beat = .36
	report(words, 2.1)

func _end(outcome: String) -> void:
	if rays: rays.reset()
	_update_stations()
	for station in stations:
		station.get_node('Rim').hide()
		station.get_node('Caption').hide()
	super._end(outcome)
