extends 'res://valley.gd'

const L = preload('res://ride/layout.gd')
const RideGround = preload('res://ride/landscape.gd')
const Rider = preload('res://ride/rider.gd')
const Horse = preload('res://ride/horse.gd')
const Spring = preload('res://ride/spring.gd')
const Routes = preload('res://ride/routes.gd')
var horse := Horse.new()
var spring := Spring.new()
var ride_ground := RideGround.new()
var rider := Rider.new()
signal transfer_finished

const TRANSFER_SECONDS := .94
var mounted := false
var transfer_time := 0.0
var _transfer_ground := Vector3.ZERO
var _transfer_side := 1
var _standing: Array[Transform3D] = []
var _seated: Array[Transform3D] = []
var mount_available := false
# Player-facing reason why the horse cannot be mounted right now; set by the campaign.
var mount_block := ''
var mount_pending := false
signal mount_reached(ready: bool)
const MOUNT_REACH := 2.75
const SADDLE_SIDE := 1.05
var _window_focused := true
var _turn_sign := 0.0
var _escape_step := 0.0
var _stall_time := 0.0

func _init() -> void:
	free_unbuilt(ground)
	ground = ride_ground
	free_unbuilt(hero)
	hero = rider

# The inherited constructors allocate free-standing nodes before build().
static func free_unbuilt(node: Node) -> void:
	for property in node.get_property_list():
		if not (int(property.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE): continue
		var candidate: Variant = node.get(property.name)
		if candidate is Node and is_instance_valid(candidate) and candidate != node and candidate.get_parent()==null:
			free_unbuilt(candidate)
	node.free()

func build(journey: Journey) -> void:
	super.build(journey)
	ride_ground.country.add_child(horse)
	horse.terrain = ground.height
	horse.position = ground.surface(L.HORSE_HOME)
	horse.build()
	ride_ground.country.add_child(spring)
	spring.build(ground)
	ride_ground.country.farm.chores.horse_present = murg_parked

## Murg is standing, unridden, by the stable (its real position, not the hero's).
func murg_parked() -> bool:
	if mounted or transfer_time > 0.0 or not horse.visible or horse.speed > .05: return false
	return L.flat(horse.position).distance_to(L.STABLE) < ride_ground.country.farm.chores.PRESENT

func mute_life(off: bool) -> void:
	super.mute_life(off)
	ride_ground.country.farm.chores.mute(off)

func reset_horse(row: Variant) -> void:
	transfer_time = 0.0
	mounted = false
	manual_velocity = Vector3.ZERO
	_turn_sign = 0.0
	_escape_step = 0.0
	_stall_time = 0.0
	horse.visible = true
	horse.reins([])
	horse.position = ground.surface(L.HORSE_HOME)
	horse.rotation.y = 0
	if _coordinates(row,3):
		var candidate := ground.surface(Vector3(row[0],0,row[1]))
		if _horse_fits(candidate,row[2]):
			horse.position = candidate
			horse.rotation.y = row[2]
	horse.reset_pose()
	rider.reset_walk_pose()

func _coordinates(row: Variant, count: int) -> bool:
	if not row is Array or row.size()!=count: return false
	for value in row:
		if not ((value is float or value is int) and is_finite(value)): return false
	return true

func _process(dt: float) -> void:
	super._process(dt)
	var country := ride_ground.country
	var p := hero.position if not room and not region else Vector3.ZERO
	country.update_stream(p)
	if life_enabled(): country.farm.chores.advance(dt,p)
	if L.flat(p).distance_to(L.STABLE)<11.0:
		var actor := country.farm.villager
		var towards := p-actor.position
		var close := not portrait and not mounted and towards.length()<3.35
		if actor.near!=close: actor.react(close)
		if close and not conversation.actor: actor.rotation.y=atan2(towards.x,towards.z)

func _physics_process(dt: float) -> void:
	if transfer_time > 0.0:
		_advance_transfer(dt if active and not portrait and _window_focused else TRANSFER_SECONDS)
		return
	if not mounted:
		super._physics_process(dt)
		_tick_mount_approach()
		return
	if not active or portrait or not _window_focused:
		_stop_mount()
		return
	var dx := int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	var dz := int(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-int(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	var direction := Vector3(dx,0,dz).normalized().rotated(Vector3.UP,yaw)
	var requested := 2 if Input.is_key_pressed(KEY_SHIFT) else (0 if Input.is_key_pressed(KEY_CTRL) else 1)
	if not direction.is_zero_approx():
		route.clear()
		face_route = false
		_stall_time = 0.0
	elif not route.is_empty():
		var p := hero.position*Vector3(1,0,1)
		while not route.is_empty() and p.distance_to(route.front()) < (.35 if route.size() > 1 else .80):
			route.pop_front()
		if not route.is_empty():
			direction = p.direction_to(route.front())
			if route.size() > 1 and p.distance_to(route[0]) < 3.0 and direction.dot(route[0].direction_to(route[1])) < .70:
				requested = 0
	ride_step(direction,requested,dt)
	_navigate(false)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_window_focused = false
		if transfer_time > 0.0: _advance_transfer(TRANSFER_SECONDS)
		if mounted:
			route.clear()
			_stop_mount()
	elif what == NOTIFICATION_WM_WINDOW_FOCUS_IN or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_window_focused = true

func _stop_mount() -> void:
	if horse.speed == 0.0: return
	horse.reset_pose()
	if not portrait: rider.ride_pose(horse)

func _can_turn_to(p: Vector3, yaw_a: float, target_yaw: float, dir_sign: float) -> bool:
	var diff := angle_difference(yaw_a,target_yaw)
	var sweep := absf(diff) if signf(diff) == dir_sign or absf(diff) < .05 else TAU - absf(diff)
	var steps := maxi(1,ceili(sweep/.09))
	for i in range(1,steps+1):
		if not _horse_fits(p,wrapf(yaw_a+dir_sign*sweep*float(i)/steps,-PI,PI)): return false
	return true

func ride_step(direction: Vector3, requested: int, dt: float) -> void:
	if not mounted or transfer_time > 0.0 or dt<=0: return
	var before := horse.position
	var yaw_before := horse.rotation.y
	var heading_error := 0.0
	var turned := false
	var turn_limit := lerpf(2.36,1.32,smoothstep(.35,4.40,horse.speed))*dt
	if not direction.is_zero_approx():
		var target := atan2(-direction.z,direction.x)
		heading_error = angle_difference(yaw_before,target)
		if absf(heading_error) < .22:
			_turn_sign = 0.0
			_escape_step = 0.0
		var want_s := signf(heading_error) if absf(heading_error) > .01 else 1.0
		var back_step := minf(Horse.PACE[0]*dt,.08)
		if absf(heading_error) > 1.55 and horse.speed < .35:
			if _can_turn_to(before,yaw_before,target,want_s):
				_escape_step = 0.0
				if _turn_sign != 0.0: _turn_sign = want_s
			elif _can_turn_to(before,yaw_before,target,-want_s):
				_escape_step = 0.0
				_turn_sign = -want_s
			elif _escape_step == 0.0:
				var can_back := _horse_fits(ground.surface(before-horse.basis.x*back_step),yaw_before)
				if can_back or not _horse_fits(before,wrapf(yaw_before+clampf(heading_error,-turn_limit,turn_limit),-PI,PI)):
					_turn_sign = 0.0
					_escape_step = -1.0
		else:
			_escape_step = 0.0
		if _escape_step == 0.0:
			var step := clampf(heading_error,-turn_limit,turn_limit) if _turn_sign == 0.0 else _turn_sign * turn_limit
			var heading := wrapf(yaw_before+step,-PI,PI)
			if _horse_fits(before,heading):
				horse.rotation.y = heading
				turned = absf(step) > 1e-4
			elif absf(heading_error) > .25 and horse.speed < .35:
				if _turn_sign == 0.0 and _can_turn_to(before,yaw_before,target,-want_s):
					var alt_yaw := wrapf(yaw_before-want_s*turn_limit,-PI,PI)
					if _horse_fits(before,alt_yaw):
						_turn_sign = -want_s
						horse.rotation.y = alt_yaw
						turned = true
				else:
					_turn_sign = 0.0
					if route.is_empty() and absf(heading_error) > 1.0 and not _horse_fits(ground.surface(before+horse.basis.x*back_step),yaw_before) \
							and _horse_fits(ground.surface(before-horse.basis.x*back_step),yaw_before):
						_escape_step = -1.0
	else:
		_turn_sign = 0.0
		_escape_step = 0.0
	if requested!=horse.gait and (horse.speed<.22 or horse.phase<.11):
		horse.gait += signi(requested-horse.gait)
		if horse.gait==2: horse.lead_left = heading_error >= 0
	var pace: float = Horse.PACE[horse.gait]*(1.0-smoothstep(.22,1.30,absf(heading_error)))
	if direction.is_zero_approx() or _escape_step != 0.0: pace = 0.0
	horse.speed = move_toward(horse.speed,pace,dt*(3.25 if pace>horse.speed else 5.2))
	var escaped := false
	if _escape_step != 0.0 and horse.speed < .35:
		var back_dist := minf(Horse.PACE[0]*dt,.08)
		for dy in [0.0, turn_limit, -turn_limit]:
			var try_yaw := wrapf(yaw_before+dy,-PI,PI)
			var dir_x := Vector3(cos(try_yaw),0,-sin(try_yaw))
			var cand_esc := ground.surface(before+dir_x*_escape_step*back_dist)
			if _horse_fits(cand_esc,try_yaw):
				horse.gait = 0
				horse.rotation.y = try_yaw
				horse.position = cand_esc
				escaped = true
				if not route.is_empty():
					_stall_time += dt
					if _stall_time > 4.0:
						route.clear()
						_stall_time = 0.0
				break
		if not escaped:
			if _escape_step < 0.0 and not route.is_empty():
				var creep := ground.surface(before+horse.basis.x*back_dist)
				if _horse_fits(creep,horse.rotation.y):
					_escape_step = 1.0
					horse.gait = 0
					horse.position = creep
					escaped = true
					_stall_time += dt
					if _stall_time > 4.0:
						route.clear()
						_stall_time = 0.0
				else:
					_escape_step = 0.0
			else:
				_escape_step = 0.0
	if not escaped:
		var candidate := ground.surface(before+horse.basis.x*horse.speed*dt)
		if _horse_fits(candidate,horse.rotation.y):
			horse.position = candidate
			if horse.speed > .15 or turned:
				_stall_time = 0.0
			elif not route.is_empty():
				_stall_time += dt
				if _stall_time > 2.5:
					route.clear()
					_stall_time = 0.0
		else:
			horse.speed = 0
			if route.is_empty():
				_stall_time = 0.0
			else:
				_stall_time += dt
				if _stall_time > (.45 if absf(heading_error) < .15 else 2.5):
					route.clear()
					_stall_time = 0.0
	hero.position = horse.position
	horse.animate(horse.position-before,dt)
	rider.ride_pose(horse)

func _horse_fits(p: Vector3, yaw_angle: float) -> bool:
	var heading := Vector2(cos(yaw_angle),-sin(yaw_angle))
	var center := L.flat(p)
	for offset in [-.68,0.0,.80]:
		var q: Vector2 = center+heading*offset
		if q.y < 15.18 or not ride_ground.country.can_stand(q,.47,2.63): return false
		if absf(ride_ground.country.height(q)-p.y) > .29: return false
	if not ride_ground.country.can_stand(center+heading*1.12,.24,1.91): return false
	for actor in villagers.values():
		if actor.visible and _within_horse(actor.position,p,heading): return false
	if is_instance_valid(guardian) and guardian.visible and _within_horse(guardian.position,p,heading): return false
	return true

func _within_horse(point: Vector3, p: Vector3, heading: Vector2) -> bool:
	if absf(point.y-p.y) > 1.0: return false
	var delta := L.flat(point-p)
	var axle := heading*clampf(delta.dot(heading),-.88,1.20)
	return delta.distance_squared_to(axle) < .76*.76

func can_walk(p: Vector3) -> bool:
	if not super.can_walk(p): return false
	if not room and not region and not mounted and is_instance_valid(horse.model):
		var local := horse.to_local(p)
		if Vector2(local.x-clampf(local.x,-.74,.94),local.z).length() < .61: return false
	return true

func _side_clear(side: int, max_drop := .29) -> Vector3:
	var side_point := ground.surface(horse.to_global(Vector3(.04,0,side*.88)))
	if not can_walk(side_point) or absf(side_point.y-horse.position.y) > max_drop: return Vector3.INF
	# Use the foot envelope along the lateral exit without hitting the horse itself.
	var prev_y := horse.position.y
	for distance in [.32,.50,.68]:
		var step := ground.surface(horse.to_global(Vector3(.04,0,side*distance)))
		if not super.can_walk(step) or (max_drop > .29 and absf(step.y-prev_y) > .30): return Vector3.INF
		prev_y = step.y
	if max_drop > .29 and absf(side_point.y-prev_y) > .30: return Vector3.INF
	return side_point

func _mount_sides() -> Array[int]:
	var sides: Array[int] = []
	for side in [1,-1]:
		if _side_clear(side) != Vector3.INF: sides.append(side)
	if not sides.is_empty(): return sides
	# On a steep continuous hillside (already-stuck or contour-parked horse), pick walkable flanks by gentler drop.
	var sloped: Array = []
	for side in [1,-1]:
		var sp := _side_clear(side,.75)
		if sp != Vector3.INF: sloped.append([absf(sp.y-horse.position.y),side])
	sloped.sort_custom(func(a,b): return a[0] < b[0])
	for row in sloped: sides.append(row[1])
	return sides

func interaction() -> String:
	if transfer_time > 0.0: return ''
	if mounted: return 'Coboară din șa'
	if not mount_available or room or region or portrait or hunt.drawn: return ''
	var p := horse.to_local(hero.position)
	var side := 1 if p.z > 0 else -1
	var side_point := _side_clear(side)
	var y_limit := .45
	if side_point == Vector3.INF and _side_clear(-side) == Vector3.INF:
		side_point = _side_clear(side,.75)
		y_limit = .85
	if absf(p.x) < .85 and absf(p.z) >= .59 and absf(p.z) <= 1.62 and absf(p.y) < y_limit and side_point != Vector3.INF:
		for fraction in [.25,.50,.75]:
			if not super.can_walk(hero.position.lerp(side_point,fraction)): return ''
		return 'Urcă pe murg'
	return ''

# One answer for both the on-screen prompt and E/Enter near the horse.
# {'action': text} means E acts; {'reason': text, 'short': text} explains why not; {} means far away.
func mount_prompt() -> Dictionary:
	if transfer_time > 0.0: return {}
	if mounted: return {'action':'Coboară din șa'}
	if room or region or portrait or hero.position.z < 14: return {}
	var p := horse.to_local(hero.position)
	if Vector2(p.x,p.z).length() > MOUNT_REACH or absf(p.y) > 1.0: return {}
	if not mount_available:
		return {'reason': mount_block if not mount_block.is_empty() else 'Murgul nu poate fi încălecat acum.', 'short':'Murgul · după prolog' if 'prolog' in mount_block else 'Murgul · nu acum'}
	if hunt.drawn: return {'reason':'Pune arma la loc cu X, apoi urcă pe murg.', 'short':'X · Pune arma la loc'}
	if not interaction().is_empty() or not mount_approach().is_empty(): return {'action':'Urcă pe murg'}
	return {'reason':'Lângă murg nu e loc liber pentru urcat. Ocolește-l sau mută-te pe drum.', 'short':'Murgul · fără loc liber'}

# Short walk to the saddle on a clear flank, around the head or tail when needed.
# Every segment is sampled with can_walk, so the hero never crosses the horse, a fence, a sign or a wall.
var _approach_key := []
var _approach_cache: Array[Vector3] = []

func mount_approach() -> Array[Vector3]:
	var key := [hero.position.snapped(Vector3.ONE*.05), horse.position.snapped(Vector3.ONE*.02), snappedf(horse.rotation.y,.01), mount_available]
	if key == _approach_key: return _approach_cache
	_approach_key = key
	_approach_cache = _plan_approach()
	return _approach_cache

func _plan_approach() -> Array[Vector3]:
	var local := horse.to_local(hero.position)
	var sides := _mount_sides()
	if sides.is_empty(): return []
	var tiers: Array = [[], []]
	for side in sides:
		var saddle := Vector3(.04,0,side*SADDLE_SIDE)
		var head := Vector3(1.85,0,side*SADDLE_SIDE)
		var tail := Vector3(-1.62,0,side*SADDLE_SIDE)
		var far_head := Vector3(1.85,0,-side*SADDLE_SIDE)
		var far_tail := Vector3(-1.62,0,-side*SADDLE_SIDE)
		tiers[0].append_array([[saddle],[head,saddle],[tail,saddle],[far_head,head,saddle],[far_tail,tail,saddle]])
		# Wider waypoints step around signs or posts beside the flank.
		var wide: Array[Vector3] = []
		for x in [1.85,.04,-1.62]:
			for z in [SADDLE_SIDE,2.05]:
				for s in [1,-1]: wide.append(Vector3(x,0,s*z))
		for first in wide:
			tiers[1].append([first,saddle])
			for second in wide:
				if second != first: tiers[1].append([first,second,saddle])
	for tier in tiers:
		var best: Array[Vector3] = []
		var best_length := INF
		for legs in tier:
			var points: Array[Vector3] = []
			var length := 0.0
			var last := local
			var clear := true
			for leg: Vector3 in legs:
				length += Vector2(last.x,last.z).distance_to(Vector2(leg.x,leg.z))
				if length >= best_length or not _walk_clear(last,leg):
					clear = false
					break
				var world := horse.to_global(leg)
				points.append(Vector3(world.x,0,world.z))
				last = leg
			if clear:
				best_length = length
				best = points
		if not best.is_empty(): return best
	return []

func _walk_clear(a: Vector3, b: Vector3) -> bool:
	var flat_a := Vector3(a.x,0,a.z)
	var flat_b := Vector3(b.x,0,b.z)
	var steps := maxi(1,ceili(flat_a.distance_to(flat_b)/.18))
	for i in range(1,steps+1):
		var q := horse.to_global(flat_a.lerp(flat_b,float(i)/steps))
		if not can_walk(ground.surface(q)): return false
	return true

func approach_mount() -> bool:
	var path := mount_approach()
	if path.is_empty(): return false
	route.clear()
	route.append_array(path)
	destination = path.back()
	face_route = false
	manual_velocity = Vector3.ZERO
	mount_pending = true
	return true

func cancel_mount_approach() -> void:
	if mount_pending: route.clear()
	mount_pending = false

func _tick_mount_approach() -> void:
	if not mount_pending or mounted or transfer_time > 0.0: return
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_D) \
			or Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_RIGHT):
		cancel_mount_approach()
		return
	if not route.is_empty(): return
	mount_pending = false
	mount_reached.emit(not interaction().is_empty())

func toggle_mount() -> bool:
	if transfer_time > 0.0: return false
	var original := hero.position
	var original_yaw := hero.rotation.y
	if mounted:
		if horse.speed > .20: return false
		_transfer_ground = _side_clear(-1)
		if _transfer_ground == Vector3.INF: _transfer_ground = _side_clear(1)
		if _transfer_ground == Vector3.INF:
			var best_dy := INF
			for s in [-1,1]:
				var sp := _side_clear(s,.75)
				if sp != Vector3.INF and absf(sp.y-horse.position.y) < best_dy:
					best_dy = absf(sp.y-horse.position.y)
					_transfer_ground = sp
		if _transfer_ground == Vector3.INF: return false
	else:
		if interaction().is_empty() or not _horse_fits(horse.position,horse.rotation.y): return false
		_transfer_ground = original
	_transfer_side = 1 if horse.to_local(_transfer_ground).z > 0.0 else -1
	route.clear()
	manual_velocity = Vector3.ZERO
	_turn_sign = 0.0
	_escape_step = 0.0
	_stall_time = 0.0
	running = false
	face_route = false
	horse.speed = 0.0
	if not mounted:
		horse.set_ridden(true)
	hero.position = horse.position
	rider.ride_pose(horse)
	_seated = rider.transfer_frame(horse)
	hero.position = _transfer_ground
	hero.rotation.y = horse.rotation.y if mounted else original_yaw
	rider.reset_walk_pose()
	_standing = rider.transfer_frame(horse)
	hero.position = original
	hero.rotation.y = horse.rotation.y
	mounted = not mounted
	transfer_time = TRANSFER_SECONDS
	rider.transfer_pose(horse,_standing,_seated,0.0 if mounted else 1.0,_transfer_side)
	horse.set_ridden(false)
	horse.set_stirrup_weight(0.0 if mounted else 1.0)
	return true

func _advance_transfer(dt: float) -> void:
	transfer_time = maxf(0.0,transfer_time-dt)
	var progress := smoothstep(0.0,TRANSFER_SECONDS,transfer_time)
	if mounted: progress = 1.0-progress
	hero.position = _transfer_ground.lerp(horse.position,progress)
	if transfer_time > 0.0:
		horse.set_stirrup_weight(smoothstep(.03,.72,progress))
		rider.transfer_pose(horse,_standing,_seated,progress,_transfer_side)
		return
	if mounted:
		horse.set_ridden(true)
		rider.ride_pose(horse)
	else:
		rider.reset_walk_pose()
	_navigate(false)
	transfer_finished.emit()

func country_stop() -> String:
	if room or region or hero.position.z < 14: return ''
	for id in L.STOPS:
		if L.flat(hero.position).distance_to(L.STOPS[id][0]) < (1.45 if id in ['calare_grajd','calare_izvor'] else 2.45):
			return id
	return ''

func restore_position(row: Variant) -> void:
	if region or not _coordinates(row,2): return
	var candidate := ground.surface(Vector3(row[0],0,row[1]))
	if not L.LAND.has_point(L.flat(candidate)): return
	if not can_walk(candidate):
		var found := false
		for i in 12:
			var p := ground.surface(candidate + Vector3.RIGHT.rotated(Vector3.UP,i*TAU/12)*1.32)
			if not L.LAND.has_point(L.flat(p)) or not can_walk(p): continue
			candidate = p
			found = true
			break
		if not found: return
	hero.position = candidate
	rider.reset_walk_pose()
	_update_camera(1)
	_navigate(false)

func _update_camera(dt: float) -> void:
	if portrait or region or room or (not mounted and hero.position.z < 13.75):
		super._update_camera(dt)
		return
	var p := hero.position
	var boom := Vector3(sin(yaw),0,cos(yaw))
	var seated := (1.0 if mounted else 0.0)
	if transfer_time > 0.0:
		var remaining := smoothstep(0.0,TRANSFER_SECONDS,transfer_time)
		seated = 1.0-remaining if mounted else remaining
	var eye := lerpf(1.21,1.97,seated)
	var distance := zoom*cos(pitch)
	for i in range(1,ceili(distance*4)+1):
		var sample := p+boom*(i*.25)+Vector3.UP*(eye+i*.25*tan(pitch))
		if not _lens_clear(sample):
			distance = maxf(.20,i*.25-.32)
			break
	boom_length = minf(distance,lerpf(boom_length,distance,minf(dt*5,1.0)))
	lens.position = p+boom*boom_length+Vector3.UP*(eye+boom_length*tan(pitch))
	lens.look_at(p+Vector3.UP*lerpf(1.18,1.74,seated)-boom*.54)
	hero.body.visible = boom_length > .77
	horse.visible = true

func _lens_clear(sample: Vector3) -> bool:
	# clear_view tests a 6 cm slab. Probe above and below as well, or the lens slips through the
	# 30 cm slot between the stable lintel and the eaves into the wall above the door.
	if not ground.clear_view(sample) or not ground.clear_view(sample+Vector3.UP*.14): return false
	var low := sample-Vector3.UP*.14
	return low.y < ground.height(low)+.13 or ground.clear_view(low)

func set_portrait(on: bool) -> void:
	if transfer_time > 0.0: _advance_transfer(TRANSFER_SECONDS)
	horse.visible = true
	if on and mounted:
		_stop_mount()
		horse.reins([])
	super.set_portrait(on)
	if mounted:
		if on:
			rider.reset_walk_pose()
		else:
			hero.position = horse.position
			rider.ride_pose(horse)
			_update_camera(1)

func entrance() -> String:
	return '' if mounted else super.entrance()

func plot(end: Vector3, follow := false) -> bool:
	if transfer_time > 0.0: return false
	mount_pending = false
	if region or room: return super.plot(end,follow)
	var start := hero.position
	if start.z < 14 and end.z < 14: return super.plot(end,follow)
	if mounted and (end.z < 16 or not _route_point(L.flat(end))): return false
	var source := start
	var target := end
	var join := Vector3.ZERO
	if start.z < 14 or end.z < 14:
		var reference := end if start.z < 14 else start
		# Explicit destinations at the village mouths select their own crossing.
		for gate: Vector2 in L.GATES:
			if L.flat(end).distance_to(gate) < 4.5:
				reference = end
				break
		var gate: Vector2 = L.GATES[0] if absf(reference.x) < absf(reference.x-26) else L.GATES[1]
		join = L.point(gate-Vector2(0,1.25))
		if start.z < 14: source = join
		else: target = join
	var detour: Array[Vector2] = []
	if not mounted:
		for x in [-1.65,0.0,1.8]:
			for side in [-1,1]:
				detour.append(L.flat(horse.to_global(Vector3(x,0,side*.95))))
	var country_path := Routes.path(L.flat(source),L.flat(target),_route_point,detour)
	if country_path.is_empty(): return false
	if start.z < 14:
		if not super.plot(join,follow): return false
		route.append_array(country_path)
	elif end.z < 14:
		hero.position = join
		var ok := super.plot(end,follow)
		hero.position = start
		if not ok: return false
		country_path.append_array(route)
		route = country_path
	else:
		route = country_path
	face_route = false
	destination = end
	return true

func _route_point(q: Vector2) -> bool:
	if q.y < 14: return not mounted and can_walk(L.point(q))
	if mounted:
		return q.y>=16 and ride_ground.country.can_stand(q,.67,2.63)
	return can_walk(L.point(q,ride_ground.country.height(q)))
