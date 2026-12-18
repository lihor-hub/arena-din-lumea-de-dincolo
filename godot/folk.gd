extends Node3D

# Village folk built from shared low-poly parts. Faces +Z, origin on the ground.
# Usage: add_child(folk); folk.build('toader'); folk.react(true/false).

const LOOKS := {
	'toader': {'height': 1.84, 'skin': 'd9a27e', 'shirt': 'f3ead6', 'stitch': 'a3172b', 'stitch2': '1d1a24', 'vest': '4a2f22', 'trim': 'e9dcc0',
		'legs': 'ece2cb', 'belt': '8e1e26', 'hat': 'caciula', 'hat_color': '24201f', 'hair': 'e6e2d9', 'beard': 'long', 'prop': 'staff', 'coat': true, 'stoop': .12},
	'forge': {'height': 1.94, 'skin': 'b97a55', 'shirt': 'd9cdb4', 'stitch': '7d1b1b', 'stitch2': '2a2422', 'vest': '5b3a22', 'trim': '3b261a',
		'legs': '3a3433', 'belt': '2b2320', 'hat': 'none', 'hair': '1d1513', 'beard': 'full', 'prop': 'hammer', 'apron': '6b4429', 'bulk': 1.22},
	'luca': {'height': 1.8, 'skin': 'e2b08a', 'shirt': 'f4eedf', 'stitch': 'c2272d', 'stitch2': '2f5aa8', 'vest': '7a4b2a', 'trim': 'd3a64f',
		'legs': 'e9e0cc', 'belt': 'c2272d', 'hat': 'palarie', 'hat_color': '3a2a20', 'hair': '9b5a2c', 'beard': 'none', 'prop': 'tongs', 'bulk': .9},
	'manor': {'height': 1.9, 'skin': 'dfa983', 'shirt': 'efe6d2', 'stitch': 'c99a2e', 'stitch2': '5e1426', 'vest': '6e1430', 'trim': 'cfa14a',
		'legs': '2b2236', 'belt': 'c99a2e', 'hat': 'boyar', 'hat_color': '3b2a24', 'hair': '2a1c17', 'beard': 'mustache', 'prop': 'scroll', 'coat': true, 'fur': '8d6a4a'},
	'fort': {'height': 1.96, 'skin': 'c98f68', 'shirt': 'e7decb', 'stitch': '9b1c22', 'stitch2': '1b2436', 'vest': '3c4a5e', 'trim': 'b7b9c0',
		'legs': '2c2a2e', 'belt': '9b1c22', 'hat': 'helm', 'hat_color': '8c919c', 'hair': '2f2219', 'beard': 'mustache', 'prop': 'spear', 'cloak': '7d1621', 'bulk': 1.12},
	'ilinca': {'height': 1.8, 'skin': 'e9b994', 'shirt': 'fbf5e8', 'stitch': 'd1243a', 'stitch2': '1f1b2c', 'vest': '20263d', 'trim': 'e6b13b',
		'legs': 'f4ede0', 'belt': 'd1243a', 'hat': 'flowers', 'hat_color': 'e8394b', 'hair': '3a2116', 'beard': 'none', 'prop': 'basket', 'skirt': true, 'apron': '1e2033', 'braid': true, 'bulk': .86},
	'villager': {'height': 1.82, 'skin': 'd49c76', 'shirt': 'eee5d0', 'stitch': '2b4f8f', 'stitch2': 'b5202b', 'vest': '8a6a48', 'trim': 'f1e6cc',
		'legs': 'e6dcc6', 'belt': '2b4f8f', 'hat': 'caciula', 'hat_color': '3d332b', 'hair': '4a3220', 'beard': 'mustache', 'prop': 'none'},
	'child': {'height': 1.22, 'skin': 'efc29d', 'shirt': 'fbf6ea', 'stitch': 'e1343e', 'stitch2': '2a63b8', 'vest': 'c63a2b', 'trim': 'f6d65a',
		'legs': 'f1e9d8', 'belt': 'e1343e', 'hat': 'none', 'hair': 'b77834', 'beard': 'none', 'prop': 'none', 'kid': true, 'bulk': .92},
}

static var _materials := {}
static var _meshes := {}

var id := 'villager'
var look: Dictionary
var body := Node3D.new()
var hips := Node3D.new()
var torso := Node3D.new()
var head := Node3D.new()
var arms: Array[Node3D] = []
var elbows: Array[Node3D] = []
var legs: Array[Node3D] = []
var prop := Node3D.new()
var tail: Node3D
var near := false
var warmth := 0.0
var clock := 0.0
var gesture := 0.0
var next_gesture := 3.0
var greet := 0.0

func build(who: String) -> void:
	id = who if LOOKS.has(who) else 'villager'
	look = LOOKS[id]
	for child in body.get_children(): child.queue_free()
	add_child(body)
	var bulk: float = look.get('bulk', 1.0)
	var kid: bool = look.get('kid', false)
	body.scale = Vector3.ONE * float(look.height) / (1.52 if kid else 1.86)
	clock = randf() * 9.0
	next_gesture = 2.0 + randf() * 3.0
	body.add_child(hips)
	hips.position.y = .55 if kid else .93
	_legs(bulk, kid)
	hips.add_child(torso)
	_torso(bulk, kid)
	torso.add_child(head)
	head.position.y = (.42 if kid else .62)
	_head(kid)
	_arms(bulk, kid)
	_prop()
	# soft contact shadow, cheaper than real shadows on the Web build
	var shade := _part(body, 'disc', Vector3(0, .012, 0), Vector3(.62 * bulk, .01, .5), '000000', true)
	shade.material_override = _shadow_material()

func react(is_near: bool) -> void:
	if is_near and not near: greet = 1.0
	near = is_near

# ---------- anatomy ----------

func _legs(bulk: float, kid: bool) -> void:
	var skirt: bool = look.get('skirt', false)
	var length := .52 if kid else .88
	for side in [-1, 1]:
		var leg := Node3D.new()
		hips.add_child(leg)
		leg.position.x = side * .1 * bulk
		legs.append(leg)
		# itari: tight wool trousers, with opinci laced to the knee
		_part(leg, 'cyl', Vector3(0, -length * .3, 0), Vector3(.13 * bulk, length * .6, .13 * bulk), look.legs)
		_part(leg, 'cyl', Vector3(0, -length * .74, 0), Vector3(.105, length * .42, .105), look.legs)
		for i in 3:
			_part(leg, 'box', Vector3(0, -length * (.62 + i * .1), .002), Vector3(.115, .016, .115), '5a3a26', false, Vector3(0, 0, side * .35))
		_part(leg, 'ball', Vector3(0, -length + .035, .045), Vector3(.12, .07, .22), '5b3a24')
		if skirt: leg.scale = Vector3(.85, 1, .85)
	if skirt:
		# poale skirt, dark catrinta wrapped over it with stripes
		_part(hips, 'cone', Vector3(0, -.34, 0), Vector3(.5, .64, .44), look.shirt)
		_part(hips, 'box', Vector3(0, -.36, .19), Vector3(.36, .56, .04), look.apron, false, Vector3(-.2, 0, 0))
		for i in 4:
			_part(hips, 'box', Vector3(0, -.15 - i * .12, .205 + i * .025), Vector3(.37, .025, .03), look.stitch if i % 2 == 0 else look.trim, true, Vector3(-.2, 0, 0))
		for i in 7:
			_diamond(hips, Vector3(-.21 + i * .07, -.6, .27), .028, look.stitch)

func _torso(bulk: float, kid: bool) -> void:
	var h := .42 if kid else .6
	var w := .36 * bulk
	# ie: wide linen shirt, longer for men and falling over the belt
	_part(torso, 'cyl', Vector3(0, h * .5, 0), Vector3(w, h, w * .68), look.shirt)
	if not look.get('skirt', false):
		_part(torso, 'cone', Vector3(0, -.05, 0), Vector3(w * 1.12, .22, w * .78), look.shirt)
		for i in 9:
			_diamond(torso, Vector3(-w * .46 + i * w * .115, -.14, w * .37), .022, look.stitch)
	# chest embroidery: altita-like vertical bands of diamonds
	for col in [-1, 0, 1]:
		for i in (4 if kid else 6):
			_diamond(torso, Vector3(col * .055 * bulk, h * (.48 + i * .085), w * .345), .022 if col == 0 else .016, look.stitch if (i + col) % 2 == 0 else look.stitch2)
	# brau: wide woven belt with three stripes
	_part(torso, 'cyl', Vector3(0, .07, 0), Vector3(w * 1.04, .13, w * .72), look.belt)
	for i in 3:
		_part(torso, 'box', Vector3(0, .03 + i * .04, w * .36), Vector3(w * .9, .012, .01), look.trim if i != 1 else look.stitch2, true)
	# vest (pieptar) or coat, open at the front
	var coat: bool = look.get('coat', false)
	var vlen := h * (.95 if coat else .72)
	for side in [-1, 1]:
		var panel := _part(torso, 'box', Vector3(side * w * .3, h - vlen * .5 + .02, w * .2), Vector3(w * .36, vlen, .05), look.vest)
		panel.rotation.y = side * -.35
		_part(torso, 'box', Vector3(side * w * .13, h - vlen * .5 + .02, w * .31), Vector3(.022, vlen, .02), look.trim, true)
		for i in 4:
			_part(torso, 'ball', Vector3(side * w * .3, h - .1 - i * vlen * .2, w * .29), Vector3(.03, .03, .012), look.stitch if i % 2 else look.trim, true)
	_part(torso, 'box', Vector3(0, h - vlen * .5 + .02, -w * .3), Vector3(w * .95, vlen, .06), look.vest)
	if coat:
		_part(torso, 'cone', Vector3(0, -.28, -.02), Vector3(w * 1.25, .58, w * .9), look.vest)
		_part(torso, 'box', Vector3(0, -.22, w * .4), Vector3(w * .36, .5, .04), look.stitch2)
		_part(torso, 'cyl', Vector3(0, h - .01, 0), Vector3(w * 1.1, .07, w * .8), look.get('fur', look.trim))
	if look.has('apron') and not look.get('skirt', false):
		_part(torso, 'box', Vector3(0, -.16, w * .4), Vector3(w * .75, .62, .03), look.apron, false, Vector3(-.08, 0, 0))
		_part(torso, 'box', Vector3(0, .25, w * .37), Vector3(w * .5, .3, .03), look.apron)
	if look.has('cloak'):
		tail = Node3D.new()
		torso.add_child(tail)
		tail.position = Vector3(0, h, -w * .38)
		_part(tail, 'box', Vector3(0, -.52, -.02), Vector3(w * 1.45, 1.06, .035), look.cloak)
		_part(tail, 'box', Vector3(0, -1.03, -.025), Vector3(w * 1.46, .04, .04), look.trim, true)
	_part(torso, 'cyl', Vector3(0, h + .05, 0), Vector3(.1, .1, .1), look.skin)

func _head(kid: bool) -> void:
	var r := .13 if kid else .115
	_part(head, 'ball', Vector3(0, .1, 0), Vector3(r * 2, r * 2.25, r * 2.05), look.skin)
	_part(head, 'ball', Vector3(0, .09, r * .95), Vector3(.035, .05, .05), _shade(look.skin, .9))
	for side in [-1, 1]:
		_part(head, 'ball', Vector3(side * .042, .13, r * .86), Vector3(.026, .03, .016), '1a1414', true)
		_part(head, 'box', Vector3(side * .045, .168, r * .86), Vector3(.05, .012, .02), look.hair, false, Vector3(0, 0, side * -.15))
		_part(head, 'ball', Vector3(side * r * .98, .1, 0), Vector3(.03, .05, .04), look.skin)
		if kid or id == 'ilinca':
			_part(head, 'ball', Vector3(side * .06, .07, r * .8), Vector3(.035, .025, .01), 'e88a7a', true)
	_part(head, 'ball', Vector3(0, .17, -.02), Vector3(r * 2.1, r * 1.5, r * 2.1), look.hair)
	match look.beard:
		'long':
			_part(head, 'cone', Vector3(0, -.06, r * .62), Vector3(.2, .3, .12), look.hair, false, Vector3(.25 + PI, 0, 0))
			_part(head, 'box', Vector3(0, .045, r * 1.02), Vector3(.12, .03, .03), look.hair)
		'full':
			_part(head, 'ball', Vector3(0, .01, r * .6), Vector3(.22, .2, .14), look.hair)
			_part(head, 'box', Vector3(0, .05, r * 1.0), Vector3(.13, .035, .03), look.hair)
		'mustache':
			for side in [-1, 1]:
				_part(head, 'cyl', Vector3(side * .045, .05, r * .95), Vector3(.025, .09, .025), look.hair, false, Vector3(0, 0, side * 1.1))
	if look.get('braid', false):
		for i in 6:
			_part(head, 'ball', Vector3(0, .05 - i * .07, -r - .02 - i * .005), Vector3(.06, .08, .05), look.hair)
		_part(head, 'ball', Vector3(0, -.38, -r - .05), Vector3(.05, .04, .03), look.stitch, true)
	match look.hat:
		'caciula':
			# tall lambskin cap with a slight forward lean
			_part(head, 'cone', Vector3(0, .32, -.01), Vector3(.27, .3, .27), look.hat_color, false, Vector3(.1, 0, 0), .82)
		'palarie':
			_part(head, 'cyl', Vector3(0, .22, 0), Vector3(.44, .025, .44), look.hat_color)
			_part(head, 'cyl', Vector3(0, .28, 0), Vector3(.2, .12, .2), look.hat_color)
			_part(head, 'cyl', Vector3(0, .245, 0), Vector3(.205, .03, .205), look.stitch, true)
			_part(head, 'ball', Vector3(.09, .3, .03), Vector3(.04, .09, .02), 'e7c24a', true, Vector3(0, 0, -.4))
		'boyar':
			_part(head, 'cyl', Vector3(0, .26, 0), Vector3(.28, .12, .28), look.get('fur', '6a4a35'))
			_part(head, 'ball', Vector3(0, .34, -.01), Vector3(.22, .14, .22), look.vest)
			_part(head, 'ball', Vector3(0, .3, .14), Vector3(.035, .035, .02), look.trim, true)
		'helm':
			_part(head, 'cone', Vector3(0, .29, 0), Vector3(.27, .22, .27), look.hat_color, false, Vector3.ZERO, .2)
			_part(head, 'cyl', Vector3(0, .2, 0), Vector3(.29, .04, .29), '5c606a')
			_part(head, 'box', Vector3(0, .11, r + .015), Vector3(.022, .1, .02), look.hat_color)
		'flowers':
			# headband with a crown of red and white blossoms
			_part(head, 'cyl', Vector3(0, .2, 0), Vector3(.25, .04, .25), look.stitch)
			for i in 7:
				var a := -1.4 + i * .47
				_part(head, 'ball', Vector3(sin(a) * .125, .23 + (i % 2) * .015, cos(a) * .125), Vector3(.055, .05, .055), look.hat_color if i % 2 else 'f9f2e6', true)

func _arms(bulk: float, kid: bool) -> void:
	var h := .42 if kid else .6
	var upper := .22 if kid else .3
	var lower := .2 if kid else .28
	for side in [-1, 1]:
		var arm := Node3D.new()
		torso.add_child(arm)
		arm.position = Vector3(side * .2 * bulk, h - .05, 0)
		arm.rotation.z = side * .08
		arms.append(arm)
		_part(arm, 'cone', Vector3(0, -upper * .5, 0), Vector3(.12 * bulk, upper + .04, .12 * bulk), look.shirt, false, Vector3.ZERO, .75)
		# altita shoulder panel and increț bands
		_part(arm, 'cyl', Vector3(0, -.05, 0), Vector3(.12 * bulk, .07, .12 * bulk), look.stitch)
		for i in 3:
			_diamond(arm, Vector3(side * .002, -.05, .062 * bulk), .016, look.stitch2 if i == 1 else look.trim, Vector3(0, side * (i - 1) * .7, 0))
		_part(arm, 'cyl', Vector3(0, -.13, 0), Vector3(.115 * bulk, .02, .115 * bulk), look.stitch2, true)
		var elbow := Node3D.new()
		arm.add_child(elbow)
		elbow.position.y = -upper
		elbows.append(elbow)
		# wide flared sleeve ending in embroidered cuff
		_part(elbow, 'cone', Vector3(0, -lower * .45, 0), Vector3(.15 * bulk, lower * .9, .15 * bulk), look.shirt, false, Vector3.ZERO, .62)
		_part(elbow, 'cyl', Vector3(0, -lower * .88, 0), Vector3(.148 * bulk, .025, .148 * bulk), look.stitch, true)
		_part(elbow, 'ball', Vector3(0, -lower - .03, 0), Vector3(.075, .085, .075), look.skin)

func _prop() -> void:
	var hand := elbows[1]
	var lower := .2 if look.get('kid', false) else .28
	hand.add_child(prop)
	prop.position.y = -lower - .03
	match look.prop:
		'staff':
			# carved shepherd's crook with notched bands
			_part(prop, 'cyl', Vector3(0, -.02, 0), Vector3(.035, 1.6, .035), '7b5533')
			_part(prop, 'cyl', Vector3(0, .84, .05), Vector3(.035, .14, .035), '7b5533', false, Vector3(.9, 0, 0))
			for i in 4:
				_part(prop, 'cyl', Vector3(0, .5 - i * .08, 0), Vector3(.04, .015, .04), look.stitch if i % 2 else 'e9dcc0', true)
		'hammer':
			_part(prop, 'cyl', Vector3(0, 0, .16), Vector3(.032, .42, .032), '6e4a2d', false, Vector3(PI * .5, 0, 0))
			_part(prop, 'box', Vector3(0, 0, .36), Vector3(.17, .08, .08), '3b3c42')
			_part(prop, 'box', Vector3(.1, 0, .36), Vector3(.04, .1, .1), '66686e')
		'tongs':
			for side in [-1, 1]:
				_part(prop, 'cyl', Vector3(side * .015, -.2, .02), Vector3(.016, .42, .016), '2f3036', false, Vector3(.1, 0, side * .05))
			_part(prop, 'box', Vector3(0, -.42, .04), Vector3(.08, .05, .05), 'ff8a3c', true)
		'scroll':
			_part(prop, 'cyl', Vector3(0, 0, .05), Vector3(.05, .26, .05), 'f0e2bf', false, Vector3(0, 0, PI * .5))
			_part(prop, 'cyl', Vector3(0, 0, .05), Vector3(.056, .03, .056), look.stitch2, true, Vector3(0, 0, PI * .5))
			_part(prop, 'ball', Vector3(0, -.03, .085), Vector3(.03, .03, .012), 'b3121e', true)
		'spear':
			_part(prop, 'cyl', Vector3(0, .25, 0), Vector3(.03, 2.3, .03), '5f4229')
			_part(prop, 'cone', Vector3(0, 1.49, 0), Vector3(.06, .2, .02), 'c9ccd3', false, Vector3.ZERO, .05)
			_part(prop, 'box', Vector3(0, 1.32, 0), Vector3(.06, .1, .01), look.cloak, true)
		'basket':
			prop.position = Vector3(0, -.06, .05)
			_part(prop, 'cone', Vector3(0, -.12, .12), Vector3(.3, .2, .24), 'b8843f', false, Vector3.ZERO, 1.25)
			_part(prop, 'cyl', Vector3(0, -.03, .12), Vector3(.38, .03, .3), '8f5f2a')
			for i in 3:
				_part(prop, 'ball', Vector3(-.08 + i * .08, -.02, .12 + (i % 2) * .04), Vector3(.07, .06, .07), ['d8323b', 'f2c94c', '7fb24a'][i], true)
			_part(prop, 'cyl', Vector3(0, .06, .12), Vector3(.015, .26, .015), '8f5f2a', false, Vector3(0, 0, PI * .5))

# ---------- motion ----------

func _process(dt: float) -> void:
	if arms.is_empty(): return
	clock += dt
	warmth = move_toward(warmth, 1.0 if near else 0.0, dt * 2.6)
	greet = maxf(0.0, greet - dt * .7)
	next_gesture -= dt
	if next_gesture <= 0.0:
		gesture = 1.0
		next_gesture = 4.0 + randf() * 4.0
	gesture = maxf(0.0, gesture - dt * .55)
	var g := sin(gesture * PI)
	var breath := sin(clock * 2.1)
	var w := warmth
	var stoop: float = look.get('stoop', 0.0)
	var wave := sin(greet * PI) * sin(clock * 11.0)
	torso.position.y = breath * .006
	torso.rotation = Vector3(stoop * (1.0 - w * .5) + breath * .01, sin(clock * .7) * .05, sin(clock * 1.05) * .02)
	head.rotation = Vector3(-w * .12 + sin(clock * .6) * .03, sin(clock * .45 + 1.0) * .35 * (1.0 - w), sin(clock * .8) * .04)
	hips.position.y = (.55 if look.get('kid', false) else .93) - absf(sin(clock * 1.4)) * .004
	if tail: tail.rotation.x = .12 + sin(clock * 1.7) * .05 + w * .06
	var la := Vector3(0, 0, -.08)
	var ra := Vector3(0, 0, .08)
	var le := -.2
	var re := -.2
	match id:
		'toader':
			# leans on the crook, strokes the beard, blesses when someone nears
			ra = Vector3(-.5, 0, .1)
			re = -.7
			la = Vector3(-.9 * g - 1.6 * w, 0, -.15 - .3 * w)
			le = -1.5 * g - .4 * w + sin(clock * 5.0) * .1 * g
			head.rotation.x += g * .1 - w * .05 * sin(clock * 2.0)
		'forge':
			# steady hammer strikes, rests hammer on the shoulder and lifts a hand when near
			var strike := pow(absf(sin(clock * 2.4)), 3.0)
			ra = Vector3(lerpf(-.4 - strike * 1.5, -2.4, w), 0, .15)
			re = lerpf(-1.2 + strike * .9, -2.0, w)
			la = Vector3(-.5 * (1.0 - w) - 2.3 * w * greet, 0, -.2 - .5 * w * greet)
			le = -.9 + wave * .4 * w
			torso.rotation.x += strike * .08 * (1.0 - w)
		'luca':
			hips.position.y += absf(sin(clock * 3.2)) * .01 * (1.0 + w)
			ra = Vector3(-.35, 0, .12)
			re = -.5 - g * .6
			la = Vector3(-g * 1.0 - 2.6 * w, 0, -.2 - .6 * w)
			le = -.3 - .5 * w + wave * .5
			head.rotation.z += sin(clock * 2.0) * .06 * w
		'manor':
			# proud, scroll in hand, places hand on chest and bows when greeted
			torso.rotation.x += -.06 + .28 * sin(greet * PI)
			head.rotation.x += -.1
			ra = Vector3(-.6 - g * .5, 0, .1)
			re = -1.0 - g * .4
			la = Vector3(.35 * (1.0 - w) - .9 * w, 0, .2 * (1.0 - w) + .25 * w)
			le = -.4 - 1.6 * w
		'fort':
			# guard: spear upright, scanning; salutes with fist on chest
			ra = Vector3(-.25, 0, .18)
			re = -1.35
			la = Vector3(-.15 - 1.0 * w, 0, -.12 + .35 * w)
			le = -.2 - 1.7 * w
			head.rotation.y = sin(clock * .35) * .55 * (1.0 - w)
			torso.position.y -= sin(greet * PI) * .02
		'ilinca':
			hips.rotation.z = sin(clock * 1.3) * .035
			ra = Vector3(-.15, 0, .3)
			re = -1.4
			la = Vector3(-g * .7 - 2.5 * w, 0, -.15 - .5 * w)
			le = -.4 - g * .6 + wave * .5
			head.rotation.z += .12 * w + sin(clock * 1.2) * .05
		'child':
			var hop := absf(sin(clock * (3.0 + 3.0 * w)))
			body.position.y = hop * (.02 + .07 * w) + sin(greet * PI) * .12
			ra = Vector3(sin(clock * 3.0) * .5 - 2.6 * w, 0, .2 + .5 * w)
			re = -.3 + wave * .5
			la = Vector3(-sin(clock * 3.0) * .5 - 2.6 * w, 0, -.2 - .5 * w)
			le = -.3 - wave * .5
		_:
			# villager: scratches the cap while idle, doffs it toward visitors
			ra = Vector3(-.2 - 2.6 * maxf(g, w * .9), 0, .15 + .35 * maxf(g, w))
			re = -.3 - 1.4 * maxf(g, w) + sin(clock * 9.0) * .15 * g
			la = Vector3(.1, 0, -.1)
			torso.rotation.x += .14 * sin(greet * PI)
	arms[0].rotation = la
	arms[1].rotation = ra
	elbows[0].rotation.x = le
	elbows[1].rotation.x = re
	if look.prop in ['staff', 'spear', 'basket', 'tongs']:
		# keep long props and the basket hanging upright whatever the arm does
		prop.rotation = Vector3(-(ra.x + re), 0, -ra.z)
	if not look.get('skirt', false):
		legs[0].rotation.x = sin(clock * 1.4) * .02
		legs[1].rotation.x = -sin(clock * 1.4) * .02

# ---------- shared geometry ----------

func _diamond(parent: Node3D, p: Vector3, s: float, color: String, rot := Vector3.ZERO) -> void:
	var m := _part(parent, 'box', p, Vector3(s, s, s * .4), color, true, rot)
	m.rotation.z += PI * .25

func _part(parent: Node3D, kind: String, p: Vector3, size: Vector3, color: String, flat := false, rot := Vector3.ZERO, top := 1.0) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = _mesh(kind, top)
	node.material_override = _material(color, flat)
	if flat or size.length() < .12:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	node.position = p
	node.rotation = rot
	node.scale = size
	return node

static func _mesh(kind: String, top: float) -> Mesh:
	var key := '%s%.2f' % [kind, top]
	if _meshes.has(key): return _meshes[key]
	var m: Mesh
	match kind:
		'box':
			m = BoxMesh.new()
		'ball':
			var s := SphereMesh.new()
			s.radius = .5
			s.height = 1.0
			s.radial_segments = 10
			s.rings = 6
			m = s
		_:
			var c := CylinderMesh.new()
			c.radial_segments = 6 if kind == 'disc' else 9
			c.rings = 0
			if kind == 'cone':
				# 'top' is the top radius relative to the base; default cone tapers to 60%
				c.bottom_radius = .5
				c.top_radius = .5 * (top if top != 1.0 else .6)
			else:
				c.bottom_radius = .5
				c.top_radius = .5 * top
			c.height = 1.0
			m = c
	_meshes[key] = m
	return m

static func _material(color: String, flat: bool) -> StandardMaterial3D:
	var key := color + ('f' if flat else '')
	if _materials.has(key): return _materials[key]
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(color)
	paint.roughness = .85
	if flat: paint.metallic_specular = .2
	_materials[key] = paint
	return paint

static func _shadow_material() -> StandardMaterial3D:
	if _materials.has('shadow'): return _materials['shadow']
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0, 0, 0, .32)
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_materials['shadow'] = paint
	return paint

static func _shade(color: String, k: float) -> String:
	return Color(color).darkened(1.0 - k).to_html(false)
