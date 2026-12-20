extends Node3D

# Blender parts pivot on the same joints used for the contact sweep.
const F = preload('res://form.gd')
const Bow = preload('res://bow.gd')
const KITS := [preload('res://art/voinic_kit.glb'),preload('res://art/zmeu_kit.glb')]
const DARK := '191728'
const HEADS := [preload('res://art/voinic.glb'),preload('res://art/zmeu.glb')]
const BLADE_LENGTH := 1.03
const ARENA_EDGE := 3.85
const QUICK := 1
const COMMITTED := 2
const WARD := 3
const SHOT := 6
const HIGH := 7
const LOW := 8
const STEP := 9
const POWER := 10
const STEP_COST := 22.0
const STEP_TRAVEL := .25
const STEP_RECOVERY := .18
const STEP_SPEED := 5.1
const STEP_DISTANCE := STEP_SPEED*.155
const STRIDE_LENGTH := .76
const LEG_LINK := .455
const ARM_LINK := .392
const TRAIL_TIME := .058
const DRAW_TIME := .44
const BOW_RECOVERY := .30
const BOW_COOLDOWN := 1.60
const BOW_COST := 26.0
# wind-up, live edge, recovery (seconds)
const TIMING := {
	QUICK: Vector3(.20,.145,.38),
	COMMITTED: Vector3(.51,.21,.76),
	HIGH: Vector3(.34,.17,.48),
	LOW: Vector3(.15,.14,.34),
}
const EXHAUSTED_UNTIL := 28.0
const STUN_TIME := .32
const BREAK_TIME := .64
const PARRY_TIME := .49
const CAST_TIME := .32

var beast := false
var max_hp := 140
var max_stamina := 138.0
var max_mana := 70.0
var hp := max_hp
var stamina := max_stamina
var mana := max_mana
var exhausted := false
var stamina_delay := 0.0
var mana_delay := 0.0
var ward_left := 0.0
var ward_cost := 38.0
var ward_duration := 2.4
var stamina_rate := 33.0
var mana_rate := 4.0
var walk_speed := 2.18
var wind_scale := 1.0
var wind_raise := 1.0
var recovery_scale := 1.0
var damage := Vector2i(21, 38)
var strike_cost := Vector2(17, 33)
var protection := 0
var guard_cost_scale := 1.0
var attacks_enabled := true
var pose_override: Callable
var bow: Bow
var bow_cooldown := 0.0
var power: Dictionary = {}
var power_cooldown := 0.0
var power_glow: MeshInstance3D
var state := 'ready'
var clock := 0.0
var attack := 0
var step_direction := 0.0
var spent := false
var travel := 0.0
var previous_x := 0.0
var speed := 0.0
var guard_lift := 0.0
var fall := 0.0
var interrupted_grip := Vector3.ZERO
var interrupted_turn := Vector3.ZERO
var interrupted_offhand := Vector3.ZERO
var interrupted_hip := Vector3.ZERO
var interrupted_lean := 0.0
var weapon_follow := 1.0
var support_grip := Vector3.ZERO
var steel_interval := Vector2(-1,-1)
var steel_guard_from := INF
var foot_lift: Array[float] = [0.0,0.0]
var block_kick := 0.0
var facing := 1.0
var fabric: String
var chest := Node3D.new()
var head := Node3D.new()
var sword := Node3D.new()
var root_edge := Marker3D.new()
var point := Marker3D.new()
var streak := ImmediateMesh.new()
var trace: Array[Vector3] = []
var trail_times: Array[float] = []
var ward_glow: MeshInstance3D
var scarf := MeshInstance3D.new()
var breath := 0.0
var breeze := 0.0
var shadows: Array[MeshInstance3D] = []
var legs: Array[Node3D] = []
var arms: Array[Node3D] = []
var hurt: Array[Vector3] = []
var edge: Array[Vector3] = []
var last_edge: Array[Vector3] = []
var last_hurt: Array[Vector3] = []
const RADII := [.194,.148,.098,.092,.078,.098,.09,.09]

func build(monster: bool) -> void:
	beast = monster
	facing = -1.0 if beast else 1.0
	walk_speed = 1.55 if beast else 2.18
	scale.x = facing
	fabric = '224f56' if beast else 'ae182b'
	add_child(chest)
	chest.add_child(head)
	chest.add_child(scarf)
	add_child(sword)
	var kit := KITS[int(beast)].instantiate() as Node3D
	chest.add_child(kit.get_node('Doublet').duplicate())
	sword.add_child(kit.get_node('Sword').duplicate())
	_make_costume()
	_make_sword()
	_make_ward()
	for i in 2:
		for part in ['Breeches','Greave','Boot','Sleeve','Bracer']:
			# Keep the GLB's local reflection separate from the animated bone.
			var piece := Node3D.new()
			piece.add_child(kit.get_node(part).duplicate())
			add_child(piece)
			if part in ['Sleeve','Bracer']: arms.append(piece)
			else: legs.append(piece)
		var glove := F.round_part(self,Vector3.ZERO,Vector3(.169,.173,.155),DARK)
		for j in 3:
			F.round_part(glove,Vector3(.15,j*.205-.21,.32),Vector3(.72,.20,.43),'50302c')
		arms.append(glove)
		var shade := MeshInstance3D.new()
		var footprint := PlaneMesh.new()
		footprint.size = Vector2(.64,.42)
		shade.mesh = footprint
		shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shade.material_override = preload('res://footprint.tres')
		add_child(shade)
		shadows.append(shade)
	kit.free()
	previous_x = position.x
	pose(0.0)
	remember()

func equip_bow() -> void:
	bow = Bow.new()
	add_child(bow)
	bow.position = Bow.GRIP
	bow.hide()

func reset(at_x: float) -> void:
	position.x = at_x
	previous_x = at_x
	hp = max_hp
	stamina = max_stamina
	mana = max_mana
	stamina_delay = 0.0
	mana_delay = 0.0
	exhausted = false
	ward_left = 0.0
	bow_cooldown = 0.0
	power_cooldown = 0.0
	state = 'ready'
	clock = 0.0
	attack = 0
	step_direction = 0.0
	spent = false
	speed = 0.0
	travel = 0.0
	guard_lift = 0.0
	block_kick = 0.0
	fall = 0.0
	steel_interval = Vector2(-1,-1)
	steel_guard_from = INF
	foot_lift = [0.0,0.0]
	clear_trail()
	pose(0.0)
	remember()

func _make_costume() -> void:
	scarf.position = Vector3(-.135,.51,-.08)
	var cloth := QuadMesh.new()
	cloth.subdivide_depth = 16
	cloth.subdivide_width = 23
	scarf.mesh = cloth
	scarf.extra_cull_margin = 1
	var weave := ShaderMaterial.new()
	weave.shader = preload('res://mantle.gdshader')
	weave.set_shader_parameter('cloth',Color(fabric))
	scarf.material_override = weave
	head.position = Vector3(.04,.756,0)
	head.add_child(HEADS[int(beast)].instantiate())

func _make_sword() -> void:
	# The two markers are on the visible cutting edge, never on a proxy reach volume.
	sword.add_child(root_edge)
	sword.add_child(point)
	root_edge.position.y = .118
	point.position.y = BLADE_LENGTH
	var arc := MeshInstance3D.new()
	arc.mesh = streak
	arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.vertex_color_use_as_albedo = true
	arc.material_override = paint
	add_child(arc)

func _make_ward() -> void:
	var halo := TorusMesh.new()
	halo.inner_radius = .58
	halo.outer_radius = .61
	halo.rings = 32
	halo.ring_segments = 8
	ward_glow = F.mesh(self,halo,Vector3(0,1.10,.08),'7fe7fd',true)
	ward_glow.rotation.x = PI/2
	ward_glow.scale = Vector3(.95,1.0,1.67)
	ward_glow.hide()

func equip_power(move: Dictionary) -> void:
	power = move
	var halo := TorusMesh.new()
	halo.inner_radius = .14
	halo.outer_radius = .158
	halo.rings = 20
	halo.ring_segments = 5
	power_glow = F.mesh(sword,halo,Vector3(0,.27,0),move.color,true)
	power_glow.rotation.x = PI/2
	power_glow.hide()

func can_power() -> bool:
	return not power.is_empty() and not exhausted and power_cooldown == 0.0 and mana >= float(power.cost)

func power_winding() -> bool:
	return state == 'swing' and attack == POWER and clock < timing().x

func remember() -> void:
	last_edge = edge.duplicate()
	last_hurt = hurt.duplicate()

func begin(next: String) -> void:
	interrupted_grip = arms[2].position
	interrupted_offhand = arms[5].position
	interrupted_turn = sword.rotation
	interrupted_hip = chest.position
	interrupted_lean = -chest.rotation.z
	steel_interval = Vector2(-1,-1)
	state = next
	clock = 0

static func is_cut(kind: int) -> bool:
	return TIMING.has(kind)

func cut_cost(kind: int) -> float:
	match kind:
		COMMITTED: return strike_cost.y
		HIGH: return strike_cost.x+7.0
		LOW: return strike_cost.x-3.0
		_: return strike_cost.x

func cut_damage() -> int:
	match attack:
		POWER: return int(power.damage)
		COMMITTED: return damage.y
		HIGH: return damage.x+5
		LOW: return damage.x-5
		_: return damage.x

func parry_cost() -> float:
	match attack:
		POWER: return float(power.get('guard',24.0))
		COMMITTED: return 35.0
		HIGH: return 26.0
		LOW: return 13.0
		_: return 17.0

func strike(kind: int) -> bool:
	if not attacks_enabled or exhausted or not is_cut(kind): return false
	var cost := cut_cost(kind)
	if stamina < cost: return false
	spend_stamina(cost)
	attack = kind
	spent = false
	begin('swing')
	return true

func _cast_power() -> void:
	if not attacks_enabled or not can_power(): return
	mana -= float(power.cost)
	mana_delay = 1.8
	power_cooldown = float(power.cooldown)
	attack = POWER
	spent = false
	begin('swing')

func _commit_step(direction: float) -> void:
	if exhausted or stamina < STEP_COST or is_zero_approx(direction): return
	spend_stamina(STEP_COST)
	step_direction = signf(direction)
	begin('step')

func cast_ward() -> bool:
	if not attacks_enabled or mana < ward_cost or ward_left > 0: return false
	mana -= ward_cost
	mana_delay = 1.8
	ward_left = ward_duration
	begin('cast')
	return true

func spend_stamina(cost: float) -> void:
	stamina = maxf(0.0,stamina-cost)
	stamina_delay = .42
	if stamina <= 0.0: exhausted = true

func timing() -> Vector3:
	if attack == POWER: return power.timing
	var base: Vector3 = TIMING.get(attack,Vector3.ZERO)
	return Vector3(base.x*wind_scale,base.y,base.z*recovery_scale)

func live() -> bool:
	var t := timing()
	return state == 'swing' and not spent and clock >= t.x and clock <= t.x+t.y and not (attack == POWER and power.has('bolt'))

func blocking() -> bool:
	return state == 'guard' and not exhausted and guard_lift >= .95

func cut_recovering() -> bool:
	if state != 'swing': return false
	var window := timing()
	return clock > window.x+window.y

func _action_end() -> float:
	match state:
		'swing':
			var t := timing()
			return t.x+t.y+t.z
		'stun': return STUN_TIME
		'broken': return BREAK_TIME
		'parried': return PARRY_TIME
		'cast': return CAST_TIME
		'step': return STEP_TRAVEL+STEP_RECOVERY
		'draw': return DRAW_TIME+BOW_RECOVERY
		_: return INF

func can_act(dt: float) -> bool:
	return state in ['ready','guard'] or clock+dt >= _action_end()

func update(dt: float, move: float, command: int, defending: bool) -> void:
	remember()
	steel_interval = Vector2(-1,-1)
	steel_guard_from = INF
	var before := clock
	var was_cut := state == 'swing' and not spent and not (attack == POWER and power.has('bolt'))
	clock += dt
	if clock >= _action_end(): begin('ready')
	elif was_cut and dt > 0.0:
		var window := timing()
		if before <= window.x+window.y and clock >= window.x:
			steel_interval = Vector2(clampf((window.x-before)/dt,0.0,1.0),clampf((window.x+window.y-before)/dt,0.0,1.0))
	power_cooldown = maxf(0.0,power_cooldown-dt)
	bow_cooldown = maxf(0.0,bow_cooldown-dt)
	ward_left = maxf(0.0,ward_left-dt)
	mana_delay = maxf(0.0,mana_delay-dt)
	if mana_delay == 0.0:
		mana = minf(max_mana,mana+mana_rate*dt)
	stamina_delay = maxf(0.0,stamina_delay-dt)
	if stamina_delay == 0.0:
		var recovery := 0.0
		if state in ['ready','parried','stun','broken']:
			recovery = stamina_rate
		elif state == 'swing':
			var t := timing()
			if clock >= t.x+t.y: recovery = stamina_rate*.5
		stamina = minf(max_stamina,stamina+recovery*dt)
		if stamina >= EXHAUSTED_UNTIL: exhausted = false
	if state in ['ready','guard']:
		state = 'ready'
		if command != WARD or not cast_ward():
			if defending and not exhausted:
				state = 'guard'
				spend_stamina(12.0*dt)
				if exhausted: begin('broken')
			elif is_cut(command):
				strike(command)
			elif command == STEP:
				_commit_step(move)
			elif command == POWER:
				_cast_power()
			elif command == SHOT and bow and attacks_enabled and not exhausted:
				if bow_cooldown == 0.0 and stamina >= BOW_COST:
					spend_stamina(BOW_COST)
					bow_cooldown = DRAW_TIME+BOW_COOLDOWN
					begin('draw')
	var previous_guard := guard_lift
	guard_lift = move_toward(guard_lift,1.0 if state == 'guard' else 0.0,dt*9)
	if blocking():
		steel_guard_from = 0.0 if previous_guard >= .95 else (.95-previous_guard)/maxf(dt*9,.00001)
	var goal := move*walk_speed*(.72 if exhausted else 1.0)
	if state == 'guard': goal *= .47
	elif state == 'step':
		# Average velocity of the authored distance curve; recovery has zero drift.
		var from := smoothstep(0.0,STEP_TRAVEL,clock-dt)
		var to := smoothstep(0.0,STEP_TRAVEL,clock)
		speed = STEP_DISTANCE*step_direction*(to-from)/maxf(dt,.00001)
		position.x = clampf(position.x+speed*dt,-ARENA_EDGE,ARENA_EDGE)
		return
	elif state == 'swing' and attack == POWER:
		var t := timing()
		var surge := smoothstep(t.x-.07,t.x+.07,clock)*(1.0-smoothstep(t.x+.11,t.x+t.y+.13,clock))
		var retreat := smoothstep(.04,.19,clock)*(1.0-smoothstep(t.x-.17,t.x-.05,clock))
		goal = facing*(float(power.get('lunge',0.0))*surge-float(power.get('retreat',0.0))*retreat)
	elif state == 'swing' and spent and clock > _action_end()-.15:
		goal *= .40
	elif state != 'ready': goal = 0.0
	# 3D encounter wrappers consume speed*dt, as does the arena.
	speed = move_toward(speed,goal,21.0*dt)
	position.x = clampf(position.x+speed*dt,-ARENA_EDGE,ARENA_EDGE)

func pose(dt: float) -> void:
	var lean := .09
	var hand := Vector3(.50,1.15,.145)
	var angle := 57.0
	var dip := 0.0
	var shift := 0.0
	var twist := 0.0
	var offhand := Vector3.ZERO
	breath += dt
	var aiming := state == 'draw'
	var pull := smoothstep(.08,DRAW_TIME,clock) if aiming else 0.0
	if aiming and clock >= DRAW_TIME:
		pull = 1.0-smoothstep(DRAW_TIME,DRAW_TIME+.055,clock)
	var swing := state == 'swing'
	var cut: int = power.get('cut',HIGH) if attack == POWER else attack
	var heavy := cut == COMMITTED
	var t := timing()
	var casting_power := swing and attack == POWER and power.has('bolt')
	var reach_power := 0.0
	if casting_power:
		var gather := smoothstep(0.0,t.x,clock)*(1.0-smoothstep(t.x,t.x+t.y+t.z,clock))
		reach_power = smoothstep(t.x-.12,t.x+.08,clock)*(1.0-smoothstep(t.x+.09,t.x+t.y+t.z,clock))
		hand += Vector3(-.25,.25,0)*gather
		angle += 38*gather
		lean += .23*reach_power-.11*gather
	elif swing:
		var wind := smoothstep(0.0,t.x*wind_raise,clock)
		var phase := (clock-t.x)/maxf(t.y,.001)
		var drive := smoothstep(-.02,.68,phase)
		var sweep := smoothstep(.015*weapon_follow,.80+.08*weapon_follow,phase)
		var elapsed := clock-t.x-t.y
		var follow := smoothstep(0.0,t.z*.22,elapsed)
		var gather := smoothstep(t.z*.10,t.z,elapsed)
		var load := Vector3(.10,1.89,.16) if heavy else Vector3(.32,1.43,.17)
		var reach := Vector3(.98,1.34,.145) if heavy else Vector3(.92,1.24,.145)
		var load_angle := 137.0 if heavy else 91.0
		var end_angle := -39.0 if heavy else -14.0
		var brace := -.21
		var crouch := .07+.05*drive if heavy else .024+.044*drive
		if cut == HIGH:
			load = Vector3(.16,1.79,.15)
			reach = Vector3(.798,1.55,.145)
			load_angle = 149.0
			end_angle = -9.0
			brace = -.25
			crouch = .035+.035*drive
		elif cut == LOW:
			load = Vector3(.25,1.01,.19)
			reach = Vector3(.53,.77,.145)
			load_angle = maxf(-57.0,rad_to_deg(asin((.08-load.y)/maxf(1.0,point.position.y))))
			end_angle = -3.0
			brace = .10
			crouch = .18+.041*drive
		# Hips lead the hands; the edge follows, carries through, and folds back to guard.
		shift = lerpf(-.136 if heavy else -.09,.194 if heavy else .125,drive)*wind*(1.0-gather)
		dip = crouch*wind*(1.0-gather)
		lean += (brace*wind+(.61 if heavy else .50)*drive)*(1.0-gather)
		# Hafted heads need a closer hand path: their contact starts well past the grip.
		if root_edge.position.y > .4:
			reach.x -= (.96-point.position.y)*1.18
		var tuck := reach.lerp(Vector3(.46,1.14,.20),follow*.41)
		hand = hand.lerp(load,wind).lerp(tuck,drive).lerp(hand,gather)
		angle = lerpf(lerpf(lerpf(angle,load_angle,wind),end_angle,sweep)-follow*8.0*weapon_follow,angle,gather)
		twist = (.17*wind-.17*drive)*(1.0-gather)
		var entry := smoothstep(0.0,minf(.085,t.x*.65),clock)
		hand = interrupted_grip.lerp(hand,entry)
		angle = lerpf(rad_to_deg(interrupted_turn.z)+90,angle,entry)
	elif state == 'step':
		var push := smoothstep(0.0,.085,clock)*(1.0-smoothstep(.17,.30,clock))
		var absorb := smoothstep(.16,STEP_TRAVEL,clock)*(1.0-smoothstep(STEP_TRAVEL,STEP_TRAVEL+STEP_RECOVERY,clock))
		lean += step_direction*facing*(.25*push-.13*absorb)
		dip = .10*push+.075*absorb
		shift = step_direction*facing*(.10*push-.055*absorb)
		hand += Vector3(-.115,-.11,0)*(push+.38*absorb)
		var entry := smoothstep(0.0,.085,clock)
		hand = interrupted_grip.lerp(hand,entry)
		angle = lerpf(rad_to_deg(interrupted_turn.z)+90,angle,entry)
	elif state in ['stun','parried','broken']:
		var recoil_time := _action_end()
		var recoil := smoothstep(0.0,.086,clock)*(1.0-smoothstep(.096,recoil_time,clock))
		var parried := state == 'parried'
		shift -= (.12 if parried else .16)*recoil
		dip += (.07 if parried else .11)*recoil
		lean -= (.39 if parried else .51)*recoil
		angle += (74.0 if parried else 36.0)*recoil
		hand += (Vector3(-.21,.38,0) if parried else Vector3(-.24,.13,.06))*recoil
		twist += .26*recoil
	elif aiming:
		var raise := smoothstep(0.0,.16,clock)
		var lower := smoothstep(DRAW_TIME+.13,DRAW_TIME+BOW_RECOVERY,clock)
		bow.position = interrupted_offhand.lerp(Bow.GRIP,raise).lerp(Vector3(.34,1.19,-.12),lower)
		offhand = bow.position
		shift = .144*raise*(1.0-lower)
		lean = .06-.072*pull
		var nock := bow.position+Bow.nock_at(pull)
		if clock >= DRAW_TIME:
			var release := smoothstep(DRAW_TIME,DRAW_TIME+.09,clock)
			nock = bow.position+Bow.FULL_DRAW+Vector3(-.125,.079,.03)*release
		hand = interrupted_grip.lerp(nock,smoothstep(0.0,.115,clock)).lerp(hand,lower)
	elif state == 'cast':
		var raise := sin(PI*clampf(clock/CAST_TIME,0.0,1.0))
		angle += 43*raise
		hand += Vector3(-.15,.42,0)*raise
	elif state == 'dead':
		fall = smoothstep(0,.68,clock)
		lean -= 1.52*fall
		dip = .69*fall
		hand = hand.lerp(Vector3(-.09,.12,.19),fall)
		angle = lerpf(angle,-4,fall)
	elif state == 'won':
		var salute := smoothstep(.18,.93,clock)
		hand = hand.lerp(Vector3(.38,1.53,.145),salute)
		angle = lerpf(angle,78,salute)
		lean -= .19*salute
	if pose_override.is_valid():
		var targets: Array = pose_override.call(hand,lean,dip,shift)
		hand = targets[0]
		lean = targets[1]
		dip = targets[2]
		shift = targets[3]
	var guarded := guard_lift if state == 'guard' or state == 'ready' else 0.0
	hand = hand.lerp(Vector3(.57,1.055,.145),guarded)
	angle = lerpf(angle,77,guarded)
	lean -= .096*guarded
	dip += .073*guarded
	shift -= .048*guarded
	var displacement := position.x-previous_x
	previous_x = position.x
	var ground_speed := absf(displacement)/maxf(dt,.001)
	travel = fposmod(travel+displacement*facing,STRIDE_LENGTH)
	var bob := .008*sin(breath*3.3)+.022*smoothstep(.0,1.4,ground_speed)*cos(travel*TAU*2.0/STRIDE_LENGTH)
	var kick := block_kick*block_kick
	block_kick = maxf(0,block_kick-dt*5)
	lean -= .16*kick
	dip += .039*kick
	shift -= .074*kick
	hand.x -= .105*kick
	angle += 12*kick
	var hip := Vector3(shift,.895+bob-dip,0)
	var recoil_blend := 1.0
	if state == 'step':
		var entry := smoothstep(0.0,.085,clock)
		lean = lerpf(interrupted_lean,lean,entry)
		hip = interrupted_hip.lerp(hip,entry)
	if state in ['stun','parried','broken','won','dead']:
		recoil_blend = smoothstep(0.0,.111,clock)
		hand = interrupted_grip.lerp(hand,recoil_blend)
		angle = lerpf(rad_to_deg(interrupted_turn.z)+90,angle,recoil_blend)
		twist = lerpf(interrupted_turn.x,twist,recoil_blend)
		lean = lerpf(interrupted_lean,lean,recoil_blend)
		hip = interrupted_hip.lerp(hip,recoil_blend)
	var ankles: Array[Vector3] = []
	var pitches: Array[float] = []
	for i in 2:
		var side := 1-i*2
		var phase := fposmod(travel/STRIDE_LENGTH+.25+i*.5,1.0)
		var air := clampf(phase*2.0-1.0,0.0,1.0)
		# During stance dx/dtravel is exactly -1, even during braking or reversal.
		var offset := (.25-phase+smoothstep(0.0,1.0,air))*STRIDE_LENGTH
		var lift := .144*sin(PI*air)*smoothstep(0.0,1.55,ground_speed)
		if air <= 0.0:
			foot_lift[i] = 0.0
		else:
			foot_lift[i] = move_toward(foot_lift[i],lift,dt*3.8)
		var ankle := Vector3(side*.253+offset,.109+foot_lift[i],side*.114)
		var span_x := ankle.x-hip.x-side*.083
		hip.y = minf(hip.y,ankle.y+sqrt(maxf(.04,(2.0*LEG_LINK-.007)**2-span_x*span_x)))
		ankles.append(ankle)
		pitches.append(-foot_lift[i]*cos(air*PI)*3.1)
	chest.position = hip
	chest.rotation = Vector3(twist*.47,-twist*.42,-lean)
	head.rotation.z = lean*.68
	breeze = lerpf(breeze,clampf(speed*facing*.43 + lean,-.37,1),minf(1,dt*6))
	scarf.rotation.z = lean*.68
	scarf.material_override.set_shader_parameter('breeze',breeze)
	var shoulders := [chest.transform*Vector3(.023,.488,.128),chest.transform*Vector3(-.07,.464,-.14)]
	var neck := chest.transform * Vector3(.045,.60,0)
	var skull := chest.transform * head.position
	hurt = [to_global(hip),to_global(neck),to_global(neck),to_global(skull+Vector3.UP*.06)]
	var wield := Basis.from_euler(Vector3(twist,0,deg_to_rad(angle-90.0)))
	var braced := not support_grip.is_zero_approx() and not aiming and not casting_power and state != 'dead'
	var support := wield*support_grip
	var limit := ARM_LINK*2.0-.005
	var shoulder: Vector3 = shoulders[0]
	var other: Vector3 = shoulders[1]
	hand = shoulder+(hand-shoulder).limit_length(limit)
	if braced:
		# Find one hilt within reach of both shoulders, not two drifting hand targets.
		var second := other-support
		for i in 3:
			hand = second+(hand-second).limit_length(limit)
			hand = shoulder+(hand-shoulder).limit_length(limit)
		offhand = hand+support
	elif not aiming:
		var free := hip+Vector3(.30-shift*1.35,.353-.16*fall,-.22)
		offhand = free.lerp(hand+Vector3(-.15,-.15,-.22),guarded)
		if casting_power:
			var level := clampf(float(power.height),.66,1.55)
			offhand = offhand.lerp(Vector3(.65,level,.10),reach_power)
		offhand = interrupted_offhand.lerp(offhand,recoil_blend)
		offhand = other+(offhand-other).limit_length(limit)
	for i in 2:
		var j := i*3
		var s := 1-i*2
		var ankle := ankles[i]
		var thigh := hip+Vector3(s*.083,0,s*.105)
		var knee := F.hinge(thigh,ankle,LEG_LINK,Vector3(1,0,s*.19))
		F.bone(legs[j],knee,thigh)
		F.bone(legs[j+1],ankle,knee)
		legs[j+2].position = ankle+Vector3(.054,-.034,0)
		legs[j+2].rotation.z = pitches[i]
		shadows[i].position = Vector3(ankle.x+.065,.004,ankle.z)
		shadows[i].scale = Vector3.ONE*(1-foot_lift[i]*2)
		hurt.append_array([to_global(thigh),to_global(knee)])
		var origin: Vector3 = shoulders[i]
		var palm := offhand if i else hand
		var elbow := F.hinge(origin,palm,ARM_LINK,Vector3(.06 if i else .14,-1,-.55 if i else .40))
		F.bone(arms[j],elbow,origin)
		F.bone(arms[j+1],palm,elbow)
		arms[j+2].position = palm
		arms[j+2].basis = (Basis.IDENTITY if aiming or (i and not braced) else wield).scaled(Vector3(.169,.173,.155))
		if not i:
			hurt.append_array([to_global(origin),to_global(elbow),to_global(elbow),to_global(palm)])
	# Order: torso, head, front thigh, sword arm, forearm, back thigh, two shins.
	for i in 2:
		var shin := legs[i*3+1]
		hurt.append_array([shin.to_global(Vector3.UP*.5),shin.to_global(Vector3.DOWN*.5)])
	sword.position = Vector3(-.28,.97,-.20) if aiming else hand
	sword.basis = Basis(Vector3.BACK,deg_to_rad(138)) if aiming else wield
	if power_glow:
		power_glow.visible = state == 'swing' and attack == POWER and clock < t.x+t.y
		if power_glow.visible:
			var pulse := .8+.26*sin(clock*19.0)+.7*smoothstep(0.0,t.x,clock)
			power_glow.scale = Vector3.ONE*pulse
	if bow:
		bow.visible = aiming
		if aiming: bow.aim(pull,clock < DRAW_TIME)
	edge = [root_edge.global_position,point.global_position]
	ward_glow.visible = ward_left > 0.0 and hp > 0
	ward_glow.rotation.z = .12*sin(breath*6.0)
	_trail()

func clear_trail() -> void:
	trace.clear()
	trail_times.clear()
	streak.clear_surfaces()

# Keep 58 ms of the actual live edge, including the fractional oldest sample.
func _trail() -> void:
	if not live() and trace.is_empty(): return
	streak.clear_surfaces()
	if live() and (trail_times.is_empty() or breath > trail_times[-1]):
		trace.append(edge[1])
		trail_times.append(breath)
	var start := breath-TRAIL_TIME
	while not trail_times.is_empty() and (trail_times[-1] < start or (trail_times.size()>1 and trail_times[1] < start)):
		trace.pop_front()
		trail_times.pop_front()
	if trace.size()<2: return
	streak.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var tint := Color(power.color if attack == POWER else ('ffd093' if beast else 'ccfaff'))
	for i in trace.size():
		var strength := clampf((trail_times[i]-start)/TRAIL_TIME,0.0,1.0)
		var tip := to_local(trace[i])
		if i == 0 and trail_times[0] < start:
			tip = tip.lerp(to_local(trace[1]),inverse_lerp(trail_times[0],trail_times[1],start))
		streak.surface_set_color(Color(tint,strength*.54))
		streak.surface_add_vertex(tip)
		streak.surface_set_color(Color(tint,0))
		streak.surface_add_vertex(tip.lerp(sword.position,.33))
	streak.surface_end()
