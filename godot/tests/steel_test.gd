extends SceneTree

const Fighter = preload('res://fighter.gd')
const Arsenal = preload('res://arsenal.gd')
const Steel = preload('res://physics/steel_contact.gd')
const Duel = preload('res://duel.gd')
const Bow = preload('res://bow.gd')
const BLADES := [1.73,1.52,1.39,1.24,1.94]
var errors := 0
var dt := 0.0
var hz := 0

func _initialize() -> void:
	call_deferred('run')

func check(ok: bool, label: String) -> void:
	print('%s %d Hz: %s' % ['PASS' if ok else 'FAIL',hz,label])
	if not ok: errors += 1

func make_rig(reverse := false) -> Fighter:
	var rig := Fighter.new()
	root.add_child(rig)
	rig.build(reverse)
	return rig

func tick(rig: Fighter, move := 0.0, command := 0, guard := false) -> void:
	rig.update(dt,move,command,guard)
	rig.pose(dt)

func run() -> void:
	for rate in [30,60,120]:
		hz = rate
		dt = 1.0/hz
		footwork()
		melee()
		archery()
		clip_and_synchronize()
	print('Steel checks: %d failures' % errors)
	quit(errors)

func feet(rig: Fighter) -> Array[Vector3]:
	return [rig.legs[2].global_position,rig.legs[5].global_position]

func footwork() -> void:
	for direction: int in [-1,1]:
		var rig := make_rig(direction < 0)
		var start := -1.0*direction
		rig.reset(start)
		tick(rig,direction,Fighter.STEP)
		var planted := 0
		var slip := 0.0
		var recovery := true
		var lead := 0.0
		for i in roundi(.41*hz):
			var before := feet(rig)
			var x := rig.position.x
			tick(rig,-direction,Fighter.QUICK,true)
			var after := feet(rig)
			for j in 2:
				if before[j].y < .0751 and after[j].y < .0751:
					slip = maxf(slip,absf(before[j].x-after[j].x))
					planted += 1
			lead = maxf(lead,maxf(after[0].y,after[1].y)-.075)
			if rig.clock > Fighter.STEP_TRAVEL+dt:
				recovery = recovery and is_equal_approx(x,rig.position.x) and not rig.blocking()
		check(absf(rig.position.x-start-direction*Fighter.STEP_DISTANCE)<.0001 and recovery,'step locks direction, travels %.3f m and stops in recovery' % Fighter.STEP_DISTANCE)
		check(planted>=roundi(Fighter.STEP_TRAVEL*hz)-1 and slip<.002 and lead>.06,'stance foot holds within %.5f m; swing clears floor by %.3f m' % [slip,lead])
		var end := Fighter.ARENA_EDGE*direction
		rig.reset(end)
		tick(rig,direction,Fighter.STEP)
		for i in roundi(.39*hz): tick(rig)
		check(is_equal_approx(rig.position.x,end) and rig.foot_lift==[0.0,0.0],'blocked step holds both feet on the floor')
		rig.free()

func melee() -> void:
	var attacker := make_rig()
	var target := make_rig(true)
	for arm in Arsenal.NAMES.size():
		Arsenal.dress(attacker,arm)
		attacker.reset(0.0)
		target.reset(BLADES[arm])
		var planted := feet(attacker)
		var rear := 0.0
		var front := 0.0
		var hit_count := 0
		var grip_error := 0.0
		var markers := true
		var guarded := false
		for i in roundi(1.7*hz):
			tick(attacker,0.0,Fighter.COMMITTED if i==0 else 0)
			tick(target)
			rear = minf(rear,attacker.chest.position.x)
			front = maxf(front,attacker.chest.position.x)
			markers = markers and attacker.edge[0].is_equal_approx(attacker.root_edge.global_position) and attacker.edge[1].is_equal_approx(attacker.point.global_position)
			if arm==4:
				grip_error = maxf(grip_error,attacker.arms[5].position.distance_to(attacker.sword.transform*Arsenal.SUPPORT_GRIP))
			var hit := Steel.contact(attacker,target,Duel.BLADE_RADIUS)
			if hit:
				hit_count += 1
				guarded = bool(hit.guard)
				attacker.spent = true
		check(hit_count==1 and not guarded and target.hp==target.max_hp and attacker.hp==attacker.max_hp and markers,'arm %d: one marker-based contact, no damage in the rig/query' % arm)
		check(feet(attacker)==planted and rear<-.12 and front>.17 and absf(attacker.chest.position.x)<.001 and grip_error<.002,'arm %d: planted rear-to-front transfer, true hilt grip, reset' % arm)
	Arsenal.dress(attacker,0)
	attacker.reset(0.0)
	for retreat in [false,true]:
		attacker.reset(0.0)
		target.reset(2.0)
		var touched := false
		for i in roundi(1.5*hz):
			tick(attacker,0.0,Fighter.COMMITTED if i==0 else 0)
			tick(target,1.0 if retreat and i*dt>=.10 and i*dt<.55 else 0.0)
			touched = touched or not Steel.contact(attacker,target,Duel.BLADE_RADIUS).is_empty()
		check(touched!=retreat and attacker.position.x==0.0,'at 2.0 m retreat=%s: touches=%s, defender ends %.3f m' % [retreat,touched,target.position.x])
	attacker.reset(0.0)
	target.reset(1.71)
	var blocked := false
	for i in roundi(.8*hz):
		tick(attacker,0.0,Fighter.HIGH if i==0 else 0)
		tick(target,0.0,0,true)
		var hit := Steel.contact(attacker,target,Duel.BLADE_RADIUS)
		if hit:
			blocked = bool(hit.guard)
			break
	check(blocked,'high cut meets the raised solid blade before the body')
	attacker.reset(0.0)
	target.reset(1.72)
	var traded := false
	for i in roundi(.50*hz):
		tick(attacker,0.0,Fighter.QUICK if i==0 else 0)
		tick(target,0.0,Fighter.QUICK if i==0 else 0)
		traded = traded or (not Steel.contact(attacker,target,Duel.BLADE_RADIUS).is_empty() and not Steel.contact(target,attacker,Duel.BLADE_RADIUS).is_empty())
	check(traded,'mirrored blades share a live contact tick before either is resolved')
	attacker.reset(0.0)
	tick(attacker,0.0,Fighter.COMMITTED)
	for i in roundi(.61*hz): tick(attacker)
	var grip := attacker.arms[2].position
	var edge := attacker.point.global_position
	var hip := attacker.chest.position
	attacker.begin('parried')
	attacker.pose(0.0)
	var no_pop := grip.is_equal_approx(attacker.arms[2].position) and edge.is_equal_approx(attacker.point.global_position)
	for i in roundi(.14*hz): tick(attacker)
	check(no_pop and hip.x-attacker.chest.position.x>.10 and not attacker.live() and not attacker.can_act(dt),'parry is continuous=%s, recoil %.3f m, playable=%s' % [no_pop,hip.x-attacker.chest.position.x,attacker.can_act(dt)])
	attacker.free()
	target.free()

func archery() -> void:
	var duel := Duel.new()
	duel.campaign = {'style':1}
	root.add_child(duel)
	duel.set_physics_process(false)
	for mode in ['hit','guard','retreat']:
		duel.restart()
		duel.hero.reset(-1.65 if mode!='retreat' else -2.25)
		duel.foe.reset(1.65 if mode!='retreat' else 2.25)
		var pristine := true
		var grip_error := 0.0
		var release_error := 0.0
		var launched := false
		for i in roundi(1.4*hz):
			var draw_clock := duel.hero.clock
			var draw_origin := duel.hero.bow.release_origin()
			duel.simulate(dt,0,Fighter.SHOT if i==0 else 0,false,1 if mode=='retreat' else 0,0,mode=='guard')
			var rig := duel.hero
			var bow := rig.bow
			if rig.state=='draw':
				grip_error = maxf(grip_error,rig.to_global(rig.arms[5].position).distance_to(bow.global_position))
				if rig.clock< Fighter.DRAW_TIME:
					pristine = pristine and not duel.arrow.visible and duel.foe.hp==duel.foe.max_hp
					if rig.clock>.15:
						var tail := bow.nocked.to_global(Vector3.LEFT*Bow.ARROW_LENGTH)
						grip_error = maxf(grip_error,rig.to_global(rig.arms[2].position).distance_to(tail))
				elif not launched:
					launched = duel.arrow.visible
					var release := clampf((Fighter.DRAW_TIME-draw_clock)/dt,0.0,1.0)
					var origin := draw_origin.lerp(bow.release_origin(),release)
					var tip := origin+duel.arrow.global_basis.x*Duel.ARROW_SPEED*dt*(1.0-release)
					release_error = maxf(release_error,duel.arrow.global_position.distance_to(tip))
		var damage := Duel.ARROW_DAMAGE if mode=='hit' else 0
		check(grip_error<.002 and pristine and launched and release_error<.002,'bow %s: attached grips/string, no draw damage, matching launch tip' % mode)
		check(duel.foe.hp==duel.foe.max_hp-damage and not duel.arrow.visible,'arrow %s resolved by existing Duel collision exactly once' % mode)
	duel.restart()
	duel.hero.reset(-1.0)
	duel.foe.reset(1.0)
	for i in roundi(1.5*hz):
		duel.simulate(dt,-1 if i*dt>=.10 and i*dt<.55 else 0,0,false,0,Fighter.COMMITTED if i==0 else 0,false)
	check(duel.hero.hp==duel.hero.max_hp and not duel.foe.spent,'production Duel also misses the moving defender')
	duel.free()

func clip_and_synchronize() -> void:
	var a := make_rig()
	var b := make_rig(true)
	tick(a,0.0,Fighter.QUICK)
	a.clock = a.timing().x-dt*.6
	tick(a)
	check(absf(a.steel_interval.x-.6)<.0001 and is_equal_approx(a.steel_interval.y,1.0),'wind-up tick clipped at actual live start')
	a.clock = a.timing().x+a.timing().y-dt*.4
	tick(a)
	check(not a.live() and absf(a.steel_interval.y-.4)<.0001,'last active fraction survives into recovery tick')
	# Synthetic crossing isolates time clipping from the authored poses. Both segments move.
	a.last_edge = [Vector3(-2,1.0,0),Vector3(-2,1.5,0)]
	a.edge = [Vector3(2,1.0,0),Vector3(2,1.5,0)]
	b.last_hurt.fill(Vector3(-1,1.25,0))
	b.hurt.fill(Vector3(3,1.25,0))
	a.steel_interval = Vector2(0,1)
	check(Steel.contact(a,b,Duel.BLADE_RADIUS).is_empty(),'overlapping paths at different times are a miss')
	b.last_hurt.fill(Vector3(1,1.25,0))
	b.hurt.fill(Vector3(-1,1.25,0))
	var hit := Steel.contact(a,b,Duel.BLADE_RADIUS)
	a.steel_interval = Vector2(.7,1)
	check(not hit.is_empty() and hit.fraction<.6 and Steel.contact(a,b,Duel.BLADE_RADIUS).is_empty(),'same-time moving crossing hits only inside its active window')
	check(not Steel.flight(a.last_edge,a.edge,b,.02,Duel.BLADE_RADIUS).is_empty(),'projectile sweep uses same-time target segments')
	a.free()
	b.free()
