extends 'res://living/craft.gd'
## Grigore, at his stop inside the stable, sweeps chaff toward the door with a twig broom.
## He does not groom: Murg's home is outside the wall and the eaves keep the horse out.
## When the horse is actually parked by the stable (not ridden, not moving), the next
## round is the feed preparation: broom against the tack post, nosebag off its peg, two
## scoops of oats from the barrel, a shake, and the full bag back on the peg, ready for
## when he takes it out. Nothing is fed through the wall and nothing is saved.
##
## Station frame = Grigore's own at the anchor: +z towards the door, +x his right hand.
## The barrel stands ahead of him and a little left, so he scoops facing the door; the tack post
## is behind his right shoulder. Nothing taller than the barrel stands between him and the door.

const SWEEP := 4.8
const STROKE := 1.2
const FEED := 10.0
const BARREL := Vector3(-.33, 0, .28)
const BARREL_H := .92
const OATS_Y := .84
const POST := Vector3(.47, 0, -.22)
const PEG := Vector3(.385, 1.25, -.335)
# Which way he faces, from the door: the post on his right, the barrel on his left.
const AT_POST := .90
const AT_BARREL := -.40
const TWIST := .30
const BROOM_HEAD := .34
const BROOM_LEN := 1.52
const GRIP := 1.02
const PRESENT := 12.0
const DIPS := [[2.95, 3.40, 3.70, 4.15, 4.45], [4.50, 4.95, 5.25, 5.70, 6.00]]
# From and to, for each stroke: a fan from his right side across the light of the door.
const STROKES := [[Vector3(.50, 0, .60), Vector3(-.02, 0, .60)], [Vector3(.56, 0, .52), Vector3(.02, 0, .66)],
	[Vector3(.46, 0, .68), Vector3(-.04, 0, .62)], [Vector3(.54, 0, .58), Vector3(.06, 0, .68)]]
const LEFT := 0
const RIGHT := 1
# Points of the wrist frame that touch the handle, the bag strap and the scoop.
const FIST := Vector3(0, -.06, 0)
const STRAP := Vector3(0, -.08, 0)
const SCOOP := Vector3(0, -.07, 0)
const HELD_BAG := Vector3(.13, .97, .34)
# Greeting with his hands full, in the frame of his body: the bag low at his side with its mouth
# up, the scoop level at his waist, the broom planted by his right foot.
const BAG_AT_SIDE := Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, .9394, -.3429), Vector3(0, .3429, .9394)), Vector3(.30, .93, .15))
const SCOOP_AT_SIDE := Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, .6216, -.7833), Vector3(0, .7833, .6216)), Vector3(-.27, .99, .28))
const HANG_LEFT := Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, .9801, -.1987), Vector3(0, .1987, .9801)), Vector3(-.29, .84, .07))

var horse_present := Callable()
## World (x, z) → visible floor height (the stable's packed-earth floor).
var floor_height := Callable()
var feeding := false
var bag_full := false
var fill := 0.0
var broom := Node3D.new()
var bag := Node3D.new()
var oats := Node3D.new()
var scoop := Node3D.new()
var grain := Node3D.new()
var rounds := 0
var residual := {}
var _work_broom := Transform3D()
var _along := GRIP
var _grips: Array[Transform3D] = [Transform3D(), Transform3D()]
var _drawn_fill := 0.0

func build(grigore: Folk, presence: Callable) -> void:
	name = 'TrebileGrajdului'
	horse_present = presence
	position = grigore.position
	rotation.y = grigore.rotation.y
	setup(grigore, rotation.y)
	_dress()
	reset()

func reset() -> void:
	super.reset()
	feeding = false
	bag_full = false
	fill = 0.0

## Out of sight he puts the bag to use: the next visit finds him at the start of a round.
func _sleep() -> void:
	reset()

func cycle() -> float: return FEED if feeding else SWEEP

## Hero walking blocker for the barrel and the post; Grigore keeps his own farm block.
func footprints() -> Array:
	return [[_flat(BARREL), .30], [_flat(POST), .14]]

func _flat(p: Vector3) -> Vector2:
	var g := to_global(p)
	return Vector2(g.x, g.z)

func heading(t: float) -> float:
	if not feeding: return 0.0
	return AT_POST * _by_post(t) + AT_BARREL * _by_barrel(t)

func _by_post(t: float) -> float:
	return bump(t, .30, 1.20, 2.40, 3.05) + bump(t, 6.60, 7.25, 8.40, 9.30)

func _by_barrel(t: float) -> float:
	return bump(t, 2.40, 3.05, 6.60, 7.25)

# ---------- events ----------

func _events(from: float, to: float) -> void:
	if not feeding:
		for k in 4:
			var at := k * STROKE + .30
			if from < at and to >= at: contact('broom%d' % k, to_global(_broom_head(at)), 'swish', 1.0 + .04 * (k % 2), -5.0)
	else:
		for beat in [[1.75, 'post', ''], [2.30, 'peg', ''], [3.40, 'dip0', ''], [3.75, 'pour0', 'grain'],
				[4.95, 'dip1', ''], [5.30, 'pour1', 'grain'], [7.65, 'hang', ''], [8.40, 'broom', '']]:
			if from < beat[0] and to >= beat[0]:
				contact(beat[1], to_global(BARREL + Vector3.UP * OATS_Y), beat[2], 1.0, -7.0)
				if beat[1] == 'pour0': fill = .55
				if beat[1] == 'pour1': fill = 1.0
				if beat[1] == 'hang': bag_full = true
	if to >= cycle():
		rounds += 1
		var next: bool = not bag_full and horse_present.is_valid() and horse_present.call()
		if feeding != next:
			feeding = next
			time = 0.0

# ---------- pose ----------

func _process(dt: float) -> void:
	work_yaw = rotation.y + heading(time)
	super._process(dt)

func pose(t: float) -> void:
	if not feeding: _sweep_pose(t)
	else: _feed_pose(t)

func _broom_head(t: float) -> Vector3:
	var k := int(t / STROKE) % STROKES.size()
	var u := fmod(t, STROKE) / STROKE
	var a: Vector3 = STROKES[k][0]
	var b: Vector3 = STROKES[k][1]
	var p := a.lerp(b, smoothstep(0, .62, u))
	var rise := 0.0
	if u >= .62:
		var r := smoothstep(.62, 1, u)
		p = b.lerp(STROKES[(k + 1) % STROKES.size()][0], r)
		rise = .05 * sin(PI * r)
	p.y = _floor(p) + rise
	return p

func _broom_at(head: Vector3, top: Vector3) -> Transform3D:
	var up := (top - head).normalized()
	var ahead := Vector3.BACK - up * up.dot(Vector3.BACK)
	var z := ahead.normalized()
	return Transform3D(Basis(up.cross(z), up, z), head)

func _grip_frame(handle: Basis) -> Basis:
	# The handle runs through the fist (wrist z), knuckles turned forward.
	return Basis(handle.x, -handle.z, handle.y).orthonormalized()

func _hold_broom(side: int, along: float, pose: Transform3D) -> float:
	return hand(side, _on_broom(along, pose), FIST, _pole(side))

func _on_broom(along: float, pose: Transform3D) -> Transform3D:
	return Transform3D(_grip_frame(pose.basis), pose * (Vector3.UP * along))

func _pole(side: int) -> Vector3:
	return Vector3((side * 2 - 1) * .35, -1, -.7)

## Planted by his right foot, in the frame of a body that faces the door.
func _upright() -> Transform3D:
	return _broom_at(Vector3(.32, 0, .18), Vector3(.30, 1.0, .15))

func _on_floor(pose: Transform3D) -> Transform3D:
	pose.origin.y += _floor(pose.origin)
	return pose

func _floor(local: Vector3) -> float:
	if not floor_height.is_valid(): return 0.0
	var g := to_global(Vector3(local.x, 0, local.z))
	return float(floor_height.call(Vector2(g.x, g.z))) - global_position.y

func _sweep_top(t: float) -> Vector3:
	return Vector3(.10 - .06 * sin(TAU * t / STROKE), 1.20, .14)

func _sweep_look(t: float) -> Vector3:
	return _broom_head(t) + Vector3.UP * .1

func _sweep_pose(t: float) -> void:
	var u := fmod(t, STROKE) / STROKE
	lean(.22 + .05 * sin(TAU * u), -.20 + .30 * smoothstep(0, .62, u) * (1.0 - smoothstep(.62, 1.0, u)))
	var head := _broom_head(t)
	var top := _sweep_top(t)
	var length := head.distance_to(top)
	_work_broom = _broom_at(head, top)
	_along = length - .30
	keep = [actor.arms[RIGHT], actor.elbows[RIGHT], actor.wrists[RIGHT]]
	residual['top'] = _hold_broom(LEFT, length, _work_broom)
	residual['low'] = _hold_broom(RIGHT, _along, _work_broom)
	broom.transform = _work_broom
	look(to_global(_sweep_look(t)), .7)

func _feed_pose(t: float) -> void:
	# Joined to the sweeping at both ends: `sweeping` is 1 in the first frame and in the last.
	var sweeping := 1.0 - bump(t, 0.0, .75, 9.25, FEED)
	var body := _facing(work_yaw)
	lean(lerpf(.12 + .16 * bump(t, 2.6, 3.0, 6.2, 6.7), .22, sweeping), lerpf(TWIST * _by_post(t), -.20, sweeping))
	# Broom: stood up as he turns, leaned on the post, and back the same way.
	var head := _broom_head(0)
	var top := _sweep_top(0)
	var against := _broom_at(Vector3(.53, 0, -.03), Vector3(.505, 1.40, -.165))
	var leaning := bump(t, .45, 1.65, 8.20, 9.30)
	_work_broom = _on_floor((body * _upright()).interpolate_with(against, leaning))
	_work_broom = _work_broom.interpolate_with(_broom_at(head, top), sweeping)
	_along = lerpf(GRIP, head.distance_to(top) - .30, sweeping)
	broom.transform = _work_broom
	var on_broom := _on_broom(_along, _work_broom)
	# Bag: on its peg, then open under the scoop, then back on the peg.
	var out := bump(t, 2.32, 2.95, 6.95, 7.62)
	var shake := .025 * sin(t * 28.0) * bump(t, 6.2, 6.3, 6.75, 6.9)
	var bag_at := PEG.lerp(body * HELD_BAG, out) + Vector3.UP * (shake + .05 * sin(PI * out))
	var on_bag := Transform3D(body.basis * Basis(Vector3.RIGHT, -1.0), bag_at)
	var to_bag := bump(t, 1.80, 2.28, 7.67, 8.15)
	var right := on_broom.interpolate_with(on_bag, to_bag)
	right.origin += Vector3(-.14, 0, .06) * sin(PI * to_bag)  # round the near side of the post
	residual['bag' if to_bag == 1.0 else 'broom'] = hand(RIGHT, right, FIST.lerp(STRAP, to_bag), _pole(RIGHT))
	# Scoop: lifted from the oats, dipped twice, poured over the open bag, laid back.
	var above := BARREL + Vector3(.04, OATS_Y + .21, .02)
	var dip := BARREL + Vector3(.02, OATS_Y + .06, .03)
	var pour := body * (HELD_BAG + Vector3(-.10, .13, -.09))
	var rest := _scoop_rest()
	var spot := rest.origin.lerp(above, bump(t, 2.75, 2.95, 6.0, 6.45))
	for d: Array in DIPS:
		if t >= d[0] and t < d[4]:
			spot = above.lerp(dip, smoothstep(d[0], d[1], t))
			spot = spot.lerp(pour, smoothstep(d[1] + .05, d[2], t)) + Vector3.UP * .10 * sin(PI * smoothstep(d[1], d[2], t))
			spot = spot.lerp(above, smoothstep(d[3] + .05, d[4], t))
	var on_scoop := Transform3D(Basis(Vector3.UP, AT_BARREL) * Basis(Vector3.FORWARD, tilt_now(t)) * Basis(Vector3.RIGHT, -.9), spot)
	var left := (body * HANG_LEFT).interpolate_with(on_scoop, bump(t, 2.15, 2.72, 6.52, 7.1))
	left = left.interpolate_with(_on_broom(head.distance_to(top), _broom_at(head, top)), sweeping)
	residual['scoop' if _scooping(t) else 'left'] = hand(LEFT, left, SCOOP.lerp(FIST, sweeping), _pole(LEFT))
	_grips = [left, right]
	keep = []
	if t < 1.80 or t >= 2.30 and t < 7.65 or t >= 8.15: keep.append_array([actor.arms[RIGHT], actor.elbows[RIGHT], actor.wrists[RIGHT]])
	if _scooping(t): keep.append_array([actor.arms[LEFT], actor.elbows[LEFT], actor.wrists[LEFT]])
	var sweep_look := _sweep_look(0)
	look(to_global(glance(t, [[0.0, sweep_look], [.35, against * (Vector3.UP * 1.1)], [1.75, PEG], [2.45, BARREL + Vector3.UP * OATS_Y],
		[3.55, pour], [4.35, BARREL + Vector3.UP * OATS_Y], [5.10, pour], [6.60, PEG], [7.75, against * (Vector3.UP * 1.1)], [9.0, sweep_look]])), .75)

func _scoop_rest() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, AT_BARREL) * Basis(Vector3.RIGHT, -.9), BARREL + Vector3(.03, OATS_Y + .07, .02))

func _scooping(t: float) -> bool:
	return feeding and t >= 2.75 and t < 6.50

## Whatever is in his hands turns to the hero with him.
func _carry(w: float) -> void:
	var with_broom := not feeding or time < 1.80 or time >= 8.15
	if with_broom:
		broom.transform = carried(_work_broom, _upright(), w)
		# Set down on the floor where he stands, lifted a little on the way.
		var stand := broom.transform.origin
		broom.transform.origin.y = lerpf(_floor(stand), stand.y, w) + .05 * sin(PI * w)
		_hold_broom(RIGHT, lerpf(GRIP, _along, w), broom.transform)
	elif actor.arms[RIGHT] in keep:
		hand(RIGHT, carried(_grips[RIGHT], BAG_AT_SIDE, w), STRAP, _pole(RIGHT))
	if _scooping(time):
		hand(LEFT, carried(_grips[LEFT], SCOOP_AT_SIDE, w), SCOOP, _pole(LEFT))

static func bump(t: float, a: float, b: float, c: float, d: float) -> float:
	return smoothstep(a, b, t) * (1.0 - smoothstep(c, d, t))

# ---------- props ----------

func _tools() -> Array[Node3D]: return [broom, bag, scoop]

func _props(t: float, dt: float) -> void:
	var full := fill if feeding else 1.0 if bag_full else 0.0
	_drawn_fill = move_toward(_drawn_fill, full, dt * 1.6) if dt > 0.0 else full
	var bagged := feeding and t >= 2.30 and t < 7.65
	if bagged:
		# It hangs plumb from his fist by the strap, however he turns his wrist.
		var out := smoothstep(2.30, 2.95, t) * (1.0 - smoothstep(6.95, 7.62, t))
		bag.transform = Transform3D(Basis(Vector3.UP, lerp_angle(_peg_yaw(), _yaw - rotation.y, out)), to_local(actor.wrists[RIGHT].global_transform * STRAP))
	else: bag.transform = Transform3D(Basis(Vector3.UP, _peg_yaw()), PEG)
	bag.scale = Vector3(1.0, 1.0, .45 + .55 * _drawn_fill)
	if _scooping(t):
		var fist: Node3D = actor.wrists[LEFT]
		scoop.global_transform = Transform3D(fist.global_basis.orthonormalized(), fist.global_transform * SCOOP)
	else: scoop.transform = _scoop_rest()
	# A short stream of oats only while the scoop is tipped over the bag.
	grain.visible = arms == 1.0 and DIPS.any(func(d: Array) -> bool: return t > d[2] + .22 and t < d[3] + .05)
	if grain.visible: grain.global_position = scoop.global_transform * Vector3(0, -.02, .09)

## The flat of the bag against the post; it swings to face him as he lifts it off.
func _peg_yaw() -> float:
	var away := PEG - POST
	return atan2(-away.x, -away.z)

func tilt_now(t: float) -> float:
	for d: Array in DIPS:
		if t >= d[2] and t < d[4]: return 1.7 * smoothstep(d[2], d[3], t) * (1.0 - smoothstep(d[3] + .05, d[4], t))
	return 0.0

func _dress() -> void:
	_drum.height = 1.0
	_drum.top_radius = .5
	_drum.bottom_radius = .5
	# Feed barrel with two iron hoops, oats a hand below the rim.
	var b := BARREL
	b.y = _floor(b)
	piece(self, b + Vector3(0, BARREL_H * .5, 0), Vector3(.40, BARREL_H, .40), '6b4a2e', true)
	for y in [.14, BARREL_H - .12]: piece(self, b + Vector3(0, y, 0), Vector3(.415, .035, .415), '3a3631', true)
	add_child(oats)
	oats.position = b + Vector3(0, OATS_Y, 0)
	piece(oats, Vector3.ZERO, Vector3(.36, .04, .36), 'c4a66a', true)
	# Tack post with a peg for the nosebag.
	var p := POST
	p.y = _floor(p)
	piece(self, p + Vector3(0, .70, 0), Vector3(.09, 1.40, .09), '5d4531')
	piece(self, p + Vector3(0, .03, 0), Vector3(.22, .06, .22), '4f3b2a')
	var peg := piece(self, (POST + PEG) * .5 + Vector3.UP * (PEG.y * .5 + .05), Vector3(.022, .022, .17), '3d2f24')
	peg.rotation.y = _peg_yaw()
	# Twig broom: birch bundle bound with cord on a hazel handle (origin at the twig ends).
	add_child(broom)
	piece(broom, Vector3(0, .09, 0), Vector3(.16, .18, .06), 'a58d5b')
	piece(broom, Vector3(0, .24, 0), Vector3(.10, .14, .05), '9a8152')
	piece(broom, Vector3(0, .31, 0), Vector3(.06, .03, .055), '6d3b2a')
	piece(broom, Vector3(0, (BROOM_HEAD + BROOM_LEN) * .5, 0), Vector3(.03, BROOM_LEN - BROOM_HEAD, .03), '8b6a45', true)
	# Nosebag: canvas with a leather band and strap; flat when empty, round when full.
	add_child(bag)
	piece(bag, Vector3(0, -.14, 0), Vector3(.20, .24, .20), 'b29f7c', true)
	piece(bag, Vector3(0, -.03, 0), Vector3(.205, .03, .205), '6b4429', true)
	piece(bag, Vector3(0, .03, 0), Vector3(.02, .10, .02), '6b4429')
	# Wooden scoop: a short handle and a deep bowl.
	add_child(scoop)
	piece(scoop, Vector3(0, 0, .02), Vector3(.025, .025, .12), '8a6845')
	piece(scoop, Vector3(0, -.02, .11), Vector3(.10, .06, .10), '9b7a52', true)
	add_child(grain)
	piece(grain, Vector3(0, -.07, 0), Vector3(.02, .14, .02), 'c9ab6e', true)
