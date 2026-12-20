extends Node3D

const CastHouse = preload("res://atelier/cast_house/layers.gd")
## A court encounter owns its rigs and returns a result to the campaign after confirmation.

signal finished(outcome: String, coins: int)
signal cue(event: String)

const Fighter = preload('res://fighter.gd')
const CombatInput = preload('res://controls/combat_input.gd')
const Duel = preload('res://duel.gd')
const Bow = preload('res://bow.gd')
const Form = preload('res://form.gd')
const Smith = preload('res://smith.gd')
const Outfit = preload('res://outfit.gd')
const Stage = preload('res://regions/court/encounters/stage.gd')
const HUD = preload('res://regions/court/encounters/hud.gd')
const GIFT := 11
const SPACE := 1.12
const WAVE_HALF := .83
const WAVE_HEIGHT := .98
const CASES := {
	'postern': {
		'title':'Cheile de la poarta mică', 'coins':12,
		'intro':'Straja ține poarta pentru casă. Fă un străjer să lovească în gol lângă fiecare cui. În timp ce-și trage arma înapoi, pune cu E cheia în cui, cum le lasă straja când predă paza.',
		'objective':'Fă-i să lase armele sau agață cheile când straja își revine lângă cui.',
		'alternative':'Cheile sunt la locul lor. Straja te lasă să treci sub ochii ei.',
		'foes':['warden', 'runner'], 'marks':['Cheia dinspre zid', 'Cheia dinspre târg'],
	},
	'ledger': {
		'title':'Foaia scoasă din foc', 'coins':16,
		'intro':'Doi străjeri ai lui Stroe au rupt pomelnicul și au pus filele în lăzi, să le dea foc. Ilinca îți ține deschisă ușa dinspre uliță. Ia foile din ambele lăzi și du-le la ușă sau fă-i să lepede armele.',
		'objective':'Adună ambele teancuri și predă-le Ilincăi la ușa din spate.',
		'alternative':'Ilinca ia foile sub șorț. Străjerii lui Stroe se opresc când aud martorii la ușă.',
		'foes':['runner', 'enforcer'], 'marks':['Foile breslelor', 'Foile de la bolniță'],
	},
	'bell': {
		'title':'Straja care nu-și știe numele', 'coins':25,
		'intro':'La Clopotul Morții sunt două zăvoare de alamă. Așază-te dincolo de unul și ferește-te din calea undei când straja ridică arma. Dacă unda le sparge pe amândouă, coboară funia cu E: lumina va cădea pe slovele de pe buză.',
		'objective':'Învinge Straja sau atrage-i unda spre zăvoare, apoi închide lăcașul.',
		'alternative':'Lumina cade pe slove. Straja lasă arma și își citește numele de pe buza clopotului: Iovan.',
		'foes':['bell'], 'marks':['Zăvorul de apus', 'Zăvorul de răsărit'],
	},
}
const ROLES := {
	'warden': {'name':'Străjerul cu zale','hp':58,'pace':2.10,'damage':Vector2i(16,25),'cuts':[Fighter.HIGH,Fighter.LOW,Fighter.COMMITTED]},
	'runner': {'name':'Paznicul cu hanger','hp':44,'pace':2.82,'damage':Vector2i(13,21),'cuts':[Fighter.LOW,Fighter.QUICK,Fighter.HIGH]},
	'enforcer': {'name':'Omul cu bardă','hp':69,'pace':2.14,'damage':Vector2i(18,28),'cuts':[Fighter.COMMITTED,Fighter.HIGH,Fighter.LOW]},
	'bell': {'name':'Straja clopotului','hp':138,'pace':2.37,'damage':Vector2i(19,31),'cuts':[Fighter.HIGH,Fighter.LOW,Fighter.COMMITTED]},
}

class Combatant extends Node3D:
	var rig: Fighter
	var role := ''
	var home := Vector3.ZERO
	var attack_count := 0
	var tell: Label3D
	var ring: MeshInstance3D
	var cut := 0
	var wind := 0.0
	var guard_for := 0.0

var key := ''
var spec := {}
var style := 0
var hero: Combatant
var foes: Array[Combatant] = []
var screen: CanvasLayer
var state := 'ready'
var focus: Combatant
var attacker: Combatant
var turn := 0
var turn_delay := 0.0
var notice := ''
var notice_time := 0.0
var result := ''
var marks: Array[Node3D] = []
var secured: Array[bool] = [false, false]
var handoff: Node3D
var phase := 1
var guardian_wave_next := true
var step := Vector3.ZERO
var gift_left := 0.0
var gift_cooldown := 0.0
var camera: Camera3D
var arrow: Node3D
var arrow_left := 0.0
var arrow_damage := 0
var wave: MeshInstance3D
var lane: MeshInstance3D
var lane_from := Vector3.ZERO
var lane_direction := Vector3.RIGHT
var wave_distance := 0.0
var wave_left := 0.0
var wave_hit := false
var wave_from := 0.0
var wave_cooldown := 0.0
var wave_phase := 1
var controls := CombatInput.new()
var sent := false
var spare_latch_key := false

func configure(kind: String, data: Dictionary) -> void:
	key = kind
	spec = CASES[key]
	style = clampi(int(data.get('style',0)),0,2)
	spare_latch_key=kind=='bell' and data.get('bells',{}).get('events',{}).get('court.measure',-1)==1
	set_meta('equipment', data.duplicate(true))

func _ready() -> void:
	controls.allow_bow = style == 1
	controls.legacy_u_high = true
	controls.allow_gift = true
	controls.buffer_gift = true
	var data: Dictionary = get_meta('equipment', {})
	Stage.build(self, key)
	hero = _actor('', Vector3(.35, 0, 2.92))
	var rig := hero.rig
	rig.walk_speed = [3.25, 3.52, 3.30][style]
	rig.damage = Vector2i(22, 36)
	rig.max_hp = 140
	rig.ward_cost = 35.0
	match style:
		0:
			rig.max_hp += 15
			rig.damage += Vector2i(3, 4)
		1:
			rig.strike_cost.x = 13
			rig.wind_scale = .88
			rig.equip_bow()
			arrow = Bow.make_arrow(self)
			arrow.hide()
		2:
			rig.max_mana = 96
			rig.mana_rate = 7
			rig.ward_cost = 30
			rig.ward_duration = 3
	match int(data.get('talent', -1)):
		0: rig.max_hp += 20
		1: rig.max_stamina += 24
		2: rig.max_mana += 25
	if data.get('weapon', 0):
		rig.damage += Vector2i(5, 7)
	if data.get('armor', 0):
		rig.max_hp += 12
		rig.protection = 3
		rig.guard_cost_scale = .75
	if data.get('charm', 0):
		rig.max_mana += 16
		rig.mana_rate += 2
		rig.ward_cost -= 4
	Smith.apply(rig, data)
	Outfit.dress(rig, data)
	var roles: Array = spec.foes
	for i in roles.size():
		var at := Vector3(0, 0, -.54) if key == 'bell' else Vector3(-1.78 + 3.56*i, 0, -.50 - i*.83)
		foes.append(_actor(roles[i], at))
	for i in 2:
		var at: Vector3 = Stage.POSTS[i] if key == 'bell' else Vector3(-4.3 + i*8.6, 0, -2.63 + i*.98)
		marks.append(Stage.marker(self, at, spec.marks[i], key))
	if key in ['ledger', 'bell']:
		var at := Vector3(0, 0, -3.30) if key == 'bell' else Vector3(0, 0, 3.35)
		handoff = Stage.marker(self, at, 'Lăcașul funiei' if key == 'bell' else 'Ilinca · la ușă', 'postern')
	if key == 'bell':
		lane = Form.box(self, Vector3.ZERO, Vector3.ONE, 'ce733d', true)
		lane.hide()
		wave = Form.box(self, Vector3.ZERO, Vector3(.15, .16, 2*WAVE_HALF), 'fff1a5', true)
		wave.hide()
	camera = Camera3D.new()
	camera.fov = 49
	add_child(camera)
	camera.position = Vector3(0, 8.6, 10.1)
	camera.look_at(Vector3(0, .28, -.24))
	camera.make_current()
	screen = HUD.new()
	add_child(screen)
	screen.build(self)
	restart()
	state = 'ready'
	screen.refresh()

func _actor(role: String, at: Vector3) -> Combatant:
	var unit := Combatant.new()
	unit.role = role
	unit.home = at
	add_child(unit)
	unit.position = at
	unit.rig = Fighter.new()
	unit.add_child(unit.rig)
	unit.rig.build(not role.is_empty())
	if not role.is_empty():
		var rig := unit.rig
		var kind: Dictionary = ROLES[role]
		rig.max_hp = kind.hp
		rig.damage = kind.damage
		rig.walk_speed = kind.pace
		rig.wind_scale = 1.12
		rig.recovery_scale = 1.2
		rig.equip_power({'cut':Fighter.COMMITTED,'timing':Vector3(.54,.18,.55),
			'cost':20,'cooldown':3.0,'damage':kind.damage.y,'guard':30.0,
			'color':'ffc87c','lunge':4.3,'retreat':.60})
		Stage.dress_watch(rig, role)
		if role == "bell": CastHouse.fighter(rig, "iovan", "court_bout")
		unit.tell = Stage.signpost(unit, Vector3.UP*2.15, kind.name, 'fff3d4', 22, true)
		unit.ring = Stage.ring(unit, Vector3.UP*.045, .50, 'e2ae74')
	return unit

func begin() -> void:
	if state != 'ready': return
	state = 'play'
	screen.refresh()

func restart() -> void:
	if sent: return
	state = 'play'
	result = ''
	secured = [false, false]
	phase = 1
	turn = 0
	turn_delay = .75
	guardian_wave_next = true
	wave_cooldown = 0.0
	attacker = null
	step = Vector3.ZERO
	gift_left = 0.0
	gift_cooldown = 0.0
	if arrow: arrow.hide()
	arrow_left = 0.0
	_clear_wave()
	_reset_actor(hero)
	for foe in foes:
		_reset_actor(foe)
		foe.rig.walk_speed = ROLES[foe.role].pace
		foe.tell.text = ROLES[foe.role].name
		foe.tell.show()
		foe.ring.hide()
	focus = foes[0]
	for mark in marks: mark.show()
	if handoff: handoff.hide()
	_clear_input()
	report("", 0.0)
	screen.refresh()

func _reset_actor(unit: Combatant) -> void:
	unit.show()
	unit.position = unit.home
	unit.rotation.y = 0.0
	_turn(unit, (Vector3(0, 0, .8)-unit.position).normalized(), 10.0)
	unit.rig.reset(0.0)
	unit.attack_count = 0
	unit.cut = 0
	unit.wind = 0
	unit.guard_for = 0

func exit() -> void:
	if sent: return
	sent = true
	var outcome := result if result in ['arms','counterplay'] else ('defeat' if state=='lost' else 'retreat')
	state = 'exit'
	finished.emit(outcome,spec.coins if outcome in ['arms','counterplay'] else 0)

func report(line: String, seconds := 1.65) -> void:
	notice = line
	notice_time = seconds

func _physics_process(dt: float) -> void:
	if state in ['won', 'lost']:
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
	simulate(dt,move,action,controls.guarding())
	screen.refresh()

func _clear_input() -> void:
	controls.clear()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT] and state == 'play':
		state = 'pause'
		_clear_input()
		screen.refresh()

func _input(event: InputEvent) -> void:
	controls.sync_pointer(Input.mouse_mode)
	controls.observe_release(event)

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
			interact()
		KEY_TAB:
			if state != 'play': return
			_cycle_focus()
		_: return
	get_viewport().set_input_as_handled()

func _cycle_focus() -> void:
	for offset in range(1, foes.size()+1):
		var candidate := foes[posmod(foes.find(focus)+offset, foes.size())]
		if candidate.rig.hp > 0:
			focus = candidate
			break

func interact() -> bool:
	if state != 'play' or not hero.rig.state in ['ready','guard']: return false
	if handoff and handoff.visible and hero.position.distance_to(handoff.position) < 1.02:
		_complete('counterplay')
		return true
	for i in marks.size():
		if key=='bell' and not (spare_latch_key and i==0): continue
		if secured[i] or hero.position.distance_to(marks[i].position) >= 1.02: continue
		if key == 'postern' and not _key_window(i):
			report('Lasă straja să lovească lângă cui. Pune cheia cât își revine.')
			return false
		_secure(i)
		return true
	return false

func approach_hint() -> String:
	if handoff and handoff.visible and hero.position.distance_squared_to(handoff.position) < 1.02*1.02:
		return 'E · Coboară funia' if key == 'bell' else 'E · Dă-i foile Ilincăi'
	for i in marks.size():
		if key=='bell' and not (spare_latch_key and i==0): continue
		if secured[i] or hero.position.distance_squared_to(marks[i].position) >= 1.02*1.02: continue
		if key=='bell': return 'E · Cheia de schimb a bolniței'
		if key == 'ledger': return 'E · Ia foile'
		return 'E · Agață cheia' if _key_window(i) else 'Ține straja aici până lovește'
	return ''

func _key_window(index: int) -> bool:
	var at := marks[index].position
	for foe in foes:
		if foe.rig.hp <= 0 or foe.position.distance_squared_to(at) > 2.8*2.8: continue
		var rig := foe.rig
		if rig.state in ['parried','broken','stun']: return true
		if rig.cut_recovering(): return true
	return false

func _secure(index: int) -> void:
	secured[index] = true
	marks[index].hide()
	cue.emit('select')
	if secured[0] and secured[1]:
		if handoff:
			handoff.show()
			report('E lângă lăcaș · coboară funia.' if key == 'bell' else 'E la ușă · dă-i foile Ilincăi.', 3)
		else:
			_complete('counterplay')
	else:
		report('Zăvorul a sărit. Mai ține unul.' if key == 'bell' else 'Ai luat una. Urmărește celălalt semn.', 2)

func _complete(outcome: String) -> void:
	result = outcome
	state = 'won'
	hero.rig.begin('won')
	for foe in foes:
		if foe.rig.hp > 0: foe.rig.begin('ready')
		foe.tell.hide()
		foe.ring.hide()
	_clear_wave()
	if arrow: arrow.hide()
	cue.emit('coin')
	screen.refresh()

func _defeat() -> void:
	state = 'lost'
	hero.rig.begin('dead')
	_clear_wave()
	if arrow: arrow.hide()
	screen.refresh()

func simulate(dt: float, movement: Vector3, action := 0, guard := false) -> void:
	if state != 'play' or dt <= 0.0: return
	notice_time = maxf(0.0, notice_time-dt)
	gift_left = maxf(0.0, gift_left-dt)
	gift_cooldown = maxf(0.0, gift_cooldown-dt)
	wave_cooldown = maxf(0.0,wave_cooldown-dt)
	var rig := hero.rig
	if not focus or focus.rig.hp <= 0: _cycle_focus()
	if focus and focus.rig.hp > 0:
		_turn(hero, (focus.position-hero.position).normalized(), dt*17)
	if action == Fighter.STEP:
		if movement.is_zero_approx(): action = 0
		else: step = movement.normalized()
	if action == GIFT:
		_gift()
		action = 0
	var drawing := rig.state == 'draw' and rig.clock < Fighter.DRAW_TIME
	var bow_clock := rig.clock
	var bow_origin := rig.bow.release_origin() if drawing else Vector3.ZERO
	var arrow_from := 0.0
	var was_live := rig.live()
	_advance(hero, movement, action, guard and action == 0, dt)
	if drawing and rig.state == 'draw' and rig.clock >= Fighter.DRAW_TIME:
		arrow_from = clampf((Fighter.DRAW_TIME-bow_clock)/dt,0.0,1.0)
		_loose_arrow(bow_origin.lerp(rig.bow.release_origin(),arrow_from))
	if not was_live and rig.live(): cue.emit('blade')
	if was_live and not rig.live() and not rig.spent and rig.state == 'swing':
		report('Lovitură în gol')
	if action == Fighter.WARD and rig.ward_left <= 0 and rig.mana < rig.ward_cost:
		report('Mană insuficientă')
	if rig.state == 'ready' and Fighter.is_cut(action):
		report('Suflu insuficient')
	wave_from = 0.0
	_schedule(dt)
	for foe in foes:
		_tick_foe(foe, dt)

	var blade := {}
	var counter := {}
	var struck: Combatant
	for foe in foes:
		if foe.rig.hp <= 0: continue
		var hit := Duel.contact(rig, foe.rig)
		if hit and (not struck or hit.fraction < blade.fraction):
			struck = foe
			blade = hit
	if attacker and attacker.rig.hp > 0:
		counter = Duel.contact(attacker.rig, rig)
	if blade: _hit(hero, struck, blade)
	if counter: _hit(attacker, hero, counter)
	_fly_arrow(dt,arrow_from)
	_fly_wave(dt)
	for foe in foes:
		if foe.rig.hp == 0 and foe.rig.state != 'dead':
			foe.rig.begin('dead')
			foe.tell.hide()
			foe.ring.hide()
			report(ROLES[foe.role].name+' a lăsat arma.')
			if attacker == foe:
				attacker = null
				turn_delay = .65
	if rig.hp <= 0:
		_defeat()
		return
	if foes.all(func(foe: Combatant) -> bool: return foe.rig.hp <= 0):
		_complete('arms')
		return
	if key == 'bell' and phase == 1 and (secured[0] or secured[1] or foes[0].rig.hp*2 <= foes[0].rig.max_hp):
		phase = 2
		foes[0].rig.walk_speed = 2.73
		foes[0].guard_for = .88
		report('Straja ridică garda. Unda ei vine mai iute.', 2.8)

func _schedule(dt: float) -> void:
	if attacker:
		if attacker.cut != 0 or attacker.rig.state == 'swing' or wave_left > 0.0: return
		attacker = null
		turn_delay = .58 if phase == 1 else .38
	turn_delay = maxf(0.0,turn_delay-dt)
	if turn_delay > 0.0: return
	for i in foes.size():
		var foe := foes[(turn+i)%foes.size()]
		if foe.rig.hp <= 0 or foe.rig.state != 'ready' or foe.guard_for > 0.0: continue
		var offset := hero.position-foe.position
		var use_wave := key == 'bell' and wave_cooldown <= 0.0 and (guardian_wave_next or offset.length_squared() > 3.4*3.4)
		var reach := 9.0 if use_wave else 1.72
		if offset.length_squared() > reach*reach: continue
		var profile: Dictionary = ROLES[foe.role]
		var cuts: Array = profile.cuts
		_turn(foe, offset.normalized(), TAU)
		foe.attack_count += 1
		if key == 'bell':
			guardian_wave_next = not guardian_wave_next
			if use_wave:
				foe.cut = -1
				foe.wind = .91 if phase == 1 else .72
				_prepare_wave(foe)
			else:
				foe.cut = Fighter.POWER if foe.rig.can_power() else Fighter.HIGH
				foe.wind = .23
		else:
			foe.cut = cuts[(foe.attack_count-1)%cuts.size()]
			if foe.role == 'enforcer' and foe.attack_count%3 == 2 and foe.rig.can_power():
				foe.cut = Fighter.POWER
			foe.wind = .26 if foe.role == 'runner' else .34
		attacker = foe
		turn = (turn+i+1)%foes.size()
		return

func _tick_foe(foe: Combatant, dt: float) -> void:
	var rig := foe.rig
	if rig.hp <= 0:
		rig.clock += dt
		rig.pose(dt)
		return
	var motion := Vector3.ZERO
	var attack := 0
	var guard := false
	var towards := hero.position-foe.position
	var direction := towards.normalized()
	if foe.cut:
		if not rig.state in ['ready','guard']:
			if foe.cut < 0: _clear_wave()
			foe.cut = 0
		else:
			foe.wind -= dt
			if foe.wind <= 0:
				if foe.cut < 0:
					wave_from = clampf(1.0+foe.wind/dt,0.0,1.0)
					_release_wave()
					rig.begin('cast')
				else:
					attack = foe.cut
				foe.cut = 0
	elif attacker != foe:
		_turn(foe, direction, dt*4.8)
		if towards.length() > 1.48:
			motion = direction
		if foes.size() > 1 and is_instance_valid(attacker) and attacker.rig.hp > 0:
			# The waiting guard approaches a forward flank, then holds it.
			var front := (attacker.position-hero.position).normalized()
			var lateral := front.cross(Vector3.UP)
			var side := 1.0 if lateral.dot(foe.position-hero.position) >= 0.0 else -1.0
			var flank := hero.position + (front*.32 + lateral*side).normalized()*2.13
			if key == 'ledger' and secured.count(true) > 0 and foe.role == 'runner':
				flank = flank.lerp(handoff.position,.48)
			flank.x = clampf(flank.x, -Stage.HALF.x, Stage.HALF.x)
			flank.z = clampf(flank.z, -Stage.HALF.y, Stage.HALF.y)
			motion = (flank-foe.position).limit_length(.77)
		if rig.state in ['ready','guard']:
			foe.guard_for = move_toward(foe.guard_for, -.95, dt)
		var incoming := hero.rig.state == 'swing' and hero.rig.clock < hero.rig.timing().x*.57
		var trains_guard := foe.role == 'warden' or (foe.role == 'bell' and phase == 2)
		if trains_guard and incoming and towards.length() < 1.81 and foe.guard_for == -.95 and rig.state == 'ready':
			foe.guard_for = .44
		guard = foe.guard_for > 0.0
		if guard: motion *= .18
	var before := rig.live()
	_advance(foe, motion, attack, guard, dt)
	if not before and rig.live(): cue.emit('blade')
	var winding := foe.cut != 0 or (rig.state == 'swing' and rig.clock < rig.timing().x)
	foe.ring.visible = winding
	var words: String = ROLES[foe.role].name
	if winding:
		var cut := foe.cut if foe.cut != 0 else rig.attack
		match cut:
			-1: words = 'Unda clopotului · ferește banda'
			Fighter.POWER: words = 'Avânt · se aruncă înainte'
			Fighter.LOW: words = 'Tăietură joasă'
			Fighter.HIGH, Fighter.COMMITTED: words = 'Ridică arma'
			_: words = 'Trage arma înapoi'
	elif rig.state == 'guard':
		words = 'Ține garda'
	elif rig.state in ['parried','broken','cast'] or rig.cut_recovering():
		words = 'Își revine'
	foe.tell.text = ('◆  ' if foe == focus else '') + words

func _turn(unit: Combatant, direction: Vector3, amount: float) -> void:
	if not unit.rig.state in ['ready','guard'] or direction.length_squared() < .001: return
	var yaw := atan2(-direction.z,direction.x) + (PI if unit.rig.beast else 0.0)
	unit.rotation.y = rotate_toward(unit.rotation.y,yaw,amount)

func _advance(unit: Combatant, motion: Vector3, action: int, guard: bool, dt: float) -> void:
	var rig := unit.rig
	var start := unit.position
	rig.update(dt,minf(1.0,motion.length()),action,guard)
	rig.position.x = 0.0
	var direction := motion.normalized()
	var speed := absf(rig.speed)
	if unit == hero and rig.state == 'step':
		direction = step
	if rig.state == 'swing' and rig.attack == Fighter.POWER:
		direction = unit.basis.x
		speed = rig.speed
	var delta := direction*speed*dt
	for axis in [Vector3.AXIS_X,Vector3.AXIS_Z]:
		var next := unit.position
		next[axis] += delta[axis]
		if absf(next.x) > Stage.HALF.x or absf(next.z) > Stage.HALF.y: continue
		if _blocked(unit,next): continue
		unit.position = next
	var traveled := unit.position-start
	var forward := unit.basis.x*rig.facing
	rig.previous_x = -traveled.length()*rig.facing*(-1.0 if traveled.dot(forward) < 0 else 1.0)
	rig.pose(dt)

func _blocked(unit: Combatant, next: Vector3) -> bool:
	for other in [hero]+foes:
		if other == unit or other.rig.hp <= 0: continue
		var distance := next.distance_squared_to(other.position)
		if distance < SPACE*SPACE and distance < unit.position.distance_squared_to(other.position):
			return true
	return false

func _gift() -> void:
	var rig := hero.rig
	if gift_cooldown > 0.0 or rig.mana < Duel.GIFT_COST:
		report('Darul nu e pregătit' if gift_cooldown > 0.0 else 'Mană insuficientă')
		return
	if style == 2 and rig.hp == rig.max_hp:
		report('Viață deplină')
		return
	rig.mana -= Duel.GIFT_COST
	rig.mana_delay = 1.0
	gift_cooldown = 10.0
	gift_left = 4.0 if style == 0 else 5.0
	if style == 1: rig.bow_cooldown = 0.0
	if style == 2:
		rig.hp = mini(rig.max_hp, rig.hp+30)
		gift_left = 0
	report(Duel.GIFTS[style])
	cue.emit('guard')

func _loose_arrow(origin: Vector3) -> void:
	arrow.global_transform = Transform3D(hero.global_basis,origin)
	arrow_damage = Duel.ARROW_DAMAGE
	if gift_left > 0.0:
		arrow_damage += 19
		gift_left = 0
	arrow_left = 6.7
	arrow.show()
	cue.emit('blade')

func _fly_arrow(dt: float, from: float) -> void:
	if arrow_left <= 0.0 or from >= 1.0: return
	var length := minf(12.0*dt*(1.0-from),arrow_left)
	var interval := Vector2(from,from+length/(12.0*dt))
	var previous := arrow.global_position
	var tip := previous + arrow.global_basis.x*length
	var shaft := arrow.global_basis.x*Bow.ARROW_LENGTH
	arrow.global_position = tip
	arrow_left -= length
	var best: Combatant
	var contact := {}
	for foe in foes:
		if foe.rig.hp <= 0: continue
		var hit := Duel._sweep([previous-shaft,previous],[tip-shaft,tip],foe.rig,Duel.ARROW_RADIUS,interval)
		if hit and (not best or hit.fraction < contact.fraction):
			best = foe
			contact = hit
	if contact:
		_hit(hero,best,contact,arrow_damage)
		arrow_left = 0
	if absf(tip.x) > Stage.HALF.x+.4 or absf(tip.z) > Stage.HALF.y+.4: arrow_left = 0
	if arrow_left <= 0:
		arrow.hide()
		if not contact: report('Săgeată ratată')

func _prepare_wave(foe: Combatant) -> void:
	lane_from = foe.position
	lane_direction = -foe.basis.x
	# Clip the telegraph and the later pulse to the same arena boundary.
	wave_distance = INF
	for axis in [Vector3.AXIS_X, Vector3.AXIS_Z]:
		var limit := Stage.HALF.x if axis == Vector3.AXIS_X else Stage.HALF.y
		var component := lane_direction[axis]
		if absf(component) > .001:
			wave_distance = minf(wave_distance, (signf(component)*limit-lane_from[axis])/component)
	lane.position = lane_from+lane_direction*wave_distance*.5+Vector3.UP*.023
	lane.rotation.y = atan2(-lane_direction.z,lane_direction.x)
	lane.scale = Vector3(maxf(.02,wave_distance),.024,2*WAVE_HALF)
	lane.show()

func _release_wave() -> void:
	wave.position = lane_from+Vector3.UP*WAVE_HEIGHT
	wave.rotation.y = lane.rotation.y
	wave_left = wave_distance
	wave_hit = false
	wave_phase = phase
	wave_cooldown = 3.3 if phase == 1 else 2.8
	wave.show()
	cue.emit('blade')

func _fly_wave(dt: float) -> void:
	if wave_left <= 0.0 or wave_from >= 1.0: return
	var speed := 6.2 if wave_phase == 1 else 8.1
	var distance := minf(speed*dt*(1.0-wave_from),wave_left)
	var old := wave.position
	var next := old+lane_direction*distance
	wave.position = next
	wave_left -= distance
	var side := lane_direction.cross(Vector3.UP)*WAVE_HALF
	if not wave_hit:
		var hit := Duel._sweep([old-side,old+side],[next-side,next+side],hero.rig,.085,Vector2(wave_from,wave_from+distance/(speed*dt)))
		if hit:
			wave_hit = true
			_hit(foes[0],hero,hit,26 if wave_phase == 1 else 32)
	for i in marks.size():
		if secured[i]: continue
		var peg := marks[i].position+Vector3.UP*WAVE_HEIGHT
		var middle := Geometry3D.get_closest_point_to_segment(peg,old,next)
		if absf((peg-middle).dot(lane_direction)) < .16 and peg.distance_to(middle) <= WAVE_HALF+.14:
			_secure(i)
	if wave_left <= 0.0: _clear_wave()

func _clear_wave() -> void:
	if lane: lane.hide()
	if wave: wave.hide()
	wave_left = 0.0

func _hit(source: Combatant, target: Combatant, contact: Dictionary, projectile_damage := 0) -> void:
	var attacking := source.rig
	var defending := target.rig
	var melee := projectile_damage == 0
	if melee: attacking.spent = true
	var damage := attacking.cut_damage() if melee else projectile_damage
	if contact.guard:
		var cost := attacking.parry_cost() if melee else 17.0
		defending.spend_stamina(cost*defending.guard_cost_scale)
		defending.block_kick = 1.0
		cue.emit('guard')
		if not defending.exhausted:
			if melee: attacking.begin('parried')
			report('Parat' if target == hero else 'Straja ți-a parat lovitura')
			return
	if melee and source == hero and style == 0 and gift_left > 0.0:
		damage += 16
		gift_left = 0.0
	damage = maxi(1,damage-defending.protection)
	if contact.guard:
		damage = ceili(damage*.65)
		defending.begin('broken')
		report('Gardă ruptă · −%d' % damage)
	elif defending.ward_left > 0.0:
		defending.ward_left = 0.0
		damage = ceili(damage*.20)
		report('Pavăză · −%d' % damage)
		cue.emit('guard')
	else:
		defending.begin('stun')
		report('Ai pierdut %d viață' % damage if target == hero else 'Lovitură · %d' % damage)
		cue.emit('impact')
	defending.hp = maxi(0, defending.hp-damage)
