extends Node3D

const Figures = preload('res://wildlife/figures.gd')
const DEER := 0
const HARE := 1
const RAVEN := 2
const REST := 0
const ROAM := 1
const ALERT := 2
const FLIGHT := 3
const BOLT := 4
const AWAKE := 46.0
const HABITATS := [
	[DEER, Vector2(-45,-28),3], [DEER, Vector2(-63,-40),3],
	[DEER, Vector2(49,-28),3], [DEER, Vector2(91,-34),3], [DEER, Vector2(128,-42),3],
	[HARE, Vector2(-40,-39),2], [HARE, Vector2(-65,-25),2], [HARE, Vector2(-73,-46),2],
	[HARE, Vector2(42,-19),2], [HARE, Vector2(72,-30),2], [HARE, Vector2(100,-19),2], [HARE, Vector2(122,-35),2],
	[RAVEN,Vector2(-53,-46),5], [RAVEN,Vector2(66,-27),4], [RAVEN,Vector2(116,-37),5],
]

class Animal:
	var kind := 0
	var herd := 0
	var stag := false
	var index := 0
	var home := Vector3.ZERO
	var pos := Vector3.ZERO
	var target := Vector3.ZERO
	var trail := Vector3.ZERO
	var trail_age := 90.0
	var heading := 0.0
	var seed := 0.0
	var phase := 0.0
	var speed := 0.0
	var elapsed := 0.0
	var duration := 0.0
	var air := 0.0
	var takeoff := 0.0
	var state := REST
	var model: Dictionary = {}

var _ground: Node3D
var _animals: Array[Animal] = []
var _alarms: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _hero := Vector3.ZERO

func build(ground: Node3D) -> void:
	_ground = ground
	for old in get_children():
		remove_child(old)
		old.queue_free()
	_animals.clear()
	_alarms.clear()
	_rng.seed = 178131
	for d in HABITATS.size():
		var band: Array = HABITATS[d]
		var site := Vector3(band[1].x,0,band[1].y)
		for i in int(band[2]):
			var angle := i*2.399 + d*.233
			var separation := .89+i*.31 if band[0] == RAVEN else 1.12+i*.68
			var p := _find_ground(site+Vector3(sin(angle),0,cos(angle))*separation,3.8)
			if not p.is_finite():
				continue
			var a := Animal.new()
			a.kind = band[0]
			a.herd = d
			a.index = i
			a.stag = a.kind == DEER and i == 0
			a.home = p
			a.pos = p
			a.target = p
			a.heading = angle
			a.seed = _rng.randf()*TAU
			a.phase = a.seed
			a.duration = _rng.randf_range(1.0,6.1)
			_animals.append(a)

func update_world(hero_position: Vector3, dt: float) -> void:
	if not is_instance_valid(_ground) or dt <= 0.0:
		return
	_hero = hero_position
	dt = minf(dt,.085)
	# One spooked animal can startle nearby members of its own group.
	_alarms.clear()
	for a in _animals:
		if a.state not in [BOLT,FLIGHT] and _horizontal_sq(a.pos,hero_position) < _startle(a)*_startle(a):
			_alarms[a.herd] = a.pos
	for a in _animals:
		a.trail_age += dt
		if _horizontal_sq(a.pos,hero_position) > AWAKE*AWAKE:
			if not a.model.is_empty():
				a.model.root.hide()
			continue
		if a.model.is_empty():
			a.model = Figures.make(a.kind,a.stag)
			var figure: Node3D = a.model.root
			add_child(figure)
		else:
			a.model.root.show()
		_tick(a,dt)
		_pose(a,dt)

func observe(p: Vector3) -> String:
	var nearest: Animal
	var sign: Animal
	var best := INF
	var clue := 18.0
	for a in _animals:
		var meters := p.distance_squared_to(a.pos)
		var range_sq := 196.0 if a.kind == RAVEN else (81.0 if a.kind == DEER else 38.0)
		if meters < minf(best,range_sq) and not a.model.is_empty() and a.model.root.visible:
			nearest = a
			best = meters
		var distance := p.distance_squared_to(a.trail)
		if a.trail_age < 28.0 and distance < clue:
			sign = a
			clue = distance
	if nearest != null:
		match nearest.kind:
			DEER:
				if nearest.state in [ALERT,BOLT]:
					return 'Cerbii au prins de veste. Unul țâșnește printre trunchiuri.'
				return 'Un cerb rupe fire de iarbă și, din când în când, ridică botul să asculte.' if nearest.stag else 'O căprioară paște la marginea luminișului. Își mișcă urechile la orice foșnet.'
			HARE:
				return 'Iepurele a încremenit o clipă, apoi a sărit în desiș.' if nearest.state in [ALERT,BOLT] else 'Un iepure își spală botul cu lăbuțele, chiar lângă potecă.'
			RAVEN:
				return 'Corbii se ridică unul după altul și se strâng deasupra copacilor.' if nearest.state == FLIGHT else 'Corbii ciugulesc printre frunze. Unul stă de pază, cu capul într-o parte.'
	if sign != null:
		return ['Urme proaspete de copite. Cerbii au luat-o spre desiș.', 'Patru urme mici în pământul moale. Pe aici a sărit un iepure.', 'O pană neagră a rămas prinsă între frunze.'][sign.kind]
	return ''

func _startle(a: Animal) -> float:
	return [7.6,4.7,7.2][a.kind]

func _horizontal_sq(a: Vector3,b: Vector3) -> float:
	return Vector2(a.x-b.x,a.z-b.z).length_squared()

func _ground_height(p: Vector3) -> float:
	return float(_ground.call('height',p))

func _can_stand(p: Vector3) -> bool:
	return bool(_ground.call('can_stand',p))

func _find_ground(p: Vector3, radius: float) -> Vector3:
	for j in 17:
		var a := j*2.399
		var r := sqrt(j/16.0)*radius
		var q := p+Vector3(sin(a)*r,0,cos(a)*r)
		if _can_stand(q):
			q.y = _ground_height(q)
			return q
	return Vector3.INF

func _enter(a: Animal, state: int, duration: float) -> void:
	a.state = state
	a.elapsed = 0.0
	a.duration = duration

func _tick(a: Animal, dt: float) -> void:
	a.elapsed += dt
	var distance := _horizontal_sq(a.pos,_hero)
	var alarm := _alarms.has(a.herd)
	var direct := distance < _startle(a)*_startle(a)
	var startled := direct or (alarm and _horizontal_sq(a.pos,_alarms[a.herd]) < 42.0)
	if startled and a.state not in [ALERT,BOLT,FLIGHT]:
		a.trail = a.pos
		a.trail_age = 0.0
		_enter(a,ALERT,.13+a.index*.11 if a.kind==RAVEN else (.53 if a.kind==DEER else .30))
	match a.state:
		REST:
			a.speed = move_toward(a.speed,0,dt*6.0)
			if a.elapsed > a.duration:
				var angle := _rng.randf()*TAU
				var radius := _rng.randf_range(1.1,4.3) if a.kind == DEER else _rng.randf_range(.7,2.4)
				var place := _find_ground(a.home+Vector3(sin(angle)*radius,0,cos(angle)*radius),1.5)
				if place.is_finite():
					a.target = place
					_enter(a,ROAM,4.4)
				else:
					a.duration += 3.0
		ROAM:
			var toward := a.target-a.pos
			var speed: float = [1.01,1.35,.61][a.kind]
			if _horizontal_sq(a.pos,a.target)<.22 or a.elapsed>a.duration:
				_enter(a,REST,_rng.randf_range(2.4,6.8))
			else:
				_step(a,toward,speed,dt)
		ALERT:
			a.speed = move_toward(a.speed,0,dt*9.0)
			_face(a,_hero-a.pos,dt*5.0)
			if a.elapsed >= a.duration:
				if a.kind == RAVEN:
					var away := a.pos-_hero
					a.heading = atan2(away.x,away.z)+.24*sin(a.seed)
					a.takeoff = a.pos.y
					_enter(a,FLIGHT,6.0+a.index*.43)
				else:
					_enter(a,BOLT,1.43 if a.kind==HARE else 2.45)
		BOLT:
			var away := a.pos-_hero
			away.y = 0
			if away.length_squared() < .001:
				away = Vector3(sin(a.seed),0,cos(a.seed))
			away = away.rotated(Vector3.UP,.23*sin(a.seed)+.16*sin(a.elapsed*2.0))
			if a.elapsed > a.duration and distance > 75.0:
				_enter(a,REST,2.1)
				a.home = a.pos.lerp(a.home,.31)
			else:
				_step(a,away,4.5 if a.kind==HARE else 5.2,dt)
		FLIGHT:
			_fly(a,dt)

func _face(a: Animal, d: Vector3, amount: float) -> void:
	if Vector2(d.x,d.z).length_squared() > .0001:
		a.heading = lerp_angle(a.heading,atan2(d.x,d.z),clampf(amount,0,1))

func _step(a: Animal, direction: Vector3, pace: float, dt: float) -> void:
	var wanted := Vector3(direction.x,0,direction.z).normalized()
	if wanted == Vector3.ZERO:
		return
	var velocity := move_toward(a.speed,pace,dt*(9.3 if a.state==BOLT else 4.3))
	var bias := -1.0 if sin(a.seed)>0 else 1.0
	for turn in [0.0,bias*.49,-bias*.49,bias*1.07,-bias*1.07,bias*1.56,-bias*1.56,bias*2.28,-bias*2.28]:
		var dir := wanted.rotated(Vector3.UP,turn)
		var q := a.pos+dir*velocity*dt
		if not _can_stand(q) or not _can_stand(a.pos.lerp(q,.51)):
			continue
		q.y = _ground_height(q)
		if absf(q.y-a.pos.y) > maxf(.12,.75*velocity*dt):
			continue
		a.pos = q
		a.speed = velocity
		_face(a,dir,dt*(10.0 if a.state==BOLT else 6.0))
		return
	a.speed = 0.0
	if a.state == ROAM:
		_enter(a,REST,.56+absf(sin(a.seed))*1.56)

func _fly(a: Animal, dt: float) -> void:
	# Fan out on take-off, circle over the clearing, then return to the roost.
	if a.elapsed >= a.duration and _horizontal_sq(a.home,_hero) < 51.0:
		var retreat := Vector3(a.pos.x-_hero.x,0,a.pos.z-_hero.z).normalized()
		if retreat.is_zero_approx(): retreat = Vector3(sin(a.heading),0,cos(a.heading))
		var candidate := _find_ground(a.home+retreat*9.5,2.6)
		if candidate.is_finite() and _horizontal_sq(candidate,_hero)>51.0:
			a.home = candidate
		else:
			a.duration += 1.6
	var home := a.home-a.pos
	var distance := Vector2(home.x,home.z).length()
	if a.elapsed < .92:
		a.heading += dt*(.24+.18*sin(a.seed))
	elif a.elapsed < a.duration:
		a.heading += dt*(.84+.09*cos(a.seed))
	else:
		_face(a,home,dt*2.7)
	var landing := a.elapsed >= a.duration and distance<1.6 and _horizontal_sq(a.home,_hero)>51.0 and _can_stand(a.home)
	var speed := 4.2 + .65*sin(a.seed)
	var dir := Vector3(sin(a.heading),0,cos(a.heading))
	if landing:
		a.pos = a.pos.lerp(a.home,dt*3.3)
		a.takeoff = lerpf(a.takeoff,a.home.y,dt*4.2)
		a.air = move_toward(a.air,0,dt*3.01)
		if a.air < .05:
			a.pos = a.home
			a.speed = 0.0
			_enter(a,REST,3.7+a.index*.33)
			return
	else:
		var q := a.pos+dir*speed*dt
		q.x = clampf(q.x,-84.5,144.5)
		q.z = clampf(q.z,-61.5,-10.5)
		a.pos = q
		a.takeoff = maxf(a.takeoff,_ground_height(q))
		a.air = move_toward(a.air,3.38+.53*sin(a.seed)+.52*(a.index%3),dt*4.1)
	a.pos.y = a.takeoff+a.air
	a.speed = speed

func _pose(a: Animal, dt: float) -> void:
	var f := a.model
	var root: Node3D = f.root
	var body: Node3D = f.body
	root.position = a.pos
	root.rotation.y = a.heading
	var moving := smoothstep(.02,1.0,a.speed)
	a.phase += dt*(3.25+a.speed*2.06 if a.kind!=RAVEN else 7.5+a.speed*1.17)
	var step := sin(a.phase)
	if a.kind == DEER:
		var running := a.state==BOLT
		body.position.y = moving*(.015+.054*absf(step))*(1.9 if running else 1.0)
		body.rotation.x = moving*step*(.083 if running else .027)
		var graze := (.48+.42*smoothstep(-.30,.58,sin(a.elapsed*.69+a.seed))) if a.state==REST else (-.17 if a.state==ALERT else .07+step*.055)
		f.head.rotation.x = lerp_angle(f.head.rotation.x,graze,dt*4.8)
		f.head.rotation.y = .10*sin(a.elapsed*1.6+a.seed)*(1.0-moving)
		for i in 4:
			var phase := a.phase+(float(i)*.78 if running else (PI if i in [1,2] else 0.0))
			f.limbs[i].rotation.x = moving*sin(phase)*(.73 if running else .34)
			f.knees[i].rotation.x = moving*maxf(0.0,-sin(phase+.55))*(.96 if running else .56)*(-1.0 if i<2 else 1.0)
		for i in 2:
			f.ears[i].rotation.y = .24*sin(a.phase*.73+i*2.9+a.seed)*(1.0-moving*.49)
	elif a.kind == HARE:
		var hop := pow(maxf(0.0,step),1.45)
		body.position.y = moving*hop*(.24 if a.state==BOLT else .115)
		body.rotation.x = moving*-.21*cos(a.phase)
		for i in 2:
			f.limbs[i].rotation.x = moving*.69*sin(a.phase+i*.38)
			f.ears[i].rotation.x = .18*sin(a.phase*.77+i*.60)+moving*.52
			f.ears[i].rotation.z = .08*sin(a.elapsed*2.37+i*1.90)
	else:
		var airborne := a.state==FLIGHT
		body.rotation.x = -.12 if airborne else .16*sin(a.elapsed*2.8+a.seed)
		body.position.y = .028*maxf(0.0,step)*moving if not airborne else .05*sin(a.phase)
		for i in 2:
			var side := -1.0 if i==0 else 1.0
			var fold := .88*side
			var beat := side*(.18+.68*sin(a.phase+i*.08))
			f.limbs[i].rotation.z = lerp_angle(f.limbs[i].rotation.z,beat if airborne else -fold,dt*14.0)
			f.limbs[i].rotation.y = lerp_angle(f.limbs[i].rotation.y,0 if airborne else side*1.14,dt*12.0)
