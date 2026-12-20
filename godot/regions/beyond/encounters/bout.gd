extends 'res://regions/copper/encounters/bout.gd'
## Use the campaign's articulated weapons, projectiles, movement and defensive reactions.

const BeyondCases = preload('res://regions/beyond/encounters/cases.gd')
const BeyondStage = preload('res://regions/beyond/encounters/stage.gd')
const BeyondHud = preload('res://regions/beyond/encounters/hud.gd')
const Strokes = preload('res://regions/beyond/encounters/strokes.gd')

const REACH := 1.16
const FIXTURE_CLEARANCE := .60
const PHASE_FLOORS := [96, 48, 0]
const CALLS := [
	'Zmeul trage de pană. Ieși dintre dâre.',
	'Cumpăna se întoarce. Ieși din cercul aprins.',
	'Funia scapă din roată. Calcă între dâre.',
]
const OPENINGS := [
	'Pana a sărit. Bate-o la loc cu E.',
	'Cumpăna a coborât. Împinge-o în furcă cu E.',
	'Funia a slăbit. Prinde-o la belciug cu E.',
]

var stroke: Strokes
var pulse_next := true
var breaking := false
var phase_open := false
var phase_stroked := false
var runoff_open := false

func configure(kind: String, data: Dictionary) -> void:
	key = kind
	spec = BeyondCases.CASES[kind]
	equipment = {'style':0,'coat':0,'weapon':0,'armor':0,'charm':0,'skills':[0,0,0]}
	equipment.merge(data,true)
	runoff_open=kind=='sluice' and data.get('bells',{}).get('events',{}).get('beyond.flats',-1)==1
	style = clampi(int(equipment.style),0,2)
	equipment.style = style

func _ready() -> void:
	BeyondStage.build(self,key)
	hero = _actor('',Vector3(0,0,2.77))
	_equip_hero()
	for i in spec.foes.size():
		foes.append(_actor(spec.foes[i],spec.homes[i]))
	for i in spec.stations.size():
		stations.append(BeyondStage.station(self,spec.stations[i][0],spec.stations[i][1],key,i))
	if key != 'ledger':
		stroke = Strokes.new()
		stroke.build(self)
	var camera := Camera3D.new()
	add_child(camera)
	camera.position = Vector3(0,9.95,9.9)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 13.8
	camera.v_offset = .98
	camera.look_at(Vector3(0,.1,-.28))
	camera.make_current()
	screen = BeyondHud.new()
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
	unit.rig.build(role == 'old')
	if role.is_empty(): return unit
	unit.profile = BeyondCases.ROLES[role]
	var rig := unit.rig
	rig.max_hp = unit.profile.hp
	rig.damage = unit.profile.damage
	rig.wind_scale = unit.profile.wind
	rig.recovery_scale = unit.profile.recover
	rig.equip_power({'cut':Fighter.COMMITTED,'timing':Vector3(.75,.23,.79),
		'cost':17,'cooldown':2.8,'damage':unit.profile.damage.y,'guard':30.,
		'color':'ffc690','lunge':4.7,'retreat':.22})
	BeyondStage.dress(rig,role)
	if role == "old": CastHouse.fighter(rig, "zmeu_batran", "beyond_bout")
	if key == "sluice" and role == "warden": CastHouse.fighter(rig, "lazar", "beyond_bout")
	unit.tell = Trim.signpost(unit,Vector3.UP*2.08,unit.profile.name,'fff3d4',22,true)
	unit.ring = Trim.ring(unit,Vector3.UP*.036,.49,'ffb569')
	return unit

func restart() -> void:
	if sent: return
	if stroke: stroke.reset()
	pulse_next = true
	breaking = false
	phase_open = false
	phase_stroked = false
	super.restart()

func _crowds(unit: Combatant, at: Vector3) -> bool:
	for i in stations.size():
		if key == 'sluice' and i < 2 and secured[i]: continue
		var fixture := stations[i]
		var distance := at.distance_squared_to(fixture.position)
		if distance < FIXTURE_CLEARANCE*FIXTURE_CLEARANCE and distance < unit.position.distance_squared_to(fixture.position):
			return true
	return super._crowds(unit,at)

func _station_index() -> int:
	for i in stations.size():
		if hero.position.distance_squared_to(stations[i].position) <= REACH*REACH: return i
	return -1

func interact() -> bool:
	if state != 'play' or not hero.rig.state in ['ready','guard']: return false
	var index := _station_index()
	if index < 0 or secured[index]: return false
	match key:
		'ledger':
			if index == 2 and not (secured[0] and secured[1]): return false
			secured[index] = true
			if index == 2: _end('counterplay')
			else: report('Ai o filă sub braț.' if not (secured[0] and secured[1]) else 'Ai amândouă filele. Întoarce-te la ușă.')
		'sluice':
			if index==0 and runoff_open and not stroke.active:
				secured[0]=true
				report('Apa a scăzut în șanț. Cuiul din stânga a ieșit.')
			elif index==2 and secured[0] and secured[1]:
				secured[index]=true
				_end('counterplay')
			else: return false
		'zmeu':
			if index != phase-1 or not phase_open or stroke.active: return false
			secured[index] = true
			foes[0].rig.hp = maxi(1,PHASE_FLOORS[index])
			if phase == 3: _end('counterplay')
			else: _next_phase()
	_update_stations()
	if state == 'play': cue.emit('select')
	return true

func objective_text() -> String:
	var nearby := _station_index()
	match key:
		'ledger':
			if secured[0] and secured[1]:
				return 'E · Du filele dincolo de ușă.' if nearby == 2 else 'Amândouă filele sunt la tine. Ieși pe ușa dinspre uliță.'
			if nearby in [0,1] and not secured[nearby]: return 'E · Ia fila.'
			return 'Ia amândouă filele și du-le la ușa din uliță.'
		'sluice':
			if secured[0] and secured[1]:
				return 'E · Rotește manivela.' if nearby == 2 else 'Amândouă cuiele au sărit. Treci la manivelă.'
			if nearby==0 and runoff_open and not secured[0] and not stroke.active: return 'E · Slăbește cuiul de lângă șanț.'
			return 'Adu dâra peste fiecare cui. Ieși din ea înainte să lovească.'
		'zmeu':
			if stroke.active: return CALLS[phase-1]
			if phase_open: return OPENINGS[phase-1]
			if breaking: return 'Zmeul se ține de mecanism. Ferește-te de bătaia care vine.'
			return 'Ferește-te de bătaie ca să poți lucra la %s.' % ['pană','cumpănă','funie'][phase-1]
	return ''

func _update_stations() -> void:
	for i in stations.size():
		var ready := not secured[i]
		if key == 'zmeu': ready = i == phase-1 and phase_open and not stroke.active
		if i == 2 and key != 'zmeu': ready = ready and secured[0] and secured[1]
		BeyondStage.station_state(stations[i],ready,secured[i])

func _schedule(dt: float) -> void:
	if not stroke:
		super._schedule(dt)
		return
	if stroke.active or _sluice_open(): return
	# A stroke and a blade never start together. Let the current attack recover first.
	if attacker:
		if attacker.intent or attacker.rig.state == 'swing': return
		attacker = null
		beat = .53
	if pulse_next or foes[0].position.distance_to(hero.position) > float(foes[0].profile.reach)+.32:
		beat = maxf(0.,beat-dt)
		if beat > 0. or foes[0].rig.state != 'ready': return
		var shape := Strokes.Pattern.CHANNEL
		if key == 'zmeu': shape = [Strokes.Pattern.CROSS,Strokes.Pattern.RING,Strokes.Pattern.FORK][phase-1]
		stroke.start(shape,hero.position)
		# Preserve a previously earned opening across more casts.
		_update_stations()
		report('Dâra s-a oprit. Ieși din ea.' if key == 'sluice' else CALLS[phase-1],1.45)
		cue.emit('bell')
		return
	super._schedule(dt)
	if attacker: pulse_next = true

func _sluice_open() -> bool:
	return key == 'sluice' and secured[0] and secured[1]

func _tick_foe(foe: Combatant, dt: float) -> void:
	if _sluice_open():
		var leave := Vector3(3.0,0,-2.8)
		_turn_to(foe,leave,dt*6.)
		_advance(foe,(leave-foe.position).limit_length(.7),0,false,dt)
		foe.ring.hide()
		foe.tell.text = 'Îți face loc'
		return
	if not stroke or not stroke.active:
		super._tick_foe(foe,dt)
		return
	_turn_to(foe,hero.position,dt*4.)
	_advance(foe,Vector3.ZERO,0,false,dt)
	foe.ring.show()
	foe.tell.text = 'Trage de cumpănă' if key == 'zmeu' else 'Cheamă unda'

func _hit(source: Combatant, target: Combatant, contact: Dictionary, projectile := 0) -> void:
	var is_bell_guardian := key == 'zmeu' and target == foes[0]
	if is_bell_guardian and breaking:
		# Further hits cannot delay a required stroke by restarting the stagger.
		if projectile == 0: source.rig.spent = true
		return
	super._hit(source,target,contact,projectile)
	if is_bell_guardian and target.rig.hp <= PHASE_FLOORS[phase-1]:
		target.rig.hp = maxi(1,PHASE_FLOORS[phase-1])
		breaking = true
		pulse_next = true
		if not phase_stroked and not stroke.active:
			report('Zmeul își lasă greutatea în clopot. Urmează bătaia.')

func simulate(dt: float, movement: Vector3, action := 0, guard := false, hold := false) -> void:
	super.simulate(dt,movement,action,guard,hold)
	if state != 'play' or dt <= 0. or not stroke: return
	if breaking and phase_stroked:
		if phase == 3: _end('arms')
		else: _next_phase()
		return
	if not stroke.active: return
	if stroke.tick(dt,hero.position):
		_hit(foes[0],hero,{'at':hero.position,'guard':false},18 if key == 'sluice' else 17+phase*3)
		if hero.rig.hp <= 0:
			_end('defeat')
			return
	if not stroke.active:
		_release_stroke()

func _release_stroke() -> void:
	stroke.fade()
	pulse_next = false
	beat = 1.20
	if key == 'sluice':
		for i in 2:
			if not secured[i] and stroke.covers(stations[i].position):
				secured[i] = true
				cue.emit('select')
				report('Cuiul a sărit.' if not secured[1-i] else 'Cuiele au sărit. Paznicul îți face loc la manivelă.',2.0)
	else:
		phase_stroked = true
		if not stroke.hit:
			phase_open = true
			report(OPENINGS[phase-1],2.2)
	_update_stations()

func _next_phase() -> void:
	phase += 1
	breaking = false
	phase_open = false
	phase_stroked = false
	stroke.reset()
	pulse_next = true
	beat = .90
	attacker = null
	foes[0].intent = 0
	foes[0].rig.begin('ready')
	report('Greutatea trece în cumpănă.' if phase == 2 else 'Mai ține numai funia.',2.1)
	_update_stations()
	cue.emit('bell')

func _end(outcome: String) -> void:
	if stroke: stroke.reset()
	super._end(outcome)
