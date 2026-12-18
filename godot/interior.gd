extends Node3D

# Explorable house interiors: 'forge' (Manea's smithy), 'toader' (the judge's timber home),
# 'manor' (Radu's great hall). Floor y=0, back wall at -Z, door at (0,0,4), spawn (0,0,3).
# The entrance wall is a one-sided plane facing inwards: invisible from a camera outside.

const PAINT = preload('res://interior/paint.gdshader')
const HALF_X := 5.0
const BACK_Z := -6.0
const FRONT_Z := 4.8
const RADIUS := .35

var id := ''
var height := 3.2
var solids: Array[AABB] = []
var marks := {}
var flames: Array[OmniLight3D] = []
var embers: Array[ShaderMaterial] = []
var clock := 0.0
var _cache := {}

func build(which: String) -> void:
	id = which
	for c in get_children(): c.queue_free()
	solids.clear()
	flames.clear()
	embers.clear()
	marks.clear()
	match id:
		'forge': _forge()
		'manor': _manor()
		_: _toader()

func can_stand(p: Vector3) -> bool:
	if absf(p.x) > HALF_X - RADIUS or p.z < BACK_Z + RADIUS or p.z > FRONT_Z - .15: return false
	for s in solids:
		if p.x > s.position.x - RADIUS and p.x < s.end.x + RADIUS and p.z > s.position.z - RADIUS and p.z < s.end.z + RADIUS:
			return false
	return true

func clear_view(p: Vector3) -> bool:
	# side and back walls, floor and ceiling block; the open entrance side does not
	if absf(p.x) > HALF_X - .12 or p.z < BACK_Z + .12 or p.y < .12 or p.y > height + 3.5: return false
	if p.z < FRONT_Z and p.y > height - .12: return false
	for s in solids:
		if s.size.y > 1.2 and s.grow(.08).has_point(p): return false
	return true

func points() -> Dictionary:
	return marks.duplicate()

func _process(dt: float) -> void:
	clock += dt
	for i in flames.size():
		var l := flames[i]
		var base: float = l.get_meta('energy')
		l.light_energy = base * (.86 + .1 * sin(clock * 9.0 + i * 2.1) + .06 * sin(clock * 23.0 + i))
	for m in embers:
		var g: Color = m.get_meta('glow')
		g.a = .8 + .35 * sin(clock * 2.3) + .15 * sin(clock * 7.1)
		m.set_shader_parameter('glow', g)

# ---------------------------------------------------------------- rooms

func _shell(floor_a: String, floor_b: String, wall_a: String, wall_b: String, beam: String, logs := false) -> void:
	var w := HALF_X * 2
	var d := FRONT_Z - BACK_Z
	var mid := (FRONT_Z + BACK_Z) * .5
	_box(Vector3(0, -.05, mid), Vector3(w + .4, .1, d + .4), _paint(floor_a, floor_b, 1.6, 2.2, Vector3(1, 0, 0)))
	var wall := _paint(wall_a, wall_b, .9, 6.0 if logs else 0.0, Vector3(0, 1, 0), wall_b, 0.0, .3 if logs else .45)
	_box(Vector3(0, height * .5, BACK_Z - .1), Vector3(w + .4, height, .2), wall)
	for side in [-1, 1]:
		_box(Vector3(side * (HALF_X + .1), height * .5, mid), Vector3(.2, height, d + .4), wall)
	# ceiling with exposed beams
	_box(Vector3(0, height + .06, mid), Vector3(w + .4, .12, d + .4), _paint(_dark(beam, .35), _dark(beam, .55), 1.2))
	var timber := _paint(beam, _dark(beam, .3), 2.5, 0.0)
	for i in 5:
		_box(Vector3(0, height - .1, BACK_Z + .5 + i * (d - .6) / 5.0), Vector3(w, .2, .24), timber)
	_box(Vector3(0, height - .28, mid - 1.0), Vector3(.3, .22, d - 2.0), timber)
	# skirting
	for side in [-1, 1]:
		_box(Vector3(side * (HALF_X - .03), .1, mid), Vector3(.06, .2, d), timber)
	_box(Vector3(0, .1, BACK_Z + .03), Vector3(w, .2, .06), timber)
	# entrance wall: inward-facing only, so the camera can look in from behind
	var front := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(w, height)
	front.mesh = quad
	front.rotation.y = PI
	front.position = Vector3(0, height * .5, FRONT_Z)
	front.material_override = wall
	front.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(front)

func _forge() -> void:
	height = 3.4
	_shell('6a5440', '3e3126', '8a7258', '544436', '5b4230')
	# hearth: stone forge with ember bed and hood, back-left
	var stone := _paint('7d7468', '4a4540', 3.0)
	var hx := -2.7
	var hz := -4.9
	_solid(Vector3(hx, .45, hz), Vector3(2.0, .9, 1.4), stone)
	_box(Vector3(hx, .93, hz), Vector3(1.4, .06, .9), _ember('ff5a1a', 2.6))
	for i in 9:
		_box(Vector3(hx - .55 + (i % 3) * .5, .99, hz - .3 + floorf(i / 3.0) * .3), Vector3(.22, .1, .2), _ember('ffb040', 2.2), false)
	_box(Vector3(hx, 2.0, hz - .1), Vector3(2.2, .16, 1.5), stone)
	_frustum(Vector3(hx, 2.6, hz - .2), 1.9, .6, 1.1, _paint('4a4540', '2a2826', 2.0))
	_box(Vector3(hx, 3.2, hz - .45), Vector3(.55, .6, .55), _paint('4a4540', '2a2826', 2.0))
	_flame(Vector3(hx, 1.35, hz + .3), 'ff8a3c', 4.5, 8.0)
	# bellows beside the hearth
	var leather := _paint('6b4429', '3e2817', 4.0)
	_solid(Vector3(hx + 1.45, .5, hz + .1), Vector3(.5, .3, 1.0), leather)
	_box(Vector3(hx + 1.45, .7, hz + .1), Vector3(.56, .06, 1.1), _paint('5a3d26', '3a2618', 3.0))
	marks['vatra'] = Vector3(hx + .4, 0, hz + 1.65)
	# anvil on a stump, centre
	var iron := _paint('3a3b40', '1f2024', 6.0, 0.0, Vector3.RIGHT, Color.BLACK, 0.0, .45)
	var ax := .6
	var az := -1.6
	_solid(Vector3(ax, .3, az), Vector3(.7, .6, .7), _paint('6e4b2c', '4a321e', 3.0, 9.0, Vector3(0, 1, 0)), true)
	_box(Vector3(ax, .7, az), Vector3(.36, .2, .3), iron)
	_box(Vector3(ax, .87, az), Vector3(.7, .16, .32), iron)
	_cone(Vector3(ax + .52, .87, az), .1, .34, iron, Vector3(0, 0, -PI * .5))
	_box(Vector3(ax - .1, .97, az), Vector3(.18, .03, .08), _ember('ff7a2a', 1.6), false)
	marks['nicovala'] = Vector3(ax, 0, az + 1.15)
	# quench barrel
	var stave := _paint('6b4a2e', '3f2a19', 3.0, 14.0, Vector3(1, 0, 0))
	_cyl(Vector3(2.0, .4, -2.6), .4, .8, stave, true)
	_cyl(Vector3(2.0, .78, -2.6), .36, .02, _paint('22343a', '14232a', 2.0, 0, Vector3.RIGHT, Color.BLACK, 0, .1), false)
	for y in [.15, .65]: _cyl(Vector3(2.0, y, -2.6), .41, .04, iron, false)
	# tool wall, back-right
	var board := _paint('5a3f28', '3a2818', 2.0, 5.0, Vector3(0, 1, 0))
	_box(Vector3(2.7, 1.6, BACK_Z + .05), Vector3(2.4, 1.6, .08), board)
	for i in 6:
		var tx := 1.75 + i * .38
		_cyl(Vector3(tx, 1.55, BACK_Z + .14), .022, .9, _paint('6e4a2d', '4a321e', 3.0), false)
		if i % 2 == 0: _box(Vector3(tx, 2.02, BACK_Z + .14), Vector3(.18, .09, .09), iron, false)
		else:
			for s in [-1, 1]: _box(Vector3(tx + s * .03, 1.1, BACK_Z + .14), Vector3(.02, .3, .02), iron, false)
	for i in 4:
		var hs := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = .07
		t.outer_radius = .1
		hs.mesh = t
		hs.material_override = iron
		hs.position = Vector3(1.8 + i * .55, 2.6, BACK_Z + .12)
		hs.rotation.x = PI * .5
		add_child(hs)
	_solid(Vector3(2.7, .45, BACK_Z + .45), Vector3(2.4, .9, .7), _paint('6e4b2c', '3e2a18', 2.5, 4.0, Vector3(1, 0, 0)))
	marks['unelte'] = Vector3(2.7, 0, BACK_Z + 1.65)
	# coal heap and a finished blade on the bench
	for i in 7:
		_ball(Vector3(-4.2 + (i % 3) * .25, .1 + floorf(i / 3.0) * .08, -2.2 + (i % 2) * .25), Vector3(.4, .22, .35), _paint('1a1818', '2e2b2a', 8.0))
	_box(Vector3(2.4, .93, BACK_Z + .45), Vector3(1.0, .03, .06), _paint('c9ccd3', '8a8f99', 4.0, 0, Vector3.RIGHT, Color.BLACK, 0, .3), false)
	# small high window with cold dusk light
	_box(Vector3(HALF_X - .02, 2.3, -.5), Vector3(.04, .7, 1.0), _glow('6f8fb8', 1.4), false)
	_fill(Vector3(3.5, 2.6, -.5), '7a96c8', 1.1, 7.0)
	_fill(Vector3(0, 2.8, 1.6), 'ffb27a', 1.1, 9.0)
	_fill(Vector3(-2.0, 2.2, -2.5), 'ff9a5a', .8, 6.0)
	_ember_motes(Vector3(hx, 1.2, hz + .1))

func _toader() -> void:
	height = 2.9
	_shell('8a6a48', '5e4630', 'e9e0cc', 'c9bda3', '5a3e27')
	var log_wall := _paint('7a5634', '4e3520', 1.2, 4.6, Vector3(0, 1, 0))
	# lower walls of horizontal logs under whitewash
	_box(Vector3(0, .55, BACK_Z + .02), Vector3(HALF_X * 2, 1.1, .06), log_wall, false)
	for side in [-1, 1]:
		_box(Vector3(side * (HALF_X - .02), .55, -.6), Vector3(.06, 1.1, 10.6), log_wall, false)
	# woven wall rugs (scoarte) behind benches
	var rug := _paint('7d1b1f', '5a1216', 2.0, 7.0, Vector3(1, 0, 0), Color('e6b13b'), 1.0)
	_box(Vector3(-HALF_X + .05, 1.55, -2.5), Vector3(.03, .9, 3.4), _paint('7d1b1f', '5a1216', 2.0, 7.0, Vector3(0, 0, 1), Color('e6b13b'), 1.0), false)
	_box(Vector3(0, 1.6, BACK_Z + .06), Vector3(3.6, .9, .03), rug, false)
	# benches (lavite) along left and back walls
	var bench := _paint('8a6440', '5e4129', 2.5, 3.0, Vector3(1, 0, 0))
	_solid(Vector3(-HALF_X + .3, .22, -2.5), Vector3(.55, .44, 3.6), bench)
	_solid(Vector3(-.4, .22, BACK_Z + .3), Vector3(3.6, .44, .55), bench)
	_box(Vector3(-.4, .46, BACK_Z + .3), Vector3(3.6, .04, .56), _paint('c8263a', '8f1626', 3.0, 9.0, Vector3(1, 0, 0), Color('1f2a55'), 1.0), false)
	# table with embroidered runner, bread and clay jug
	var tx := -1.6
	var tz := -3.0
	_solid(Vector3(tx, .38, tz), Vector3(1.8, .76, 1.0), bench)
	_box(Vector3(tx, .77, tz), Vector3(1.9, .04, 1.08), _paint('9a7148', '6a4a2e', 3.0))
	_box(Vector3(tx, .8, tz), Vector3(1.95, .01, .36), _paint('f4ede0', 'e3d8c2', 4.0, 12.0, Vector3(1, 0, 0), Color('c2272d'), 1.0), false)
	_ball(Vector3(tx - .3, .86, tz), Vector3(.3, .14, .3), _paint('c98a48', '9a6230', 6.0))
	_cyl(Vector3(tx + .4, .92, tz + .1), .09, .26, _paint('a8552e', '7a3a1e', 5.0), false)
	_cyl(Vector3(tx + .1, .83, tz - .25), .12, .03, _paint('e9dcc0', 'c9bda3', 5.0), false)
	marks['masa'] = Vector3(tx + .3, 0, tz + 1.2)
	# icon corner: icon, embroidered towel, candle (back-right)
	var ix := 3.4
	_box(Vector3(ix, 1.95, BACK_Z + .06), Vector3(.5, .64, .04), _paint('c8902f', '8a5a1a', 5.0), false)
	_box(Vector3(ix, 1.95, BACK_Z + .085), Vector3(.38, .5, .01), _paint('7a1a1a', '3d2a5a', 3.0), false)
	_ball(Vector3(ix, 2.05, BACK_Z + .1), Vector3(.14, .14, .01), _glow('e8c060', .8), false)
	_box(Vector3(ix, 2.3, BACK_Z + .1), Vector3(1.1, .14, .02), _paint('f8f2e4', 'e8dcc6', 3.0, 14.0, Vector3(1, 0, 0), Color('c2272d'), 1.0), false)
	for s in [-1, 1]:
		_box(Vector3(ix + s * .52, 1.7, BACK_Z + .1), Vector3(.14, .9, .02), _paint('f8f2e4', 'e8dcc6', 3.0, 12.0, Vector3(0, 1, 0), Color('1d1a24'), 1.0), false)
	_solid(Vector3(ix, .55, BACK_Z + .3), Vector3(.7, 1.1, .45), bench)
	_cyl(Vector3(ix, 1.18, BACK_Z + .3), .03, .16, _paint('f2e6c8', 'e0d0aa', 4.0), false)
	_ball(Vector3(ix, 1.3, BACK_Z + .3), Vector3(.035, .07, .035), _glow('ffc060', 3.0), false)
	_flame(Vector3(ix, 1.45, BACK_Z + .6), 'ffb35a', 1.6, 5.0)
	marks['icoana'] = Vector3(ix, 0, BACK_Z + 1.5)
	# painted dowry chest (lada de zestre), right wall
	var chest := _paint('2e4a7a', '1e3258', 2.0, 5.0, Vector3(0, 1, 0), Color('e6b13b'), .4)
	_solid(Vector3(HALF_X - .45, .35, -1.2), Vector3(.6, .7, 1.3), chest)
	_box(Vector3(HALF_X - .45, .72, -1.2), Vector3(.66, .06, 1.36), _paint('7a4b2a', '4e3018', 3.0))
	for i in 3: _ball(Vector3(HALF_X - .76, .38, -1.6 + i * .4), Vector3(.14, .14, .02), _paint('d8323b', 'f2c94c', 9.0), false)
	marks['lada'] = Vector3(HALF_X - 1.7, 0, -1.2)
	# tiled clay stove (soba), left-front corner
	_solid(Vector3(-HALF_X + .7, .8, 3.6), Vector3(1.2, 1.6, 1.2), _paint('d9cdb2', 'a99c82', 3.0, 6.0, Vector3(0, 1, 0), Color('2f5aa8'), .25))
	_box(Vector3(-HALF_X + 1.32, .45, 3.6), Vector3(.03, .3, .4), _ember('ff7a2a', 1.4), false)
	_flame(Vector3(-HALF_X + 1.6, .6, 3.6), 'ff9a4a', .9, 3.5)
	# plate rack (blidar) with painted plates, right wall
	_box(Vector3(HALF_X - .08, 2.1, 1.4), Vector3(.12, .06, 1.8), bench, false)
	for i in 4:
		var plate := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = .17
		cm.bottom_radius = .17
		cm.height = .02
		cm.radial_segments = 16
		plate.mesh = cm
		plate.material_override = _paint(['e9dcc0', 'f2c94c', 'e9dcc0', '3f7fae'][i], 'c2272d', 4.0)
		plate.position = Vector3(HALF_X - .1, 2.32, .7 + i * .46)
		plate.rotation.z = PI * .5
		add_child(plate)
	# floor rug and window
	_box(Vector3(.6, .012, -.6), Vector3(2.2, .02, 3.0), _paint('8f1626', '6a0f1c', 2.0, 5.0, Vector3(0, 0, 1), Color('f2c94c'), 1.0), false)
	_box(Vector3(-HALF_X + .02, 1.7, .4), Vector3(.04, .8, .7), _glow('7f9fcc', 1.3), false)
	_fill(Vector3(-3.6, 1.9, .4), '7f9fcc', .9, 5.5)
	_fill(Vector3(.5, 2.5, -1.0), 'ffd09a', .7, 8.0)

func _manor() -> void:
	height = 4.2
	_shell('5a2a22', '3a1a16', 'b98a5a', '8a5f3a', '3e2a1e')
	var stone := _paint('b7a68c', '857560', 2.5)
	# carved pillars with arches along both sides
	for side in [-1, 1]:
		for i in 3:
			var z := -4.4 + i * 3.0
			_solid(Vector3(side * 3.6, height * .5, z), Vector3(.5, height, .5), stone, true)
			_box(Vector3(side * 3.6, .15, z), Vector3(.7, .3, .7), stone)
			_box(Vector3(side * 3.6, height - .3, z), Vector3(.7, .25, .7), stone)
			for k in 4:
				_box(Vector3(side * 3.6, 1.0 + k * .7, z + .26), Vector3(.3, .08, .02), _paint('6e1430', '4a0e20', 3.0), false)
	# dais with the boyar's carved chair (jiltul) at the back
	var wood := _paint('5a2e1e', '33190f', 3.0, 0.0)
	_solid(Vector3(0, .12, BACK_Z + 1.1), Vector3(3.2, .24, 2.0), stone)
	_box(Vector3(0, .25, BACK_Z + 1.1), Vector3(2.6, .02, 1.6), _paint('8a1424', '5e0c18', 2.0, 4.0, Vector3(1, 0, 0), Color('c99a2e'), 1.0), false)
	_solid(Vector3(0, .62, BACK_Z + .8), Vector3(.9, .75, .8), wood)
	_box(Vector3(0, 1.65, BACK_Z + .45), Vector3(.95, 1.5, .14), wood)
	_box(Vector3(0, 1.65, BACK_Z + .53), Vector3(.7, 1.2, .02), _paint('6e1430', '4a0e20', 3.0, 0, Vector3.RIGHT, Color.BLACK, 0, .5), false)
	_ball(Vector3(0, 2.5, BACK_Z + .45), Vector3(.3, .3, .1), _paint('c99a2e', '8a6420', 5.0), false)
	for s in [-1, 1]:
		_box(Vector3(s * .5, 1.05, BACK_Z + .8), Vector3(.1, .2, .8), wood, false)
		_ball(Vector3(s * .5, 2.42, BACK_Z + .45), Vector3(.14, .14, .14), _paint('c99a2e', '8a6420', 5.0), false)
	marks['jiltul'] = Vector3(0, 0, BACK_Z + 2.75)
	# coat of arms tapestry (stema) on the back wall, high
	_box(Vector3(-2.4, 2.4, BACK_Z + .05), Vector3(1.4, 2.0, .03), _paint('20304e', '142038', 2.0), false)
	_box(Vector3(-2.4, 2.5, BACK_Z + .07), Vector3(.8, .95, .02), _paint('c99a2e', '8a6420', 4.0), false)
	_box(Vector3(-2.4, 2.55, BACK_Z + .085), Vector3(.5, .6, .01), _paint('8a1424', '5e0c18', 3.0), false)
	_ball(Vector3(-2.4, 2.6, BACK_Z + .1), Vector3(.22, .22, .02), _paint('e8d8a8', 'c9b480', 6.0), false)
	_box(Vector3(-2.4, 1.38, BACK_Z + .07), Vector3(1.4, .1, .02), _paint('c99a2e', '8a6420', 4.0, 20.0, Vector3(1, 0, 0), Color('8a1424'), 1.0), false)
	_box(Vector3(2.4, 2.4, BACK_Z + .05), Vector3(1.4, 2.0, .03), _paint('8a1424', '5e0c18', 2.0, 3.0, Vector3(0, 1, 0), Color('c99a2e'), 1.0), false)
	marks['stema'] = Vector3(-2.3, 0, BACK_Z + 2.0)
	# long feast table with runner, goblets, plates and candles
	var tz := -.2
	_solid(Vector3(0, .4, tz), Vector3(1.3, .8, 3.4), wood)
	_box(Vector3(0, .82, tz), Vector3(1.4, .05, 3.5), _paint('6a3a24', '40200f', 3.0))
	_box(Vector3(0, .85, tz), Vector3(.5, .01, 3.6), _paint('efe6d2', 'd8cbb0', 4.0, 10.0, Vector3(0, 0, 1), Color('c99a2e'), 1.0), false)
	var gold := _paint('d9aa3a', '8a6420', 6.0, 0, Vector3.RIGHT, Color.BLACK, 0, .35)
	for i in 5:
		var z := tz - 1.36 + i * .68
		for s in [-1, 1]:
			_cyl(Vector3(s * .42, .86, z), .14, .02, _paint('e8e0cc', 'b8ac94', 4.0), false)
			_cyl(Vector3(s * .42 + s * -.15, .93, z + .18), .04, .14, gold, false)
		if i % 2 == 0:
			_cyl(Vector3(0, .95, z), .05, .2, gold, false)
			_ball(Vector3(0, 1.12, z), Vector3(.03, .06, .03), _glow('ffc060', 3.0), false)
	for s in [-1, 1]:
		_solid(Vector3(s * 1.05, .23, tz), Vector3(.35, .46, 3.2), wood)
	_flame(Vector3(0, 1.4, tz - .8), 'ffbf6a', 1.4, 5.0)
	_flame(Vector3(0, 1.4, tz + 1.0), 'ffbf6a', 1.2, 5.0)
	marks['masa'] = Vector3(1.85, 0, tz)
	# chandelier (polycandil)
	_cyl(Vector3(0, height - .6, -1.0), .02, 1.0, gold, false)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = .62
	tm.outer_radius = .7
	ring.mesh = tm
	ring.material_override = gold
	ring.position = Vector3(0, height - 1.1, -1.0)
	add_child(ring)
	for i in 8:
		var a := TAU * i / 8
		_ball(Vector3(cos(a) * .66, height - 1.0, -1.0 + sin(a) * .66), Vector3(.04, .08, .04), _glow('ffc870', 3.0), false)
	_flame(Vector3(0, height - 1.2, -1.0), 'ffc27a', 1.5, 9.0)
	# fireplace on the right wall
	_solid(Vector3(HALF_X - .35, .9, 1.6), Vector3(.7, 1.8, 2.0), stone)
	_box(Vector3(HALF_X - .69, .55, 1.6), Vector3(.03, .7, 1.1), _ember('ff6a22', 2.2), false)
	_box(Vector3(HALF_X - .35, 1.85, 1.6), Vector3(.9, .14, 2.3), _paint('8a6c4c', '5a4630', 2.5))
	_flame(Vector3(HALF_X - 1.2, .8, 1.6), 'ff8a3c', 2.2, 6.0)
	# tall windows with moonlight, left wall
	for i in 2:
		_box(Vector3(-HALF_X + .02, 2.3, -3.0 + i * 3.0), Vector3(.04, 1.8, .8), _glow('6f8fd0', 1.2), false)
		_box(Vector3(-HALF_X + .05, 3.3, -3.0 + i * 3.0), Vector3(.05, .2, .9), stone, false)
	_fill(Vector3(-3.4, 3.0, -1.5), '7a90d0', .9, 8.0)
	_fill(Vector3(0, 3.2, 2.5), 'ffcf9a', .5, 9.0)
	# red carpet down the hall
	_box(Vector3(0, .012, 2.0), Vector3(1.6, .02, 4.6), _paint('8a1424', '5e0c18', 2.0, 3.0, Vector3(0, 0, 1), Color('c99a2e'), 1.0), false)

# ---------------------------------------------------------------- helpers

func _paint(a: String, b: String, sc := 2.0, stripes := 0.0, axis := Vector3.RIGHT, stripe := Color.BLACK, stripe_mix := 0.0, grain := .35) -> ShaderMaterial:
	var key := '%s%s%.1f%.1f%s%s%.1f%.2f' % [a, b, sc, stripes, axis, stripe, stripe_mix, grain]
	if _cache.has(key): return _cache[key]
	var m := ShaderMaterial.new()
	m.shader = PAINT
	m.set_shader_parameter('tint', Color(a))
	m.set_shader_parameter('tint2', Color(b))
	m.set_shader_parameter('scale', sc)
	m.set_shader_parameter('stripes', stripes)
	m.set_shader_parameter('stripe_axis', axis)
	m.set_shader_parameter('stripe_color', stripe)
	m.set_shader_parameter('stripe_mix', stripe_mix)
	m.set_shader_parameter('grain', grain)
	_cache[key] = m
	return m

func _ember(color: String, power: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = PAINT
	m.set_shader_parameter('tint', Color(color).darkened(.3))
	m.set_shader_parameter('tint2', Color('2a120a'))
	m.set_shader_parameter('scale', 7.0)
	var g := Color(color)
	g.a = power
	m.set_shader_parameter('glow', g)
	m.set_meta('glow', g)
	embers.append(m)
	return m

func _glow(color: String, power: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color)
	m.emission_enabled = true
	m.emission = Color(color)
	m.emission_energy_multiplier = power
	return m

func _dark(c: String, k: float) -> String:
	return Color(c).darkened(k).to_html(false)

func _put(mesh: Mesh, p: Vector3, mat: Material, shadow := true) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	if not shadow: node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	node.position = p
	return node

func _box(p: Vector3, size: Vector3, mat: Material, shadow := true) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return _put(b, p, mat, shadow)

func _solid(p: Vector3, size: Vector3, mat: Material, round := false) -> void:
	if round: _cyl(p, size.x * .5, size.y, mat)
	else: _box(p, size, mat)
	solids.append(AABB(p - size * .5, size))

func _cyl(p: Vector3, r: float, h: float, mat: Material, shadow := true) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 14
	c.rings = 1
	return _put(c, p, mat, shadow)

func _cone(p: Vector3, r: float, h: float, mat: Material, rot := Vector3.ZERO) -> void:
	var c := CylinderMesh.new()
	c.top_radius = 0.0
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 10
	_put(c, p, mat).rotation = rot

func _frustum(p: Vector3, bottom: float, top: float, h: float, mat: Material) -> void:
	var c := CylinderMesh.new()
	c.top_radius = top * .5
	c.bottom_radius = bottom * .5
	c.height = h
	c.radial_segments = 4
	_put(c, p, mat).rotation.y = PI * .25

func _ball(p: Vector3, size: Vector3, mat: Material, shadow := true) -> void:
	var s := SphereMesh.new()
	s.radius = .5
	s.height = 1.0
	s.radial_segments = 12
	s.rings = 6
	_put(s, p, mat, shadow).scale = size

func _flame(p: Vector3, color: String, energy: float, reach: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color(color)
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = 1.4
	l.shadow_enabled = flames.is_empty()
	l.set_meta('energy', energy)
	add_child(l)
	l.position = p
	flames.append(l)

func _fill(p: Vector3, color: String, energy: float, reach: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color(color)
	l.light_energy = energy
	l.omni_range = reach
	add_child(l)
	l.position = p

func _ember_motes(p: Vector3) -> void:
	var sparks := CPUParticles3D.new()
	sparks.amount = 24
	sparks.lifetime = 2.2
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	sparks.emission_box_extents = Vector3(.6, .05, .4)
	sparks.direction = Vector3.UP
	sparks.spread = 18
	sparks.gravity = Vector3(0, .6, 0)
	sparks.initial_velocity_min = .2
	sparks.initial_velocity_max = .6
	sparks.scale_amount_min = .5
	sparks.scale_amount_max = 1.0
	var dot := SphereMesh.new()
	dot.radius = .012
	dot.height = .024
	dot.radial_segments = 4
	dot.rings = 2
	var hot := StandardMaterial3D.new()
	hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hot.albedo_color = Color('ffb050')
	dot.material = hot
	sparks.mesh = dot
	add_child(sparks)
	sparks.position = p
