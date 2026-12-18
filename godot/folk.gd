extends Node3D

# Village folk built from shared low-poly parts. Faces +Z, origin on the ground.
# Usage: add_child(folk); folk.build('toader'); folk.react(true/false); folk.speak(true/false).

const LOOKS := {
	'hamlet': {'height':1.71,'skin':'dca97d','shirt':'f3dbb9','stitch':'ae472a','stitch2':'385558','vest':'ac522b','trim':'ecbb79',
		'legs':'653129','belt':'674039','hat':'marama','hat_color':'daa453','hair':'624931','beard':'none','prop':'basket','skirt':true,'apron':'34494b','skirt_color':'903d2b','braid':true},
	'market': {'height':1.79,'skin':'b97c51','shirt':'f2e7cb','stitch':'2d716c','stitch2':'d79045','vest':'258389','trim':'fad086',
		'legs':'414154','belt':'973e29','hat':'palarie','hat_color':'412e2b','hair':'573522','beard':'goatee','prop':'scroll','bulk':1.13},
	'bailey': {'height':1.9,'skin':'bf815e','shirt':'dfcea8','stitch':'694446','stitch2':'ba874a','vest':'414160','trim':'bfb9ab',
		'legs':'312a35','belt':'814535','hat':'helm','hat_color':'736b67','hair':'44291d','beard':'full','prop':'spear','cloak':'454164','bulk':1.08},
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
	'ionut': {'height':1.62, 'skin':'dfac83', 'shirt':'f5ead6', 'stitch':'39667a', 'stitch2':'c38741', 'vest':'546e79', 'trim':'efd499',
		'legs':'c3b399', 'belt':'844238', 'hat':'none', 'hair':'814734', 'beard':'none', 'prop':'none', 'bulk':.9},
	'costea': {'height':1.87, 'skin':'bd825f', 'shirt':'635456', 'stitch':'aa482b', 'stitch2':'bea27a', 'vest':'362c37', 'trim':'bc8141',
		'legs':'352934', 'belt':'772e32', 'hat':'hood', 'hat_color':'68616a', 'hair':'291f23', 'beard':'goatee', 'prop':'scroll', 'cloak':'514f5d', 'coat':true, 'fur':'57464b'},
	'scribe': {'height':1.73, 'skin':'e2b189', 'shirt':'d8e6e3', 'stitch':'49738b', 'stitch2':'28364f', 'vest':'445775', 'trim':'a5bcb1',
		'legs':'5b626e', 'belt':'34475c', 'hat':'none', 'hair':'754b35', 'beard':'none', 'prop':'scroll', 'bulk':.86, 'iris':'546d62'},
	'steward': {'height':1.92, 'skin':'c69172', 'shirt':'e9d8b8', 'stitch':'a57c49', 'stitch2':'59364c', 'vest':'38304f', 'trim':'d9b477',
		'legs':'332939', 'belt':'755263', 'hat':'boyar', 'hat_color':'3c2b3c', 'hair':'beb5a4', 'beard':'long', 'prop':'scroll',
		'coat':true, 'fur':'786356', 'bulk':1.11, 'iris':'5e6267'},
	'child': {'height': 1.22, 'skin': 'efc29d', 'shirt': 'fbf6ea', 'stitch': 'e1343e', 'stitch2': '2a63b8', 'vest': 'c63a2b', 'trim': 'f6d65a',
		'legs': 'f1e9d8', 'belt': 'e1343e', 'hat': 'none', 'hair': 'b77834', 'beard': 'none', 'prop': 'none', 'kid': true, 'bulk': .92},
	'mill': {'height': 1.74, 'skin': 'd99670', 'shirt': 'f3e4bf', 'stitch': 'a63d33', 'stitch2': '34606a', 'vest': '784233', 'trim': 'e0af69',
		'legs': 'dbba91', 'belt': '8f4135', 'hat': 'marama', 'hat_color': 'edc067', 'hair': '34211e', 'beard': 'none', 'prop': 'sieve',
		'skirt': true, 'apron': '37686a', 'skirt_color': 'a04d38', 'bulk': 1.11, 'iris': '5a3b2b', 'lip': 'a25a55'},
	'spring': {'height': 1.79, 'skin': 'b98164', 'shirt': 'c8c0ac', 'stitch': '59796f', 'stitch2': '563c58', 'vest': '45425e', 'trim': 'bca47d',
		'legs': '4f5355', 'belt': '593748', 'hat': 'hood', 'hat_color': '414460', 'hair': 'cdc7b7', 'beard': 'goatee', 'prop': 'flask',
		'coat': true, 'cloak': '32364d', 'fur': '6b6574', 'stoop': .16, 'bulk': .91, 'iris': '627765'},
	'shrine': {'height': 1.71, 'skin': 'e7ad89', 'shirt': 'f4ebd0', 'stitch': '637d47', 'stitch2': '9c4847', 'vest': '69734b', 'trim': 'e3bd78',
		'legs': 'efe0b8', 'belt': 'a0494a', 'hat': 'wreath', 'hair': '623622', 'beard': 'none', 'prop': 'crook', 'skirt': true,
		'apron': '4c5c45', 'skirt_color': 'ddd1a9', 'bulk': .89, 'iris': '42666c', 'lip': 'ad6665'},
	'watch': {'height': 1.97, 'skin': 'c59372', 'shirt': '9babae', 'stitch': 'ad543d', 'stitch2': '374c60', 'vest': '34495c', 'trim': 'c89961',
		'legs': '3a3b4a', 'belt': '4e332e', 'hat': 'strajer', 'hat_color': '3d343a', 'hair': '543c2e', 'beard': 'mustache', 'prop': 'lantern',
		'coat': true, 'fur': '84716b', 'bulk': 1.18, 'iris': '47555b'},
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
var prop_detail: Node3D
var eyes: Array[Node3D] = []
var pupils: Array[Node3D] = []
var brows: Array[MeshInstance3D] = []
var mouth: Node3D
var opening: MeshInstance3D
var lower_lip: MeshInstance3D
var teeth: MeshInstance3D
var beard_jaw: MeshInstance3D
var beard_y := 0.0
var speaking := false
var voice := 0.0
var phrase_clock := 0.0
var gaze := Vector2.ZERO
var gaze_target := Vector2.ZERO
var next_glance := 0.0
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
	hips.position.y = _stance_height()
	_legs(bulk, kid)
	hips.add_child(torso)
	_torso(bulk, kid)
	_role_clothes()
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

func speak(on: bool) -> void:
	if on and not speaking: phrase_clock = 0.0
	speaking = on

func _stance_height() -> float:
	if look.get('kid', false): return .55
	return .88 if id in ['mill', 'spring', 'shrine', 'watch', 'scribe', 'steward'] else .93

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
		_part(leg, 'ball', Vector3(0, -length + .035, .045), Vector3(.15 if id == 'watch' else .12, .07, .22), '443335' if id == 'watch' else '5b3a24')
		if id == 'watch':
			_part(leg, 'cone', Vector3(0,-.725,0), Vector3(.132,.24,.135),'443335',false,Vector3.ZERO,1.08)
			_part(leg, 'cyl', Vector3(0,-.607,0), Vector3(.147,.045,.147),'77645c')
		if skirt: leg.scale = Vector3(.85, 1, .85)
	if skirt:
		# poale skirt, dark catrinta wrapped over it with stripes
		_part(hips, 'cone', Vector3(0, -.34, 0), Vector3(.5, .64, .44), look.get('skirt_color', look.shirt))
		var drape := Node3D.new()
		hips.add_child(drape)
		drape.position = Vector3(0,-.36,.19)
		drape.rotation.x = -.20
		_part(drape,'box',Vector3.ZERO,Vector3(.36,.56,.04),look.apron)
		for i in 4:
			_part(drape,'box',Vector3(0,.202-i*.119,.024),Vector3(.354,.022,.012),look.stitch if i%2 == 0 else look.trim,true)
		for i in 7:
			_diamond(drape,Vector3(-.15+i*.05,-.225,.027),.024,look.stitch)
		if id == 'mill':
			# Flour-dusted teatowel tucked into the apron.
			var tilt := Vector3(0,0,-.17)
			_part(drape,'box',Vector3(-.099,.116,.033),Vector3(.134,.26,.025),'e8d8ae',false,tilt)
			for i in 3:
				_part(drape,'box',Vector3(-.114,.035-i*.018,.047),Vector3(.126,.010,.008),'995249',true,tilt)

func _torso(bulk: float, kid: bool) -> void:
	var h := .42 if kid else .6
	var w := .36 * bulk
	# ie: wide linen shirt, longer for men and falling over the belt
	_part(torso, 'cyl', Vector3(0, h * .5, 0), Vector3(w, h, w * .68), look.shirt)
	if not look.get('skirt', false):
		_part(torso, 'cone', Vector3(0, -.05, 0), Vector3(w * 1.12, .22, w * .78), look.shirt)
		for i in range(-4,5):
			var x := i*.097
			_diamond(torso,Vector3(w*x,-.14,w*(.367-.62*x*x)),.020,look.stitch)
	# chest embroidery: altita-like vertical bands of diamonds
	for col in [-1, 0, 1]:
		for i in (4 if kid else 6):
			_diamond(torso, Vector3(col * .055 * bulk, h * (.48 + i * .085), w * .345), .022 if col == 0 else .016, look.stitch if (i + col) % 2 == 0 else look.stitch2)
	# brau: wide woven belt with three stripes
	_part(torso, 'cyl', Vector3(0, .07, 0), Vector3(w * 1.04, .13, w * .72), look.belt)
	for i in 3:
		_part(torso,'cyl',Vector3(0,.03+i*.04,0),Vector3(w*1.055,.011,w*.731),look.trim if i != 1 else look.stitch2,true)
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

func _role_clothes() -> void:
	match id:
		'spring':
			for i in 3:
				var a := Vector3(-.163+.043*i,.117,.169)
				_rod(torso,a,a+Vector3(-.11,-.115+i*.022,.022),.013,'8a7648')
				_part(torso,'ball',a+Vector3(-.103,-.113+i*.022,.029),Vector3(.073,.035,.032),['89914e','587458','8b7b66'][i],false,Vector3(0,0,.4))
			_part(torso,'ball',Vector3(.13,-.056,.164),Vector3(.14,.20,.127),'716046')
			_diamond(torso,Vector3(-.082,.42,.154),.068,'b9b081')
		'shrine':
			# Lambswool shoulder wrap, over an embroidered green bodice.
			_part(torso,'ball',Vector3(-.118,.498,-.009),Vector3(.24,.23,.33),'d4c29b')
			for i in 5:
				_part(torso,'ball',Vector3(-.176+i*.030,.433+sin(i)*.041,.133-i*.007),Vector3(.087,.077,.072),'eee2bf')
			_rosette(torso,Vector3(-.073,.416,.160),'b55d59','dca960',.76)
		'watch':
			_part(torso,'box',Vector3(0,.307,.157),Vector3(.057,.48,.038),'75503b',false,Vector3(0,0,-.49))
			_diamond(torso,Vector3(.071,.455,.167),.072,'cbb184')
			_part(torso,'box',Vector3(.071,.455,.19),Vector3(.036,.036,.012),'60483f',false,Vector3(0,0,PI*.25))
			for side in [-1,1]:
				_part(torso,'ball',Vector3(side*.239,.516,-.011),Vector3(.24,.13,.299),'625759')
				_part(torso,'ball',Vector3(side*.218,.507,.107),Vector3(.157,.055,.075),'a0836b')

func _head(kid: bool) -> void:
	var r := .13 if kid else .115
	_part(head, 'ball', Vector3(0, .1, 0), Vector3(r * 2, r * 2.25, r * 2.05), look.skin)
	_part(head, 'ball', Vector3(0, .09, r * 1.00), Vector3(.039, .05, .055), _shade(look.skin, .94))
	for side in [-1, 1]:
		var eye := Node3D.new()
		head.add_child(eye)
		eye.position = Vector3(side * .041,.13,r*.95)
		eye.rotation.y = side*.17
		eyes.append(eye)
		_part(eye,'ball',Vector3.ZERO,Vector3(.040,.024,.016),_shade(look.skin,.57))
		_part(eye,'ball',Vector3(0,0,.005),Vector3(.033,.016,.013),'f1dfca')
		var iris := Node3D.new()
		eye.add_child(iris)
		pupils.append(iris)
		_part(iris,'ball',Vector3(-side*.001,0,.011),Vector3(.014,.017,.007),look.get('iris','4b352d'))
		_part(iris,'ball',Vector3(-.002,.0005,.014),Vector3(.007,.012,.004),'211b23')
		_part(iris,'ball',Vector3(-.005,.004,.0155),Vector3(.005,.005,.003),'fff1cc',true)
		var brow := .13 if id in ['mill','shrine'] else -.20
		brows.append(_part(head,'ball',Vector3(side*.045,.155,r*.94),Vector3(.047,.012,.022),look.hair,false,Vector3(0,side*.18,brow*side)))
		_part(head,'ball',Vector3(side*r*.98,.1,0),Vector3(.03,.05,.04),look.skin)
		if kid or id in ['ilinca','mill','shrine']:
			_part(head,'ball',Vector3(side*.063,.081,r*.845),Vector3(.038,.023,.013),_shade(look.skin,.85),true)
	_mouth(r)
	_part(head,'ball',Vector3(0,.174,-.030),Vector3(r*2.08,r*1.48,r*2.07),look.hair)
	match look.beard:
		'goatee':
			for side in [-1,1]:
				_part(head,'ball',Vector3(side*.066,.037,.087),Vector3(.06,.099,.053),look.hair,false,Vector3(0,0,side*-.3))
			beard_jaw = _part(head,'cone',Vector3(.005,-.059,.11),Vector3(.104,.154,.088),look.hair,false,Vector3(.13,0,PI),.12)
			_part(head,'ball',Vector3(.003,-.012,.133),Vector3(.048,.080,.026),'e4d7bf')
		'long':
			beard_jaw = _part(head, 'cone', Vector3(0, -.06, r * .62), Vector3(.2, .3, .12), look.hair, false, Vector3(.25 + PI, 0, 0))
			_part(head, 'box', Vector3(0, .045, r * 1.02), Vector3(.12, .03, .03), look.hair)
		'full':
			beard_jaw = _part(head, 'ball', Vector3(0, .01, r * .6), Vector3(.22, .2, .14), look.hair)
			_part(head, 'box', Vector3(0, .05, r * 1.0), Vector3(.13, .035, .03), look.hair)
		'mustache':
			for side in [-1, 1]:
				_part(head, 'cyl', Vector3(side * .045, .05, r * .95), Vector3(.025, .09, .025), look.hair, false, Vector3(0, 0, side * 1.1))
	if beard_jaw: beard_y = beard_jaw.position.y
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
		'marama':
			_part(head,'ball',Vector3(0,.179,-.035),Vector3(.287,.195,.267),look.hat_color)
			_part(head,'ball',Vector3(0,.218,.092),Vector3(.222,.043,.107),'ac633d',false,Vector3(0,0,.13))
			for i in range(-2,3):
				_diamond(head,Vector3(i*.034,.224+i*.005,.142-absf(i)*.009),.021,'f5da92')
			for side in [-1,1]:
				_part(head,'ball',Vector3(side*.107,.075,-.023),Vector3(.095,.245,.201),look.hat_color,false,Vector3(0,0,-side*.14))
			var knot := Vector3(-.106,-.005,-.05)
			_part(head,'ball',knot,Vector3(.108,.083,.101),'e9aa56')
			for i in 2:
				_part(head,'cone',knot+Vector3(-.057-i*.029,-.081,-.010),Vector3(.076,.166,.049),'dab26a',false,Vector3(.13,0,-.43-i*.35),.47)
		'hood':
			_part(head,'ball',Vector3(0,.16,-.075),Vector3(.294,.341,.27),look.hat_color)
			for side in [-1,1]:
				_rod(head,Vector3(side*.106,.215,.060),Vector3(side*.147,.062,.051),.052,'615d78')
				_rod(head,Vector3(side*.147,.062,.051),Vector3(side*.091,-.086,.072),.049,look.hat_color)
			_part(head,'ball',Vector3(0,.232,.053),Vector3(.227,.101,.087),'595875')
		'wreath':
			_part(head,'cyl',Vector3(0,.201,0),Vector3(.252,.032,.257),'6f8147')
			for i in 7:
				var a := -1.53+i*.51
				_rosette(head,Vector3(sin(a)*.126,.223+.013*sin(i*3),cos(a)*.127), ['e1bb68','f3e7ad','c67b81'][i%3],'b68537',.79)
			for side in [-1,1]:
				for i in 6:
					var x: float = side*(.106+i*.011+sin(i*4)*.009)
					_part(head,'ball',Vector3(x,.047-i*.055,.006+i*.017),Vector3(.067,.080,.058),['74432c','583221'][i%2],false,Vector3(0,0,side*.23))
				_part(head,'ball',Vector3(side*.164,-.275,.108),Vector3(.054,.045,.048),'ad594e')
		'strajer':
			# Căciulă with ochre braid and winter earflaps.
			_part(head,'cone',Vector3(0,.276,-.033),Vector3(.287,.192,.249),look.hat_color,false,Vector3(.08,0,-.055),.78)
			_part(head,'cyl',Vector3(0,.208,-.008),Vector3(.319,.068,.282),'72605b')
			_part(head,'cyl',Vector3(0,.223,-.008),Vector3(.323,.016,.285),'bb905c')
			for side in [-1,1]:
				_part(head,'ball',Vector3(side*.144,.144,-.027),Vector3(.081,.158,.147),'72605b',false,Vector3(0,0,side*.19))
			_diamond(head,Vector3(0,.227,.14),.036,'dcb475')
		'flowers':
			# headband with a crown of red and white blossoms
			_part(head, 'cyl', Vector3(0, .2, 0), Vector3(.25, .04, .25), look.stitch)
			for i in 7:
				var a := -1.4 + i * .47
				_part(head, 'ball', Vector3(sin(a) * .125, .23 + (i % 2) * .015, cos(a) * .125), Vector3(.055, .05, .055), look.hat_color if i % 2 else 'f9f2e6', true)

func _mouth(r: float) -> void:
	mouth = Node3D.new()
	head.add_child(mouth)
	mouth.position = Vector3(0,.047,r*.987)
	match look.beard:
		'long': mouth.position = Vector3(0,.035,.153)
		'full': mouth.position = Vector3(0,.032,.138)
		'mustache': mouth.position.y = .028
	var lip: String = look.get('lip',_shade(look.skin,.75))
	if look.beard in ['long','full']: lip = _shade(look.hair,.86)
	opening = _part(mouth,'ball',Vector3.ZERO,Vector3(.049,.009,.012),'42252a')
	lower_lip = _part(mouth,'ball',Vector3(0,-.005,.003),Vector3(.044,.007,.010),lip)
	teeth = _part(mouth,'box',Vector3(0,.002,.006),Vector3(.026,.005,.002),'e2c9ac',true)
	teeth.hide()
	if id in ['mill','shrine','ilinca','child']:
		for side in [-1,1]:
			_part(mouth,'ball',Vector3(side*.023,.001,0),Vector3(.018,.007,.010),lip,false,Vector3(0,0,side*.29))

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
		'sieve':
			var q := Vector3(-.14,.024,.051)
			_part(prop,'cyl',q,Vector3(.371,.047,.298),'7d522e')
			_part(prop,'cyl',q+Vector3(0,.026,0),Vector3(.356,.012,.287),'ae8454')
			for i in 12:
				var a := TAU*i/12
				var b := TAU*(i+1)/12
				_rod(prop,q+Vector3(cos(a)*.177,.036,sin(a)*.143),q+Vector3(cos(b)*.177,.036,sin(b)*.143),.023,'e2ad66')
			for i in 13:
				var a := 2.4*i
				var d := sqrt(float(i)/13.0)
				_part(prop,'ball',q+Vector3(cos(a)*.14*d,.033,sin(a)*.11*d),Vector3(.044,.018,.024),['e0bb71','f7df9e','c38c48'][i%3],true,Vector3(0,a,0))
		'flask':
			var q := Vector3(0,.034,.031)
			_part(prop,'ball',q,Vector3(.111,.145,.105),'426d58')
			_part(prop,'ball',q+Vector3(-.014,-.029,.023),Vector3(.083,.084,.075),'78966a')
			_part(prop,'cyl',q+Vector3(0,.079,0),Vector3(.046,.065,.044),'84a888')
			_part(prop,'cyl',q+Vector3(0,.113,0),Vector3(.052,.026,.050),'b78652')
			_part(prop,'ball',q+Vector3(-.026,.03,.046),Vector3(.018,.056,.011),'c8d8a6',true)
			_diamond(prop,q+Vector3(.022,-.033,.056),.033,'d9b36f')
		'crook':
			var bends := [Vector3(0,-.89,0),Vector3(0,.75,0),Vector3(.032,.88,0),
				Vector3(.123,.937,0),Vector3(.227,.906,0),Vector3(.267,.811,0),Vector3(.234,.753,0)]
			for i in range(bends.size()-1):
				_rod(prop,bends[i],bends[i+1],.031,'926241')
				_part(prop,'ball',bends[i+1],Vector3.ONE*.030,'926241')
			for i in 4:
				_part(prop,'cyl',Vector3(0,.18+i*.033,0),Vector3(.038,.015,.039),'d5b875' if i%2 else '899361')
			prop_detail = Node3D.new()
			prop.add_child(prop_detail)
			prop_detail.position = Vector3(.222,.891,0)
			_rod(prop_detail,Vector3.ZERO,Vector3(0,-.064,0),.015,'7e5133')
			_part(prop_detail,'cone',Vector3(0,-.09,0),Vector3(.09,.091,.088),'cc8b46',false,Vector3.ZERO,.49)
			_part(prop_detail,'cyl',Vector3(0,-.135,0),Vector3(.100,.015,.098),'e6b778')
			_part(prop_detail,'ball',Vector3(0,-.148,0),Vector3(.024,.024,.024),'714531')
		'lantern':
			var lamp := Node3D.new()
			prop.add_child(lamp)
			lamp.position.z = .054
			var handle := [Vector3(-.084,-.127,0),Vector3(-.062,-.035,0),Vector3(0,-.004,0),Vector3(.064,-.037,0),Vector3(.084,-.127,0)]
			for i in 4: _rod(lamp,handle[i],handle[i+1],.021,'524047')
			_part(lamp,'cone',Vector3(0,-.15,0),Vector3(.207,.088,.164),'a07455',false,Vector3.ZERO,.27)
			_part(lamp,'box',Vector3(0,-.191,0),Vector3(.19,.035,.15),'65514c')
			_part(lamp,'box',Vector3(0,-.376,0),Vector3(.188,.039,.159),'674848')
			for x in [-1,1]:
				for z in [-1,1]:
					_rod(lamp,Vector3(x*.077,-.37,z*.058),Vector3(x*.077,-.187,z*.058),.018,'b38358')
			_part(lamp,'cyl',Vector3(0,-.332,0),Vector3(.059,.061,.059),'b59061')
			prop_detail = _part(lamp,'ball',Vector3(0,-.278,0),Vector3(.061,.098,.056),'ffd291',true)
			var glow := _material('ffd291',true).duplicate() as StandardMaterial3D
			glow.emission_enabled = true
			glow.emission = Color('ff9239')
			glow.emission_energy_multiplier = .68
			(prop_detail as MeshInstance3D).material_override = glow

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
	hips.position.y = _stance_height() - absf(sin(clock * 1.4)) * .004
	var stress := _face_motion(dt)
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
		'scribe':
			ra = Vector3(-.43-.39*g-.14*w,0,.14)
			re = -.91-.39*g
			la = Vector3(-.41-.34*w,0,.13)
			le = -.71
			head.rotation.x += .23*g*(1.0-w)
		'manor','steward':
			# Proud, scroll in hand, places hand on chest and bows when greeted.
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
		'mill':
			# Sifts in short turns, then tips the tray and nods to the visitor.
			var sift := sin(clock*10.0)*(.12+g*.88)*(1.0-w)
			ra = Vector3(-.51+sift*.11,0,.065+sift*.09)
			re = -.94+sift*.17-w*.15
			la = Vector3(-.59-w*.45,0,.20)
			le = -.82+wave*.15
			torso.rotation.y += sift*.06
			head.rotation.x += .20*(1.0-w)+.19*sin(greet*PI)
			prop.rotation = Vector3(-ra.x-re+.31+sift*.19,w*.16,sift*.23)
		'spring':
			# Inspects the brew, then brings the flask forward with an open hand.
			var inspect := g*(1.0-w)
			ra = Vector3(-.38-.49*w-inspect*.22,0,.22)
			re = -.73-.64*inspect+.12*w
			la = Vector3(-.4-.72*w,0,-.24-.19*w)
			le = -.39-.23*w
			head.rotation = Vector3(.34*inspect-.09*w,.25*inspect,-.12*inspect+.06*w)
			prop.rotation = Vector3(-ra.x-re+.31*inspect,.38*inspect,-.31*inspect+.09*w)
		'shrine':
			ra = Vector3(-.26-.26*g-.41*sin(greet*PI),0,.23)
			re = -.75-.19*g
			la = Vector3(-.28-.97*w,0,-.16-.37*w)
			le = -.37+wave*.46
			head.rotation.z += .14*w+.08*g
			prop.rotation = Vector3(-ra.x-re,0,-ra.z-.1+.13*sin(greet*PI))
			prop_detail.rotation = Vector3(sin(clock*4.4)*(.14*g+.27*greet),0,cos(clock*4.7)*(.14*g+.39*greet))
		'watch':
			# Holds the lantern at hip height; lifts it to see who's coming.
			ra = Vector3(-.22-.61*w-.21*g,-.13*w,.14+.03*w)
			re = -.31-.74*w
			la = Vector3(-.19-.75*sin(greet*PI),0,-.08+.31*sin(greet*PI))
			le = -.23-1.11*sin(greet*PI)
			head.rotation.y = sin(clock*.59)*.47*(1.0-w)
			head.rotation.x += .14*sin(greet*PI)
			prop.rotation = Vector3(-ra.x-re+sin(clock*3.1)*(.09+greet*.24),0,-ra.z+cos(clock*3.7)*(.06+greet*.16))
			prop_detail.scale.y = .098*(1.0+.12*sin(clock*11.3)+.09*sin(clock*19.7))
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
	if voice > .001:
		# Gesture with the free hand, without disturbing the prop grip or feet.
		var lift := .39 if id in ['fort','manor','watch','toader'] else .64
		var inward := .17 if id in ['fort','manor','watch'] else -.14
		la = la.lerp(Vector3(-.39-lift*stress,-.14*stress,inward),voice*.88)
		le = lerpf(le,-.73-.43*stress,voice*.88)
		head.rotation.x += voice*(.051*sin(phrase_clock*3.2)-.09*stress)
		head.rotation.z += .053*voice*sin(phrase_clock*2.7)
		torso.rotation.y += voice*.042*sin(phrase_clock*2.4)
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

func _face_motion(dt: float) -> float:
	voice = move_toward(voice,1.0 if speaking else 0.0,dt*(6.8 if speaking else 5.2))
	if voice > 0.0: phrase_clock += dt*(1.17 if id in ['luca','ilinca','child'] else 1.0)
	var t := phrase_clock
	# Vary the vowel shape, and leave brief gaps between clusters of syllables.
	var phrase := smoothstep(-.44,.24,sin(t*4.1+.63)+.33*sin(t*8.6))
	var vowels := pow(.5+.5*sin(t*23.4+1.26*sin(t*8.2)),1.4)
	var open_amount := voice*phrase*vowels
	var shape := .5+.5*sin(t*10.0+.45)
	opening.scale.x = .049 + open_amount*lerpf(-.016,.005,shape)
	opening.scale.y = .008+open_amount*.032
	opening.position.y = -open_amount*.007
	lower_lip.position.y = -.005-open_amount*.019
	lower_lip.position.z = .003-open_amount*(.007 if look.beard == 'long' else .002)
	lower_lip.scale.x = opening.scale.x*.88
	teeth.visible = open_amount > .25
	if beard_jaw: beard_jaw.position.y = beard_y-open_amount*.011
	var brow_stress := phrase*(.62+.38*sin(t*6.7))*voice
	var blink_phase := absf(fposmod(clock+.38*sin(clock*.75),4.3)-.12)
	var blink := 1.0-smoothstep(.016,.09,blink_phase)
	next_glance -= dt
	if next_glance <= 0.0:
		next_glance = 1.3+.74*(.5+.5*sin(clock*1.91))
		gaze_target = Vector2(sin(clock*1.53),sin(clock*.91+.5)*.49)
	gaze = gaze.lerp(gaze_target*(1.0-maxf(warmth*.71,voice*.80)),1.0-exp(-dt*13.0))
	var resting_angle := .13 if id in ['mill','shrine'] else -.20
	for i in eyes.size():
		var side := float(i*2-1)
		eyes[i].scale.y = lerpf(1.0+.12*brow_stress,.10,blink)
		pupils[i].position = Vector3(gaze.x*.005,gaze.y*.004,0)
		brows[i].position.y = .155+brow_stress*(.008+.003*side*sin(t*3.6))-.003*blink
		brows[i].rotation.z = side*(resting_angle+.25*brow_stress)+gaze.x*.074
	return phrase*(.48+.52*sin(t*5.4)*sin(t*5.4))

# ---------- shared geometry ----------

func _rod(parent: Node3D, a: Vector3, b: Vector3, width: float, color: String) -> void:
	var m := _part(parent,'cyl',(a+b)*.5,Vector3(width,a.distance_to(b),width),color)
	m.quaternion = Quaternion(Vector3.UP,(b-a).normalized())

func _rosette(parent: Node3D, at: Vector3, color: String, center: String, size: float) -> void:
	for i in 5:
		var a := i*TAU/5.0
		_part(parent,'ball',at+Vector3(cos(a),sin(a),0)*.023*size,Vector3(.034,.026,.022)*size,
			color,true,Vector3(0,0,a))
	_part(parent,'ball',at+Vector3(0,0,.013),Vector3(.025,.025,.018)*size,center,true)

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
