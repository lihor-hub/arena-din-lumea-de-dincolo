extends Node3D

# Sânziene street dressing for the central village: garlands of yellow bedstraw and poppies,
# swinging lanterns, a ribboned pole, festive stalls, a bonfire and a hora of four villagers.
# Placement is validated against the ground (roads, solids, sites, villagers), so nothing
# blocks a road, a spawn or an NPC. phase(): 'feast' | 'silence' | 'normal' | 'ending'.

const Folk = preload('res://folk.gd')
const DANCERS := ['hamlet', 'market', 'villager', 'hamlet']
const BLOOMS := ['f2c230', 'ffd94a', 'e8342e', 'f7f1df', 'c23a6a', 'f2c230']
const RIBBONS := ['c8202e', 'f2c230', '2f5aa8', 'f7f1df', '2f7d4a', 'd96a1e']
const RADIUS := 1.05

var valley: Node3D
var ground: Node3D
var mode := 'normal'
var clock := 0.0
var fire := 0.0
var fire_goal := 0.0
var lamp := 0.0
var lamp_goal := 0.0
var stutter := 0.0
var tempo := 1.0
var dancers: Array[Node3D] = []
var dance_centre := Vector3.ZERO
var dance_spin := 0.0
var swings: Array[Node3D] = []
var ribbons: Array[Node3D] = []
var flames: Array[Node3D] = []
var fire_lights: Array[OmniLight3D] = []
var lamp_lights: Array[OmniLight3D] = []
var lamp_glass: Array[StandardMaterial3D] = []
var celebration: Array[Node3D] = []
var sparks: CPUParticles3D
var petals: CPUParticles3D
var reserved: Array[Vector3] = []
var _mats := {}
var placed := {'stalls': 0, 'pole': false, 'garlands': 0}

func build(v: Node3D, dress: Callable) -> void:
	valley = v
	ground = v.get('ground') as Node3D
	process_priority = 1  # run after the Folk dancers so the hora pose wins
	_reserve()
	var sq: Vector3 = _site('square', Vector3(0, 0, 6))
	_garlands(sq)
	_bonfire_and_hora(sq, dress)
	_pole(sq)
	_stalls(sq)
	_petals(sq)
	phase('normal')

func phase(value: String, blackout:=false) -> void:
	mode = value
	stutter=0.0
	match value:
		'feast':
			fire_goal = 1.0
			lamp_goal = 1.0
			tempo = 1.0
		'ending':
			fire_goal = 1.25
			lamp_goal = 1.2
			tempo = 1.45
		'silence':
			# sudden extinguish: a short stutter, then dark
			if blackout: stutter = .55
			else:
				fire=0.0
				lamp=0.0
			fire_goal = 0.0
			lamp_goal = 0.0
			tempo = 0.0
		_:
			fire_goal = 0.0
			lamp_goal = .0
			tempo = 0.0
	var dancing := value in ['feast', 'ending', 'silence']
	for d in dancers: d.visible = dancing
	for n in celebration: n.visible = value != 'normal'
	if sparks: sparks.emitting = value in ['feast', 'ending']
	if petals:
		petals.emitting = value == 'ending'

func _process(dt: float) -> void:
	if not is_visible_in_tree(): return
	clock += dt
	if stutter > 0.0:
		stutter -= dt
		var blink := 1.0 if fmod(clock * 13.0, 1.0) > .5 else .15
		fire = blink * .8 * stutter / .55
		lamp = blink * stutter / .55
		if stutter <= 0.0:
			fire = 0.0
			lamp = 0.0
	else:
		fire = move_toward(fire, fire_goal, dt * (.9 if fire_goal > fire else 3.0))
		lamp = move_toward(lamp, lamp_goal, dt * (.8 if lamp_goal > lamp else 3.0))
	var flick := .85 + .1 * sin(clock * 11.0) + .06 * sin(clock * 27.0)
	for i in fire_lights.size():
		fire_lights[i].light_energy = 2.6 * fire * flick
		fire_lights[i].visible = fire > .01
	for i in flames.size():
		var f := flames[i]
		var s := fire * (.8 + .25 * sin(clock * (7.0 + i * 1.7) + i))
		f.visible = fire > .01
		if not f.visible: continue
		f.scale = Vector3(1.0, maxf(.001, s), 1.0)
		f.rotation.y = clock * (1.5 + i * .3)
	for l in lamp_lights:
		l.light_energy = 1.25 * lamp * (.92 + .08 * sin(clock * 5.0 + l.position.x))
		l.visible = lamp > .01
	for m in lamp_glass:
		m.emission_energy_multiplier = .15 + 2.4 * lamp
	var wind := 1.0 if mode != 'silence' else .2
	for i in swings.size():
		swings[i].rotation.x = sin(clock * 1.3 + i * 1.1) * .06 * wind
		swings[i].rotation.z = sin(clock * .9 + i * .7) * .035 * wind
	for i in ribbons.size():
		var r := ribbons[i]
		var base: float = r.get_meta('yaw')
		var lift := (.45 + .25 * sin(clock * 2.0 + i)) if mode in ['feast', 'ending'] else .08
		r.rotation = Vector3(0, base + clock * .5 * tempo, 0)
		(r.get_child(0) as Node3D).rotation.x = lift + .08 * sin(clock * 6.0 + i * 1.3)
	_hora(dt)

# ---------------------------------------------------------------- dressing

func _garlands(sq: Vector3) -> void:
	# pairs of posts across the street and around the square; skipped if a post would block
	var spans := [[Vector3(-3.0, 0, 8.6), Vector3(3.0, 0, 8.6)], [Vector3(-2.9, 0, 11.6), Vector3(2.9, 0, 11.6)],
		[Vector3(-3.0, 0, 8.6), Vector3(-3.6, 0, 4.4)], [Vector3(3.0, 0, 8.6), Vector3(4.4, 0, 4.6)],
		[Vector3(-3.6, 0, 4.4), Vector3(-4.6, 0, 1.0)], [Vector3(4.4, 0, 4.6), Vector3(4.8, 0, 0.6)]]
	var posts := {}
	for span in spans:
		var a: Vector3 = sq + span[0] - Vector3(0, 0, 6)
		var b: Vector3 = sq + span[1] - Vector3(0, 0, 6)
		if not (_post_ok(a) and _post_ok(b)): continue
		for p in [a, b]:
			var key := '%d,%d' % [roundi(p.x * 10), roundi(p.z * 10)]
			if not posts.has(key):
				posts[key] = true
				_post(p)
		_garland(a + Vector3.UP * 3.05, b + Vector3.UP * 3.05)
		placed.garlands += 1

func _post(p: Vector3) -> void:
	var wood := _mat('6b4a2e')
	_cyl(self, p + Vector3.UP * 1.6, .07, 3.2, wood)
	# carved band and a crown of bedstraw at the top
	for h in [1.0, 1.4, 1.8]:
		_cyl(self, p + Vector3.UP * h, .085, .05, _mat('c8202e' if h == 1.4 else 'e8c27a'))
	var crown := Node3D.new()
	add_child(crown)
	crown.position = p + Vector3.UP * 3.15
	for i in 10:
		var a := TAU * i / 10.0
		_ball(crown, Vector3(cos(a) * .16, 0, sin(a) * .16), Vector3.ONE * .09, _mat(BLOOMS[i % 3]))
	_ball(crown, Vector3.ZERO, Vector3(.24, .08, .24), _mat('4f7a3a'))
	_solid(p, .3, .3)

func _garland(a: Vector3, b: Vector3) -> void:
	var pivot := Node3D.new()
	add_child(pivot)
	var mid := (a + b) * .5
	pivot.position = mid
	swings.append(pivot)
	var n := int(a.distance_to(b) / .16)
	var sag := .55
	var green := _mat('3f6a34')
	for i in n + 1:
		var t := float(i) / n
		var p := a.lerp(b, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t) - mid
		_ball(pivot, p, Vector3(.13, .1, .13), green)
		if i % 2 == 0:
			_ball(pivot, p + Vector3(0, -.04, .05), Vector3.ONE * .075, _mat(BLOOMS[i % BLOOMS.size()]))
		if i % 3 == 1:
			# hanging ribbon tails
			var tail := _box(pivot, p + Vector3(0, -.28, 0), Vector3(.035, .5, .008), _mat(RIBBONS[i % RIBBONS.size()]))
			tail.rotation.z = .1 * sin(i)
	# lanterns along the garland
	var count := maxi(1, int(a.distance_to(b) / 2.2))
	for k in count:
		var t := (k + 1.0) / (count + 1.0)
		var p := a.lerp(b, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t) - mid
		_lantern(pivot, p + Vector3.DOWN * .12, k == 0 and lamp_lights.size() < 3)

func _lantern(parent: Node3D, p: Vector3, lit: bool) -> void:
	var holder := Node3D.new()
	parent.add_child(holder)
	holder.position = p
	swings.append(holder)
	_cyl(holder, Vector3(0, -.06, 0), .006, .12, _mat('2a2220'))
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color('ffcf7a')
	glass.emission_enabled = true
	glass.emission = Color('ffb04a')
	glass.emission_energy_multiplier = .2
	lamp_glass.append(glass)
	_ball(holder, Vector3(0, -.24, 0), Vector3(.2, .26, .2), glass)
	_cyl(holder, Vector3(0, -.12, 0), .07, .04, _mat('c8202e'))
	_cyl(holder, Vector3(0, -.37, 0), .06, .03, _mat('c8202e'))
	if lit:
		var l := OmniLight3D.new()
		l.light_color = Color('ffb862')
		l.omni_range = 5.5
		l.position = Vector3(0, -.3, 0)
		holder.add_child(l)
		lamp_lights.append(l)

func _pole(sq: Vector3) -> void:
	# the ribboned Sânziene pole with a great bedstraw crown
	var found := _scan(sq, .9, 1)
	if found.is_empty(): return
	var p: Vector3 = found[0]
	placed.pole = true
	_cyl(self, p + Vector3.UP * 2.4, .1, 4.8, _mat('8a6440'))
	for i in 7:
		var band := _cyl(self, p + Vector3.UP * (.6 + i * .55), .105, .12, _mat(RIBBONS[i % RIBBONS.size()]))
		band.rotation.z = .25
	var crown := Node3D.new()
	add_child(crown)
	crown.position = p + Vector3.UP * 4.75
	_cyl(crown, Vector3.ZERO, .5, .06, _mat('4f7a3a'))
	for i in 22:
		var a := TAU * i / 22.0
		_ball(crown, Vector3(cos(a) * .5, .04 * sin(i * 2.0), sin(a) * .5), Vector3.ONE * .12, _mat(BLOOMS[i % BLOOMS.size()]))
	for i in 6:
		var arm := Node3D.new()
		add_child(arm)
		arm.position = p + Vector3.UP * 4.7
		arm.set_meta('yaw', TAU * i / 6.0)
		var hinge := Node3D.new()
		arm.add_child(hinge)
		hinge.position = Vector3(0, 0, .45)
		_box(hinge, Vector3(0, -1.6, 0), Vector3(.07, 3.2, .01), _mat(RIBBONS[i]))
		ribbons.append(arm)
	_solid(p, .5, .5)

func _stalls(sq: Vector3) -> void:
	var built := 0
	for p in _scan(sq, 1.25, 3):
		var yaw := atan2(sq.x - p.x, sq.z - p.z)
		_stall(p, yaw, built)
		built += 1
		placed.stalls = built

func _stall(p: Vector3, yaw: float, kind: int) -> void:
	var stall := Node3D.new()
	add_child(stall)
	stall.position = p
	stall.rotation.y = yaw
	var wood := _mat('7a5534')
	var dark := _mat('4a3220')
	for x in [-.85, .85]:
		for z in [-.45, .45]:
			_cyl(stall, Vector3(x, 1.1, z), .045, 2.2, dark)
	_box(stall, Vector3(0, .82, .2), Vector3(1.9, .08, .7), wood)
	_box(stall, Vector3(0, .42, .5), Vector3(1.9, .8, .04), _mat('8a6440'))
	# carved front board with diamonds
	for i in 7:
		var d := _box(stall, Vector3(-.75 + i * .25, .5, .53), Vector3(.1, .1, .02), _mat(RIBBONS[i % 3]))
		d.rotation.z = PI * .25
	# striped awning
	for i in 8:
		var stripe := _box(stall, Vector3(-.84 + i * .24, 2.12, .1), Vector3(.24, .03, 1.3), _mat('c8202e' if i % 2 == 0 else 'f7f1df'))
		stripe.rotation.x = .22
	for i in 8:
		var flap := _box(stall, Vector3(-.84 + i * .24, 1.98, .76), Vector3(.24, .2, .02), _mat('c8202e' if i % 2 == 0 else 'f7f1df'))
		flap.rotation.x = .1
	# goods
	match kind:
		0:  # bread rings, honey and cheese
			for i in 5:
				var ring := MeshInstance3D.new()
				var t := TorusMesh.new()
				t.inner_radius = .05
				t.outer_radius = .12
				t.rings = 8
				t.ring_segments = 6
				ring.mesh = t
				ring.material_override = _mat('c98a48')
				stall.add_child(ring)
				ring.position = Vector3(-.7 + i * .34, .89, .2)
			for i in 3: _cyl(stall, Vector3(-.4 + i * .4, 1.0, -.05), .08, .2, _mat('e0a030'))
		1:  # painted pottery and flower crowns
			for i in 5: _cyl(stall, Vector3(-.7 + i * .34, .98, .15), .09 + .02 * (i % 2), .25, _mat(['a8552e', '2f5aa8', 'e9dcc0', 'a8552e', '2f7d4a'][i]))
			for i in 3:
				var crown := Node3D.new()
				stall.add_child(crown)
				crown.position = Vector3(-.5 + i * .5, 1.7, .62)
				for k in 8:
					var a := TAU * k / 8.0
					_ball(crown, Vector3(cos(a) * .13, sin(a) * .13, 0), Vector3.ONE * .07, _mat(BLOOMS[(k + i) % BLOOMS.size()]))
		_:  # embroidered towels and ribbons
			for i in 4:
				_box(stall, Vector3(-.6 + i * .4, 1.45, .6), Vector3(.22, .7, .01), _mat('f7f1df'))
				_box(stall, Vector3(-.6 + i * .4, 1.2, .61), Vector3(.22, .06, .01), _mat(RIBBONS[i]))
				_box(stall, Vector3(-.6 + i * .4, 1.65, .61), Vector3(.22, .04, .01), _mat(RIBBONS[(i + 2) % 6]))
	# a little lantern under the awning
	_lantern(stall, Vector3(.7, 1.95, .5), lamp_lights.size() < 4)
	_solid(p, 2.1, 2.1)

func _bonfire_and_hora(sq: Vector3, dress: Callable) -> void:
	var found := _scan(sq, RADIUS + .9, 1)
	if found.is_empty(): return
	var c: Vector3 = found[0]
	dance_centre = c
	# bonfire: stone ring, crossed logs, flames
	for i in 9:
		var a := TAU * i / 9.0
		_ball(self, c + Vector3(cos(a) * .42, .06, sin(a) * .42), Vector3(.18, .12, .15), _mat('6a6560'))
	for i in 4:
		var log := _cyl(self, c + Vector3(0, .14, 0), .05, .8, _mat('4a3220'))
		log.rotation = Vector3(PI * .5 - .5, TAU * i / 4.0, 0)
	for i in 3:
		var flame := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = .26 - i * .06
		cone.height = .8 - i * .15
		cone.radial_segments = 7
		flame.mesh = cone
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(['ff6a1e', 'ffa030', 'ffe080'][i])
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color.a = .85
		flame.material_override = m
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var holder := Node3D.new()
		add_child(holder)
		holder.position = c + Vector3(0, .18, 0)
		holder.add_child(flame)
		flame.position = Vector3(0, cone.height * .5, 0)
		flames.append(holder)
	var light := OmniLight3D.new()
	light.light_color = Color('ff9a48')
	light.omni_range = 7.0
	light.shadow_enabled = true
	add_child(light)
	light.position = c + Vector3.UP * 1.0
	fire_lights.append(light)
	sparks = CPUParticles3D.new()
	sparks.amount = 30
	sparks.lifetime = 1.8
	sparks.direction = Vector3.UP
	sparks.spread = 20
	sparks.gravity = Vector3(0, 1.2, 0)
	sparks.initial_velocity_min = .4
	sparks.initial_velocity_max = 1.1
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = .25
	sparks.mesh = _dot(.018, 'ffc060')
	add_child(sparks)
	sparks.position = c + Vector3.UP * .5
	_solid(c, 1.0, 1.0)
	# hora: four villagers holding hands around the fire
	for i in DANCERS.size():
		var person := Folk.new()
		add_child(person)
		person.build(DANCERS[i])
		if dress.is_valid(): dress.call(person)
		var prop: Node3D = person.get('prop')
		if prop: prop.visible = false
		dancers.append(person)
	_hora(0.0)

func _hora(dt: float) -> void:
	if dancers.is_empty(): return
	dance_spin += dt * .55 * tempo
	for i in dancers.size():
		var d := dancers[i]
		if not d.visible: continue
		var a := dance_spin + TAU * i / dancers.size()
		var step := sin(clock * 6.0 * maxf(tempo, .01) + i * PI)
		var r := RADIUS + (.1 if mode == 'silence' else 0.0)
		d.position = dance_centre + Vector3(cos(a) * r, 0, sin(a) * r)
		var body: Node3D = d.get('body')
		var arms: Array = d.get('arms')
		var elbows: Array = d.get('elbows')
		var legs: Array = d.get('legs')
		var head: Node3D = d.get('head')
		if mode == 'silence':
			# hands drop, everyone turns towards the dark north and shrinks back
			d.rotation.y = lerp_angle(d.rotation.y, PI, minf(1.0, dt * 5.0))
			if arms.size() == 2:
				(arms[0] as Node3D).rotation = Vector3(-.5, 0, -.3)
				(arms[1] as Node3D).rotation = Vector3(-.9, 0, .25)
				(elbows[0] as Node3D).rotation.x = -1.2
				(elbows[1] as Node3D).rotation.x = -1.6
			if body: body.position.y = 0.0
			if head: head.rotation.x = -.15
			continue
		var face := atan2(dance_centre.x - d.position.x, dance_centre.z - d.position.z)
		d.rotation.y = face
		if body: body.position.y = maxf(0.0, step) * .05 * tempo
		if arms.size() == 2:
			# arms out to the neighbours, swinging with the step
			var swing := .12 * sin(clock * 3.0 * tempo + i)
			(arms[0] as Node3D).rotation = Vector3(-.55 + swing, 0, -1.05)
			(arms[1] as Node3D).rotation = Vector3(-.55 - swing, 0, 1.05)
			(elbows[0] as Node3D).rotation.x = -.15
			(elbows[1] as Node3D).rotation.x = -.15
		if legs.size() == 2:
			(legs[0] as Node3D).rotation.x = .35 * step
			(legs[1] as Node3D).rotation.x = -.35 * step
		if head: head.rotation.y = .25 * sin(clock * 1.5 + i)

func _petals(sq: Vector3) -> void:
	petals = CPUParticles3D.new()
	petals.amount = 90
	petals.lifetime = 5.0
	petals.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	petals.emission_box_extents = Vector3(5.5, .3, 5.5)
	petals.direction = Vector3.DOWN
	petals.gravity = Vector3(.15, -.35, 0)
	petals.initial_velocity_min = .1
	petals.initial_velocity_max = .3
	petals.angular_velocity_min = -90
	petals.angular_velocity_max = 90
	var quad := QuadMesh.new()
	quad.size = Vector2(.06, .05)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color('ffd94a')
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	quad.material = m
	petals.mesh = quad
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color('ffd94a'), Color('e8342e'), Color('f7f1df')])
	petals.color_initial_ramp = ramp
	petals.emitting = false
	add_child(petals)
	petals.position = sq + Vector3(0, 4.5, 2.5)
	celebration.append(petals)

# ---------------------------------------------------------------- placement

func _site(id: String, fallback: Vector3) -> Vector3:
	var sites = valley.get('ground').get('_sites') if valley.get('ground') else null
	if sites is Dictionary and (sites as Dictionary).has(id): return (sites as Dictionary)[id]
	return fallback

func _reserve() -> void:
	reserved.clear()
	var sites = ground.get('_sites') if ground else null
	if sites is Dictionary:
		for p in (sites as Dictionary).values(): reserved.append(p)
	var people = valley.get('villagers')
	if people is Dictionary:
		for n in (people as Dictionary).values():
			if n is Node3D: reserved.append((n as Node3D).position)
	reserved.append(Vector3(0, 0, 10))  # START

func _free_ground(p: Vector3, margin: float) -> bool:
	if ground == null: return true
	if ground.has_method('can_stand') and not ground.can_stand(p): return false
	if ground.has_method('_on_road') and ground._on_road(p, margin): return false
	for r in reserved:
		if Vector2(p.x - r.x, p.z - r.z).length() < 1.5 + margin: return false
	return true

func _post_ok(p: Vector3) -> bool:
	return _free_ground(p, .45)

func _area_ok(p: Vector3, r: float) -> bool:
	for k in 9:
		var a := TAU * k / 8.0
		var q := p if k == 8 else p + Vector3(cos(a) * r, 0, sin(a) * r)
		if not _free_ground(q, .35): return false
	return true

func _scan(centre: Vector3, r: float, count: int) -> Array[Vector3]:
	# nearest free spots around the square on a .5 m grid; each pick is reserved
	var spots: Array[Vector3] = []
	for x in range(-22, 23):
		for z in range(-16, 23):
			var p := centre + Vector3(x * .5, 0, z * .5)
			var d := Vector2(p.x - centre.x, p.z - centre.z).length()
			if d > 3.2 and d < 11.0: spots.append(p)
	spots.sort_custom(func(a, b): return a.distance_squared_to(centre) < b.distance_squared_to(centre))
	var out: Array[Vector3] = []
	for p in spots:
		if out.size() >= count: break
		if _area_ok(p, r):
			out.append(p)
			for k in 5:
				var a := TAU * k / 4.0
				reserved.append(p if k == 4 else p + Vector3(cos(a), 0, sin(a)) * r)
	return out

func _solid(p: Vector3, w: float, d: float) -> void:
	if ground and ground.has_method('_solid'): ground._solid(p, w, d)

# ---------------------------------------------------------------- meshes

func _mat(color: String) -> StandardMaterial3D:
	if _mats.has(color): return _mats[color]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color)
	m.roughness = .85
	_mats[color] = m
	return m

func _dot(r: float, color: String) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2
	s.radial_segments = 4
	s.rings = 2
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(color)
	s.material = m
	return s

func _box(parent: Node3D, p: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	node.mesh = b
	node.material_override = mat
	if size.length() < .6: node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	node.position = p
	return node

func _cyl(parent: Node3D, p: Vector3, r: float, h: float, mat: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 8
	c.rings = 1
	node.mesh = c
	node.material_override = mat
	parent.add_child(node)
	node.position = p
	return node

func _ball(parent: Node3D, p: Vector3, size: Vector3, mat: Material) -> void:
	var node := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = .5
	s.height = 1.0
	s.radial_segments = 6
	s.rings = 3
	node.mesh = s
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	node.position = p
	node.scale = size
