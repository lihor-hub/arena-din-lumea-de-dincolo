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
var interrupted_angle := 0.0
var interrupted_lean := 0.0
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
	trace.clear()
	streak.clear_surfaces()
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
	interrupted_grip = sword.position
	interrupted_angle = rad_to_deg(sword.rotation.z)+90
	interrupted_lean = -chest.rotation.z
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
	clock += dt
	if clock >= _action_end(): begin('ready')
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
	guard_lift = move_toward(guard_lift,1.0 if state == 'guard' else 0.0,dt*9)
	var goal := move*walk_speed*(.72 if exhausted else 1.0)
	if state == 'guard': goal *= .47
	elif state == 'step':
		var ramp := smoothstep(0.0,.07,clock)*(1.0-smoothstep(.14,STEP_TRAVEL,clock))
		goal = STEP_SPEED*step_direction*ramp
	elif state == 'swing' and attack == POWER:
		var t := timing()
		var surge := smoothstep(t.x-.07,t.x+.07,clock)*(1.0-smoothstep(t.x+.11,t.x+t.y+.13,clock))
		var retreat := smoothstep(.04,.19,clock)*(1.0-smoothstep(t.x-.17,t.x-.05,clock))
		goal = facing*(float(power.get('lunge',0.0))*surge-float(power.get('retreat',0.0))*retreat)
	elif state == 'swing' and spent and clock > _action_end()-.15:
		goal *= .40
	elif state != 'ready': goal = 0.0
	speed = move_toward(speed,goal,dt*(68.0 if state == 'step' else 21.0))
	position.x = clampf(position.x+speed*dt,-ARENA_EDGE,ARENA_EDGE)

func pose(dt: float) -> void:
	var lean := .09
	var hand := Vector3(.50,1.15,.145)
	var angle := 57.0
	var dip := 0.0
	var stride := 0.0
	breath += dt
	var aiming := state == 'draw'
	var pull := smoothstep(.08,DRAW_TIME,clock) if aiming else 0.0
	if aiming and clock >= DRAW_TIME:
		pull = 1.0-smoothstep(DRAW_TIME,DRAW_TIME+.14,clock)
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
		var slash := smoothstep(t.x,t.x+t.y,clock)
		var reset := smoothstep(t.x+t.y+.08,t.x+t.y+t.z,clock)
		var load := Vector3(.04,1.93,.145) if heavy else Vector3(.34,1.44,.145)
		var reach := Vector3(.95,1.34,.145) if heavy else Vector3(.846,1.24,.145)
		var load_angle := 137.0 if heavy else 91.0
		var end_angle := -49.0 if heavy else -17.0
		var crouch := (.12 if heavy else .06)*slash
		var brace := -.24*wind
		if cut == HIGH:
			load = Vector3(.16,1.80,.145)
			reach = Vector3(.81,1.57,.145)
			load_angle = 152.0
			end_angle = -6.0
			brace = -.30*wind
			crouch = .045*slash
		elif cut == LOW:
			load = Vector3(.25,1.08,.145)
			reach = Vector3(.52,.75,.145)
			load_angle = -78.0
			end_angle = -7.0
			brace = .13*wind
			crouch = .18*wind+.045*slash
		hand = hand.lerp(load,wind).lerp(reach,slash).lerp(hand,reset)
		angle = lerpf(lerpf(lerpf(angle,load_angle,wind),end_angle,slash),angle,reset)
		lean += (brace+(.60 if heavy else .45)*slash)*(1-reset)
		dip = crouch*(1-reset)
		stride = (.15 if heavy else .07)*slash*(1-reset)
	elif state == 'step':
		var push := smoothstep(0.0,.09,clock)*(1.0-smoothstep(.20,STEP_TRAVEL+STEP_RECOVERY,clock))
		lean += .26*step_direction*facing*push
		dip = .14*push
		stride = .13*step_direction*facing*push
		hand += Vector3(-.14,-.12,0)*push
	elif state in ['stun','parried','broken']:
		var recoil_time := STUN_TIME if state == 'stun' else (PARRY_TIME if state == 'parried' else BREAK_TIME)
		var recoil := sin(PI*minf(clock/recoil_time,1))
		lean -= .57*recoil
		angle += 82*recoil
		hand += Vector3(-.32,.42,0)*recoil
	elif aiming:
		lean = .04-.11*pull
		hand = Bow.GRIP+Bow.REST.lerp(Bow.FULL_DRAW,pull)
		hand.z += .06
		if clock >= DRAW_TIME:
			var release := smoothstep(DRAW_TIME,DRAW_TIME+.12,clock)
			hand = Bow.GRIP+Bow.FULL_DRAW+Vector3(-.14*release,.07*release,.06)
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
	hand = hand.lerp(Vector3(.57,1.055,.145),guard_lift)
	angle = lerpf(angle,77,guard_lift)
	lean -= .115*guard_lift
	dip += .098*guard_lift
	stride += .084*guard_lift
	var displacement := position.x-previous_x
	previous_x = position.x
	var motion := clampf(absf(displacement)/maxf(dt*.85,.001),0,1)
	travel += displacement*facing
	var bob := .013*sin(breath*3.3)+.033*motion*absf(sin(travel*TAU/.98))
	if state in ['stun','parried','broken','won','dead']:
		var transition := smoothstep(.018,.138,clock)
		hand = interrupted_grip.lerp(hand,transition)
		angle = lerpf(interrupted_angle,angle,transition)
		lean = lerpf(interrupted_lean,lean,transition)
	block_kick = maxf(0,block_kick-dt*5)
	lean -= .125*block_kick
	hand.x -= .09*block_kick
	angle += 11*block_kick
	var hip := Vector3(0,.92+bob-dip,0)
	chest.position = hip
	chest.rotation.z = -lean
	head.rotation.z = lean*.68
	breeze = lerpf(breeze,clampf(speed*facing*.43 + lean,-.37,1),minf(1,dt*6))
	scarf.rotation.z = lean*.68
	scarf.material_override.set_shader_parameter('breeze',breeze)
	var shoulder := chest.transform * Vector3(.023,.488,.128)
	var neck := chest.transform * Vector3(.045,.60,0)
	var skull := chest.transform * head.position
	hurt = [to_global(hip),to_global(neck),to_global(neck),to_global(skull+Vector3.UP*.06)]
	for i in 2:
		var j := i*3
		var s := 1-i*2
		var step := fposmod(travel/.98+i*.5,1.0)
		var slide := (.25-step if step<.5 else step-.75)*.98*motion
		var lift := maxf(0,-sin(step*TAU))*.135*motion
		var ankle := Vector3(s*.32+slide+stride*(1-i),.109+lift,s*.114)
		var thigh := hip+Vector3(s*.083,0,s*.105)
		var span := thigh-ankle
		var bend_length := sqrt(maxf(.009,.451*.451-span.length_squared()*.25))
		var knee := thigh.lerp(ankle,.5)+Vector3(span.y,-span.x,0).normalized()*bend_length
		F.bone(legs[j],knee,thigh)
		F.bone(legs[j+1],ankle,knee)
		legs[j+2].position = ankle+Vector3(.054,-.034,0)
		legs[j+2].rotation.z = lift*cos(step*TAU)*2.1
		shadows[i].position = Vector3(ankle.x+.065,.004,ankle.z)
		shadows[i].scale = Vector3.ONE*(1-lift*2)
		hurt.append_array([to_global(thigh),to_global(knee)])
		var origin := shoulder if not i else chest.transform*Vector3(-.07,.464,-.14)
		var palm := hand
		if i:
			palm = (hip+Vector3(.31,.353,-.17)).lerp(hand+Vector3(-.095,-.074,-.105),guard_lift)
			if swing: palm.x -= stride*4.9
			palm.y -= .16*fall
			if aiming: palm = Bow.GRIP
			if casting_power:
				var level := clampf(float(power.height),.66,1.55)
				palm = palm.lerp(Vector3(.65,level,.10),reach_power)
		var delta := palm-origin
		var bend := sqrt(maxf(.012,.153-delta.length_squared()*.25))
		var elbow := origin.lerp(palm,.5)+Vector3(delta.y,-delta.x,0).normalized()*bend
		if i: elbow = origin.lerp(palm,.5)+Vector3(-.15,-bend,-.055)
		F.bone(arms[j],elbow,origin)
		F.bone(arms[j+1],palm,elbow)
		arms[j+2].position = palm
		if not i:
			hurt.append_array([to_global(origin),to_global(elbow),to_global(elbow),to_global(palm)])
	# Order: torso, head, front thigh, sword arm, forearm, back thigh, two shins.
	for i in 2:
		var shin := legs[i*3+1]
		hurt.append_array([shin.to_global(Vector3.UP*.5),shin.to_global(Vector3.DOWN*.5)])
	sword.position = Vector3(-.28,.97,-.20) if aiming else hand
	sword.rotation.z = deg_to_rad(138 if aiming else angle-90)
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

# Keep the last 58 ms of the live tip, not a pre-drawn attack arc.
func _trail() -> void:
	if not live() and trace.is_empty(): return
	streak.clear_surfaces()
	if live(): trace.append(edge[1])
	if trace.size()>7 or not live(): trace.pop_front()
	if trace.size()<2: return
	streak.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var tint := Color(power.color if attack == POWER else ('ffd093' if beast else 'ccfaff'))
	for i in trace.size():
		var strength := float(i)/7
		var tip := to_local(trace[i])
		streak.surface_set_color(Color(tint,strength*.54))
		streak.surface_add_vertex(tip)
		streak.surface_set_color(Color(tint,0))
		streak.surface_add_vertex(tip.lerp(sword.position,.33*strength))
	streak.surface_end()
