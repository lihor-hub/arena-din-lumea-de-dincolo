extends RefCounted

const Fighter = preload('res://fighter.gd')
const SAMPLE_DISTANCE := .025

# Read-only query, after both rigs have moved and posed. Snapshot all pairs before resolving.
static func contact(attacker: Fighter, target: Fighter, blade_radius: float) -> Dictionary:
	if attacker.steel_interval.x < 0.0 or attacker.spent: return {}
	var interval := attacker.steel_interval
	var start := _segment_at(attacker.last_edge,attacker.edge,interval.x)
	var end := _segment_at(attacker.last_edge,attacker.edge,interval.y)
	return _sweep(start,end,target,blade_radius,blade_radius,interval)

# Projectile endpoints at segment start/end, which may be a partial tick on release.
static func flight(previous: Array[Vector3], current: Array[Vector3], target: Fighter, radius: float, blade_radius: float, interval := Vector2(0,1), can_guard := true) -> Dictionary:
	return _sweep(previous,current,target,radius,blade_radius,interval,can_guard)

static func _drift(start: Array[Vector3], end: Array[Vector3]) -> float:
	var a := start[1]-start[0]
	var b := end[1]-end[0]
	return start[0].distance_to(end[0])+absf(a.length()-b.length())+maxf(a.length(),b.length())*a.angle_to(b)

static func _edge(start: Array[Vector3], end: Array[Vector3], t: float) -> Vector3:
	return (start[1]-start[0]).slerp(end[1]-end[0],t)

static func _segment_at(start: Array[Vector3], end: Array[Vector3], t: float) -> Array[Vector3]:
	var base := start[0].lerp(end[0],t)
	return [base,base+_edge(start,end,t)]

static func _sweep(previous: Array[Vector3], current: Array[Vector3], target: Fighter, radius: float, blade_radius: float, interval: Vector2, can_guard := true) -> Dictionary:
	var guard := can_guard and target.blocking()
	var drift := _drift(target.last_edge,target.edge) if guard else 0.0
	for j in target.hurt.size():
		drift = maxf(drift,target.last_hurt[j].distance_to(target.hurt[j]))
	var count := maxi(1,ceili((_drift(previous,current)+drift*(interval.y-interval.x))/SAMPLE_DISTANCE))
	for i in count+1:
		var f := float(i)/count
		var tick := lerpf(interval.x,interval.y,f)
		var h := previous[0].lerp(current[0],f)
		var p := h+_edge(previous,current,f)
		if guard and tick+1.0e-6 >= target.steel_guard_from:
			var base := target.last_edge[0].lerp(target.edge[0],tick)
			var block: Variant = _touch(h,p,base,base+_edge(target.last_edge,target.edge,tick),radius+blade_radius)
			if block != null: return {'at':block,'guard':true,'fraction':tick}
		for j in Fighter.RADII.size():
			var k := j*2
			var a := target.last_hurt[k].lerp(target.hurt[k],tick)
			var b := target.last_hurt[k+1].lerp(target.hurt[k+1],tick)
			var hit: Variant = _touch(h,p,a,b,Fighter.RADII[j]+radius)
			if hit != null: return {'at':hit,'guard':false,'fraction':tick}
	return {}

static func _touch(a: Vector3,b: Vector3,c: Vector3,d: Vector3,r: float) -> Variant:
	var pair := Geometry3D.get_closest_points_between_segments(a,b,c,d)
	if pair[0].distance_squared_to(pair[1]) <= r*r: return pair[0]
	return null
