extends Node3D
## Optional forest hunts. The valley owns the camera, save and HUD.

signal cleared(id: int)
signal retreated
signal cue(event: String)

const Fighter = preload('res://fighter.gd')
const Duel = preload('res://duel.gd')
const Bestiary = preload('res://enemies.gd')
const Form = preload('res://form.gd')
const Forest = preload('res://forest.gd')
const Journey = preload('res://journey.gd')
const Smith = preload('res://smith.gd')
const CombatInput = preload('res://controls/combat_input.gd')

const QUARRIES := [
	{'site':'ruin','title':'Moroi de lut','model':1,'hp':66,'pace':1.94,'wait':.65,'turn':2.4,'hint':'Ridică tăișul','tone':'f4b474'},
	{'site':'roots','title':'Pricolici','model':3,'hp':78,'pace':2.95,'wait':.39,'turn':3.7,'hint':'Se ghemuiește să sară','tone':'ff8d71'},
	{'site':'altar','title':'Vârcolac','model':5,'hp':106,'pace':2.27,'wait':.46,'turn':2.8,'hint':'Se lasă pe piciorul din spate','tone':'db9cff'},
]
const STAT_FIELDS := [
	'max_hp','max_stamina','max_mana','hp','stamina','mana','walk_speed',
	'damage','strike_cost','protection','wind_scale','wind_raise','recovery_scale',
	'guard_cost_scale','stamina_rate','mana_rate','ward_cost','ward_duration',
	'attacks_enabled','stamina_delay','mana_delay','exhausted','ward_left',
]
const AGGRO := 4.8
const LEASH := 7.0
const SPACE := .77
const MISS := 'Lovitură în gol'
const CUTS := [
	[Fighter.HIGH,Fighter.COMMITTED,Fighter.QUICK],
	[Fighter.LOW,Fighter.QUICK,Fighter.HIGH],
	[Fighter.COMMITTED,Fighter.LOW,Fighter.HIGH],
]
class Quarry extends Node3D:
	var id := 0
	var rig := Fighter.new()
	var home := Vector3.ZERO
	var engaged := false
	var returning := false
	var age := 0.0
	var timer := 0.0
	var pattern := 0
	var prompt: Label3D
	var fallen := 0.0
	var title: String:
		get: return QUARRIES[id].title
	var hp: int:
		get: return rig.hp
	var max_hp: int:
		get: return rig.max_hp
	var hint: String:
		get:
			if not engaged: return ''
			if warning.visible: return _tell()
			if rig.state == 'parried': return 'Dezechilibrat'
			if rig.cut_recovering():
				return 'Își revine'
			return ''

	func _tell() -> String:
		match rig.attack:
			Fighter.POWER: return QUARRIES[id].hint
			Fighter.HIGH, Fighter.COMMITTED: return 'Ridică tăișul'
			Fighter.LOW: return 'Lovește jos'
			_: return 'Își trage arma înapoi'
	var warning: MeshInstance3D

var world: Node3D
var held: Fighter
var drawn := false
var focused := false
var paused := false
var threat_name := ''
var notice := ''
var foes: Array[Quarry] = []

var _cleared := {}
var _reserved := Vector3.ONE
var _stats := {}
var _sword_parent: Node3D
var _sword_pose := Transform3D.IDENTITY
var _parts := {}
var _body_pose := Transform3D.IDENTITY
var _safe := Vector3.ZERO
var _step := Vector3.ZERO
var controls := CombatInput.new()
var _notice_time := 0.0
var _mouse_guard: bool:
	get: return controls.mouse_guard
var _sheathed_at := -1

func build(valley: Node3D) -> void:
	world = valley
	controls.legacy_u_high = true
	held = valley.hero.body
	for i in QUARRIES.size():
		var entry: Dictionary = QUARRIES[i]
		var foe := Quarry.new()
		foe.id = i
		add_child(foe)
		foe.position = _home(Journey.SITES[entry.site],i)
		foe.home = foe.position
		foe.rotation.y = i*1.6
		foe.add_child(foe.rig)
		foe.rig.build(true)
		Bestiary.dress(foe.rig,entry.model,null)
		if i != 0:
			_wolf_face(foe.rig,i)
			foe.rig.equip_power({'cut':Fighter.LOW if i == 1 else Fighter.COMMITTED,
				'timing':Vector3(.53,.19,.72) if i == 1 else Vector3(.66,.22,.59),
				'cost':25.0,'cooldown':4.5,'damage':24 if i == 1 else 32,'guard':27.0,
				'color':entry.tone,'lunge':4.2 if i == 1 else 3.2,'retreat':0.0 if i == 1 else 2.4})
		foe.rig.max_hp = entry.hp
		foe.rig.max_stamina = 100.0
		foe.rig.damage = [Vector2i(16,26),Vector2i(18,30),Vector2i(21,36)][i]
		foe.rig.walk_speed = entry.pace
		foe.rig.wind_scale = [1.32,1.08,1.22][i]
		foe.rig.reset(0.0)
		foe.prompt = Label3D.new()
		foe.prompt.position.y = 2.12
		foe.prompt.font_size = 34
		foe.prompt.outline_size = 9
		foe.prompt.pixel_size = .004
		foe.prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		foe.add_child(foe.prompt)
		var ring := TorusMesh.new()
		ring.inner_radius = .55
		ring.outer_radius = .62
		ring.rings = 24
		ring.ring_segments = 5
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.albedo_color = Color(entry.tone)
		foe.warning = MeshInstance3D.new()
		foe.warning.mesh = ring
		foe.warning.material_override = glow
		foe.warning.position.y = .17
		foe.warning.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		foe.add_child(foe.warning)
		foe.warning.hide()
		foe.hide()
		foes.append(foe)

static func _wolf_face(rig: Fighter, id: int) -> void:
	var head := rig.head.get_node('BestiaryOutfit') as Node3D
	head.free()
	var hide_color := '543e37' if id == 1 else '414052'
	if id == 2:
		Form.round_part(rig.chest,Vector3(-.092,.394,0),Vector3(.34,.29,.58),'414052')
		for side in [-1,1]:
			var z: float = side*.205
			Form.taper(rig.chest,Vector3(-.052,.426,z),Vector3(-.26,.205,z*1.14),.12,.024,'514d66')
			Form.taper(rig.head,Vector3(-.065,.104,z*.61),Vector3(-.26,-.070,z*.81),.113,.019,'514d66')
	var nose := '211c27'
	Form.round_part(rig.head,Vector3(.018,.074,0),Vector3(.42,.43,.34),hide_color)
	Form.round_part(rig.head,Vector3(.187,.018,0),Vector3(.37,.151,.22),hide_color)
	Form.round_part(rig.head,Vector3(.348,.041,0),Vector3(.078,.08,.13),nose)
	for side in [-1,1]:
		var z: float = side*.11
		Form.taper(rig.head,Vector3(-.09,.195,z),Vector3(-.15,.347,z*1.59),.095,.008,hide_color)
		Form.round_part(rig.head,Vector3(.123,.119,z*1.22),Vector3(.071,.037,.039),'ffb268' if id == 1 else 'dfc1ff')
		Form.taper(rig.head,Vector3(.241,-.037,z*.67),Vector3(.227,-.095,z*.6),.027,.007,'f3dcc3')

func _home(center: Vector3, id: int) -> Vector3:
	var best := _surface(center)
	var best_score := -INF
	for radius in [5.8,6.6,4.7,3.8]:
		for i in 16:
			var p: Vector3 = center+Vector3.RIGHT.rotated(Vector3.UP,TAU*i/16.0+id*1.8)*radius
			if not _walkable(p) or not _off_trail(p):
				continue
			p = _surface(p)
			if not _clear_view(p+Vector3.UP*.85) or not _clear_view(p+Vector3.UP*1.65):
				continue
			var score := 0.0
			for angle in 8:
				var dir := Vector3.RIGHT.rotated(Vector3.UP,TAU*angle/8.0)
				var edge := _surface(p+dir*2.25)
				if _walkable(edge) and _clear_view(edge+Vector3.UP*1.25):
					score += 1.0-minf(.8,absf(edge.y-p.y))
				if _clear_view(_surface(p+dir)+Vector3.UP*1.5):
					score += .65
			if score > best_score:
				best_score = score
				best = p
	return best

func set_cleared(ids: Array) -> void:
	for id in ids:
		if int(id) in [0,1,2]:
			_cleared[int(id)] = true
	for foe in foes:
		if _cleared.has(foe.id):
			foe.engaged = false
			foe.returning = false
			foe.hide()

func reset_run(ids: Array) -> void:
	set_drawn(false,{},true)
	_cleared.clear()
	_reserved = Vector3.ONE
	_sheathed_at = -1
	paused = false
	for foe in foes:
		_reset_foe(foe)
	set_cleared(ids)

func target() -> Quarry:
	return _nearest(11.0)

func set_paused(on: bool) -> void:
	if paused != on:
		paused = on
		clear_combat_input()

func set_drawn(on: bool, data: Dictionary = {}, force := false) -> bool:
	if not is_instance_valid(held) or drawn == on:
		return drawn
	if on and (paused or not _available()):
		return drawn
	if not on and not force and _in_combat():
		_report('Îndepărtează-te de fiară înainte să bagi arma în teacă.')
		return drawn
	clear_combat_input()
	drawn = on
	if on:
		_draw(data)
	else:
		_sheathe()
	return drawn

func _draw(data: Dictionary) -> void:
	for field in STAT_FIELDS:
		_stats[field] = held.get(field)
	_body_pose = held.transform
	_sword_parent = held.sword.get_parent()
	_sword_pose = held.sword.transform
	for item in held.sword.get_children():
		if item is MeshInstance3D or item.name=='Carried':
			_parts[item] = item.visible
			item.visible = item.name == 'Sword'
	held.sword.reparent(held,false)
	held.sword.transform = Transform3D.IDENTITY
	var style := clampi(int(data.get('style',0)),0,2)
	var talent := int(data.get('talent',-1))
	held.max_hp = 140 + (12 if style == 0 else 0) + (20 if talent == 0 else 0)
	held.max_stamina = 138.0 + (13.0 if style == 1 else 0.0) + (24.0 if talent == 1 else 0.0)
	held.max_mana = 65.0 + (20.0 if style == 2 else 0.0) + (25.0 if talent == 2 else 0.0)
	held.walk_speed = 3.13
	held.damage = Vector2i(23,36) + Vector2i.ONE*int(data.get('weapon',0))*3
	held.strike_cost = Vector2(17,31)
	held.protection = int(data.get('armor',0))*4
	held.wind_scale = .94 if style == 1 else 1.0
	held.wind_raise = 1.0
	held.recovery_scale = 1.0
	held.guard_cost_scale = .87 if style == 0 else 1.0
	held.stamina_rate = 29.0
	held.mana_rate = 5.0
	held.ward_cost = (29.0 if style == 2 else 36.0)-4.0*int(data.get('charm',0))
	held.ward_duration = 2.55
	held.attacks_enabled = true
	Smith.apply(held,data)
	held.reset(_body_pose.origin.x)
	if _sheathed_at >= 0:
		var rest := (Time.get_ticks_msec()-_sheathed_at)*.001
		_reserved.y = minf(1.0,_reserved.y+rest*.16)
		_reserved.z = minf(1.0,_reserved.z+rest*.06)
	held.hp = maxi(1,roundi(_reserved.x*held.max_hp))
	held.stamina = _reserved.y*held.max_stamina
	held.mana = _reserved.z*held.max_mana
	held.exhausted = held.stamina < Fighter.EXHAUSTED_UNTIL
	_safe = _safe_position()
	for foe in foes:
		if not _cleared.has(foe.id):
			foe.show()
			foe.rig.pose(0.0)
			foe.rig.remember()
	_report('Armă scoasă')

func _sheathe() -> void:
	focused=false
	_reserved = Vector3(float(held.hp)/held.max_hp,held.stamina/held.max_stamina,held.mana/held.max_mana)
	_sheathed_at = Time.get_ticks_msec()
	held.reset(_body_pose.origin.x)
	held.transform = _body_pose
	for field in _stats:
		held.set(field,_stats[field])
	held.sword.reparent(_sword_parent,false)
	held.sword.transform = _sword_pose
	for part in _parts:
		if is_instance_valid(part):
			part.visible = _parts[part]
	_parts.clear()
	_stats.clear()
	world.hero.walk(Vector3.ZERO,0.0)
	for foe in foes:
		foe.hide()
		foe.warning.hide()
	threat_name = ''
	notice = ''

func _available() -> bool:
	return is_instance_valid(world) and world.active and not world.portrait and not world.room and not world.conversation.actor

func clear_combat_input() -> void:
	controls.clear()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT,
		NOTIFICATION_PAUSED, NOTIFICATION_DISABLED, NOTIFICATION_EXIT_TREE]:
		clear_combat_input()

func _input(event: InputEvent) -> void:
	controls.sync_pointer(Input.mouse_mode)
	controls.observe_release(event)
	if event is InputEventKey and event.keycode == KEY_ALT and not event.echo:
		clear_combat_input()

func handle_combat_event(event: InputEvent, allow_mouse := true) -> bool:
	if not drawn or paused or not _available():
		return false
	controls.sync_pointer(Input.mouse_mode)
	return controls.handle_event(event, allow_mouse)

func _unhandled_key_input(event: InputEvent) -> void:
	if handle_combat_event(event):
		get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or not drawn or paused or not _available():
		return
	# Campaign owns mouse routing so the click that requests capture is never a cut.
	var host := world.get_parent()
	if host and host.has_method('_direct'): return
	if handle_combat_event(event):
		get_viewport().set_input_as_handled()

func tick(dt: float) -> void:
	if not drawn or paused or not _available():
		clear_combat_input()
		return
	controls.sync_pointer(Input.mouse_mode)
	var axes := controls.movement()
	var yaw: float = world.yaw
	var foe := target() if focused else null
	if foe:
		var away: Vector3 = world.hero.global_position - foe.global_position
		yaw = atan2(away.x, away.z)
	var action := controls.consume(dt, held.can_act(dt))
	var command := CombatInput.fighter_command(action)
	if command == Fighter.STEP:
		axes = controls.step_direction
	var direction := Vector3(axes.x, 0, axes.y).rotated(Vector3.UP, yaw)
	if command == Fighter.STEP and direction.is_zero_approx():
		var threat := _nearest()
		if threat:
			direction = _flat(world.hero.global_position - threat.global_position).normalized()
		if direction.is_zero_approx():
			direction = -world.hero.global_basis.x * held.facing
	simulate(dt, direction, command, controls.guarding())

func simulate(dt: float, movement: Vector3, command := 0, guard := false) -> void:
	if not drawn or paused or not _available() or dt <= 0.0:
		return
	var grips := {held: held.sword.global_position}
	var target := _nearest()
	if target and (command or guard or target.engaged):
		_aim(world.hero,_flat(target.global_position-world.hero.global_position),1.0,dt,13.0,held)
	elif movement.length_squared() > .001:
		_aim(world.hero,movement,1.0,dt,13.0,held)
	if command == Fighter.STEP and movement.length_squared() > .001 and held.can_act(dt):
		_step = movement.normalized()
	var guard_only := guard and command == 0
	var was_live := held.live()
	var was_recovering := held.cut_recovering()
	_notice_time = maxf(0.0,_notice_time-dt)
	if _notice_time == 0.0:
		notice = ''
	threat_name = ''
	var active: Array[Quarry] = []
	for foe in foes:
		if not foe.visible:
			continue
		if _cleared.has(foe.id):
			foe.rig.clock += dt
			foe.rig.pose(dt)
			foe.fallen -= dt
			if foe.fallen <= 0.0:
				foe.hide()
			continue
		var near := _distance(foe.global_position,world.hero.global_position)
		if near > 14.0 and not foe.engaged and not foe.returning:
			continue
		active.append(foe)
		grips[foe.rig] = foe.rig.sword.global_position
		_update_foe(foe,near,dt)
		if foe.engaged and (not target or foe == target):
			threat_name = QUARRIES[foe.id].title
	var hero_moving := _advance(held,world.hero,movement,command,guard_only,dt,target)
	held.pose(dt)
	for foe in active:
		foe.rig.pose(dt)
	if held.state == 'ready' and Fighter.is_cut(command):
		_report('Suflu insuficient')
	if command == Fighter.WARD:
		if held.state == 'cast':
			_report('Pavăză de lumină')
		elif held.ward_left <= 0.0 and held.mana < held.ward_cost:
			_report('Mană insuficientă')
	if not was_live and held.steel_interval.x >= 0.0:
		cue.emit('blade')
	_melee(active,grips)
	if not was_recovering and held.cut_recovering() and not held.spent:
		_report(MISS)
	for foe in active:
		if foe.hp == 0:
			_complete(foe)
	if held.hp == 0:
		_retreat()
		return
	if not _in_combat() and (not target or _distance(target.global_position,world.hero.global_position) > AGGRO+.5) and hero_moving:
		_safe = world.hero.global_position

func _melee(active: Array[Quarry], grips: Dictionary) -> void:
	var struck: Quarry
	var blade := {}
	var covered: Array[Fighter] = []
	var contacts: Array[Dictionary] = []
	for foe in active:
		if not foe.engaged: continue
		var hit := Duel.contact(held,foe.rig)
		if hit:
			if not _clear_contact(held,hit,grips[held]):
				if not covered.has(held): covered.append(held)
			elif not struck or hit.fraction < blade.fraction or (hit.fraction == blade.fraction and foe.id < struck.id):
				struck = foe
				blade = hit
		var counter := Duel.contact(foe.rig,held)
		if counter:
			if _clear_contact(foe.rig,counter,grips[foe.rig]):
				contacts.append({'from':foe.rig,'to':held,'hit':counter,'id':foe.id})
			else:
				covered.append(foe.rig)
	if blade:
		contacts.append({'from':held,'to':struck.rig,'hit':blade,'id':-1})
		covered.erase(held)
	for attacker in covered:
		attacker.spent = true
		if attacker == held: _report('Fierul s-a oprit în obstacol.')
	contacts.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
		return a.id < b.id if a.hit.fraction == b.hit.fraction else a.hit.fraction < b.hit.fraction)
	for contact in contacts:
		_hit(contact.from,contact.to,contact.hit)

func _aim(actor: Node3D, direction: Vector3, facing: float, dt: float, speed: float, rig: Fighter) -> void:
	if direction.length_squared() < .0001 or not rig.state in ['ready','guard']:
		return
	var yaw := atan2(-direction.z,direction.x)+(PI if facing < 0.0 else 0.0)
	actor.global_rotation.y = rotate_toward(actor.global_rotation.y,yaw,speed*dt)

func _advance(rig: Fighter, actor: Node3D, movement: Vector3, command: int, guard: bool, dt: float, other: Node3D) -> bool:
	var start := actor.global_position
	var local := rig.position
	rig.update(dt,minf(1.0,movement.length()),command,guard)
	rig.position = local
	var heading := movement.normalized()
	if rig == held and rig.state == 'step':
		heading = _step
	if rig.attack == Fighter.POWER and rig.state == 'swing':
		heading = actor.global_basis.x
	var delta := heading*(rig.speed if rig.state == 'swing' and rig.attack == Fighter.POWER else absf(rig.speed))*dt
	for axis in [Vector3.AXIS_X,Vector3.AXIS_Z]:
		var next := actor.global_position
		next[axis] += delta[axis]
		if is_zero_approx(delta[axis]) or not _walkable(next):
			continue
		if other:
			var close := _distance(next,other.global_position)
			if close < SPACE and close < _distance(start,other.global_position):
				continue
		actor.global_position = _surface(next)
	var traveled := _flat(actor.global_position-start)
	var sign_step := -1.0 if traveled.dot(actor.global_basis.x*rig.facing) < -.001 else 1.0
	rig.previous_x = local.x-traveled.length()*sign_step*rig.facing
	return not traveled.is_zero_approx()

func _update_foe(foe: Quarry, near: float, dt: float) -> void:
	var entry: Dictionary = QUARRIES[foe.id]
	var rig := foe.rig
	var hero_position: Vector3 = world.hero.global_position
	var towards := _flat(hero_position-foe.global_position)
	var from_home := _distance(hero_position,foe.home)
	foe.age += dt
	foe.timer = maxf(0.0,foe.timer-dt)
	if foe.engaged and (from_home > LEASH or near > AGGRO+1.4):
		foe.engaged = false
		foe.returning = true
	if not foe.engaged and not foe.returning and near < AGGRO and from_home < LEASH-.6:
		foe.engaged = true
		foe.timer = .40
	var motion := Vector3.ZERO
	var command := 0
	if foe.engaged:
		_aim(foe,towards,-1.0,dt,entry.turn,rig)
		var dir := towards.normalized()
		var cuts: Array = CUTS[foe.id]
		var cut: int = cuts[foe.pattern % cuts.size()]
		var reach := Duel.cut_distance(rig,cut)-.14
		if near > minf(1.47,reach-.12):
			motion = dir
		elif near < 1.06 or (foe.id == 2 and foe.timer > .16):
			motion = -dir*.55
		elif foe.id == 1 and foe.timer > .08 and foe.timer <= .22:
			motion = dir.cross(Vector3.UP)*(.68 if foe.pattern % 2 == 0 else -.68)
		var facing := (foe.global_basis.x*-1.0).dot(dir)
		if near < 2.16 and facing > .91 and foe.timer == 0.0 and rig.can_act(dt) and foe.id != 0 and foe.pattern % 3 == 0 and rig.can_power():
			command = Fighter.POWER
			foe.pattern += 1
			foe.timer = 1.64 + entry.wait
		elif near < reach and facing > .91 and foe.timer == 0.0 and rig.can_act(dt) and not rig.exhausted and rig.stamina >= rig.cut_cost(cut):
			command = cut
			foe.pattern += 1
			foe.timer = entry.wait + .68 + .11*(foe.pattern%3)
	else:
		var point := foe.home
		if not foe.returning:
			point += Vector3.RIGHT.rotated(Vector3.UP,foe.age*.58+foe.id)*.88
			if not _off_trail(point):
				point = foe.home
		var offset := _flat(point-foe.global_position)
		motion = offset.limit_length(.50)
		_aim(foe,offset,-1.0,dt,3.0,rig)
		if foe.returning and offset.length() < .35:
			foe.returning = false
	var was_live := rig.live()
	var moved := _advance(rig,foe,motion,command,false,dt,world.hero)
	if foe.id == 1 and command != 0 and rig.state == 'swing':
		var timing := rig.timing()
		foe.timer = maxf(foe.timer,timing.x+timing.y+timing.z+.46)
	if not was_live and rig.steel_interval.x >= 0.0:
		cue.emit('blade')
	if foe.returning and not moved and rig.state == 'ready':
		foe.returning = false
	var winding := foe.engaged and rig.state == 'swing' and rig.clock < rig.timing().x
	foe.warning.visible = winding
	foe.prompt.visible = foe.engaged
	if winding:
		foe.warning.scale = Vector3.ONE*lerpf(.87,1.15,rig.clock/rig.timing().x)
	var hint := foe.hint
	foe.prompt.text = hint if not hint.is_empty() else foe.title

func _hit(attacker: Fighter, defender: Fighter, contact: Dictionary) -> void:
	var damage := maxi(1,attacker.cut_damage()-defender.protection)
	attacker.spent = true
	if contact.guard:
		defender.spend_stamina(attacker.parry_cost()*defender.guard_cost_scale)
		defender.block_kick = 1.0
		if not defender.exhausted:
			attacker.begin('parried')
			_report('Parat')
			cue.emit('guard')
			return
		damage = ceili(damage*.65)
		defender.begin('broken')
		_report('Gardă ruptă · −%d viață' % damage)
	elif defender.ward_left > 0.0:
		defender.ward_left = 0.0
		damage = ceili(damage*.20)
		_report('Pavăză · −%d viață' % damage)
		cue.emit('guard')
	else:
		defender.begin('stun')
		_report('−%d viață' % damage if defender == held else 'Lovitură · %d' % damage)
		cue.emit('impact')
	defender.hp = maxi(0,defender.hp-damage)

func _ground_hit(attacker: Fighter, defender: Fighter, contact: Dictionary) -> void:
	if _clear_strike(attacker,contact.at):
		_hit(attacker,defender,contact)
		return
	attacker.spent = true
	if attacker == held: _report('Fierul s-a oprit în obstacol.')

func _complete(foe: Quarry) -> void:
	_cleared[foe.id] = true
	foe.engaged = false
	foe.returning = false
	foe.rig.begin('dead')
	foe.warning.hide()
	foe.prompt.hide()
	foe.fallen = .88
	threat_name = ''
	_report('%s doborât' % QUARRIES[foe.id].title)
	cleared.emit(foe.id)

func _retreat() -> void:
	set_drawn(false,{},true)
	for foe in foes:
		if not _cleared.has(foe.id):
			_reset_foe(foe)
	_reserved = Vector3.ONE
	world.hero.global_position = _safe
	world.hero.walk(Vector3.ZERO,0.0)
	_report('Te-ai retras la adăpost.')
	retreated.emit()

func _reset_foe(foe: Quarry) -> void:
	foe.position = foe.home
	foe.rig.reset(0.0)
	foe.engaged = false
	foe.returning = false
	foe.timer = 0.0
	foe.age = 0.0
	foe.pattern = 0
	foe.fallen = 0.0
	foe.warning.hide()
	foe.prompt.hide()
	foe.hide()

func _safe_position() -> Vector3:
	var p: Vector3 = world.hero.global_position
	for foe in foes:
		if _cleared.has(foe.id) or _distance(foe.home,p) > AGGRO+.5:
			continue
		var site: Vector3 = Journey.SITES[QUARRIES[foe.id].site]
		var direction := _flat(site-foe.home).normalized()
		for angle in [0.0,.38,-.38,.79,-.79,1.57,-1.57,PI]:
			var point := foe.home+direction.rotated(Vector3.UP,angle)*7.5
			if _walkable(point):
				return _surface(point)
	return p

func _report(line: String) -> void:
	notice = line
	_notice_time = 1.4

func _in_combat() -> bool:
	for foe in foes:
		if foe.engaged or (foe.returning and _distance(foe.global_position,world.hero.global_position) < AGGRO):
			return true
	return false

func _nearest(radius := AGGRO+.75) -> Quarry:
	var target: Quarry
	var nearest := radius
	for foe in foes:
		if not foe.visible or _cleared.has(foe.id):
			continue
		var distance := _distance(foe.global_position,world.hero.global_position)
		if distance < nearest:
			nearest = distance
			target = foe
	return target

func _walkable(p: Vector3) -> bool:
	return world.can_walk(world.to_local(p))

func _clear_view(p: Vector3) -> bool:
	return world.ground.clear_view(world.to_local(p))

func _clear_strike(from: Fighter, at: Vector3) -> bool:
	return _clear_line(from.sword.global_position,at)

func _clear_contact(from: Fighter, hit: Dictionary, previous_grip: Vector3) -> bool:
	return _clear_line(previous_grip.lerp(from.sword.global_position,hit.fraction),hit.at)

func _clear_line(hand: Vector3, at: Vector3) -> bool:
	var samples := maxi(1,ceili(hand.distance_to(at)/.08))
	for i in samples+1:
		if not _clear_view(hand.lerp(at,float(i)/samples)):
			return false
	return true

func _surface(p: Vector3) -> Vector3:
	var local := world.to_local(p)
	local.y = world.ground.height(local)
	return world.to_global(local)

func _off_trail(p: Vector3) -> bool:
	var local := world.to_local(p)
	var point := Vector2(local.x,local.z)
	# Forest paths are baked separately from the valley road network.
	for path in Forest.TRAILS:
		for i in range(1,path.size()):
			var near := Geometry2D.get_closest_point_to_segment(point,path[i-1],path[i])
			if point.distance_squared_to(near) < 2.4*2.4:
				return false
	return not world.ground._on_road(local,.65)

static func _flat(p: Vector3) -> Vector3:
	return Vector3(p.x,0.0,p.z)

static func _distance(a: Vector3,b: Vector3) -> float:
	return _flat(a-b).length()
