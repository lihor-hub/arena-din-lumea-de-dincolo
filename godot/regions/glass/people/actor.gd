extends "res://folk.gd"

const Tailor = preload("res://tailor.gd")
const Profiles = preload("res://regions/glass/people/profiles.gd")
const TOOLS := {
	"sighting_mirror":preload("res://regions/glass/people/models/sighting_mirror.glb"),
	"bandage":preload("res://regions/glass/people/models/bandage.glb"),
	"wedge":preload("res://regions/glass/people/models/wedge.glb"),
	"hinge":preload("res://regions/glass/people/models/hinge.glb"),
	"plumb":preload("res://regions/glass/people/models/plumb.glb"),
	"tablet":preload("res://regions/glass/people/models/tablet.glb"),
	"folio":preload("res://regions/glass/people/models/folio.glb"),
	"toll_coin":preload("res://regions/glass/people/models/toll_coin.glb"),
	"rescue_rope":preload("res://regions/glass/people/models/rescue_rope.glb"),
}
const GRIP := Vector3(0,-.074,.042)
const LEFT_PALM := Vector3(0,-.087,.026)
const CONTACTS := {
	"bandage":Vector3(-.171,-.009,.030),
	"tablet":Vector3(-.177,.018,.020),
	"folio":Vector3(-.179,.014,.036),
	"rescue_rope":Vector3(-.079,-.133,.033),
}
static var _palm_basis := Basis(Quaternion(Vector3.DOWN,Vector3(.78,-.60,.07).normalized()))

var profile: Dictionary
var station_yaw := 0.0
var work_clock := 0.0
var tool: String
var grip: Node3D
var touch: Marker3D
var work := 0.0
var touch_weight := 0.0
var reflection := false

func dress(speaker: String, data: Dictionary) -> void:
	profile = Profiles.CAST[speaker]
	var base: String = profile.base
	var record: Dictionary = data.get("bells",{}).get("events",{})
	id = "glass/" + speaker if speaker in [Profiles.GUIDE,Profiles.KEEPER,Profiles.MINER,Profiles.RESCUED] else base
	look = LOOKS[base].merged(profile.look,true)
	tool = profile.tool
	reflection = speaker == "Luca" and not record.has("glass.luca")
	if reflection:
		tool = "none"
		look.merge({"shirt":"c2c8ce","vest":"636b82","fur":"878fa0",
			"stitch":"776887","hat_color":"474b5c"},true)
	if speaker == "Ilinca" and record.get("court.watch",-1) == 1: look.cloak = "624754"
	look.prop = tool

	elder = clampf((float(look.get("stoop",0.0))-.05)/.12,0,1)
	var bulk: float = look.get("bulk",1.0)
	body.scale = Vector3.ONE*(float(look.height)/1.8)
	station_yaw = profile.yaw
	rotation.y = station_yaw
	clock = profile.offset
	work_clock = clock
	sway_seed = .71*clock
	add_child(body)
	body.add_child(hips)
	hips.position.y = _stance_height()
	_legs(bulk,false)
	hips.add_child(torso)
	_torso(bulk,false)
	torso.add_child(head)
	head.position.y = .62
	head.scale = profile.face
	_head(false,base)
	_arms(bulk,false)
	_prop()
	var shade := _part(body,"disc",Vector3(0,.012,0),Vector3(.62*bulk,.01,.5),"000000",true)
	shade.material_override = _shadow_material()
	Tailor.fit(self)
	_details(speaker)

func _stance_height() -> float:
	return .88 if id == "glass/" + Profiles.KEEPER else .93

func _prop() -> void:
	if tool == "bow":
		super._prop()
		return
	grip = Node3D.new()
	grip.name = "PalmGrip"
	wrists[1].add_child(grip)
	grip.position = GRIP
	grip.add_child(prop)
	prop.name = "HandTool"
	if TOOLS.has(tool): prop.add_child(TOOLS[tool].instantiate())
	if CONTACTS.has(tool):
		touch = Marker3D.new()
		touch.name = "LeftPalmContact"
		prop.add_child(touch)
		touch.position = CONTACTS[tool]

func _details(speaker: String) -> void:
	match speaker:
		Profiles.GUIDE:
			# A coil stitched to the back strap, with the loose end under her shoulder.
			for i in 16:
				var a := TAU*float(i)/16.0
				var b := TAU*float(i+1)/16.0
				for z in [-.225,-.248,-.271]:
					_rod(torso,Vector3(.103*cos(a),.31+.139*sin(a),z),
						Vector3(.103*cos(b),.31+.139*sin(b),z),.012,"a8916b")
			_rod(torso,Vector3(-.10,.537,.111),Vector3(.128,.107,.116),.023,"483c37")
			_part(torso,"box",Vector3(.109,.126,.132),Vector3(.038,.041,.013),"b69963",false,Vector3(0,0,.4))
		Profiles.KEEPER:
			# A repaired apron and single copper earring.
			_part(head,"ball",Vector3(-.117,.067,.024),Vector3(.017,.027,.014),"bf9466")
			_part(hips,"box",Vector3(.083,-.303,.193),Vector3(.105,.100,.017),"8f7a68",false,Vector3(0,0,.18))
			for i in 4:
				_rod(hips,Vector3(.043+i*.019,-.267,.204),Vector3(.046+i*.019,-.278,.206),.003,"d1b695")
		Profiles.MINER:
			# Thick leather over the load-bearing shoulder, dust in the stitching.
			for i in 3:
				_part(arms[0],"ball",Vector3(-.026,-.058-i*.038,.036),
					Vector3(.167,.074,.127),"594a41")
				_rod(arms[0],Vector3(-.086,-.072-i*.038,.075),
					Vector3(-.030,-.072-i*.038,.103),.004,"b49673")
			_rod(head,Vector3(.074,.130,.100),Vector3(.094,.108,.090),.003,"c18d79")
		Profiles.RESCUED:
			for i in 4:
				_part(knees[0],"cyl",Vector3(0,-.196-i*.026,0),Vector3(.119,.031,.13),
					"c6b59b" if i%2 == 0 else "b2a087",true,Vector3(0,0,.13))
		"Fârtatul":
			_part(torso,"ball",Vector3(-.118,.484,.154),Vector3(.056,.054,.021),"bca478")
			_rod(torso,Vector3(-.149,.460,.168),Vector3(-.088,.503,.163),.004,"574f46")
		"Nefârtatul":
			for i in 3:
				_rod(torso,Vector3(.09,.45-i*.029,.166),Vector3(.143,.476-i*.029,.145),.006,"ada89b")
		"Luca":
			_part(torso,"box",Vector3(.106,.150,.121),Vector3(.089,.107,.020),
				"677289" if reflection else "916e5a",false,Vector3(0,0,.10))
		"Ilinca":
			_diamond(torso,Vector3(.109,.473,.155),.031,"b8b5a5")

func react(is_near: bool) -> void:
	super.react(is_near)
	if not is_near and not speaking: rotation.y = station_yaw

func _process(dt: float) -> void:
	if not is_visible_in_tree() or arms.is_empty(): return
	clock += dt
	warmth = move_toward(warmth,1.0 if near else 0.0,dt*2.7)
	var accent := _face_motion(dt)*voice*float(profile.accent)
	# Work stops on approach. Move the body off its work pose before resuming the cycle.
	work_clock += dt*(1.0-maxf(warmth,voice))
	var beat := fposmod(work_clock,profile.period)
	var hold: float = profile.hold
	var action := smoothstep(.3,1.35,beat)*(1.0-smoothstep(hold,hold+1.15,beat))
	work = action*(1.0-warmth)*(1.0-voice)
	var settle := smoothstep(1.33,1.63,beat)*(1.0-smoothstep(hold-.45,hold,beat))*work
	hips.position.y = _stance_height()
	torso.rotation = Vector3(.026*work,0,.012*sin(clock*1.7))
	head.rotation = Vector3(.15*work-.12*accent,
		.18*sin(clock*.69)*(1.0-work)*(1.0-warmth)*(1.0-voice),
		.10*accent-.065*work)
	if tail: tail.rotation.x = .085+.043*sin(clock*2.23)+.037*sin(clock*3.4)

	var left := Vector3(-.16-.48*accent,0,-.16-.18*accent)
	var right := Vector3(-.26-.36*work,0,.21)
	var bend := -.28-.81*accent
	var clasp := -.72-.45*work
	var pitch := Vector3.ZERO
	match tool:
		"sighting_mirror":
			# Search the far snow for a flash, then trim the bearing with the wrist.
			right = Vector3(-.32-.97*work,-.26*settle,.22+.38*work)
			clasp = -.72-.41*work
			pitch = Vector3(-right.x-clasp+.09,.31*sin(beat*4.2)*settle,.22*work)
			head.rotation += Vector3(-.31*work,.32*work,.08*settle)
			left.x -= .46*work
			bend -= .57*settle
		"bandage":
			# Put tension across the fold, then look back toward the waiting bench.
			right.z -= .34*work
			clasp -= .18*settle
			pitch = Vector3(-.27,.14*settle,.28*work)
			head.rotation.y += .30*settle
		"wedge":
			right.z += .27*work
			pitch = Vector3(-right.x-clasp,-.53*settle,.14*settle)
			head.rotation.z -= .12*settle
			left.x -= .42*work
		"plumb":
			right.z += .46*work
			# Keep the weight below the handle, independently of torso sway.
			clasp = -.51-.37*work
			head.rotation += Vector3(.21*settle,.38*work,-.075*work)
			left.z -= .25*accent
		"tablet", "folio":
			right.z -= .30*work
			pitch = Vector3(-.36,.16*settle,.24*work)
			head.rotation.x += .17*settle
		"hinge":
			clasp -= .45*settle
			pitch = Vector3(-.46,.38*sin(beat*5.2)*settle,-.19*work)
			head.rotation.z += .20*settle
		"toll_coin":
			right.z -= .21*work
			clasp -= .41*settle
			pitch = Vector3(-.21,.47*settle,.13*sin(beat*7.7)*settle)
			head.rotation.y += .19*work
		"rescue_rope":
			right.z -= .34*work
			clasp -= .51*settle
			pitch = Vector3(.28,.11*settle,-.15*work)
			head.rotation.x += .15*settle
		"bow":
			right = Vector3(-.22-.18*work,0,.20)
			clasp = -.43-.19*work
			left.x -= .56*settle
			bend -= .59*settle
			pitch = Vector3(-right.x-clasp,0,0)
		"none":
			# Behind the glass, search for the height of the other hand.
			left.x -= .78*work
			right.x -= .64*work
			bend -= .69*settle
			head.rotation.y -= .35*work

	_posture(left,right)
	arms[0].rotation = left
	arms[1].rotation = right
	elbows[0].rotation.x = bend
	elbows[1].rotation.x = clasp
	_joints(0)
	if reflection: wrists[1].rotation.x -= .84*work
	prop.rotation = pitch
	if tool == "plumb": prop.global_basis = Basis(Vector3.UP,global_rotation.y)*body.scale.x
	touch_weight = smoothstep(.08,.84,settle)
	if touch and touch_weight > 0.0: _place_free_hand()
	for i in brows.size():
		brows[i].rotation.z += (i*2-1)*(float(profile.brow)*.28+.18*work)
		pupils[i].position.y -= .003*settle

func _place_free_hand() -> void:
	# Solve the free arm in torso space with a downward, outward elbow.
	var wrist := wrists[0]
	var target := torso.to_local(touch.global_position)-_palm_basis*LEFT_PALM
	target = torso.to_local(wrist.global_position).lerp(target,touch_weight)
	_reach_hand(0,target,_palm_basis,Vector3(-.6,-1,-.38))
