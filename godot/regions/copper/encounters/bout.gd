extends Node3D

const CastHouse = preload("res://atelier/cast_house/layers.gd")
## Separate encounter space, with the campaign's articulated weapons and contact tests.

signal finished(outcome: String, coins: int)
signal cue(event: String)

const Fighter = preload('res://fighter.gd')
const CombatInput = preload('res://controls/combat_input.gd')
const Duel = preload('res://duel.gd')
const Bow = preload('res://bow.gd')
const Smith = preload('res://smith.gd')
const Outfit = preload('res://outfit.gd')
const Stage = preload('res://regions/copper/encounters/stage.gd')
const Trim = preload('res://regions/court/encounters/stage.gd')
const HUD = preload('res://regions/copper/encounters/hud.gd')
const Pressure = preload('res://regions/copper/encounters/pressure.gd')
const Cases = preload('res://regions/copper/encounters/cases.gd')
const SPACE := 1.03
const PEACE := 1.02
const WHEEL_TIME := 1.1
const GIFT := 11

class Combatant extends Node3D:
	var rig: Fighter
	var role := ''
	var home := Vector3.ZERO
	var profile := {}
	var tell: Label3D
	var ring: MeshInstance3D
	var turn := 0
	var intent := 0
	var lead := 0.
	var guard_for := 0.
	var guard_rest := 0.
	var counter := false

var key := ''
var spec := {}
var style := 0
var equipment := {}
var hero: Combatant
var foes: Array[Combatant] = []
var screen: CanvasLayer
var state := 'ready'
var focus: Combatant
var attacker: Combatant
var next_foe := 0
var beat := 0.
var result := ''
var stations: Array[Node3D] = []
var secured: Array[bool] = []
var work := 0.
var working := -1
var phase := 1
var pressure: Pressure
var pressure_next := true
var step := Vector3.ZERO
var gift_left := 0.
var gift_rest := 0.
var arrow: Node3D
var arrow_left := 0.
var arrow_damage := 0
var notice := ''
var notice_time := 0.
var controls := CombatInput.new()
var interaction_held := false
var sent := false

func configure(kind: String, data: Dictionary) -> void:
	key = kind
	spec = Cases.CASES[kind]
	equipment = {'style':0, 'coat':0, 'weapon':0, 'armor':0, 'charm':0}
	equipment.merge(data, true)
	style = clampi(int(equipment.style), 0, 2)
	equipment.style = style

func _ready() -> void:
	controls.allow_bow = style == 1
	controls.legacy_u_high = true
	controls.allow_gift = true
	controls.buffer_gift = true
	Stage.build(self, key)
	hero = _actor('', Vector3(.35,0,2.95))
	_equip_hero()
	for i in spec.foes.size():
		var at := Vector3(-1.75+i*3.5,0,-1.15-i*.42)
		if key == 'convoy' and i == 0: at = Vector3(-2.65,0,-.8)
		if key == 'guardian': at = Vector3(0,0,-.8)
		foes.append(_actor(spec.foes[i], at))
	for station in spec.stations:
		stations.append(Stage.station(self, station[0], station[1], key))
	if key == 'guardian':
		pressure = Pressure.new()
		pressure.build(self)
	var camera := Camera3D.new()
	add_child(camera)
	camera.fov = 49
	camera.position = Vector3(0, 8.6, 10.1)
	camera.look_at(Vector3(0,.27,-.23))
	camera.make_current()
	screen = HUD.new()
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
	unit.profile = Cases.ROLES[role]
	var rig := unit.rig
	rig.max_hp = unit.profile.hp
	rig.damage = unit.profile.damage
	rig.walk_speed = unit.profile.pace
	rig.wind_scale = unit.profile.wind
	rig.recovery_scale = unit.profile.recover
	rig.equip_power({'cut':Fighter.COMMITTED, 'timing':Vector3(.66,.21,.70),
		'cost':17,'cooldown':2.8,'damage':unit.profile.damage.y,'guard':32.,
		'color':'ffc17b','lunge':4.8,'retreat':.48})
	Stage.dress(rig, role)
	if role == "mother": CastHouse.fighter(rig, "maica", "copper_bout")
	unit.tell = Trim.signpost(unit, Vector3.UP*2.13, unit.profile.name, 'fff3d4', 21, true)
	unit.ring = Trim.ring(unit, Vector3.UP*.028, .52, 'ffb569')
	return unit

func _equip_hero() -> void:
	var rig := hero.rig
	rig.walk_speed = [3.27,3.54,3.33][style]
	rig.damage = Vector2i(23,37)
	rig.max_hp = 140
	match style:
		0:
			rig.max_hp += 15
			rig.damage += Vector2i(3,4)
		1:
			rig.strike_cost.x = 13
			rig.wind_scale = .88
			rig.equip_bow()
			arrow = Bow.make_arrow(self)
		2:
			rig.max_mana = 96
			rig.mana_rate = 7
			rig.ward_cost = 31
			rig.ward_duration = 3
	match int(equipment.get('talent',-1)):
		0: rig.max_hp += 20
		1: rig.max_stamina += 24
		2: rig.max_mana += 25
	if equipment.weapon: rig.damage += Vector2i(5,7)
	if equipment.armor:
		rig.max_hp += 12
		rig.protection += 3
		rig.guard_cost_scale *= .75
	if equipment.charm:
		rig.max_mana += 16
		rig.mana_rate += 2
		rig.ward_cost -= 4
	Smith.apply(rig, equipment)
	Outfit.dress(rig, equipment)

func begin() -> void:
	if state != 'ready': return
	state = 'play'
	screen.refresh()

func restart() -> void:
	if sent: return
	state = 'play'
	result = ''
	phase = 1
	next_foe = 0
	beat = .55
	attacker = null
	pressure_next = true
	work = 0.
	working = -1
	step = Vector3.ZERO
	gift_left = 0.
	gift_rest = 0.
	notice_time = 0.
	secured.resize(stations.size())
	secured.fill(false)
	if pressure: pressure.reset()
	_clear_arrow()
	_clear_input()
	for unit in [hero]+foes:
		unit.position = unit.home
		unit.turn = 0
		unit.intent = 0
		unit.lead = 0.
		unit.guard_for = 0.
		unit.guard_rest = 0.
		unit.counter = false
		unit.rig.reset(0.)
		var target := foes[0].home if unit == hero else hero.home
		_turn_to(unit,target,TAU)
		unit.rig.pose(0.)
		unit.rig.remember()
		if unit == hero: continue
		unit.rig.walk_speed = unit.profile.pace
		unit.tell.text = unit.profile.name
		unit.tell.show()
		unit.ring.hide()
	focus = foes[0]
	if pressure: foes[0].rig.chest.get_node('BronzeCollar').rotation.z = 0.
	_update_stations()
	screen.refresh()

func exit() -> void:
	if sent: return
	sent = true
	var outcome := result if state == 'won' else ('defeat' if state == 'lost' else 'retreat')
	state = 'exit'
	finished.emit(outcome,spec.coins if outcome in ['arms','counterplay'] else 0)

func report(line: String, seconds := 1.55) -> void:
	notice = line
	notice_time = seconds

func _physics_process(dt: float) -> void:
	if state in ['won','lost']:
		for unit in [hero]+foes:
			unit.rig.clock += dt
			unit.rig.pose(dt)
	if state != 'play': return
	controls.sync_pointer(Input.mouse_mode)
	var axes := controls.movement()
	var intent := controls.consume(dt,hero.rig.can_act(dt))
	var action := GIFT if intent == CombatInput.Action.GIFT else CombatInput.fighter_command(intent)
	if action == Fighter.STEP: axes = controls.step_direction
	var move := Vector3(axes.x,0,axes.y)
	if action == Fighter.STEP and move.is_zero_approx():
		move = (hero.position-focus.position).normalized()
	simulate(dt,move,action,controls.guarding(),interaction_held)
	screen.refresh()

func _clear_input() -> void:
	controls.clear()
	interaction_held = false

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT] and state == 'play':
		state = 'pause'
		_clear_input()
		screen.refresh()

func _input(event: InputEvent) -> void:
	controls.sync_pointer(Input.mouse_mode)
	controls.observe_release(event)
	if event is InputEventKey and CombatInput.key_for(event) == KEY_E and (not event.pressed or event.is_canceled()):
		interaction_held = false

func _unhandled_input(event: InputEvent) -> void:
	if state == 'play' and controls.handle_event(event):
		get_viewport().set_input_as_handled()
		return
	if not event is InputEventKey or not event.pressed or event.echo or event.is_canceled(): return
	var code := CombatInput.key_for(event)
	match code:
		KEY_ESCAPE:
			match state:
				'play': state = 'pause'
				'pause': state = 'play'
				'ready', 'lost', 'won': exit()
			_clear_input()
			screen.refresh()
		KEY_ENTER, KEY_KP_ENTER:
			match state:
				'ready': begin()
				'pause':
					_clear_input()
					state = 'play'
					screen.refresh()
				'won', 'lost': exit()
		KEY_R:
			if state != 'lost': return
			restart()
		KEY_E:
			if state != 'play': return
			interaction_held = true
			interact()
		KEY_TAB:
			if state != 'play': return
			_cycle_focus()
		_: return
	get_viewport().set_input_as_handled()

func _cycle_focus() -> void:
	for offset in range(1,foes.size()+1):
		var candidate := foes[posmod(foes.find(focus)+offset,foes.size())]
		if candidate.rig.hp > 0:
			focus = candidate
			return

func _station_index() -> int:
	for i in stations.size():
		if secured[i] or (pressure and i != secured.count(true)): continue
		if hero.position.distance_squared_to(stations[i].position) < PEACE*PEACE: return i
	return -1

func _lever_open(index: int) -> bool:
	if pressure: return pressure.vent > 0.
	var foe := foes[0]
	var rig := foe.rig
	if rig.hp <= 0 or foe.position.distance_squared_to(stations[index].position) > 2.45*2.45: return false
	return rig.state == 'parried' or rig.cut_recovering()

func interact() -> bool:
	if state != 'play' or key == 'levee' or not hero.rig.state in ['ready','guard']: return false
	var index := _station_index()
	if index < 0: return false
	if not _lever_open(index):
		report('Așteaptă să se golească jgheaburile.' if pressure else 'Așteaptă să-și tragă ciocanul din podea.')
		return false
	_secure(index)
	return true

func objective_text() -> String:
	var index := _station_index()
	if index < 0: return spec.objective
	if key == 'levee':
		return 'Ține E · %s · %d%%' % [spec.stations[index][1], floori(work/WHEEL_TIME*100.)]
	if key == 'convoy':
		return 'E · Lasă frâna' if _lever_open(index) else 'Așteaptă lovitura omului cu ciocanul.'
	return 'E · Deschide clapeta' if pressure.vent > 0. else 'Așteaptă să treacă apa.'

func _update_stations() -> void:
	var count := secured.count(true)
	for i in stations.size():
		var progress := 1. if secured[i] else (work/WHEEL_TIME if i == working else 0.)
		var current := not pressure or i == count
		var ready := current and (key == 'levee' or _lever_open(i))
		Stage.station_state(stations[i],current,ready,secured[i],progress)

func _secure(index: int) -> void:
	secured[index] = true
	working = -1
	work = 0.
	cue.emit('select')
	if secured.all(func(done: bool) -> bool: return done):
		_end('counterplay')
	elif key == 'levee':
		report('Cuiul a intrat. Mai rămâne o roată.')
	else:
		# Each pressure release needs its own opening between attack sequences.
		pressure.vent = 0.
		pressure_next = true
		beat = .68
		report('Clapeta a cedat. Apa își schimbă cursul.',2.1)
	_update_stations()

func _wind_cut(foe: Combatant) -> void:
	var cuts: Array = foe.profile.cuts
	var attack: int = cuts[foe.turn%cuts.size()]
	foe.counter = spec.has('riposte') and foe==foes[0] and foe.turn%3==0 and foe.rig.stamina>=foe.rig.cut_cost(Fighter.COMMITTED)
	if foe.counter: attack=Fighter.COMMITTED
	if attack == Fighter.POWER and not foe.rig.can_power(): attack = Fighter.COMMITTED
	foe.intent = attack
	foe.lead = .23 if foe.role == 'runner' else .33
	foe.turn += 1
	_turn_to(foe,hero.position,TAU)

func _schedule(dt: float) -> void:
	if pressure and (pressure.active or pressure.vent > 0.): return
	if attacker:
		if attacker.intent or attacker.rig.state == 'swing': return
		attacker = null
		beat = .49
	beat = maxf(0.,beat-dt)
	if beat > 0.: return
	for i in foes.size():
		var index := (next_foe+i)%foes.size()
		var foe := foes[index]
		if foe.rig.hp <= 0 or foe.rig.state != 'ready' or foe.guard_for > 0.: continue
		var distance := foe.position.distance_to(hero.position)
		if pressure and (pressure_next or distance > 2.4):
			pressure_next = false
			pressure.start(hero.position.x,phase,foe.turn)
			report('Apa vine pe jgheaburile luminate.',2.)
			cue.emit('bell')
			return
		var reach: float = foe.profile.reach
		if foe.role == 'hammer' and (not foe.rig.can_power() or foe.turn%3 != 0): reach = 1.62
		if distance > reach: continue
		attacker = foe
		next_foe = (index+1)%foes.size()
		if pressure: pressure_next = true
		_wind_cut(foe)
		return

func _tick_foe(foe: Combatant, dt: float) -> void:
	var rig := foe.rig
	if rig.hp <= 0:
		rig.clock += dt
		rig.pose(dt)
		return
	var movement := Vector3.ZERO
	var action := 0
	var guard := false
	var water := pressure and (pressure.active or pressure.vent > 0.)
	foe.guard_rest = maxf(0.,foe.guard_rest-dt)
	foe.guard_for = maxf(0.,foe.guard_for-dt)
	if foe.intent:
		if rig.state != 'ready':
			foe.intent = 0
		else:
			foe.lead -= dt
			if foe.lead <= 0.:
				action = foe.intent
				foe.intent = 0
	elif foe != attacker and not water:
		_turn_to(foe,hero.position,dt*6.)
		var to_hero := hero.position-foe.position
		if attacker:
			var front := (attacker.position-hero.position).normalized()
			var lateral := front.cross(Vector3.UP)
			var side := 1. if lateral.dot(foe.position-hero.position) >= 0. else -1.
			var flank := hero.position + (lateral*side+front*.37).normalized()*2.38
			movement = (flank-foe.position).limit_length(.68)
		elif to_hero.length() > 1.35:
			movement = to_hero.normalized()
		if foe.role == 'shield' and foe.guard_rest <= 0. and rig.state == 'ready' and to_hero.length() < 1.95:
			var opposing := hero.rig
			if opposing.state == 'swing' and opposing.clock < opposing.timing().x*.59:
				foe.guard_for = .52
				foe.guard_rest = 1.75
		guard = foe.guard_for > 0.
		if guard: movement *= .19
	var was_live := rig.live()
	_advance(foe,movement,action,guard,dt)
	if not was_live and rig.live(): cue.emit('blade')
	_tell(foe)

func _countering(foe: Combatant) -> bool:
	return foe.counter and (foe.intent!=0 or (foe.rig.state=='swing' and not foe.rig.cut_recovering()))

func _tell(foe: Combatant) -> void:
	var rig := foe.rig
	var winding := foe.intent != 0 or (rig.state == 'swing' and rig.clock < rig.timing().x)
	foe.ring.visible = winding
	var words: String = foe.profile.name
	if winding and _countering(foe):
		words=spec.riposte
	elif winding:
		var cut := foe.intent if foe.intent else rig.attack
		match cut:
			Fighter.POWER: words = 'Avânt · ieși din fața armei'
			Fighter.LOW: words = 'Lovește jos'
			Fighter.HIGH,Fighter.COMMITTED: words = 'Ridică arma'
			_: words = 'Trage arma înapoi'
	elif rig.state == 'guard':
		words = 'Ține garda'
	elif rig.state == 'parried' or rig.cut_recovering():
		words = 'Își revine'
	elif pressure and pressure.active:
		words = 'Deschide jgheaburile'
	elif pressure and pressure.vent > 0.:
		words = 'Se golește de apă'
	foe.tell.text = ('◆  ' if foe == focus else '') + words

func _turn_to(unit: Combatant, at: Vector3, limit: float) -> void:
	if not unit.rig.state in ['ready','guard']: return
	var towards := at-unit.position
	if towards.length_squared() < .001: return
	var yaw := atan2(-towards.z,towards.x)+(PI if unit.rig.beast else 0.)
	unit.rotation.y = rotate_toward(unit.rotation.y,yaw,limit)

func _advance(unit: Combatant, movement: Vector3, action: int, guard: bool, dt: float) -> void:
	var rig := unit.rig
	var start := unit.position
	rig.update(dt,minf(1.,movement.length()),action,guard)
	rig.position.x = 0.
	var direction := movement.normalized()
	var speed := absf(rig.speed)
	if unit == hero and rig.state == 'step': direction = step
	if rig.state == 'swing' and rig.attack == Fighter.POWER:
		direction = unit.basis.x
		speed = rig.speed
	var delta := direction*speed*dt
	for axis in [Vector3.AXIS_X,Vector3.AXIS_Z]:
		var there := unit.position
		there[axis] += delta[axis]
		if absf(there.x) <= Stage.HALF.x and absf(there.z) <= Stage.HALF.y and not _crowds(unit,there):
			unit.position = there
	var forward := unit.basis.x*rig.facing
	rig.previous_x = -(unit.position-start).dot(forward)*rig.facing
	rig.pose(dt)

func _crowds(unit: Combatant, at: Vector3) -> bool:
	for other in [hero]+foes:
		if other == unit or other.rig.hp <= 0: continue
		var distance := at.distance_squared_to(other.position)
		if distance < SPACE*SPACE and distance < unit.position.distance_squared_to(other.position):
			return true
	return false

func simulate(dt: float, movement: Vector3, action := 0, guard := false, hold := false) -> void:
	if state != 'play' or dt <= 0.: return
	notice_time = maxf(0.,notice_time-dt)
	gift_left = maxf(0.,gift_left-dt)
	gift_rest = maxf(0.,gift_rest-dt)
	var rig := hero.rig
	if focus.rig.hp <= 0: _cycle_focus()
	_turn_to(hero,focus.position,dt*24.)
	if action == Fighter.STEP:
		step = movement.normalized()
		if step.is_zero_approx(): action = 0
	if action == GIFT:
		if rig.can_act(dt): _gift()
		action = 0
	var wheel := -1
	if key == 'levee' and hold and not guard and action == 0 and movement.is_zero_approx() and rig.state == 'ready':
		wheel = _station_index()
	if working != wheel: work = 0.
	working = wheel
	var hp := rig.hp
	var drawing := rig.state == 'draw' and rig.clock < Fighter.DRAW_TIME
	var bow_clock := rig.clock
	var bow_origin := rig.bow.release_origin() if drawing else Vector3.ZERO
	var arrow_from := 0.0
	var was_live := rig.live()
	_advance(hero,movement,action,guard and action == 0,dt)
	if drawing and rig.state == 'draw' and rig.clock >= Fighter.DRAW_TIME:
		arrow_from = clampf((Fighter.DRAW_TIME-bow_clock)/dt,0.0,1.0)
		_loose(bow_origin.lerp(rig.bow.release_origin(),arrow_from))
	if not was_live and rig.live(): cue.emit('blade')
	if was_live and rig.cut_recovering() and not rig.spent:
		report('Lovitură în gol')
	if action == Fighter.WARD and rig.ward_left <= 0. and rig.mana < rig.ward_cost:
		report('Mană insuficientă')
	if rig.state == 'ready' and Fighter.is_cut(action):
		report('Suflu insuficient')
	_schedule(dt)
	for foe in foes: _tick_foe(foe,dt)
	_melee()
	_fly_arrow(dt,arrow_from)
	if pressure:
		var hit := pressure.tick(dt,hero)
		var collar: Node3D = foes[0].rig.chest.get_node('BronzeCollar')
		collar.rotation.z = move_toward(collar.rotation.z,-.77 if pressure.vent > 0. else 0.,dt*5.2)
		if hit and foes[0].rig.hp > 0: _hit(foes[0],hero,hit,19+3*pressure.strength)
	for foe in foes:
		if foe.rig.hp == 0 and foe.rig.state != 'dead':
			foe.rig.begin('dead')
			foe.tell.hide()
			foe.ring.hide()
			if attacker == foe:
				attacker = null
				beat = .58
	if rig.hp <= 0:
		_end('defeat')
		return
	if foes.all(func(foe: Combatant) -> bool: return foe.rig.hp <= 0):
		_end('arms')
		return
	if working >= 0:
		if rig.hp < hp:
			work = 0.
			report('Ai scăpat mânerul din mână.')
		else:
			work += dt
			if work >= WHEEL_TIME: _secure(working)
		_update_stations()
	if pressure:
		var health := float(foes[0].rig.hp)/foes[0].rig.max_hp
		var next_phase := maxi(secured.count(true)+1,3 if health <= .34 else (2 if health <= .67 else 1))
		if next_phase > phase:
			phase = next_phase
			pressure_next = true
			report('Două jgheaburi răspund.' if phase == 2 else 'Al treilea jgheab vine după primele două.',2.6)
	if pressure or key in ['levee','convoy']: _update_stations()

func _melee() -> void:
	var nearest: Combatant
	var blade := {}
	for foe in foes:
		if foe.rig.hp <= 0: continue
		var hit := Duel.contact(hero.rig,foe.rig)
		if hit and (not nearest or hit.fraction < blade.fraction):
			nearest = foe
			blade = hit
	var counter := Duel.contact(attacker.rig,hero.rig) if attacker and attacker.rig.hp > 0 else {}
	if blade: _hit(hero,nearest,blade)
	if counter: _hit(attacker,hero,counter)

func _gift() -> void:
	var rig := hero.rig
	if gift_rest > 0. or rig.mana < Duel.GIFT_COST:
		report('Darul nu e pregătit' if gift_rest > 0. else 'Mană insuficientă')
		return
	if style == 2 and rig.hp == rig.max_hp:
		report('Viață deplină')
		return
	rig.mana -= Duel.GIFT_COST
	rig.mana_delay = 1.2
	gift_rest = 10.
	gift_left = 4. if style == 0 else 5.
	if style == 1: rig.bow_cooldown = 0.
	if style == 2:
		rig.hp = mini(rig.max_hp,rig.hp+30)
		gift_left = 0.
	report(Duel.GIFTS[style])
	cue.emit('guard')

func _loose(origin: Vector3) -> void:
	arrow.global_transform = Transform3D(hero.global_basis,origin)
	arrow_damage = Duel.ARROW_DAMAGE
	if gift_left > 0.:
		arrow_damage += 19
		gift_left = 0.
	arrow_left = 6.5
	arrow.show()
	cue.emit('blade')

func _fly_arrow(dt: float, from: float) -> void:
	if arrow_left <= 0.0 or from >= 1.0: return
	var length := minf(12.0*dt*(1.0-from),arrow_left)
	var interval := Vector2(from,from+length/(12.0*dt))
	var old := arrow.global_position
	var tip := old+arrow.global_basis.x*length
	var shaft := arrow.global_basis.x*Bow.ARROW_LENGTH
	arrow.global_position = tip
	arrow_left -= length
	var nearest: Combatant
	var contact := {}
	for foe in foes:
		if foe.rig.hp <= 0: continue
		var hit := Duel._sweep([old-shaft,old],[tip-shaft,tip],foe.rig,Duel.ARROW_RADIUS,interval)
		if hit and (not nearest or hit.fraction < contact.fraction):
			nearest = foe
			contact = hit
	if contact:
		_hit(hero,nearest,contact,arrow_damage)
		_clear_arrow()
	elif arrow_left <= 0. or absf(tip.x) > Stage.HALF.x+.25 or absf(tip.z) > Stage.HALF.y+.25:
		_clear_arrow()
		report('Săgeată ratată')

func _clear_arrow() -> void:
	arrow_left = 0.
	if arrow: arrow.hide()

func _hit(source: Combatant, target: Combatant, contact: Dictionary, projectile := 0) -> void:
	var offense := source.rig
	var defense := target.rig
	var damage := projectile
	if projectile == 0:
		offense.spent = true
		damage = offense.cut_damage()
		if source==hero and _countering(target):
			offense.begin('parried')
			cue.emit('guard')
			report('Lamele se leagă. Ferește-te sau parează.')
			return
	var pierces:=projectile==0 and target==hero and _countering(source)
	var plated: bool = target.role == 'mother' and pressure.vent <= 0. and not contact.guard
	if contact.guard:
		var cost := offense.parry_cost() if projectile == 0 else 18.
		defense.spend_stamina(cost*defense.guard_cost_scale)
		defense.block_kick = 1.
		cue.emit('guard')
		if not defense.exhausted:
			if projectile == 0: offense.begin('parried')
			report('Ai parat' if target == hero else 'Ți-a parat lovitura')
			return
	if projectile == 0 and source == hero and style == 0 and gift_left > 0.:
		damage += 16
		gift_left = 0.
	damage = maxi(1,damage-defense.protection)
	if plated: damage = maxi(1,damage-18)
	if contact.guard:
		damage = ceili(damage*.65)
		defense.begin('broken')
		report('Gardă ruptă · −%d' % damage)
	elif defense.ward_left > 0. and not pierces:
		damage = ceili(damage*.20)
		defense.ward_left = 0.
		cue.emit('guard')
		report('Pavăză · −%d' % damage)
	else:
		var shattered:=pierces and defense.ward_left>0.0
		if shattered: defense.ward_left=0.0
		if not plated:
			defense.begin('stun')
			target.intent = 0
		cue.emit('impact')
		if plated: report('Cămașa ține · −%d. Lovește după val.' % damage)
		elif shattered: report('Scut străpuns · −%d' % damage)
		else: report('Ai pierdut %d viață' % damage if target == hero else 'Lovitură · %d' % damage)
	defense.hp = maxi(0,defense.hp-damage)

func _end(outcome: String) -> void:
	result = outcome
	state = 'lost' if outcome == 'defeat' else 'won'
	hero.rig.begin('dead' if state == 'lost' else 'won')
	hero.rig.pose(.16)
	for foe in foes:
		foe.ring.hide()
		foe.tell.hide()
		foe.rig.begin('dead' if foe.rig.hp == 0 else 'ready')
		foe.rig.pose(.16)
	if pressure: pressure.reset()
	_clear_arrow()
	cue.emit('coin' if state == 'won' else 'impact')
	screen.refresh()
