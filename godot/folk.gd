extends Node3D

# Village folk built from shared low-poly parts. Faces +Z, origin on the ground.
# Usage: add_child(folk); folk.build('toader'); folk.react(true/false); folk.speak(true/false).

const Form = preload('res://form.gd')
const Visage = preload('res://visage.gd')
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
	'sheep': {'height': 1.72, 'skin': 'b98465', 'shirt': 'beab8c', 'stitch': '845052', 'stitch2': '425f54', 'vest': '806044', 'trim': 'd4b68a',
		'legs': '796b58', 'belt': '684044', 'hat': 'kerchief', 'hat_color': '923f4e', 'hair': '756864', 'beard': 'none', 'prop': 'crook',
		'skirt': true, 'apron': '455b52', 'skirt_color': '63524a', 'fur': 'd3bc94', 'bulk': 1.10, 'iris': '5e694f', 'lip': '995c54'},
	'hermit': {'height': 1.81, 'skin': 'a97556', 'shirt': '665a50', 'stitch': '8d7154', 'stitch2': '594f47', 'vest': '5a5048', 'trim': 'a08a6d',
		'legs': '48423a', 'belt': 'a38a65', 'hat': 'woolhood', 'hat_color': '665950', 'hair': '9b9187', 'beard': 'long', 'prop': 'none',
		'skirt': true, 'apron': '5a5048', 'cloak': '514942', 'bulk': .94, 'stoop': .18, 'iris': '6b5b48'},
	'abbey': {'height': 1.68, 'skin': 'bc947e', 'shirt': '35303f', 'stitch': '65516b', 'stitch2': '524455', 'vest': '2c2735', 'trim': '9a794f',
		'legs': '312937', 'belt': '423246', 'hat': 'veil', 'hat_color': '332d3f', 'hair': 'b5aba1', 'beard': 'none', 'prop': 'none',
		'skirt': true, 'apron': '373045', 'cloak': '282735', 'bulk': .97, 'stoop': .075, 'iris': '50666c', 'lip': '996b61'},
	'watch': {'height': 1.97, 'skin': 'c59372', 'shirt': '9babae', 'stitch': 'ad543d', 'stitch2': '374c60', 'vest': '34495c', 'trim': 'c89961',
		'legs': '3a3b4a', 'belt': '4e332e', 'hat': 'strajer', 'hat_color': '3d343a', 'hair': '543c2e', 'beard': 'mustache', 'prop': 'lantern',
		'coat': true, 'fur': '84716b', 'bulk': 1.18, 'iris': '47555b'},
	# Vânătorul Petru: forester in a long green embroidered coat, felt hat, bow and quiver.
	'lodge': {'height': 1.88, 'skin': 'c28a64', 'shirt': 'e8dcc2', 'stitch': '9b2a24', 'stitch2': 'd8a24a', 'vest': '3f5a3a', 'trim': 'c9a15c',
		'legs': '4a3f33', 'belt': '6b3b26', 'hat': 'hunter', 'hat_color': '334a33', 'hair': '4a3424', 'beard': 'full', 'prop': 'bow',
		'coat': true, 'fur': '7a5a3a', 'bulk': 1.06, 'stoop': .06, 'iris': '4f5f45'},
	# Ileana Ielelor: otherworldly dancer, long silver braid, moonlit wreath, teal and white layered dress.
	'dance': {'height': 1.84, 'skin': 'eed8c8', 'shirt': 'f6f8f4', 'stitch': '3aa6a0', 'stitch2': 'bfe8e4', 'vest': '2b7f86', 'trim': 'e6f2ee',
		'legs': 'f2f4f0', 'belt': '58c0b6', 'hat': 'moonwreath', 'hat_color': 'dff4f0', 'hair': 'd9dde6', 'beard': 'none', 'prop': 'none',
		'skirt': true, 'apron': '2b7f86', 'skirt_color': 'eaf4f2', 'cloak': '9fd8d2', 'braid': true, 'bulk': .84, 'iris': 'cfeaf5', 'lip': 'b98a94', 'glow': '9fe6ea'},
	'bells_sanziana': {'height':1.16,'skin':'dca47d','shirt':'eee0ba','stitch':'607d5b','stitch2':'926640',
		'vest':'586e5c','trim':'d9bb81','legs':'7e6553','belt':'a36d40','hat':'none','hair':'47362c','beard':'none','prop':'none','kid':true,'bulk':.88},
	'bells_fartat': {'height':1.95,'skin':'e4bc88','shirt':'eee0bb','stitch':'8e4a39','stitch2':'af7a41',
		'vest':'906349','trim':'dbc080','legs':'584536','belt':'c48d49','hat':'none','hair':'b5a592','beard':'full','prop':'none','coat':true,'bulk':1.17},
	'bells_nefartat': {'height':1.89,'skin':'b68b73','shirt':'bfc3ad','stitch':'42605d','stitch2':'584758',
		'vest':'394c4c','trim':'9ca093','legs':'34363a','belt':'685a67','hat':'woolhood','hat_color':'39434a','hair':'403736','beard':'goatee','prop':'none','cloak':'414955','bulk':.95},
	'bells_zmeu': {'height':2.13,'skin':'936957','shirt':'a89d79','stitch':'733e30','stitch2':'654c49',
		'vest':'3a343d','trim':'bf835c','legs':'3b3033','belt':'80583e','hat':'none','hair':'d0c0a3','beard':'long','prop':'none','coat':true,'fur':'64514c','bulk':1.28,'stoop':.10},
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
var knees: Array[Node3D] = []
var ankles: Array[Node3D] = []
var soles: Array[Node3D] = []
var wrists: Array[Node3D] = []
var prop := Node3D.new()
var tail: Node3D
var aura: OmniLight3D
var shoulder_rest: Array[Vector3] = []
var elder := 0.0
var sway_seed := 0.0
var prop_detail: Node3D
var eyes: Array[Node3D] = []
var pupils: Array[Node3D] = []
var brows: Array[MeshInstance3D] = []
var brow_y := .155
var mouth: Node3D
var opening: MeshInstance3D
var lower_lip: MeshInstance3D
var teeth: MeshInstance3D
var beard_jaw: MeshInstance3D
var face_skin: MeshInstance3D
var eyelids: MeshInstance3D
var speaking := false
var voice := 0.0
var speech_open:=-1.0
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
var listening := false
var _partner_eyes := Vector3.ZERO
var _stance_clock := 0.0
var _previous_near := false
var _previous_warmth := 0.0
var _attention_time := 0.0
var _attention_blend := 0.0
var _head_aim := Vector2.ZERO
var _jaw := 0.0
var _accent := 0.0
var _beat_time := 0.0
var _head_rest := Vector3.ZERO

func build(who: String) -> void:
	id = who if LOOKS.has(who) else 'villager'
	look = LOOKS[id]
	for child in body.get_children(): child.queue_free()
	add_child(body)
	var bulk: float = look.get('bulk', 1.0)
	var kid: bool = look.get('kid', false)
	elder = clampf((float(look.get('stoop', 0.0)) - .05) / .12, 0.0, 1.0)
	sway_seed = float(hash(who) % 1000) * .01
	arms.clear()
	elbows.clear()
	legs.clear()
	knees.clear(); ankles.clear(); soles.clear()
	wrists.clear()
	shoulder_rest.clear()
	body.scale = Vector3.ONE * float(look.height) / (1.24 if kid else 1.80)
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
	if kid: head.scale = Vector3.ONE * 1.13
	_head(kid)
	if id=='bells_zmeu':
		for side in [-1,1]:
			var brow := Vector3(.20*side,.22,0)
			var bend := Vector3(.30*side,.43,-.05)
			Form.taper(head,brow,bend,.085,.057,'794a3d')
			Form.taper(head,bend,Vector3(.34*side,.53,-.19),.058,.001,'bb8a62')
	_arms(bulk, kid)
	_prop()
	# soft contact shadow, cheaper than real shadows on the Web build
	var shade := _part(body, 'disc', Vector3(0, .012, 0), Vector3(.62 * bulk, .01, .5), '000000', true)
	shade.material_override = _shadow_material()
	if look.has('glow'):
		# Ileana's moonlight: a faint cool aura that also lights her eyes
		aura = OmniLight3D.new()
		aura.light_color = Color(look.glow)
		aura.omni_range = 2.4
		aura.light_energy = .16
		aura.shadow_enabled = false
		body.add_child(aura)
		aura.position = Vector3(.26, 1.94, .72)

func react(is_near: bool) -> void:
	if is_near and not near: greet = 1.0
	near = is_near

func speak(on: bool) -> void:
	if on:
		phrase_clock = 0.0
		_beat_time = 0.0
		if listening: speech_open = 0.0
	speaking = on
	if not on and listening:
		_attention_time = 0.0
		_jaw = 0.0
		_pose_mouth(0.0,.5)

func eye_position() -> Vector3:
	return head.to_global(Vector3(0,.130,.112))

func listen_to(target: Vector3) -> void:
	_previous_near = near
	_previous_warmth = warmth
	_head_rest = head.rotation
	listening = true
	near = true
	warmth = 1.0
	_partner_eyes = target
	_stance_clock = clock
	_attention_time = 0.0
	_head_aim = Vector2(head.rotation.y,head.rotation.x)

func end_listening() -> void:
	listening = false
	near = _previous_near
	warmth = _previous_warmth
	head.rotation = _head_rest

func _stance_height() -> float:
	if look.get('kid', false): return .55
	return .88 if id in ['mill', 'spring', 'shrine', 'watch', 'scribe', 'steward', 'sheep', 'hermit', 'abbey'] else .93

# ---------- anatomy ----------

func _legs(bulk: float, kid: bool) -> void:
	var skirt: bool = look.get('skirt', false)
	var length := .52 if kid else .88
	for side in [-1, 1]:
		var leg := Node3D.new()
		hips.add_child(leg)
		leg.position.x = side * (.108 if skirt else .1) * bulk
		legs.append(leg)
		# knee at a quarter of body height (floor to knee = knee to hip, Vitruvian canon)
		var knee := Node3D.new()
		leg.add_child(knee)
		# ANSUR II tibial landmark height is ~25-28% of stature: put the knee at 27% for adults
		var drop := hips.position.y - (.27 * 1.24 if kid else .265 * 1.80)
		knee.position.y = -drop
		knees.append(knee)
		var ankle := Node3D.new()
		ankle.name = 'Ankle'
		knee.add_child(ankle)
		ankle.position.y = drop-(_stance_height()-.009)+.082
		ankles.append(ankle)
		# Sole markers follow the shoe and remain in heel, toe order.
		for z in [-.075, .2]:
			var mark := Marker3D.new()
			mark.name = 'Sole'
			ankle.add_child(mark)
			mark.position = Vector3(0,-.082,z*(.8 if kid else 1.0))
			soles.append(mark)
		# itari: tight wool trousers, with opinci laced to the knee
		_part(leg, 'cone', Vector3(0, -drop * .5, 0), Vector3(.14 * bulk, drop, .14 * bulk), look.legs, false, Vector3.ZERO, 1.3)
		_part(knee, 'cone', Vector3(0, -(length - drop) * .5, 0), Vector3(.1, length - drop, .1), look.legs, false, Vector3.ZERO, 1.25)
		for i in 3:
			_part(knee, 'box', Vector3(0, drop - length * (.62 + i * .1), .002), Vector3(.115, .016, .115), '5a3a26', false, Vector3(0, 0, side * .35))
		_part(ankle, 'ball', Vector3(0,-.047,.042), Vector3(.15 if id == 'watch' else .12,.07,.22), '443335' if id == 'watch' else '5b3a24')
		if id == 'watch':
			_part(knee, 'cone', Vector3(0,drop-.725,0), Vector3(.132,.24,.135),'443335',false,Vector3.ZERO,1.08)
			_part(knee, 'cyl', Vector3(0,drop-.607,0), Vector3(.147,.045,.147),'77645c')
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

func _head(kid: bool, sculpt_role := '') -> void:
	var r := .13 if kid else .115
	var sculpt := Visage.build(head,id if sculpt_role.is_empty() else sculpt_role,look)
	face_skin = sculpt.face
	eyelids = sculpt.lids
	eyes = sculpt.eyes
	pupils = sculpt.pupils
	brows = sculpt.brows
	brow_y = sculpt.brow_y
	mouth = sculpt.mouth
	opening = sculpt.opening
	lower_lip = sculpt.lower_lip
	teeth = sculpt.teeth
	beard_jaw = sculpt.beard
	match look.hat:
		'caciula':
			# tall lambskin cap with a slight forward lean
			_part(head,'cone',Vector3(0,.307,.009),Vector3(.305,.204,.295),look.hat_color,false,Vector3(.046,0,0),.76)
			_part(head,'cyl',Vector3(0,.213,.005),Vector3(.308,.024,.299),'544043',false,Vector3(.046,0,0))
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
		'marama','kerchief':
			var mountain: bool = look.hat == 'kerchief'
			_part(head,'ball',Vector3(0,.218,.087),Vector3(.217,.031,.087),'652c3c' if mountain else 'ac633d',false,Vector3(0,0,.13))
			for i in range(-2,3):
				_diamond(head,Vector3(i*.034,.224+i*.005,.142-absf(i)*.009),.016 if mountain else .021,'d8a57b' if mountain else 'f5da92')
			var knot := Vector3(-.106,-.005,-.05)
			_part(head,'ball',knot,Vector3(.108,.083,.101),'813847' if mountain else 'e9aa56')
			for i in 2:
				_part(head,'cone',knot+Vector3(-.057-i*.029,-.081,-.010),Vector3(.076,.166,.049),'873e51' if mountain else 'dab26a',false,Vector3(.13,0,-.43-i*.35),.47)
		'hood':
			_part(head,'ball',Vector3(0,.16,-.075),Vector3(.294,.341,.27),look.hat_color)
			for side in [-1,1]:
				_rod(head,Vector3(side*.106,.215,.060),Vector3(side*.147,.062,.051),.052,'615d78')
				_rod(head,Vector3(side*.147,.062,.051),Vector3(side*.091,-.086,.072),.049,look.hat_color)
			_part(head,'ball',Vector3(0,.232,.053),Vector3(.227,.101,.087),'595875')
		'hunter':
			# green felt hat with a cord band and a pheasant feather
			_part(head, 'cyl', Vector3(0, .215, 0), Vector3(.40, .022, .40), look.hat_color)
			_part(head, 'cone', Vector3(0, .285, 0), Vector3(.22, .13, .22), look.hat_color, false, Vector3.ZERO, .8)
			_part(head, 'cyl', Vector3(0, .236, 0), Vector3(.224, .026, .224), look.stitch, true)
			_part(head, 'cone', Vector3(-.1, .36, -.04), Vector3(.035, .26, .012), 'a8743a', false, Vector3(-.35, 0, .55), .1)
			_part(head, 'cone', Vector3(-.095, .35, -.035), Vector3(.016, .2, .014), '2e2a26', false, Vector3(-.35, 0, .55), .1)
		'moonwreath':
			# pale wreath of moonflowers and silver leaves, faintly glowing
			_part(head, 'cyl', Vector3(0, .205, 0), Vector3(.258, .03, .262), 'a9c8c0')
			for i in 9:
				var a := -1.75 + i * .44
				var bloom := _part(head, 'ball', Vector3(sin(a) * .13, .226 + .014 * sin(i * 2.3), cos(a) * .131), Vector3(.05, .045, .05), 'f2fbf8' if i % 2 == 0 else look.get('glow', 'bfe8e4'), true)
				bloom.material_override = _glow_material(look.get('glow', 'bfe8e4'))
				_part(head, 'ball', Vector3(sin(a + .2) * .135, .214, cos(a + .2) * .136), Vector3(.05, .016, .03), '8fb3ab', true, Vector3(0, a, .4))
			for k in 4:
				var ribbon := _part(head, 'box', Vector3(-.03 + k * .02, .05 - k * .05, -.14), Vector3(.018, .34, .006), ['dff4f0', '58c0b6', 'f2fbf8', '9fd8d2'][k], true, Vector3(.12, 0, .05 * k))
				ribbon.position.y -= .05
		'wreath':
			_part(head,'cyl',Vector3(0,.201,0),Vector3(.252,.032,.257),'6f8147')
			for i in 7:
				var a := -1.53+i*.51
				_rosette(head,Vector3(sin(a)*.126,.223+.013*sin(i*3),cos(a)*.127), ['e1bb68','f3e7ad','c67b81'][i%3],'b68537',.79)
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
				_rosette(head,Vector3(sin(a)*.125,.23+(i%2)*.015,cos(a)*.125), look.hat_color if i%2 else 'f9f2e6','dca557',.87)

func _arms(bulk: float, kid: bool) -> void:
	var h := .42 if kid else .6
	var upper := .22 if kid else .3
	var lower := .2 if kid else .28
	for side in [-1, 1]:
		var arm := Node3D.new()
		torso.add_child(arm)
		# shoulder breadth and slope vary by build: broad men, narrower women, sloped elders
		var female: bool = look.get('skirt', false)
		var breadth: float = look.get('shoulders', (.96 if female else 1.0) * (.95 if elder > .3 else 1.0))
		var slope := (.014 if female else .006) + elder * .02
		# keep biacromial breadth inside the ANSUR II adult range (~20.8-25.3% of stature)
		var half := .148 if kid else clampf(.2 * bulk * breadth, .19, .218)
		var raise := 0.0 if kid else .006 + (.93 - _stance_height()) * .3
		arm.position = Vector3(side * half, h - .05 - slope + raise, elder * .035)
		arm.rotation.z = side * .08
		arms.append(arm)
		shoulder_rest.append(arm.position)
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
		var wrist := Node3D.new()
		elbow.add_child(wrist)
		wrist.position.y = -lower
		wrists.append(wrist)
		_part(wrist, 'ball', Vector3(0, -.05, .004), Vector3(.08, .11, .05), look.skin)

func _prop() -> void:
	var hand := wrists[1]
	hand.add_child(prop)
	prop.position.y = -.03
	match look.prop:
		'bow':
			# longbow held upright with a fletched quiver across the back
			var limb := [Vector3(0, -.62, .05), Vector3(0, -.36, .1), Vector3(0, -.05, .12), Vector3(0, .26, .1), Vector3(0, .52, .05)]
			for i in 4: _rod(prop, limb[i], limb[i + 1], .028, '6e4a2a')
			_part(prop, 'cyl', Vector3(0, -.05, .121), Vector3(.04, .1, .04), look.stitch, true)
			_rod(prop, limb[0], limb[4], .006, 'e8dcc2')
			var quiver := Node3D.new()
			torso.add_child(quiver)
			quiver.position = Vector3(.08, .38, -.2)
			quiver.rotation.z = -.42
			_part(quiver, 'cyl', Vector3.ZERO, Vector3(.1, .52, .1), '6b3b26')
			_part(quiver, 'cyl', Vector3(0, .12, 0), Vector3(.106, .03, .106), look.trim, true)
			_part(quiver, 'cyl', Vector3(0, -.12, 0), Vector3(.106, .03, .106), look.stitch, true)
			for k in 4:
				var x := -.025 + (k % 2) * .05
				var z := -.02 + floorf(k / 2.0) * .04
				_part(quiver, 'cyl', Vector3(x, .32, z), Vector3(.012, .2, .012), 'b08850', true)
				_part(quiver, 'box', Vector3(x, .43, z), Vector3(.004, .07, .03), ['f2efe4', '9b2a24'][k % 2], true)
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
	if not is_visible_in_tree() or get_tree().paused: return
	if arms.is_empty(): return
	clock += dt
	warmth = move_toward(warmth, 1.0 if near else 0.0, dt * 2.6)
	greet = maxf(0.0, greet - dt * .7)
	next_gesture -= dt
	if next_gesture <= 0.0:
		gesture = 1.0
		next_gesture = 4.0 + randf() * 4.0
	gesture = maxf(0.0, gesture - dt * .55)
	var g := 0.0 if listening else sin(gesture * PI)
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
		'hermit','abbey':
			# Quiet, deliberate greetings; the cross stays on the habit.
			var greeting := sin(greet*PI)
			la = Vector3(-.12-.43*greeting,0,-.12)
			le = -.33-.46*greeting
			ra = Vector3(-.19-.26*g-.35*greeting,0,.06-.11*greeting)
			re = -.33-.67*greeting-.26*g
			head.rotation.x += .13*greeting+.08*g
		'shrine','sheep':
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
		'lodge':
			# worried father: grips the bow, rubs his brow, scans the forest edge; reaches out when near
			var worry := .5 + .5 * sin(clock * .7)
			ra = Vector3(-.22, 0, .1)
			re = -.35
			la = Vector3(lerpf(-1.25 * worry - .2, -1.35, w), 0, lerpf(-.18, -.32, w))
			le = lerpf(-2.1 * worry - .2, -.35, w) + sin(clock * 6.0) * .06 * worry
			head.rotation.y = sin(clock * .9) * .55 * (1.0 - w)
			head.rotation.x += .1 * worry * (1.0 - w) - .06 * w
			torso.rotation.x += .05 * worry
		'dance':
			# Ileana: slow floating sway, arms trailing like water; turns her palms up when near
			var flow := clock * .85
			body.position.y = .035 + .025 * sin(clock * 1.3)
			hips.rotation.z = sin(flow) * .05
			torso.rotation.z += sin(flow + .6) * .06
			ra = Vector3(-.35 - .5 * sin(flow) - .5 * w, 0, .55 + .35 * sin(flow * .7) + .3 * w)
			la = Vector3(-.35 + .5 * sin(flow) - .5 * w, 0, -.55 - .35 * sin(flow * .7 + 1.0) - .3 * w)
			re = -.25 - .35 * (.5 + .5 * sin(flow * 1.3))
			le = -.25 - .35 * (.5 + .5 * sin(flow * 1.3 + 2.0))
			head.rotation.z += .08 * sin(flow * .5)
			if aura: aura.light_energy = .16 + .045 * sin(clock * 1.7)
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
	if listening:
		# Keep the busy hand on its prop. The free forearm opens and returns on a phrase beat.
		var beat := stress*voice
		var reach := .50 if look.get('kid',false) else .35 if elder>.4 else .70
		la = Vector3(-.25-reach*beat,-.13*beat,-.14-.14*beat)
		le = -.48-.83*beat
		if look.prop == 'none':
			ra = Vector3(-.15-.16*beat,0,.13)
			re = -.35-.28*beat
		if id == 'child': body.position.y = 0.0
	elif voice > .001:
		# Gesture with the free hand, without disturbing the prop grip or feet.
		var lift := .39 if id in ['fort','manor','watch','toader'] else .64
		var inward := .17 if id in ['fort','manor','watch'] else -.14
		la = la.lerp(Vector3(-.39-lift*stress,-.14*stress,inward),voice*.88)
		le = lerpf(le,-.73-.43*stress,voice*.88)
		head.rotation.x += voice*(.041*sin(phrase_clock*3.2)-.064*stress)
		head.rotation.y = lerpf(head.rotation.y,0.0,voice*.94)
		head.rotation.z += .039*voice*sin(phrase_clock*2.7)
		torso.rotation.y += voice*.042*sin(phrase_clock*2.4)
	# relaxed greeting: forearm up, hand waving from the wrist instead of a flung arm
	var hello := 0.0 if listening else clampf(sin(greet * PI) * 1.7, 0.0, 1.0)
	var wide := absf(la.z) > .45 or la.x < -1.5
	if id != 'dance' and hello > 0.0 and wide:
		la = la.lerp(Vector3(-.62, .12, -.3), hello)
		le = lerpf(le, -1.95, hello)
	if id != 'dance' and not look.get('kid', false):
		# open, close-to-body arms when someone is near
		la.z = clampf(la.z, -.48, .48)
		if look.prop == 'none': ra.z = clampf(ra.z, -.48, .48)
	_posture(la, ra)
	arms[0].rotation = la
	arms[1].rotation = ra
	elbows[0].rotation.x = le
	elbows[1].rotation.x = re
	_joints(hello * (1.0 if wide else .35))
	if look.prop in ['staff', 'spear', 'basket', 'tongs']:
		# keep long props and the basket hanging upright whatever the arm does
		prop.rotation = Vector3(-(ra.x + re), 0, -ra.z)

func _plant(airborne: bool) -> void:
	# After knee bend and hip sway, put the lowest sole point back on the ground (y=0).
	# Hopping children and the floating Iele may rise, but never sink below the ground.
	if soles.is_empty(): return
	var low := INF
	for mark in soles: low = minf(low, to_local(mark.global_position).y)
	if airborne and low >= 0.0: return
	hips.position.y -= low / maxf(body.scale.y, .01)

func _joints(hello: float) -> void:
	if knees.size() < 2 or wrists.size() < 2: return
	var kid: bool = look.get('kid', false)
	# Knees: the weight leg locks, the free leg softens (contrapposto); elders stand bent-kneed.
	var stance := _stance_clock if listening else clock
	var shift := sin(stance * .37 + sway_seed) * (1.0 - .5 * elder)
	if id == 'dance': shift = 0.0
	for i in 2:
		var free := maxf(0.0, shift if i == 0 else -shift)
		var bend := .2 * free + .16 * elder + (.04 if kid else .02)
		if kid: bend += .18 * absf(body.position.y) * 6.0
		knees[i].rotation.x = bend
		legs[i].rotation.x = (1.0 if i == 0 else -1.0) * sin(stance * 1.4) * .015 - bend * .55
		# The shoe counter-rotates independently of the knee in a grounded pose.
		# Hopping children and the Iele keep the airborne ankle articulation.
		var airborne: bool = id == 'dance' or (kid and body.position.y > .012)
		ankles[i].basis = Basis.IDENTITY if airborne else (
			knees[i].global_basis.inverse()*global_basis.scaled_local(body.scale*legs[i].scale))
	hips.position.y -= .012 * maxf(absf(shift), elder)
	_plant(kid or id == 'dance')
	# Wrists: a relaxed hand hangs with soft flexion; the free hand waves from the wrist.
	var free_hand := wrists[0]
	free_hand.rotation = Vector3(-.14 - .18 * hello, 0, -.05 + .5 * hello * sin(clock * 8.5))
	if listening: free_hand.rotation.x -= .22*_accent
	elif voice > .001: free_hand.rotation.x += .16 * voice * sin(phrase_clock * 5.3)
	var grip := wrists[1]
	grip.rotation = Vector3.ZERO if look.prop != 'none' else Vector3(-.14, 0, .05)

func _reach_hand(side: int, target: Vector3, palm: Basis, pole: Vector3) -> void:
	# Targets and the elbow pole are in torso space. Keep the two sleeve
	# lengths constant even if a tool or a contact marker is beyond reach.
	var upper := arms[side]
	var elbow := elbows[side]
	var wrist := wrists[side]
	var first := -elbow.position.y
	var second := -wrist.position.y
	var span := target-upper.position
	var direction := span.normalized() if span.length_squared() > .000001 else Vector3.DOWN
	var distance := clampf(span.length(),absf(first-second)+.003,first+second-.003)
	var along := (first*first-second*second+distance*distance)/(2.0*distance)
	var outward := pole-direction*pole.dot(direction)
	if outward.length_squared() < .000001:
		var guide := Vector3.RIGHT if absf(direction.x) < .8 else Vector3.FORWARD
		outward = guide-direction*guide.dot(direction)
	var joint := direction*along+outward.normalized()*sqrt(maxf(0.0,first*first-along*along))
	var arm := Basis(Quaternion(Vector3.DOWN,joint.normalized()))
	var forearm := Basis(Quaternion(Vector3.DOWN,(direction*distance-joint).normalized()))
	upper.basis = arm
	elbow.basis = arm.inverse()*forearm
	wrist.basis = forearm.inverse()*palm

func _posture(la: Vector3, ra: Vector3) -> void:
	# Natural standing: a slow weight shift with the torso counter-tilting (contrapposto),
	# elders keep their gaze level while stooped, and shoulders rise as the arms lift.
	var kid: bool = look.get('kid', false)
	if id != 'dance' and not kid:
		var stance := _stance_clock if listening else clock
		var shift := sin(stance * .37 + sway_seed) * (1.0 - .5 * elder)
		hips.rotation.z = .032 * shift
		torso.rotation.z -= .045 * shift
		head.rotation.z += .02 * shift
		body.position.x = .018 * shift
	var stoop: float = look.get('stoop', 0.0)
	# elders: rounded upper back and a forward-carried head (kyphosis), slightly lowered chin
	torso.rotation.x += elder * .11
	head.rotation.x -= stoop * .75 + elder * .06
	head.position.z = elder * .07
	hips.rotation.x = -elder * .05
	var breath := sin(clock * 2.1) * (.6 if kid else 1.0)
	for i in mini(arms.size(), shoulder_rest.size()):
		var a: Vector3 = la if i == 0 else ra
		var lift := clampf((-a.x - .9) / 1.4, 0.0, 1.0) + clampf((absf(a.z) - .55) / 1.1, 0.0, 1.0)
		lift = minf(lift, 1.2)
		var rest: Vector3 = shoulder_rest[i]
		arms[i].position = Vector3(rest.x * (1.0 - .07 * lift), rest.y + .028 * lift + breath * .003, rest.z)
	if listening: _track_partner()

func _track_partner() -> void:
	var local := torso.to_local(_partner_eyes)-head.position-Vector3.UP*.13
	var yaw := clampf(atan2(local.x,local.z),-.57,.57)
	var pitch := clampf(-atan2(local.y,Vector2(local.x,local.z).length()),-.35,.34)
	_head_aim = _head_aim.lerp(Vector2(yaw,pitch),_attention_blend)
	var nod := .103*sin(PI*smoothstep(.57,1.02,_attention_time))
	head.rotation = Vector3(_head_aim.y+nod-.043*_accent,_head_aim.x,clampf(head.rotation.z,-.08,.08)*.55)
	# Eyes cover the small residual after the head turns, including child/adult height differences.
	var residual := head.to_local(_partner_eyes)-Vector3(0,.13,.112)
	var aim := Vector2(atan2(residual.x,residual.z)*3.4,atan2(residual.y,Vector2(residual.x,residual.z).length())*3.2)
	gaze = gaze.lerp(aim.clamp(-Vector2.ONE,Vector2.ONE),minf(1.0,_attention_blend*1.65))
	for i in pupils.size():
		pupils[i].position = Vector3(gaze.x*.0028+(i*2-1)*.0013,gaze.y*.0028,0)

func _face_motion(dt: float) -> float:
	voice = move_toward(voice,1.0 if speaking else 0.0,dt*(6.8 if speaking else 5.2))
	if voice > 0.0: phrase_clock += dt*(1.17 if id in ['luca','ilinca','child'] else 1.0)
	var t := phrase_clock
	# Vary the vowel shape, and leave brief gaps between clusters of syllables.
	var phrase := smoothstep(-.44,.24,sin(t*4.1+.63)+.33*sin(t*8.6))
	var vowels := pow(.5+.5*sin(t*23.4+1.26*sin(t*8.2)),1.4)
	var open_amount := voice*(clampf(speech_open,0,1) if speech_open>=0 else phrase*vowels)
	var shape := .5+.5*sin(t*10.0+.45)
	var stress := phrase*(.62+.38*sin(t*6.7))*voice
	var emphasis := phrase*(.48+.52*sin(t*5.4)*sin(t*5.4))
	if listening:
		_attention_blend = 1.0-exp(-dt*11.0)
		_attention_time = 0.0 if speaking else _attention_time+dt
		var level := clampf(speech_open,0,1) if speaking else 0.0
		_jaw = move_toward(_jaw,level,dt*(25.0 if level>_jaw else 18.0))
		open_amount = _jaw
		# These recordings contain amplitude, not phonemes. Shape follows the energy of each syllable.
		shape = lerpf(.26,.64,smoothstep(.15,.80,_jaw))
		_beat_time = maxf(0.0,_beat_time-dt)
		if _beat_time<=0.0 and level>.52: _beat_time = .73
		var beat := smoothstep(.73,.58,_beat_time)*smoothstep(.15,.49,_beat_time)
		_accent = lerpf(_accent,beat if speaking else 0.0,1.0-exp(-dt*13.0))
		stress = .25*smoothstep(.38,.56,_attention_time)*(1.0-smoothstep(.88,1.12,_attention_time))+.73*_accent
		emphasis = _accent
	_pose_mouth(open_amount,shape)
	var blink_phase := fposmod(clock+sway_seed+.38*sin(clock*.75),4.3)
	var blink := smoothstep(.025,.092,blink_phase)*(1.0-smoothstep(.125,.228,blink_phase))
	eyelids.set_blend_shape_value(0,blink)
	next_glance -= dt
	if next_glance <= 0.0:
		next_glance = 1.3+.74*(.5+.5*sin(clock*1.91))
		gaze_target = Vector2(sin(clock*1.53),sin(clock*.91+.5)*.49)
	if not listening:
		var aim := Vector2.ZERO if speaking else gaze_target*(1.0-warmth*.78)
		gaze = gaze.lerp(aim,1.0-exp(-dt*(22.0 if speaking else 13.0)))
	var resting_angle := .13 if id in ['mill','shrine'] else -.20
	for i in eyes.size():
		var side := float(i*2-1)
		eyes[i].scale.y = lerpf(1.0+.12*stress,.07,blink)
		eyes[i].scale.z = lerpf(1.0,.08,blink)
		pupils[i].visible=blink<.91
		pupils[i].position = Vector3(gaze.x*.0028+side*.0013,gaze.y*.0024,0)
		brows[i].position.y = brow_y+stress*(.005+.002*side*sin(t*3.6))-.002*blink
		brows[i].rotation.z = side*(resting_angle*.30+.15*stress)+gaze.x*.05
	return emphasis

func _pose_mouth(open_amount: float, shape: float) -> void:
	opening.scale.x = .049 + open_amount*lerpf(-.016,.005,shape)
	opening.scale.y = .008+open_amount*.024
	opening.position.y = -open_amount*.005
	lower_lip.position.y = -.005-open_amount*.014
	lower_lip.position.z = .003-open_amount*(.007 if look.beard == 'long' else .002)
	lower_lip.scale.x = opening.scale.x*.88
	teeth.scale.y = maxf(.001,smoothstep(.15,.55,open_amount))
	teeth.visible = open_amount > .15
	face_skin.set_blend_shape_value(0,open_amount)
	if beard_jaw: beard_jaw.set_blend_shape_value(0,open_amount)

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

static func _glow_material(color: String) -> StandardMaterial3D:
	var key := 'glow' + color
	if _materials.has(key): return _materials[key]
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(color)
	paint.emission_enabled = true
	paint.emission = Color(color)
	paint.emission_energy_multiplier = 1.4
	_materials[key] = paint
	return paint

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
