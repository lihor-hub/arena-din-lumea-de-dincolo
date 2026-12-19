extends RefCounted

const F = preload('res://form.gd')
const Wardrobe = preload('res://atelier/costume/wardrobe.gd')
const Children = preload('res://atelier/costume/children.gd')
const MIHAI := Children.MIHAI

# Garment meshes mount on the original joints. The wrists still carry the
# articulated hands and the legacy prop hierarchy.
static func fit(person: Node3D, requested_child: StringName = &"") -> void:
	if person.has_node('TailoredClothes'): return
	var look: Dictionary = person.get('look')
	var role: String = person.get('id')
	var child := Children.variant(role,requested_child)
	var torso: Node3D = person.get('torso')
	var hips: Node3D = person.get('hips')
	var arms: Array = person.get('arms')
	var elbows: Array = person.get('elbows')
	var legs: Array = person.get('legs')
	var knees: Array = person.get('knees') if person.get('knees') != null else []
	var ankles: Array = person.get('ankles')
	var soles: Array = person.get('soles')
	var wrists: Array = person.get('wrists') if person.get('wrists') != null else []
	var tail: Node3D = person.get('tail')
	var kid: bool = look.get('kid',false)
	var skirt: bool = look.get('skirt',false)
	var bulk: float = look.get('bulk',1.0)
	var height := .42 if kid else .60
	var width := .36*bulk
	var clothes := Children.palette(child,role,look) if child else look
	var child_piece := 'Mihai' if child == MIHAI else 'Marioara'
	_hide_meshes(torso)
	_hide_meshes(hips)
	if child:
		Wardrobe.mount(torso,child_piece+'Blouse',clothes,Vector3.ONE)
		Children.mount_hem(hips,legs,clothes,child)
	elif Wardrobe.TORSOS.has(role):
		Wardrobe.mount(torso,Wardrobe.TORSOS[role],look,Vector3(bulk,height/.60,bulk))
	else:
		_fit_torso(torso,look,role,height,width)

	if skirt:
		for drape in hips.get_children():
			if drape != torso and drape not in legs and not drape is MeshInstance3D:
				if drape is Node3D: drape.hide()
		if role in ['ilinca','hamlet']:
			var piece := 'IlincaSkirt' if role == 'ilinca' else 'VillageSkirt'
			Wardrobe.mount(hips,piece,look,Vector3(bulk,1.0,1.0))
		else:
			_fit_skirt(hips,look,role,bulk)
	if tail:
		_hide_meshes(tail)
		_fit_cloak(tail,look,width)

	var sleeve := child_piece if child else Wardrobe.sleeves(role,look)
	var weave := clampf(bulk,.84,1.19)*(.84 if kid else 1.0)
	for i in 2:
		var side := 2*i-1
		_hide_meshes(legs[i])
		_hide_meshes(arms[i])
		_hide_meshes(elbows[i])
		var knee: Node3D = knees[i] if i < knees.size() else null
		var ankle: Node3D = ankles[i]
		var wrist: Node3D = wrists[i] if i < wrists.size() else null
		if knee: _hide_meshes(knee)
		_hide_meshes(ankle)
		if wrist: _hide_meshes(wrist)
		_fit_leg(legs[i],clothes,role,side,bulk,kid,hips.position.y,knee,ankle,child)
		var sole_width := (.79*.8) if kid else lerpf(.90,1.09,clampf(bulk-.60,0,1))*.95
		soles[i*2].position.z = .066*(.8 if kid else .95)-.13*sole_width
		soles[i*2+1].position.z = .066*(.8 if kid else .95)+.13*sole_width
		if child:
			var shoulder: Vector3 = arms[i].position
			# Separate widths follow the 8y/9y cage landmark comparison.
			shoulder.x = side*(.132 if child == MIHAI else .124)
			shoulder.y -= .004
			arms[i].position = shoulder
			var shoulder_rest: Array = person.get('shoulder_rest')
			shoulder_rest[i] = shoulder
			Wardrobe.mount(arms[i],sleeve+'Upper',clothes,Vector3.ONE)
			Wardrobe.mount(elbows[i],sleeve+'Lower',clothes,Vector3.ONE)
			var crease := F.round_part(elbows[i],Vector3.ZERO,Vector3(.080,.085,.081),clothes.shirt)
			crease.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			Wardrobe.mount(arms[i],sleeve+'Upper',look,Vector3(weave,.22/.30 if kid else 1.0,weave))
			Wardrobe.mount(elbows[i],sleeve+'Lower',look,Vector3(weave,.20/.28 if kid else 1.0,weave))
			_bridge(torso,arms[i],elbows[i],look,sleeve,side,weave,kid)
		_fit_hand(elbows[i],look,side,bulk,kid,wrist,child != &"")

	var motion := ClothMotion.new()
	motion.name = 'TailoredClothes'
	motion.bind(person,role,torso,arms,elbows,tail)
	person.add_child(motion)

# Shoulder caps sit on the torso over the sleeve seam (the deltoid mass), and a small
# sleeve cap fills the elbow crease, so bending arms no longer open gaps.
static func _bridge(torso: Node3D, arm: Node3D, elbow: Node3D, look: Dictionary, sleeve: String, side: int, weave: float, kid: bool) -> void:
	var fabric: String = look.vest if sleeve in ['Guard','Coat','Habit'] else look.shirt
	var cap := F.round_part(torso,arm.position+Vector3(-side*.028,.000,-.002),Vector3(.142,.117,.148)*weave,fabric)
	cap.name = 'ShoulderCap'
	cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var crease := F.round_part(elbow,Vector3(0,.004,.001),Vector3(.119,.096 if kid else .115,.119)*weave,fabric)
	crease.name = 'ElbowCap'
	crease.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _hide_meshes(joint: Node3D) -> void:
	for child in joint.get_children():
		if child is MeshInstance3D: child.hide()

# A profile row is [height, half width, half depth, depth offset]. Front is +Z.
static func _fit_torso(joint: Node3D, look: Dictionary, role: String, h: float, w: float) -> void:
	if role in ['hermit','abbey']:
		_fit_habit(joint,look,w,role=='abbey')
		return
	var shirt := Color(look.shirt)
	var vest := Color(look.vest)
	var trim := Color(look.trim)
	var stitch := Color(look.stitch)
	var thread := Color(look.stitch2)
	var skin := Color(look.skin)
	var coat: bool = look.get('coat',false)
	var skirt: bool = look.get('skirt',false)
	var cloth := Patch.new()
	var linen := [
		Vector4(-h*.33,w*.52,w*.36,.012),
		Vector4(-h*.27,w*.535,w*.37,.009),
		Vector4(-h*.17,w*.49,w*.345,.005),
		Vector4(h*.11,w*.425,w*.315,0),
		Vector4(h*.27,w*.445,w*.337,.006),
		Vector4(h*.50,w*.495,w*.386,.012),
		Vector4(h*.72,w*.525,w*.378,.006),
		Vector4(h*.83,w*.525,w*.350,-.006),
		Vector4(h*.93,w*.410,w*.280,-.012),
		Vector4(h*.99,w*.219,w*.209,-.007),
	]
	if coat:
		for i in 4:
			var row: Vector4 = linen[i]
			linen[i] = Vector4(row.x,row.y*.84,row.z*.84,row.w)
	cloth.loft(linen,shirt,16,.034)
	cloth.loft([
		Vector4(h*.94,.064,.053,-.007),Vector4(h*1.08,.055,.048,0),
		Vector4(h*1.15,.058,.050,.003)],skin,12,.0)
	var outer := [
		Vector4(h*.10,w*.461,w*.355,0),Vector4(h*.27,w*.481,w*.376,.006),
		Vector4(h*.50,w*.531,w*.425,.012),Vector4(h*.72,w*.561,w*.416,.006),
		Vector4(h*.82,w*.562,w*.386,-.006),Vector4(h*.94,w*.432,w*.314,-.012),
		Vector4(h*.991,w*.268,w*.247,-.007),
	]
	if coat:
		outer.push_front(Vector4(-h*.74,w*.60,w*.43,-.014))
		outer.insert(1,Vector4(-h*.63,w*.596,w*.418,-.018))
		outer.insert(2,Vector4(-h*.33,w*.527,w*.404,-.014))
	var opening := .46 if role in ['manor','steward','ilinca','shrine'] else .61
	cloth.loft(outer,vest,16,.027,Vector2(opening,TAU-opening),Vector3.ZERO,.40,h)
	# Fitted binding follows the curved opening and widens into the lapels.
	for side in [-1,1]:
		for i in range(outer.size()-1):
			var a: Vector4 = outer[i]
			var b: Vector4 = outer[i+1]
			var aa: float = (opening+Patch.neck(a.x,h)*.40)*side
			var ab: float = (opening+Patch.neck(b.x,h)*.40)*side
			cloth.seam(outer,Vector2(aa,a.x+.002),Vector2(ab,b.x-.002),.025,trim,.027,.005)
		for y in [h*.32,h*.43,h*.54,h*.65]:
			cloth.diamond(outer,(opening+.18)*side,y,.07,.012,thread.lightened(.20),.027,.007)

	if not skirt and not coat:
		cloth.band(linen,-h*.30,-h*.278,Vector2(0,TAU),stitch,.034,.004,16)
		for i in range(-4,5):
			cloth.diamond(linen,i*.235,-h*.225,.073,.014,thread,.034,.004)
	for row in 6:
		var y := h*(.35+row*.088)
		for col in [-1,0,1]:
			var at: float = col*.22
			cloth.diamond(linen,at,y,.073 if col==0 else .058,.015,stitch,.034,.004)
			if row%2==0:
				cloth.diamond(linen,at,y,.035,.007,thread,.034,.006)
	# Folded collar and wrapped sash, with thin woven border details.
	cloth.band(linen,h*.939,h*.981,Vector2(0,TAU),trim,.034,.009,16)
	if look.has('fur') or role=='toader':
		var collar := Color(look.get('fur',look.trim))
		var collar_rows := [
			Vector4(h*.816,w*.562,w*.405,-.006),Vector4(h*.87,w*.542,w*.397,-.006),
			Vector4(h*.941,w*.449,w*.348,-.012),Vector4(h*.995,w*.280,w*.266,-.006),
		]
		cloth.loft(collar_rows,collar,14,.067,Vector2(.58,TAU-.58),Vector3.ZERO,.36,h)
		if role=='sheep':
			var fleece := [Vector4(h*.68,w*.593,w*.443,.004),Vector4(h*.79,w*.614,w*.439,.001),
				Vector4(h*.90,w*.542,w*.398,-.009),Vector4(h*.986,w*.354,w*.314,-.008)]
			cloth.loft(fleece,collar,24,.14,Vector2(.71,TAU-.71),Vector3.ZERO,.35,h)
			for side: int in [-1,1]:
				cloth.seam(outer,Vector2(side*.69,h*.12),Vector2(side*.61,h*.75),.058,collar,.027,.014)
				for i in 7:
					var a := side*(.90+i*.20)
					var y := h*(.75+.047*sin(i*2.7))
					cloth.diamond(fleece,a,y,.11,.015,collar.darkened(.16),.14,.017)
			cloth.band(outer,h*.108,h*.161,Vector2(.59,TAU-.59),collar,.027,.013,24)
			cloth.badge(cloth.location(outer,.51,h*.66,.027,.020),Vector2(.037,.013),Color('857044'))
	var sash := [
		Vector4(-h*.015,w*.497,w*.406,.001),Vector4(h*.022,w*.516,w*.421,.002),
		Vector4(h*.118,w*.505,w*.411,.001),Vector4(h*.152,w*.497,w*.399,0),
	]
	cloth.loft(sash,Color(look.belt),16,.014)
	cloth.band(sash,h*.019,h*.035,Vector2(0,TAU),trim,.014,.003,16)
	cloth.band(sash,h*.107,h*.123,Vector2(0,TAU),trim,.014,.003,16)
	for i in range(-7,8):
		cloth.diamond(sash,i*.283,h*.072,.090,.010,thread.lightened(.20),.014,.004)

	if look.has('apron') and not skirt:
		var leather := Color(look.apron)
		var apron := [
			Vector4(-h*.75,w*.455,w*.405,.074),Vector4(-h*.70,w*.452,w*.414,.072),
			Vector4(-h*.42,w*.408,w*.417,.071),Vector4(-h*.045,w*.381,w*.420,.061),
			Vector4(h*.18,w*.369,w*.426,.061),Vector4(h*.38,w*.315,w*.433,.045),
			Vector4(h*.70,w*.291,w*.406,.047),
		]
		cloth.loft(apron,leather,10,.031,Vector2(-1.07,1.07))
		cloth.band(apron,-h*.705,-h*.678,Vector2(-1.06,1.06),leather.lightened(.30),.031,.003,10)
		for side in [-1,1]:
			for i in 5:
				cloth.diamond(apron,1.0*side,-h*.66+i*h*.15,.038,.007,trim,.031,.004)
		var buckle_at := cloth.location(sash,0,h*.066,.014,.012)
		cloth.badge(buckle_at,Vector2(.062,.020),Color('b48c56'))
		cloth.badge(buckle_at+Vector3.BACK*.002,Vector2(.042,.010),leather.darkened(.22))
	if role in ['bailey','fort','watch']:
		# Cross-body leather baldric and a small metal brooch.
		cloth.seam(outer,Vector2(-1.06,h*.30),Vector2(.79,h*.76),.062,Color('734d33'),.027,.010)
		cloth.badge(cloth.location(outer,.48,h*.68,.027,.018),Vector2(.049,.030),trim)
	elif role in ['shrine','spring']:
		cloth.badge(cloth.location(outer,-.80,h*.67,.027,.012),Vector2(.042,.016),trim)
	cloth.mount(joint,'FittedTunic')

static func _fit_habit(joint: Node3D, look: Dictionary, w: float, abbey: bool) -> void:
	var cloth := Patch.new()
	var dye := Color(look.vest)
	var braid := Color(look.trim)
	var folds := .057 if abbey else .084
	var habit := [
		Vector4(-.102,w*.58,w*.445,-.012), Vector4(-.03,w*.53,w*.429,-.006),
		Vector4(.052,w*.462,w*.370,0), Vector4(.118,w*.487,w*.389,.002),
		Vector4(.263,w*.548,w*.447,.010), Vector4(.425,w*.575,w*.428,.006),
		Vector4(.503,w*.545,w*.385,-.011), Vector4(.553,w*.420,w*.300,-.010),
		Vector4(.597,w*.237,w*.205,-.002), Vector4(.618,w*.218,w*.190,.002),
	]
	cloth.loft(habit,dye,24,folds)
	cloth.loft([Vector4(.597,.060,.055,-.002), Vector4(.649,.053,.046,0)],Color(look.skin),12,0)
	if abbey:
		var veil := [Vector4(.368,w*.676,w*.476,-.008), Vector4(.425,w*.671,w*.471,-.007),
			Vector4(.507,w*.568,w*.435,-.009), Vector4(.573,w*.372,w*.320,-.003),
			Vector4(.631,w*.224,w*.241,.006), Vector4(.653,w*.218,w*.238,.007)]
		cloth.loft(veil,Color('282430'),20,.052,Vector2(.63,TAU-.63))
		cloth.band(veil,.375,.385,Vector2(.63,TAU-.63),Color('574253'),.052,.006,20)
		cloth.band(veil,.622,.651,Vector2(-.65,.65),Color('332a39'),.052,.005,12)
		for side in [-1,1]:
			cloth.seam(habit,Vector2(side*.07,.106),Vector2(side*.32,.581),.022,Color('6d506d'),folds,.005)
			cloth.seam(habit,Vector2(side*.23,.094),Vector2(side*.42,.552),.009,braid.darkened(.21),folds,.007)
			for i in 5: cloth.diamond(habit,side*.195,.134+i*.062,.059,.011,Color('574463'),folds,.007)
		cloth.band(habit,.024,.087,Vector2(0,TAU),Color('49354b'),folds,.005,24)
		cloth.band(habit,.031,.038,Vector2(0,TAU),braid.darkened(.25),folds,.008,24)
	else:
		cloth.seam(habit,Vector2(-.37,.11),Vector2(-.47,.537),.026,dye.lightened(.13),folds,.006)
		for i in 3:
			var y := .038+i*.010
			cloth.band(habit,y,y+.009,Vector2(0,TAU),Color(look.belt).darkened(.10 if i==1 else 0),folds,.009,30)
		for side in [-1,1]:
			var a := cloth.location(habit,-.43,.054,folds,.018)
			var end := a+Vector3(side*.041,-.137 if side==1 else -.102,.035)
			F.taper(joint,a,end,.006,.003,look.belt)
		F.round_part(joint,cloth.location(habit,-.43,.054,folds,.022),Vector3(.028,.026,.016),look.belt)
	for side in [-1,1]:
		cloth.seam(habit,Vector2(side*.58,.553),Vector2(side*.046,.331),.010,braid,folds,.009)
	cloth.mount(joint,'WoolHabit' if not abbey else 'BrocadeHabit')
	var at := cloth.location(habit,0,.305,folds,.026)
	var cross := Node3D.new()
	cross.name = 'PectoralCross'
	joint.add_child(cross)
	cross.position = at
	var color := 'c6a463' if abbey else '9c7048'
	F.box(cross,Vector3(0,-.015,0),Vector3(.023,.126,.017),color)
	F.box(cross,Vector3(0,.012,.002),Vector3(.088,.020,.017),color)
	if abbey:
		F.box(cross,Vector3(0,.039,.001),Vector3(.044,.014,.016),color)
		F.box(cross,Vector3(0,-.048,.001),Vector3(.055,.014,.016),color).rotation.z = -.35
		F.round_part(cross,Vector3(0,.012,.012),Vector3(.018,.021,.011),'755860')

static func _fit_skirt(joint: Node3D, look: Dictionary, role: String, bulk: float) -> void:
	var cloth := Patch.new()
	if role in ['hermit','abbey']:
		var dye := Color(look.vest)
		var hem := [Vector4(-.835,.252*bulk,.224,.010),Vector4(-.815,.253*bulk,.217,.009),
			Vector4(-.63,.233*bulk,.203,.005),Vector4(-.42,.211*bulk,.187,0),
			Vector4(-.19,.189*bulk,.162,0),Vector4(-.018,.179*bulk,.141,0)]
		cloth.loft(hem,dye,24,.083)
		cloth.band(hem,-.824,-.797,Vector2(0,TAU),dye.darkened(.20),.083,.005,24)
		if role=='abbey':
			cloth.band(hem,-.792,-.778,Vector2(0,TAU),Color('71566b'),.083,.006,24)
			for i in 18: cloth.diamond(hem,TAU*i/18.0,-.754,.080,.011,Color('65516b'),.083,.006)
		cloth.mount(joint,'HabitSkirt','wool')
		return
	var wool := Color(look.get('skirt_color',look.shirt))
	var apron_color := Color(look.apron)
	var thread := Color(look.stitch)
	var trim := Color(look.trim)
	var pleats := [
		Vector4(-.737,.292*bulk,.244,.004),Vector4(-.711,.295*bulk,.247,.004),
		Vector4(-.59,.277*bulk,.228,.005),Vector4(-.38,.254*bulk,.206,.001),
		Vector4(-.20,.214*bulk,.177,0),Vector4(-.052,.172*bulk,.145,0),
		Vector4(.039,.162*bulk,.135,0),
	]
	cloth.loft(pleats,wool,20,.056)
	# Broad hem with a woven running diamond pattern rather than raised blocks.
	cloth.band(pleats,-.724,-.691,Vector2(0,TAU),wool.darkened(.25),.056,.004,20)
	cloth.band(pleats,-.687,-.674,Vector2(0,TAU),trim,.056,.004,20)
	for i in 20:
		cloth.diamond(pleats,TAU*i/20.0,-.644,.087,.013,thread,.056,.005)
	var apron := [
		Vector4(-.68,.288*bulk,.255,.014),Vector4(-.651,.29*bulk,.260,.016),
		Vector4(-.49,.277*bulk,.244,.018),Vector4(-.28,.244*bulk,.205,.013),
		Vector4(-.095,.20*bulk,.172,.010),Vector4(.034,.164*bulk,.158,.008),
	]
	cloth.loft(apron,apron_color,12,.034,Vector2(-.83,.83))
	for y in [-.658,-.622,-.537,-.521]:
		cloth.band(apron,y,y+.011,Vector2(-.831,.831),trim if y<-.63 else thread,.034,.004,12)
	for i in range(-3,4):
		cloth.diamond(apron,i*.217,-.576,.088,.023,thread,.034,.005)
		cloth.diamond(apron,i*.217,-.576,.044,.010,trim,.034,.007)
	if role=='mill':
		var towel := [
			Vector4(-.40,.233*bulk,.225,.040),Vector4(-.35,.233*bulk,.230,.041),
			Vector4(-.21,.224*bulk,.213,.035),Vector4(-.051,.20*bulk,.186,.025),
			Vector4(.025,.167*bulk,.170,.016),
		]
		cloth.loft(towel,Color('eae0c4'),6,.043,Vector2(-.91,-.46))
		cloth.band(towel,-.38,-.367,Vector2(-.91,-.46),thread,.043,.004,6)
	cloth.mount(joint,'PleatedSkirt')

static func _fit_cloak(joint: Node3D, look: Dictionary, width: float) -> void:
	var cloth := Patch.new()
	var dye := Color(look.cloak)
	var trim := Color(look.trim)
	var profile := [
		Vector4(-1.04,width*.83,.078,-.14),Vector4(-.986,width*.82,.079,-.131),
		Vector4(-.77,width*.75,.073,-.100),Vector4(-.52,width*.66,.064,-.074),
		Vector4(-.25,width*.60,.071,-.034),Vector4(-.07,width*.49,.075,-.013),
		Vector4(.021,width*.33,.064,.008),
	]
	cloth.loft(profile,dye,12,.12,Vector2(PI*.55,PI*1.45))
	cloth.band(profile,-1.022,-1.002,Vector2(PI*.55,PI*1.45),trim,.12,.005,12)
	cloth.mount(joint,'DrapedMantle','wool')

static func _fit_leg(joint: Node3D, look: Dictionary, role: String, side: int, bulk: float,
		kid: bool, stance: float, knee: Node3D, ankle: Node3D, child: StringName) -> void:
	var length := stance-.009
	var trousers := Color(look.legs)
	var leather: String = look.get('shoe','3f3334' if role in ['watch','fort','bailey','forge'] else '60422e')
	var wear := .79 if kid else lerpf(.90,1.09,clampf(bulk-.60,0,1))
	var sole := .8 if kid else .95
	var k := -knee.position.y if knee else length*.5
	# Shaped leg rows [y, half width, half depth, front offset]: full thigh tapering to a
	# narrow knee with a kneecap, calf bulging behind, slim ankle above the opinci.
	var thigh := [
		Vector4(-k-.045,.055,.060,.012),Vector4(-k+.01,.058,.063,.013),Vector4(-k*.80,.066,.072,.008),
		Vector4(-k*.55,.075,.081,.002),Vector4(-k*.30,.081,.085,-.004),Vector4(-k*.10,.084,.084,-.006),
		Vector4(-.007,.078,.074,-.005),
	]
	var shin_len := length-k
	var shin := [
		Vector4(-k-shin_len*.93,.041,.047,.006),Vector4(-k-shin_len*.80,.044,.050,.002),
		Vector4(-k-shin_len*.55,.055,.064,-.010),Vector4(-k-shin_len*.36,.062,.071,-.014),
		Vector4(-k-shin_len*.20,.059,.066,-.006),Vector4(-k-shin_len*.06,.054,.061,.010),
		Vector4(-k+.02,.055,.061,.012),Vector4(-k+.06,.058,.063,.011),
	]
	for rows in [thigh,shin]:
		for i in rows.size():
			var ring: Vector4 = rows[i]
			var fullness := 1.09 if child == MIHAI else 1.0
			ring.y *= wear*fullness
			ring.z *= wear
			rows[i] = ring
	var upper := Patch.new()
	upper.loft(thigh,trousers,10,.045)
	upper.mount(joint,'Thigh','wool')
	var cloth := Patch.new()
	cloth.loft(shin,trousers,10,.045)
	var bottom := -length
	var boot := role in ['watch','fort','bailey','forge','costea']
	var shoe_name := 'MihaiBoot' if child == MIHAI else ('Boot' if boot else 'Opinca')
	var shoe_mesh := shoe_name+'Left' if child and side == -1 else shoe_name
	var shoe := Wardrobe.mount(ankle,shoe_mesh,
		{'shoe': leather, 'legs': look.legs},Vector3(wear if child else wear*side,1.0,wear*sole))
	shoe.name = shoe_name
	shoe.position.z = .066*sole
	if boot:
		var cuff := [
			Vector4(bottom+.084,.052,.059,.006),Vector4(bottom+.145,.055,.058,.000),
			Vector4(bottom+.256,.061,.069,.004),Vector4(bottom+.289,.067,.070,.009),
			Vector4(bottom+.303,.064,.067,.009),
		]
		cloth.loft(cuff,Color(leather),10,.039)
		cloth.band(cuff,bottom+.283,bottom+.295,Vector2(0,TAU),Color(leather).lightened(.32),.039,.004,10)
	elif child != MIHAI:
		for i in (2 if child else 3):
			var y := bottom+.12+i*length*.075
			var slant := side*float(i%2*2-1)
			cloth.seam(shin,Vector2(-.87,y+.019*slant),Vector2(.87,y-.019*slant),.035,Color(leather),.045,.004)
	var host: Node3D = knee if knee else joint
	cloth.mount(host,'WoolAndLeather')
	if knee:
		# the shin patch is modelled in hip space: shift it back onto the knee pivot
		(knee.get_node('WoolAndLeather') as Node3D).position.y = k
		var cap := F.round_part(knee,Vector3(0,.0,.012*wear),Vector3(.112,.118,.122)*wear,look.legs)
		cap.name = 'KneeCap'
		cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _fit_hand(elbow: Node3D, look: Dictionary, side: int, bulk: float, kid: bool, wrist_joint: Node3D, child_fit: bool) -> void:
	var lower := .20 if kid else .28
	var weave := clampf(bulk,.84,1.19)*(.84 if kid else 1.0)
	var skin := Color(look.skin)
	# Shape the hand around the existing wrist and tool grip.
	var cloth := Patch.new()
	var grip: bool = side==1 and look.prop!='none'
	var z := .012 if grip else -.002
	var wrist := -lower
	# ANSUR II hand length is 10.3-11.9% of stature
	var span := weave*1.16 if kid else clampf(weave,.9,1.0)*1.38
	# Keep the shuttle's two-hand contact geometry on the Tărâm actor.
	var relaxed_child: bool = child_fit and look.prop == 'none'
	if relaxed_child:
		span *= .94
	var hand := [
		Vector4(wrist-.088*span,.030*span,.019*span,z+.003),
		Vector4(wrist-.070*span,.040*span,.023*span,z),
		Vector4(wrist-.045*span,.039*span,.024*span,z-.002),
		Vector4(wrist-.020*span,.032*span,.021*span,0),
		Vector4(wrist+.004,.027*weave,.022*weave,0),
		Vector4(wrist+.018,.029*weave,.024*weave,0),
	]
	cloth.loft(hand,skin,10,.014)
	for i in 4:
		# Index starts beside the thumb. Taper toward the little finger and
		# stagger the knuckles instead of giving the hand a straight comb edge.
		var x := side*(i-1.5)*.019*span
		var knuckle := wrist-(.084-.003*absf(float(i)-1.0))*span
		var length := [.050,.058,.054,.043][i] as float
		var tip_y := knuckle-length*span*(.65 if grip else .87)
		var curl := (.027+i*.004 if grip else .009+i*.004)*span
		if relaxed_child:
			curl += .004*span
		var width := (1.0-.075*i)*span
		var finger := [
			Vector4(tip_y,.0035*width,.004*width,z+curl),
			Vector4(lerpf(tip_y,knuckle,.30),.008*width,.0075*width,z+curl*.83),
			Vector4(lerpf(tip_y,knuckle,.64),.009*width,.008*width,z+curl*.42),
			Vector4(knuckle+.005*span,.010*width,.009*width,z-.002),
		]
		cloth.loft(finger,skin.darkened(.048 if i%2 else .019),5,.0,Vector2(0,TAU),Vector3(x,0,0))
	# Tip moves toward the grip, with the base planted on the thumb-side palm.
	var root := Vector3(-side*.033*span,wrist-.026*span,.005)
	var axis := Vector3(side*(.23 if grip else -.24),-1.0,.62 if grip else .34)
	var thumb := [
		Vector4(-.064*span,.005*span,.005*span,.003*span),
		Vector4(-.050*span,.010*span,.009*span,-.003*span),
		Vector4(-.032*span,.013*span,.012*span,-.004*span),
		Vector4(0,.011*span,.011*span,0),
	]
	cloth.loft(thumb,skin.lightened(.025),6,0.0,Vector2(0,TAU),root,0.0,.60,
		Basis(Quaternion(Vector3.DOWN,axis.normalized())))
	var holder: Node3D = wrist_joint if wrist_joint else elbow
	cloth.mount(holder,'Hand')
	if wrist_joint: (holder.get_node('Hand') as Node3D).position.y = lower


class ClothMotion extends Node:
	var actor: Node3D
	var torso: Node3D
	var tail: Node3D
	var arms: Array
	var elbows: Array
	var role: String

	func bind(person: Node3D, job: String, trunk: Node3D, upper: Array, lower: Array, cape: Node3D) -> void:
		actor = person
		role = job
		torso = trunk
		arms = upper
		elbows = lower
		tail = cape
		process_priority = 30

	func _process(_dt: float) -> void:
		if not actor.is_visible_in_tree(): return
		var t: float = actor.get('clock')
		var warmth: float = actor.get('warmth')
		var voice: float = actor.get('voice')
		var idle := (1.0-warmth)*(1.0-voice)
		# Folk has already balanced the hips and planted the soles. Animate
		# fabric and upper-body accents after that solve.
		if tail:
			tail.rotation.z = .044*sin(t*1.07-.7)*idle
		if role == 'forge':
			# Consecutive hammer blows: longer lift, brisk strike and a short recoil.
			var beat := fposmod(t*1.24,1.0)
			var lift := smoothstep(.10,.59,beat)*(1.0-smoothstep(.61,.79,beat))
			var rebound := smoothstep(.77,.85,beat)*(1.0-smoothstep(.87,.99,beat))
			var arm: Node3D = arms[1]
			var elbow: Node3D = elbows[1]
			var brace: Node3D = arms[0]
			arm.rotation.x = lerpf(arm.rotation.x,-.52-1.64*lift-.30*rebound,idle)
			elbow.rotation.x = lerpf(elbow.rotation.x,-.34-.82*lift-.42*rebound,idle)
			torso.rotation.y += (.14*lift-.07*rebound)*idle
			torso.rotation.x += (.09-.13*lift+.10*rebound)*idle
			brace.rotation.x -= (.09+.11*lift)*idle
		elif role in ['luca','scribe','mill']:
			var fatigue := sin(t*1.37-.64)*idle
			torso.rotation.z += .026*fatigue
			var free_hand: Node3D = elbows[0]
			free_hand.rotation.x += .048*fatigue


class Patch:
	static var _cloth_materials: Dictionary = {}
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var index := PackedInt32Array()

	static func neck(y: float, h: float) -> float:
		return smoothstep(h*.69,h*.991,y)


	static func _material(kind: String) -> StandardMaterial3D:
		if not _cloth_materials.has(kind):
			var paint := StandardMaterial3D.new()
			paint.vertex_color_use_as_albedo = true
			paint.vertex_color_is_srgb = true
			paint.roughness = .91
			paint.cull_mode = BaseMaterial3D.CULL_DISABLED
			if not kind.is_empty():
				paint.uv1_triplanar = true
				paint.uv1_scale = Vector3.ONE*4.0
				Wardrobe.finish(paint,kind)
			_cloth_materials[kind] = paint
		return _cloth_materials[kind]

	func _vertex(p: Vector3, n: Vector3, tint: Color) -> int:
		var id := vertices.size()
		vertices.append(p)
		normals.append(n)
		colors.append(tint)
		return id

	func _quad(a: int, b: int, c: int, d: int) -> void:
		index.append_array([a,c,b,b,c,d])

	static func _point(row: Vector4, angle: float, fold: float, rise: float) -> Vector3:
		var ripple := 1.0+fold*(cos(angle*6.0+row.x*4.4)+.32*sin(angle*11.0-row.x*9.1))
		return Vector3(sin(angle)*(row.y*ripple+rise),row.x,cos(angle)*(row.z*ripple+rise)+row.w)

	func loft(rows: Array, dye: Color, sides: int, fold: float, span := Vector2(0,TAU),
			offset := Vector3.ZERO, neckline := 0.0, shoulder := .60, frame := Basis.IDENTITY) -> void:
		var start := vertices.size()
		for r in rows.size():
			var row: Vector4 = rows[r]
			var before: Vector4 = rows[maxi(0,r-1)]
			var after: Vector4 = rows[mini(rows.size()-1,r+1)]
			var opening := neck(row.x,shoulder)*neckline
			for i in sides+1:
				var angle := lerpf(span.x+opening,span.y-opening,float(i)/sides)
				var p := _point(row,angle,fold,0)
				var across := _point(row,angle+.01,fold,0)-_point(row,angle-.01,fold,0)
				var along := _point(after,angle,fold,0)-_point(before,angle,fold,0)
				var n := across.cross(along).normalized()
				var fleck := .016*sin(7.0*angle+row.x*33.0)+.023*sin(3.0*angle-row.x*18.0)
				var tint := dye.lightened(fleck) if fleck>=0.0 else dye.darkened(-fleck)
				_vertex(frame*p+offset,frame*n,tint)
		for r in range(rows.size()-1):
			for i in sides:
				var a := start+r*(sides+1)+i
				_quad(a,a+1,a+sides+1,a+sides+2)
		if is_equal_approx(span.y-span.x,TAU):
			for end in [0,rows.size()-1]:
				var row: Vector4 = rows[end]
				var base: int = start+end*(sides+1)
				var normal := Vector3.DOWN if end==0 else Vector3.UP
				var mid := _vertex(frame*Vector3(0,row.x,row.w)+offset,frame*normal,dye)
				for i in sides:
					index.append_array([mid,base+i,base+i+1] if end==0 else [mid,base+i+1,base+i])

	static func _row(rows: Array, y: float) -> Vector4:
		for i in range(1,rows.size()):
			var b: Vector4 = rows[i]
			if y<=b.x:
				var a: Vector4 = rows[i-1]
				return a.lerp(b,clampf(inverse_lerp(a.x,b.x,y),0,1))
		return rows.back()

	func location(rows: Array, angle: float, y: float, fold: float, lift: float) -> Vector3:
		return _point(_row(rows,y),angle,fold,lift)

	func band(rows: Array, bottom: float, top: float, span: Vector2, tint: Color, fold: float, lift: float, cells: int) -> void:
		var start := vertices.size()
		for i in cells+1:
			var angle := lerpf(span.x,span.y,float(i)/cells)
			var normal := Vector3(sin(angle),0,cos(angle))
			_vertex(location(rows,angle,bottom,fold,lift),normal,tint)
			_vertex(location(rows,angle,top,fold,lift),normal,tint)
		for i in cells:
			var a := start+2*i
			_quad(a,a+2,a+1,a+3)

	func seam(rows: Array, a: Vector2, b: Vector2, width: float, tint: Color, fold: float, lift: float) -> void:
		var start := vertices.size()
		var direction := (b-a)*Vector2(.20,1.0)
		var edge := direction.orthogonal().normalized()*Vector2(5.0,1.0)*width*.5
		for i in 5:
			var p := a.lerp(b,float(i)/4)
			for side in [-1,1]:
				var q: Vector2 = p+edge*side
				_vertex(location(rows,q.x,q.y,fold,lift),Vector3(sin(q.x),0,cos(q.x)),tint)
		for i in 4:
			var k := start+i*2
			_quad(k,k+1,k+2,k+3)

	func diamond(rows: Array, angle: float, y: float, wide: float, tall: float, dye: Color, fold: float, lift: float) -> void:
		var p := vertices.size()
		var n := Vector3(sin(angle),.10,cos(angle)).normalized()
		for delta in [Vector2(-wide,0),Vector2(0,-tall),Vector2(wide,0),Vector2(0,tall)]:
			_vertex(location(rows,angle+delta.x,y+delta.y,fold,lift),n,dye)
		index.append_array([p,p+3,p+1,p+1,p+3,p+2])

	func badge(center: Vector3, extent: Vector2, dye: Color) -> void:
		var p := vertices.size()
		for corner: Vector2 in [Vector2.LEFT,Vector2.DOWN,Vector2.RIGHT,Vector2.UP]:
			_vertex(center+Vector3(corner.x*extent.x,corner.y*extent.y,0),Vector3.BACK,dye)
		index.append_array([p,p+3,p+1,p+1,p+3,p+2])

	func mount(parent: Node3D, label: String, kind := '') -> void:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_INDEX] = index
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		var part := MeshInstance3D.new()
		part.name = label
		part.mesh = mesh
		part.material_override = _material(kind)
		parent.add_child(part)
