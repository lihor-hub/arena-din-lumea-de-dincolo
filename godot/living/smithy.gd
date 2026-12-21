extends 'res://living/craft.gd'
## Manea dresses iron hooks cold, at a stump anvil beside his anchor. The anchor, yaw
## restore and dialogue are unchanged. The station frame is Manea's own: +z is forward,
## +x is the hammer side. The forge.glb anvil in the porch is left as it is; this smaller
## stump copies the interior anvil's stump/block/horn proportions.
##
## One round (CYCLE s): four face blows → slide and quarter turn → two light blows over the
## horn, hand choked up the handle → sight the hook → hang it on the rack → sweep the face
## with the back of the hand → draw a blank from the bucket → lay it → rest. When the rail is
## full he does not sweep: he takes the bunch off it and stands it in the deep box beneath.

const CYCLE := 12.8
const QUIET := 12.1
const FACE_Y := .95
const STUMP_H := FACE_Y - .21
const ANVIL := Vector3(.12, 0, .50)
const RACK := Vector3(-.44, 0, .27)
const SHELF_Y := 1.07
const RAIL := Vector3(-.315, 1.38, 0)
const SLOTS: Array[float] = [.205, .245, .285, .325, .365]
const BODY := .36
const TIP := .075
const LAY := Vector3(-.20, FACE_Y + .008, .50)
const SLIDE := .13
const FACE_POINT := Vector3(.12, -.03, .36)
const GRIP := Vector3(.04, 0, 0)
const BLOWS: Array[float] = [0.0, .9, 1.8, 2.7]
const BLOW_AT := .58
const BLOW_X: Array[float] = [.02, .08, .045, .11]
const LIGHT: Array[float] = [4.6, 5.6]
const LIGHT_AT := .62
const BEND := 1.1
const HAMMER_IN := Vector3(-.80, 0, .60)
const REST_POINT := Vector3(.15, FACE_Y, .435)
# The free hand lies along the bar, fingers forward and down, palm on the iron.
## The apron hangs from the bib while he leans, instead of turning rigidly with his back.
const BIB := Vector3(0, .38, .22)
const APRON_HANG := .55
# A deep box under the rail swallows a full bunch: it is lower than its rim when he lets go.
const KEG := Vector3(-.31, 0, .285)
const KEG_H := .98
const KEG_D := .45
const HUNG := 8.9
const TAKE := 9.2
const DROP := 9.85
const DRAW := 10.45
const BUNCH := Vector3(-.303, 1.345, .285)
const LOWER := .47
const PALM := Vector3(0, -.075, 0)
const REACH := Vector3(-.7, -1, -.5)
# Greeting with iron in his fist: arm low at his side, the shank forward and down.
const AT_SIDE := Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, .8776, .4794), Vector3(0, -.4794, .8776)), Vector3(-.36, .88, .14))
const HAND_X := Vector3(0, -.8660254, -.5)
const HAND_Y := Vector3(0, .5, -.8660254)
const HAND_Z := Vector3(1, 0, 0)

var rod := Node3D.new()
var tip := Node3D.new()
var hung: Array[Node3D] = []
var finished := 1
var held := false
var _overlays: Array[Node3D] = []
var _apron: Node3D
var _hammer_frame := Basis()
var residual := {}
var _grip := Transform3D()

func build(manea: Folk, anchor: Vector3) -> void:
	name = 'FierariaLuiManea'
	position = anchor
	rotation.y = -PI * .5
	start_time = 0.0
	setup(manea, rotation.y)
	for child in actor.wrists[1].get_children():
		if child.name == 'CastHouseOverlay': _overlays.append(child)
	_joints.append_array(_overlays)
	_apron = actor.torso.get_node_or_null('CastHouseOverlay')
	if _apron: _joints.append(_apron)
	_dress()
	add_child(rod)
	_bar(rod, tip)
	for slot in SLOTS:
		var hook := Node3D.new()
		var curl := Node3D.new()
		add_child(hook)
		_bar(hook, curl)
		curl.rotation.z = -BEND * 2.0
		hook.transform = _hung(slot)
		hung.append(hook)
	_hammer_frame = Basis(Vector3.DOWN, HAMMER_IN.normalized().cross(Vector3.DOWN), HAMMER_IN.normalized())
	reset()

func reset() -> void:
	super.reset()
	if not open: time = QUIET
	if finished == SLOTS.size(): finished = 0  # mid-bunch
	_show_rack(time)

func cycle() -> float: return CYCLE

## World position of the hammer's striking face.
func face() -> Vector3:
	return actor.wrists[1].global_transform * (FACE_POINT - Vector3(0, 0, -actor.prop.position.z))

## Blocks the hero from the anvil stump and the rack (in addition to Manea's own circle).
func blocks(p: Vector3) -> bool:
	if not actor.visible: return false
	var local := to_local(p)
	local.y = 0
	return local.distance_squared_to(ANVIL) < .42 * .42 or local.distance_squared_to(RACK) < .30 * .30

# ---------- events ----------

func _events(from: float, to: float) -> void:
	for i in BLOWS.size():
		var at: float = BLOWS[i] + BLOW_AT * .9
		if from < at and to >= at: contact('blow%d' % i, to_global(_strike_point(i)), 'ting', 1.0 + .02 * i)
	for i in LIGHT.size():
		var at: float = LIGHT[i] + LIGHT_AT
		if from < at and to >= at: contact('horn%d' % i, to_global(_horn_point(i)), 'tap', 1.0, -3.0)
	for beat in [[HUNG, 'hang'], [9.45, 'sweep'], [DROP, 'box'], [DRAW, 'draw'], [11.6, 'lay']]:
		if from < beat[0] and to >= beat[0]:
			var full := finished == SLOTS.size()
			if beat[1] == ('sweep' if full else 'box'): continue
			if beat[1] == 'box':
				contact('box', to_global(KEG + Vector3.UP * (KEG_H - KEG_D)), 'tap', .62, -5.0)
				finished = 0
			else: contact(beat[1], to_global(LAY), '')
			if beat[1] == 'hang': finished += 1

# ---------- pose ----------

static func bump(t: float, a: float, b: float, c: float, d: float) -> float:
	return smoothstep(a, b, t) * (1.0 - smoothstep(c, d, t))

static func swell(t: float, a: float, b: float) -> float:
	return sin(PI * phase(t, a, b))

func pose(t: float) -> void:
	# Bend into the horn work, straighten to sight the hook, reach round to the rack.
	var full := _emptying(t)
	var over := swell(t, 9.2, 10.1)
	var lean_amount := .28 + .08 * bump(t, 3.6, 4.2, 6.6, 7.2) - .18 * bump(t, 6.9, 7.3, 7.9, 8.4) + (.30 if full else .10) * over
	var twist := .25 * bump(t, 3.6, 4.2, 6.6, 7.1) - .22 * swell(t, 8.4, 9.2) + (-.22 if full else .22) * over - .30 * swell(t, 10.1, 11.0)
	lean(lean_amount, twist)
	if _apron:
		_apron.basis = Basis(Vector3.RIGHT, -lean_amount * APRON_HANG)
		_apron.position = BIB - _apron.basis * BIB
	_hammer(t)
	_free(t)
	var top := ANVIL + Vector3(0, FACE_Y, 0)
	var bucket := RACK + Vector3(0, SHELF_Y + .1, 0)
	look(to_global(glance(t, [[0.0, top], [3.6, _horn_point(1)], [6.45, _bar_pose(t).origin],
		[8.35, RAIL + Vector3(0, 0, .3)], [9.1, KEG + Vector3.UP * KEG_H if full else top], [10.0, bucket], [11.0, top]])), .85)

func _blow(t: float) -> int:
	return clampi(int(t / .9), 0, 3)

func _strike_point(i: int) -> Vector3:
	return Vector3(BLOW_X[i], FACE_Y + .016, LAY.z)

func _horn_point(i: int) -> Vector3:
	# Mid-tip, on top of the bend as it stands at the moment of the blow.
	var joint := LAY + Vector3(SLIDE + BODY, .008, 0)
	var bend := BEND * i
	return joint + Vector3(cos(-bend), sin(-bend), 0) * TIP * .55 + Vector3.UP * .008

## Hammer wrist frame for an angle phi lifted about the swing axis.
func _hammer_at(contact_point: Vector3, phi: float, lift: float, choke: float) -> void:
	var swing := HAMMER_IN.normalized().cross(Vector3.UP).normalized()
	var frame := Basis(swing, phi) * _hammer_frame
	var face := FACE_POINT - Vector3(0, 0, .10 * choke)
	var station := global_basis.orthonormalized()
	var wrist_at := to_global(contact_point) - station * _hammer_frame * face * actor.body.scale.x
	wrist_at += Vector3.UP * lift
	residual['hammer'] = reach(1, wrist_at, station * frame, Vector3.ZERO, Vector3(1, -.4, -.6))
	actor.prop.position = Vector3(0, -.03, -.10 * choke)
	for overlay in _overlays: overlay.position = Vector3(0, 0, -.10 * choke)

func _hammer(t: float) -> void:
	var ready_phi := .32
	var ready_lift := .07
	if t < 3.6:
		var i := _blow(t)
		var u := (t - BLOWS[i]) / .9
		var c := _strike_point(i)
		var phi := ready_phi
		var lift := ready_lift
		if u < .48:
			var s := smoothstep(0, .48, u)
			phi = lerpf(ready_phi, 1.45, s)
			lift = lerpf(ready_lift, .27, s)
		elif u < BLOW_AT:
			var k := ((u - .48) / (BLOW_AT - .48)) ** 2
			phi = lerpf(1.45, 0, k)
			lift = lerpf(.27, 0, k)
		else:
			var r := smoothstep(BLOW_AT, 1, u)
			phi = lerpf(0, ready_phi, r)
			lift = lerpf(0, ready_lift, r)
			if i < 3: c = c.lerp(_strike_point(i + 1), r)
		_hammer_at(c, phi, lift, 0)
	elif t < 4.6:
		var choke := smoothstep(4.25, 4.6, t)
		var c := _strike_point(3).lerp(_horn_point(0), smoothstep(3.6, 4.5, t))
		_hammer_at(c, ready_phi, ready_lift + .05 * sin(PI * phase(t, 3.6, 4.6)), choke)
	elif t < 6.6:
		var i := 0 if t < LIGHT[1] else 1
		var u := (t - LIGHT[i]) / 1.0
		var c := _horn_point(i)
		var phi := ready_phi
		var lift := ready_lift
		if u < .5:
			var s := smoothstep(0, .5, u)
			phi = lerpf(ready_phi, .85, s)
			lift = lerpf(ready_lift, .15, s)
		elif u < LIGHT_AT:
			var k := ((u - .5) / (LIGHT_AT - .5)) ** 2
			phi = lerpf(.85, 0, k)
			lift = lerpf(.15, 0, k)
		else:
			var r := smoothstep(LIGHT_AT, 1, u)
			phi = lerpf(0, ready_phi, r)
			lift = lerpf(0, ready_lift, r)
		var choke := 1.0 - smoothstep(6.25, 6.6, t)
		if i == 0: c = c.lerp(_horn_point(1), smoothstep(LIGHT_AT, 1.0, u))
		else: c = c.lerp(REST_POINT, smoothstep(.70, 1.0, u))
		_hammer_at(c, phi, lift, choke)
	elif t < 12.3:
		# The hammer lies with its face on the anvil; the hand stays on the polished handle.
		var down := 1.0 - smoothstep(6.6, 6.95, t)
		_hammer_at(REST_POINT, ready_phi * down, ready_lift * down, 0)
	else:
		var r := smoothstep(12.3, CYCLE, t)
		_hammer_at(REST_POINT.lerp(_strike_point(0), r), ready_phi * r, ready_lift * r, 0)

## World transform of the bar while lying or moved along a designed path (station space).
func _bar_pose(t: float) -> Transform3D:
	var flat := Transform3D(Basis(), LAY)
	if t < 3.6: return flat
	if t < 4.4:
		return Transform3D(Basis(), LAY + Vector3(SLIDE * smoothstep(3.7, 4.3, t), 0, 0))
	if t < 6.6: return Transform3D(Basis(), LAY + Vector3(SLIDE, 0, 0))
	if t < 8.4:
		# Sight along the bar at chest height, turning it once in the light.
		var up := smoothstep(6.6, 7.25, t)
		var down := smoothstep(7.95, 8.4, t)
		var turn := 1.6 * smoothstep(7.1, 7.9, t)
		var sight := Transform3D(Basis(Vector3.UP, .35) * Basis(Vector3.BACK, .55) * Basis(Vector3.RIGHT, turn),
			Vector3(-.16, 1.30, .40))
		var start := Transform3D(Basis(), LAY + Vector3(SLIDE, 0, 0))
		var pose := start.interpolate_with(sight, up)
		return pose.interpolate_with(_hang_target().interpolate_with(sight, .45), down)
	if t < 8.9: return _hang_target().interpolate_with(_bar_pose(8.399), 1.0 - smoothstep(8.4, 8.9, t))
	if t < 10.45: return _hang_target()
	if t < 11.6:
		var draw := _draw_pose()
		if t < 10.7: return draw
		var lift := draw.translated(Vector3.UP * .30)
		var s := smoothstep(10.7, 11.58, t)
		if s < .4: return draw.interpolate_with(lift, s / .4)
		return lift.interpolate_with(flat, (s - .4) / .6)
	return flat

func _draw_pose() -> Transform3D:
	# Upside down in the bucket: the gripped end is up, the shank stands among the blanks.
	# Its end is level with the others, so it is one of the bundle until his fist lifts it out.
	return Transform3D(Basis(Vector3.BACK, -PI * .5), RACK + Vector3(-.06, SHELF_Y + .26, .03))

func _hang_target() -> Transform3D:
	return _hung(SLOTS[mini(finished, SLOTS.size() - 1)])

func _hung(slot: float) -> Transform3D:
	# Hooked over the rail by the curl, the shank hangs on the anvil side.
	return Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.BACK, PI * .5 - .08), Vector3(RAIL.x + .012, RAIL.y - BODY - .004, slot))

func _holding(t: float) -> bool:
	return (t >= 3.65 and t < 4.4) or (t >= 6.6 and t < 8.9) or (t >= 10.45 and t < 11.6)

func _palm(bar: Transform3D) -> Transform3D:
	return bar * Transform3D(Basis(HAND_X, HAND_Y, HAND_Z), GRIP)

## The whole path of the free hand. Every stretch starts where the one before it ended.
func _free(t: float) -> void:
	if t < HUNG or t >= DRAW:
		# Pin the near end with the flat of the hand, or carry the bar by it.
		_grip = _palm(_bar_pose(t))
		residual['free'] = hand(0, _grip, PALM, REACH)
	else:
		var leave := _palm(_hung(SLOTS[clampi(finished - 1, 0, SLOTS.size() - 1)]))
		var draw := _palm(_draw_pose())
		if _emptying(t):
			_grip = leave.interpolate_with(_bunch_grip(t), smoothstep(HUNG, TAKE, t))
			var clear := Transform3D(draw.basis, KEG + Vector3(.02, KEG_H + .26, .03))
			_grip = _grip.interpolate_with(clear, smoothstep(DROP, 10.15, t)).interpolate_with(draw, smoothstep(10.05, DRAW, t))
			hand(0, _grip, PALM, REACH)
		else:
			# Back of the hand across the heel of the face, out and back, clearing the filings.
			var u := phase(t, 9.28, 9.92)
			var x := lerpf(.04, -.05, (1.0 - cos(TAU * u)) * .5)
			# Back of the hand down: the pinning hand turned over about its own length.
			var knuckles := Basis(HAND_X, HAND_Y, HAND_Z) * Basis(Vector3.UP, PI)
			var brush := Transform3D(knuckles, Vector3(x, FACE_Y + .006 + .035 * (1.0 - sin(PI * u)), LAY.z - .03))
			_grip = leave.interpolate_with(brush, smoothstep(HUNG, 9.3, t)).interpolate_with(draw, smoothstep(9.82, DRAW, t))
			residual['sweep'] = hand(0, _grip, PALM, REACH)
	if _holding(t) or _bunched(t): keep = [actor.arms[0], actor.elbows[0], actor.wrists[0]]

func _carry(w: float) -> void:
	if not keep.is_empty(): hand(0, carried(_grip, AT_SIDE, w), PALM, REACH)

## The rail is full, or this round has just emptied it.
func _emptying(t: float) -> bool:
	return finished == SLOTS.size() or finished == 0 and t >= DROP and t < DRAW

func _bunched(t: float) -> bool:
	return finished == SLOTS.size() and t >= TAKE and t < DROP

## Fist round the shanks just below the curls: up off the rail, then straight down into the box.
func _bunch_grip(t: float) -> Transform3D:
	var up := .045 * smoothstep(TAKE, 9.32, t)
	var down := smoothstep(9.30, DROP - .02, t)
	return Transform3D(_palm(_hung(BUNCH.z)).basis, BUNCH + Vector3(.02 * up / .045, lerpf(up, -LOWER, down), 0))

# ---------- props ----------

func _tools() -> Array[Node3D]: return [rod]

func _props(t: float, _dt: float) -> void:
	held = _holding(t)
	var visible_bar := not (t >= HUNG and t < DRAW)
	rod.visible = visible_bar
	var bend := 0.0
	if t >= LIGHT[0] + LIGHT_AT and t < 10.45:
		bend = BEND * (smoothstep(LIGHT[0] + LIGHT_AT, LIGHT[0] + LIGHT_AT + .06, t)
			+ smoothstep(LIGHT[1] + LIGHT_AT, LIGHT[1] + LIGHT_AT + .06, t))
	tip.rotation.z = -bend
	if held:
		# Off the anvil the bar is wherever the hand is, including mid-greeting.
		var wrist: Node3D = actor.wrists[0]
		var hand := Transform3D(wrist.global_basis.orthonormalized(), wrist.global_position)
		var wrist_in_bar := Transform3D(Basis(HAND_X, HAND_Y, HAND_Z), GRIP - Basis(HAND_X, HAND_Y, HAND_Z) * Vector3(0, -.075, 0) * actor.body.scale.x)
		rod.global_transform = hand * wrist_in_bar.affine_inverse()
	else:
		rod.transform = _bar_pose(t)
	_show_rack(t)

func _show_rack(t: float) -> void:
	var bunched := _bunched(t)
	for i in hung.size():
		hung[i].visible = i < finished
		hung[i].transform = _hung(SLOTS[i])
		if not bunched: continue
		# The bunch hangs plumb from his fist, wherever that is, and closes up inside it.
		var close := lerpf(1.0, .3, smoothstep(TAKE, 9.4, t))
		var fist := to_local(actor.wrists[0].global_transform * PALM)
		var turn := _facing(_yaw) * _facing(work_yaw).affine_inverse()
		var from_fist := hung[i].position - BUNCH
		from_fist.z *= close
		hung[i].transform = Transform3D(turn.basis * hung[i].basis, fist + turn * from_fist)

func _bar(parent: Node3D, curl: Node3D) -> void:
	piece(parent, Vector3(BODY * .5, 0, 0), Vector3(BODY, .016, .016), '34353a')
	parent.add_child(curl)
	curl.position = Vector3(BODY, 0, 0)
	piece(curl, Vector3(TIP * .5, 0, 0), Vector3(TIP, .014, .014), '3b3c42')

func _dress() -> void:
	_drum.height = 1.0
	_drum.top_radius = .5
	_drum.bottom_radius = .5
	var stump := ANVIL
	piece(self, stump + Vector3(0, STUMP_H * .5, 0), Vector3(.36, STUMP_H, .36), '6e4b2c', true)
	piece(self, stump + Vector3(0, STUMP_H + .002, 0), Vector3(.34, .012, .34), '8a6a46', true)
	for y in [.12, STUMP_H - .10]: piece(self, stump + Vector3(0, y, 0), Vector3(.372, .03, .372), '3a3b40', true)
	piece(self, stump + Vector3(.03, STUMP_H + .055, 0), Vector3(.17, .11, .13), '3a3b40')
	piece(self, stump + Vector3(.05, FACE_Y - .05, 0), Vector3(.34, .10, .15), '3a3b40')
	piece(self, stump + Vector3(-.145, FACE_Y - .06, 0), Vector3(.05, .08, .12), '303136')
	for k in 3:
		var x := .24 + k * .04
		piece(self, stump + Vector3(x, FACE_Y - .045 - k * .006, 0), Vector3(.04, .07 - k * .02, .085 - k * .022), '3a3b40')
	# Chalk mark on the face where the bend is to start (the Cast House line).
	piece(self, Vector3(LAY.x + SLIDE + BODY - .005, FACE_Y + .001, LAY.z + .05), Vector3(.012, .002, .05), 'e9e4d6')
	var rack := RACK
	var oak := '5d4531'
	piece(self, rack + Vector3(0, .72, 0), Vector3(.07, 1.44, .07), oak)
	piece(self, Vector3(RAIL.x - .03, RAIL.y + .01, .29), Vector3(.03, .05, .26), oak)
	piece(self, rack + Vector3(0, .02, 0), Vector3(.26, .04, .22), oak)
	piece(self, rack + Vector3(0, SHELF_Y - .015, .03), Vector3(.24, .03, .22), '6e533b')
	piece(self, Vector3(RAIL.x, RAIL.y + .01, .29), Vector3(.025, .025, .24), '4a3a2c')
	# Bucket of blanks: the drawn bar comes out of the middle of the bundle.
	var bucket := rack + Vector3(-.06, SHELF_Y, .03)
	piece(self, bucket + Vector3(0, -.045, 0), Vector3(.11, .31, .11), '5b4532', true)
	piece(self, bucket + Vector3(0, .10, 0), Vector3(.116, .012, .116), '3a3b40', true)
	for k in 5:
		var a := k * TAU / 5.0 + .4
		var bar := piece(self, bucket + Vector3(cos(a) * .028, .14, sin(a) * .028), Vector3(.014, .24, .014), '34353a')
		bar.rotation = Vector3(.05 * sin(a), 0, .05 * cos(a))
	# The box: four boards and a floor, open at the top.
	var box := KEG + Vector3.UP * (KEG_H - KEG_D * .5)
	for side in [-1, 1]:
		piece(self, box + Vector3(side * .066, 0, 0), Vector3(.014, KEG_D, .23), '6e533b')
		piece(self, box + Vector3(0, 0, side * .108), Vector3(.12, KEG_D, .014), oak)
	piece(self, box + Vector3(0, -KEG_D * .5 + .007, 0), Vector3(.12, .014, .21), '4f3b2a')
	piece(self, box + Vector3(-.085, .10, 0), Vector3(.03, .05, .06), oak)
