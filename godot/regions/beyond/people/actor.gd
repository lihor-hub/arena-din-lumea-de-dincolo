extends "res://folk.gd"

const Tailor = preload("res://tailor.gd")
const Profiles = preload("res://regions/beyond/people/profiles.gd")
const TOOLS := {
	"bell_rope":preload("res://regions/beyond/people/models/bell_rope.glb"),
	"shuttle":preload("res://regions/beyond/people/models/shuttle.glb"),
	"pear":preload("res://regions/beyond/people/models/pear.glb"),
	"bowl":preload("res://regions/beyond/people/models/bowl.glb"),
	"clapper":preload("res://regions/beyond/people/models/clapper.glb"),
	"key":preload("res://regions/beyond/people/models/key.glb"),
	"pretzels":preload("res://regions/beyond/people/models/pretzels.glb"),
	"rule":preload("res://regions/beyond/people/models/rule.glb"),
	"reed_mat":preload("res://regions/beyond/people/models/reed_mat.glb"),
	"clay_handle":preload("res://regions/beyond/people/models/clay_handle.glb"),
	"folio":preload("res://regions/glass/people/models/folio.glb"),
	"hinge":preload("res://regions/glass/people/models/hinge.glb"),
	"plumb":preload("res://regions/glass/people/models/plumb.glb"),
	"tablet":preload("res://regions/glass/people/models/tablet.glb"),
}
const GRIP := Vector3(0,-.077,.040)
const FREE_PALM := Vector3(0,-.088,.026)

var profile: Dictionary
var motion: Dictionary
var tool: String
var station_yaw := 0.0
var work_clock := 0.0
var work := 0.0
var contact_weight := 0.0
var contact: Marker3D

func dress(speaker: String, record: Dictionary) -> void:
	profile = Profiles.CAST[speaker]
	var base: String = profile.base
	id = base if profile.get("keep_face",false) else "beyond/" + speaker
	look = LOOKS[base].merged(profile.look,true)
	tool = profile.tool
	motion = Profiles.MOTION[tool]
	look.prop = tool
	var kid: bool = look.get("kid",false)
	var bulk: float = look.get("bulk",1.0)
	elder = clampf((float(look.get("stoop",0.0))-.05)/.12,0,1)
	body.scale = Vector3.ONE * (float(look.height)/(1.24 if kid else 1.8))
	station_yaw = profile.yaw
	if speaker == "Mărioara" and record.get("beyond.name",-1) == 1: station_yaw = -.94
	if speaker == "Smaranda" and record.has("beyond.smaranda") and not record.has("beyond.vigil"): station_yaw = -.70
	if speaker == "Costea" and record.get("beyond.vigil",-1) == 1: station_yaw = -.78
	if speaker == "Iovan" and record.has("beyond.parley"): station_yaw = .72
	rotation.y = station_yaw
	clock = profile.phase
	work_clock = clock
	sway_seed = .71*clock
	add_child(body)
	body.add_child(hips)
	hips.position.y = _stance_height()
	_legs(bulk,kid)
	hips.add_child(torso)
	_torso(bulk,kid)
	torso.add_child(head)
	head.position.y = .42 if kid else .62
	head.scale = profile.get("face",Vector3.ONE) * (1.13 if kid else 1.0)
	_head(kid,profile.get("sculpt",base))
	_arms(bulk,kid)
	_prop()
	var shade := _part(body,"disc",Vector3(0,.012,0),Vector3(.62*bulk,.01,.5),"000000",true)
	shade.material_override = _shadow_material()
	Tailor.fit(self)
	# This rig owns stance and cloth sway. The generic post-process would
	# move the pelvis (after planting the soles) or disturb the arm solve.
	get_node("TailoredClothes").set_process(false)
	_details(speaker)

func _ready() -> void:
	_process(0.0)

func _stance_height() -> float:
	if look.get("kid",false): return .55
	return .88 if look.get("skirt",false) else .93

func _palm_offset(at: Vector3) -> Vector3:
	return at*.84 if look.get("kid",false) else at

func _prop() -> void:
	wrists[1].add_child(prop)
	prop.name = "PalmGrip"
	prop.position = _palm_offset(GRIP)
	if TOOLS.has(tool): prop.add_child(TOOLS[tool].instantiate())
	if motion.has("touch"):
		contact = Marker3D.new()
		contact.name = "WorkContact"
		prop.add_child(contact)
		contact.position = motion.touch

func _details(speaker: String) -> void:
	match speaker:
		"Clopotarul":
			# Felt cap and the frayed edge of the sling stitched through his wrap.
			_part(head,"cone",Vector3(0,.285,-.011),Vector3(.302,.122,.281),look.hat_color,false,Vector3(.05,0,-.11),.68)
			_part(head,"cyl",Vector3(0,.229,-.009),Vector3(.306,.047,.288),"726655",false,Vector3(.05,0,-.11))
			_rod(torso,Vector3(-.133,.517,.113),Vector3(.109,.169,.134),.026,"594a3a")
			for i in 4:
				_rod(torso,Vector3(-.135+i*.011,.487-i*.018,.137),
					Vector3(-.118+i*.011,.482-i*.018,.14),.003,"c0a986")
		"Mărioara":
			# Blue thread and the white seam she has picked apart repeatedly.
			_diamond(torso,Vector3(.058,.258,.115),.036,"82a6b0",Vector3(0,0,.24))
			_rod(torso,Vector3(.047,.214,.121),Vector3(.057,.153,.104),.003,"d1b994")
		"Sânziana":
			for i in 3:
				_part(head,"ball",Vector3(-.089+i*.013,.179+i*.008,.088),
					Vector3(.011,.005,.006),"cbaf73",true,Vector3(0,0,.45))
		"Smaranda":
			# Clay on the apron and thumb-side cuffs, away from the contact surfaces.
			_part(hips,"ball",Vector3(-.074,-.271,.151),Vector3(.095,.062,.010),"ae8873",true,Vector3(0,0,.25))
			_part(elbows[1],"ball",Vector3(-.036,-.205,.045),Vector3(.042,.062,.020),"b18d77",true)
		"Iovan":
			# A burn from the foundry cuts across his eyebrow and cheek.
			_rod(head,Vector3(.089,.207,.082),Vector3(.078,.173,.104),.004,"c58d72")
			_rod(head,Vector3(.094,.139,.092),Vector3(.108,.105,.068),.003,"c58d72")
		"Veta":
			_rod(torso,Vector3(-.13,.495,.116),Vector3(-.077,.47,.132),.012,"a6aeb1")
			_rod(head,Vector3(-.104,.094,.035),Vector3(-.11,.056,.042),.006,"ad9771")
		"Sima":
			for i in 4:
				_rod(torso,Vector3(.10,.211+i*.026,.126),Vector3(.145,.228+i*.026,.119),.003,"a88a5b")
		Profiles.TECLA:
			# Spare reeds sewn into the apron band while her hands are busy.
			for i in 3:
				_rod(torso,Vector3(.097+i*.015,.134,.121),Vector3(.130+i*.014,.393,.109),.005,"9c8660")
		"Fârtatul":
			_part(torso,"ball",Vector3(-.114,.478,.151),Vector3(.058,.056,.021),"bca478")
			_rod(torso,Vector3(-.142,.462,.165),Vector3(-.091,.498,.164),.004,"55473a")
		"Nefârtatul":
			for i in 3:
				_rod(torso,Vector3(.092,.45-i*.029,.166),Vector3(.147,.476-i*.029,.145),.005,"a9a79c")
		"Zmeul cel Bătrân":
			# One horn has been cut short. The binding is frayed at the living edge.
			Form.taper(head,Vector3(-.105,.193,-.037),Vector3(-.201,.301,-.059),.064,.041,"705747")
			Form.taper(head,Vector3(-.201,.301,-.059),Vector3(-.252,.458,-.151),.041,.006,"9c7959")
			Form.taper(head,Vector3(.106,.199,-.035),Vector3(.181,.273,-.061),.065,.044,"7e6452")
			Form.taper(head,Vector3(.174,.265,-.060),Vector3(.189,.283,-.072),.049,.043,"ad906e")
			_rod(torso,Vector3(-.12,.554,.136),Vector3(.13,.304,.167),.029,"3b3a39")
			_part(torso,"box",Vector3(.112,.328,.177),Vector3(.050,.050,.014),"a88a5d",false,Vector3(0,0,-.37))

func react(is_near: bool) -> void:
	super.react(is_near)
	if not is_near and not speaking: rotation.y = station_yaw

func _process(dt: float) -> void:
	if not is_visible_in_tree() or arms.is_empty(): return
	clock += dt
	warmth = move_toward(warmth,1.0 if near else 0.0,dt*2.7)
	var accent := _face_motion(dt)*voice*float(profile.accent)
	var available := 1.0-maxf(warmth,voice)
	work_clock += dt*available
	var beat := fposmod(work_clock,motion.period)
	work = smoothstep(.40,1.48,beat)*(1.0-smoothstep(motion.hold,motion.hold+1.23,beat))*available
	var stroke := smoothstep(1.48,1.83,beat)*(1.0-smoothstep(motion.hold-.40,motion.hold,beat))*work
	var wave := sin((beat-1.6)*float(motion.tap))*stroke
	hips.position.y = _stance_height()
	torso.rotation = Vector3(float(motion.lean)*work,-.10*work+.06*accent,.02*sin(clock*1.5))
	head.rotation = Vector3(.20*work-.14*accent,.15*sin(clock*.69)*(1.0-work)*available,
		.13*accent-.084*work)
	if tail: tail.rotation.x = .064+.032*sin(clock*2.23)
	_posture(Vector3(-.42-accent,0,-.17),Vector3(-.43-work,0,.13))
	_joints(0.0)
	_pose_hands(stroke,wave,accent)
	for i in brows.size():
		var side := float(i*2-1)
		brows[i].rotation.z += side*(float(profile.brow)*.28+.09*work)
		pupils[i].position.y -= .004*work

func _pose_hands(stroke: float, wave: float, accent: float) -> void:
	var kid: bool = look.get("kid",false)
	var reach := .78 if kid else 1.0
	var right := arms[1].position + Vector3(.029,-.38,.202)*reach
	right += (Vector3(motion.raise)*work+Vector3(motion.sweep)*wave)*reach
	var palm := Basis.from_euler(Vector3(.11,-.11,.15)+Vector3(motion.tilt)*work
		+Vector3(.12,.22,.07)*wave)
	# A plumb hangs level even as the arm and torso lean.
	if tool == "plumb":
		palm = torso.global_basis.orthonormalized().inverse()*Basis(Vector3.UP,global_rotation.y)
	_reach_hand(1,right-palm*prop.position,palm,Vector3(.75,-1.0,-.40))

	# The free hand withdraws from the work before it gestures. The conversation
	# uses a series of short accents with different amplitudes for each speaker.
	var left := arms[0].position+Vector3(-.019,-.454,.089)*reach
	left += Vector3(.115,.188,.19)*accent*reach
	var free_basis := Basis.from_euler(Vector3(-.18-.37*accent,.22*accent,-.14+.26*accent))
	contact_weight = smoothstep(.04,.94,stroke)
	if contact and contact_weight > 0.0:
		var working_basis := Basis(Quaternion(Vector3.DOWN,Vector3(.67,-.73,.11).normalized()))
		free_basis = free_basis.slerp(working_basis,contact_weight)
		var pin := torso.to_local(contact.global_position)-free_basis*_palm_offset(FREE_PALM)
		left = left.lerp(pin,contact_weight)
	_reach_hand(0,left,free_basis,Vector3(-.75,-1.0,-.40))
