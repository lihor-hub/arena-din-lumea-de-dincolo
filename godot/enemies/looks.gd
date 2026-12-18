extends RefCounted

const F = preload('res://form.gd')
# Shadow cloth, body, panel, edging, lit detail.
const COLORS := [[], ['1c1d32','383750','655a78','9e92b7','b5e7ee'],
	['26271b','584132','86704b','a78f50','dca557'],
	['251b24','572629','a84434','d98648','ffb256'],
	['25213c','39385f','615380','b29fc3','f1d8ae'],
	['241726','4e2334','805043','c57a4e','f4c884']]

static func limb(p: Node3D, boss: int, joint: int) -> void:
	var c: Array = COLORS[boss]
	if joint == 2:
		var toe := Vector3(.075,.035,0)
		_oval(p,toe,Vector3(.32,.147,.175),c[0])
		_oval(p,toe+Vector3(.013,.029,0),Vector3(.29,.103,.155),c[1])
		if boss in [3,4]:
			for i in 3:
				var t := Vector3(.17,.043,(i-1)*.055)
				F.taper(p,t,t+Vector3(.069,-.035,(i-1)*.017),.029,.003,c[4])
		else:
			_oval(p,Vector3(.162,.069,0),Vector3(.10,.059,.133),c[2])
		return
	var upper := joint in [0,3]
	var width := .106 if upper else .087
	if boss == 1: width *= .82
	if boss == 5: width *= 1.08
	_loft(p,Vector3.ZERO,[[-.50,0,width*.67,width*.67],[-.34,0,width,width*.92],
		[.32,0,width*1.07,width],[.50,0,width*.79,width*.8]],c[1],8)
	if boss == 1:
		for i in 4:
			var y := .31-i*.205
			var wrap := _loft(p,Vector3(0,y,0),[[-.043,0,width*1.03,width*.95],
				[-.022,0,width*1.10,width],[.030,0,width*1.09,width*.99]],c[3] if i%2 else c[2],8)
			wrap.rotation.z = .14 if i%2 else -.15
		_foil(p,Vector3(.026,.35,width*.94),Vector3(-.011,-.43,width*.91),.067,c[2],.018)
		return
	if boss == 2:
		for i in range(-1,2):
			var z := width*(.94-absf(i)*.27)
			var x := float(i)*width*.61
			_foil(p,Vector3(x,.47,z),Vector3(x-.034,-.50,z),.075,c[2] if i else c[3],.033)
		_foil(p,Vector3(-.034,.13,width*.99),Vector3(.065,-.20,width*.74),.039,'4e5533',.014)
		return
	_loft(p,Vector3.ZERO,[[.21,0,width*1.09,width],[.29,0,width*1.15,width*1.08],
		[.43,0,width*1.14,width*1.07],[.48,0,width,width]],c[3],8)
	if boss == 5:
		_loft(p,Vector3(.006,0,width*.87),[[-.45,.013,.018,.009],[-.28,-.015,width*.61,.035],
			[.31,0,width*.82,.053],[.395,.009,.014,.008]],c[2],6)
		for side in [-1,1]:
			_foil(p,Vector3(side*.035,.259,width*1.32),Vector3(side*.016,-.33,width*1.03),.023,c[3],.009)
		return
	for i in 3:
		var y := -.30+i*.22
		var tint: String = c[2] if i != 1 else c[3]
		var detail := _loft(p,Vector3(0,y,width*.75),[[-.15,-.009,.008,.003],[-.06,-.015,width*.71,.039],
			[.15,.016,width*.55,.018],[.19,.01,.004,.003]],tint,6)
		detail.rotation.z = .045 if boss in [1,5] else -.16

static func body(p: Node3D, boss: int) -> void:
	var c: Array = COLORS[boss]
	var w := [.0,.165,.20,.205,.185,.235][boss] as float
	_loft(p,Vector3.ZERO,[[-.078,-.01,w*.94,.134],[.085,-.024,w*.82,.127],
		[.24,-.015,w*.86,.137],[.45,.014,w,.177],[.57,.026,w*.71,.119],
		[.635,.045,.086,.092]],c[1],10)
	_loft(p,Vector3.ZERO,[[.04,-.015,w*.89,.142],[.13,-.02,w*.92,.146]],c[0],10)
	_loft(p,Vector3.ZERO,[[.137,-.02,w*.88,.142],[.156,-.02,w*.87,.143]],c[3],10)
	_loft(p,Vector3(.026,.08,.15),[[-.044,0,.005,.006],[0,0,.063,.029],[.044,0,.004,.005]],c[3])
	match boss:
		1:
			for i in 5:
				var wing := float(i-2)
				_foil(p,Vector3(-.14+wing*.049,.54,-.061+(.03*absf(wing))),
					Vector3(-.37+wing*.084,-.23+absf(wing)*.10,.049+wing*.047),.093,c[0] if i%2 else c[2],.026)
			for i in 4:
				var y := .24+i*.054
				var rib := _oval(p,Vector3(.018,y,.141+i*.007),Vector3(.229-i*.019,.035,.086),c[2] if i%2 else c[3])
				rib.rotation.z = .15
			_collar(p,.26,c[0],c[2])
		2:
			for side in [-1,1]:
				for i in 5:
					var a := Vector3(-.045+i*.026,.48,i*.019+.105*side)
					_foil(p,a,a+Vector3(-.22+i*.035,-.60+i*.054,.080*side),.093,c[2] if i%2 else c[0],.035)
					var q := Vector3(-.13+i*.057,.49+sin(i)*.047,side*.138)
					_foil(p,q,q+Vector3(-.103,.119+(i%2)*.04,side*.12),.076,
						['a97d42','65552b','9c4c33'][i%3],.023)
			_loft(p,Vector3(.032,.353,.164),[[-.10,0,.015,.008],[-.057,-.012,.079,.031],
				[.062,.019,.066,.034],[.10,.009,.005,.008]],'a28766',6)
			F.taper(p,Vector3(.009,.294,.200),Vector3(.056,.402,.202),.011,.010,'583a2a')
		3:
			_scales(p,.14,4,c[2],c[3])
			var tail := PackedVector3Array([Vector3(-.11,.08,-.05),Vector3(-.30,-.10,.018),
				Vector3(-.53,-.154,.093),Vector3(-.73,-.091,.139),Vector3(-.865,.045,.134),Vector3(-.888,.172,.12)])
			_horn(p,tail,.121,c[1],c[2])
			for i in range(1,5):
				_foil(p,tail[i]+Vector3(0,.044,.008),tail[i]+Vector3(-.071,.185-i*.02,.008),.108-i*.01,c[3],.017)
			for i in 3:
				_foil(p,Vector3(-.135,.24+i*.10,-.085),Vector3(-.34,.34+i*.124,-.079),.117,c[2])
		4:
			for side in [-1,1]:
				for i in 8:
					var a := Vector3(-.10-i*.034,.45+i*.016,side*(.10+i*.019))
					var b := Vector3(-.48-i*.053,.05+i*.039,side*(.18+i*.033))
					_foil(p,a,b,.101+(i%2)*.014,c[0],.019)
					_foil(p,a.lerp(b,.09)+Vector3(0,0,.016),a.lerp(b,.84)+Vector3(0,0,.01),
						.076,c[2] if i%3 else c[3],.012)
				for i in 6:
					var a := Vector3(.094-i*.069,.567+i*.014,side*(.121+i*.025))
					_foil(p,a,a+Vector3(-.22,-.23+i*.028,side*.08),.124,c[2] if i%2 else c[3],.03)
			for i in 5:
				var a := Vector3(.114-i*.057,.479-absf(i-2)*.031,.163)
				_foil(p,a,a+Vector3(-.043,-.27,.028),.081,c[3] if i%2 else c[4],.021)
		5:
			_scales(p,.17,4,c[2],c[3])
			_collar(p,.26,c[2],c[3])
			for i in 4:
				var v := Vector3(-.13-i*.012,.47,-.15+i*.053)
				_foil(p,v,v+Vector3(-.28-i*.039,-.68+i*.036,.015),.15,'572638' if i%2 else '391e33',.032)
			for i in 3:
				_foil(p,Vector3(-.15+i*.097,.07,.111),Vector3(-.235+i*.113,-.23,.154),.105,c[1],.022)
				_foil(p,Vector3(-.15+i*.097,.02,.139),Vector3(-.22+i*.113,-.168,.171),.041,c[3],.009)
			_loft(p,Vector3(.026,.328,.192),[[-.083,0,.003,.006],[.005,0,.066,.025],[.079,0,.005,.009]],c[4])
			_loft(p,Vector3(.026,.33,.213),[[-.058,0,.002,.006],[.005,0,.046,.023],[.055,0,.002,.009]],'a44153')

static func _scales(p: Node3D, z: float, rows: int, hue: String, edge: String) -> void:
	for y in rows:
		for x in range(-1,2):
			var a := Vector3(x*.102+.005*(y%2),.23+y*.082,z-absf(x)*.033)
			_foil(p,a+Vector3(.012,.063,0),a+Vector3(0,-.055,.019),.102,hue,.025)
			if y%2: _foil(p,a+Vector3(0,.034,.027),a+Vector3(0,-.034,.036),.020,edge,.008)

static func _collar(p: Node3D, span: float, base: String, edge: String) -> void:
	for side in [-1,1]:
		var q := Vector3(-.035,.488,side*.146)
		_oval(p,q,Vector3(.39,.17,.27),base).rotation.z = -.26
		_foil(p,q+Vector3(.134,.025,side*.064),q+Vector3(-.19,.133,side*(span-.085)),.20,edge,.039)
		_oval(p,q+Vector3(.059,.021,side*.123),Vector3(.042,.049,.03),edge)

static func face(p: Node3D, boss: int) -> void:
	if boss == 3:
		# Side necks belong to the head joint, not to the hit rig.
		for v in [Vector3(.306,-.089,-.125),Vector3(-.255,.217,-.068)]:
			_horn(p,PackedVector3Array([Vector3(-.014,-.178,-.02),v+Vector3(-v.x*.32,-.144,-.027),v]),
				.105,'572629','873434',.65)
			_dragon(_head(p,v,.72,.90),false)
		_dragon(_head(p,Vector3(.03,.022,.087),1.0,.90),false)
		return
	var h := _head(p,Vector3.ZERO,1.0,.78)
	match boss:
		1: _strigoi(h)
		2: _muma(h)
		4: _bird(h)
		5: _dragon(h,true)

static func _head(p: Node3D, center: Vector3, size: float, yaw: float) -> Node3D:
	var node := Node3D.new()
	p.add_child(node)
	node.position = center
	node.rotation.y = yaw
	node.scale = Vector3.ONE*size
	return node

static func _strigoi(p: Node3D) -> void:
	_loft(p,Vector3(0,.01,-.039),[[-.237,-.019,.164,.139],[-.095,-.011,.176,.162],
		[.083,0,.160,.164],[.191,-.012,.106,.129],[.264,-.052,.019,.044]],'373049',10)
	_loft(p,Vector3(0,0,.045),[[-.123,0,.070,.057],[-.054,0,.092,.073],
		[.054,0,.112,.086],[.129,-.009,.079,.067]],'c2c8bc',10)
	_oval(p,Vector3(0,-.067,.106),Vector3(.142,.075,.062),'3b3042')
	for i in 6:
		var x := (i-2.5)*.021
		_oval(p,Vector3(x,-.067,.131),Vector3(.018,.043 if i in [0,5] else .021,.026),'e5d7b6')
	_eye(p,.053,.041,.119,'e7879f','524351')
	for side in [-1,1]:
		_foil(p,Vector3(side*.121,.126,.069),Vector3(side*.116,-.192,.048),.075,'736281',.024)
		_foil(p,Vector3(side*.101,.128,.09),Vector3(side*.089,.013,.124),.029,'ac9bb1',.012)
	_foil(p,Vector3(0,.021,.134),Vector3(0,-.027,.136),.036,'53404c',.008)
	_foil(p,Vector3(-.021,.17,.109),Vector3(-.019,.093,.132),.028,'e0b0b3',.012)

static func _muma(p: Node3D) -> void:
	_oval(p,Vector3(-.012,.009,-.015),Vector3(.285,.33,.276),'524133')
	_loft(p,Vector3(0,0,.047),[[-.169,.007,.057,.044],[-.086,0,.092,.088],
		[.04,-.003,.113,.089],[.118,0,.099,.085],[.143,0,.061,.043]],'a98963',9)
	_eye(p,.055,.036,.128,'f9d99a','624630')
	_horn(p,PackedVector3Array([Vector3(0,.044,.133),Vector3(-.014,-.026,.184),Vector3(-.023,-.067,.196)]),.034,'ad885e','8a5c43',.12)
	_oval(p,Vector3(.002,-.103,.128),Vector3(.094,.026,.030),'3b2b25')
	for side in [-1,1]:
		var v := Vector3(side*.106,.086,-.043)
		_horn(p,PackedVector3Array([v,v+Vector3(side*.076,.106,0),v+Vector3(side*.109,.218,-.044),
			v+Vector3(side*.083,.327,-.035)]),.042,'654a36','ab8150')
		_horn(p,PackedVector3Array([v+Vector3(side*.079,.12,0),v+Vector3(side*.143,.168,.006),
			v+Vector3(side*.189,.218,.019)]),.030,'735139','a28353')
		for i in 3:
			var a := v+Vector3(side*(.038+i*.037),.134+i*.042,.013)
			_foil(p,a,a+Vector3(side*.097,.07+(i%2)*.04,.034),.062,['bd8649','a8593d','879050'][i],.014)
		for i in 4:
			var a := Vector3(side*(.112+i*.012),.086-i*.066,.078)
			_foil(p,a,a+Vector3(side*.009,-.157,.041),.068,'a8a195' if i%2 else '746d67',.022)
	for i in 5:
		var q := Vector3((i-2)*.056,.127+.018*sin(i*1.8),.079)
		_foil(p,q,q+Vector3(.026,-.074,.039),.064,'6e7241' if i%2 else '916839',.017)

static func _dragon(p: Node3D, elder: bool) -> void:
	var skin := '678a77' if elder else 'b8533e'
	var jaw := '9dab88' if elder else 'd98c56'
	var dark := '354c4a' if elder else '5d2940'
	_oval(p,Vector3(0,.026,-.029),Vector3(.282,.307,.277),dark)
	_loft(p,Vector3(0,.019,.035),[[-.121,0,.081,.082],[-.054,0,.113,.109],
		[.048,0,.141,.113],[.114,0,.117,.090],[.154,0,.085,.064]],skin,10)
	_oval(p,Vector3(0,-.064,.132),Vector3(.151,.042,.163),'352331')
	_oval(p,Vector3(0,-.092,.133),Vector3(.161,.059,.162),jaw)
	_oval(p,Vector3(0,-.024,.144),Vector3(.181,.104,.186),skin).rotation.x = -.20
	_eye(p,.066,.047,.126,'ffd580',dark)
	for side in [-1,1]:
		_oval(p,Vector3(side*.045,.008,.216),Vector3(.038,.021,.013),dark)
		F.taper(p,Vector3(side*.071,-.059,.197),Vector3(side*.073,-.111,.199),.019,.001,'eed5ab')
		var a := Vector3(side*.098,.115,-.056)
		_horn(p,PackedVector3Array([a,a+Vector3(side*.057,.084,-.029),a+Vector3(side*.074,.153,-.059),
			a+Vector3(side*.046,.237 if elder else .190,-.081)]),.055 if elder else .040,
			'956344' if elder else '944639','dbc09c' if elder else 'dc8c58')
		_foil(p,Vector3(side*.104,-.041,-.020),Vector3(side*.198,.032,-.055),.095,dark,.034)
		if elder:
			_foil(p,Vector3(side*.078,-.084,.126),Vector3(side*.039,-.260,.119),.077,'a9b5b4',.041)
	if elder:
		_loft(p,Vector3(0,0,-.032),[[.099,0,.126,.137],[.153,0,.136,.132],[.169,0,.126,.123]],'c27f56',10)
		for i in range(-2,3):
			var x := float(i)*.051
			var depth := .109-absf(i)*.013
			_foil(p,Vector3(x,.113,depth),Vector3(x*1.14,.242-absf(i)*.024,depth),
				.076 if i == 0 else .050,'db965e',.026)
		_foil(p,Vector3(0,.127,.133),Vector3(0,.197,.126),.046,'9e4054',.016)
		_foil(p,Vector3(0,-.112,.162),Vector3(0,-.302,.115),.093,'cad0c2',.05)
	else:
		for i in 3:
			_foil(p,Vector3(0,.134+i*.007,-.044-i*.035),Vector3(0,.230-i*.013,-.092-i*.042),.075,'d68550',.021)

static func _bird(p: Node3D) -> void:
	_oval(p,Vector3(0,-.085,-.019),Vector3(.226,.289,.242),'4b3b64')
	_oval(p,Vector3(0,.030,.003),Vector3(.255,.264,.258),'ecdbbc')
	for i in range(-2,3):
		var a := Vector3(i*.047,.13-absf(i)*.019,-.046)
		_foil(p,a,a+Vector3(i*.047,.204-absf(i)*.032,-.133),.081,'b196bd' if i%2 else 'e6d4bb',.025)
		_foil(p,Vector3(i*.044,-.066,.093),Vector3(i*.034,-.221,.067),.070,'e0c3ab' if i%2 else 'ac90b4',.022)
	_eye(p,.064,.043,.115,'ffc976','62496b')
	_oval(p,Vector3(0,-.052,.152),Vector3(.124,.041,.155),'68455d')
	_horn(p,PackedVector3Array([Vector3(0,.018,.104),Vector3(0,-.018,.206),Vector3(0,-.062,.238),Vector3(0,-.105,.206)]),
		.075,'d28a43','f1b162',.03)

static func _eye(p: Node3D, x: float, y: float, z: float, light: String, brow: String) -> void:
	for side in [-1,1]:
		var at := Vector3(side*x,y,z)
		_oval(p,at,Vector3(.082,.051,.035),'211b2a').rotation.z = side*.15
		F.round_part(p,at+Vector3(-side*.006,.001,.017),Vector3(.037,.024,.013),light,true)
		_oval(p,at+Vector3(-side*.009,.001,.023),Vector3(.011,.026,.009),'211927')
		_foil(p,at+Vector3(-side*.037,.015,.010),at+Vector3(side*.042,.044,-.010),.037,brow,.027)

static func weapon(p: Node3D, boss: int) -> void:
	var c: Array = COLORS[boss]
	F.taper(p,Vector3(0,-.147,0),Vector3(0,.138,0),.034,.032,c[0])
	for i in 5:
		F.taper(p,Vector3(0,-.11+i*.045,0),Vector3(0,-.096+i*.045,0),.037,.036,c[2])
	_oval(p,Vector3(0,-.145,0),Vector3(.101,.091,.092),c[3])
	var profiles := [[], [[.118,0,.044,.021],[.28,0,.062,.025],[.65,0,.054,.022],
		[.69,-.011,.037,.021],[.73,0,.053,.023],[1.03,0,.001,.001]],
		[[.118,0,.032,.029],[.42,.012,.042,.027],[.75,.028,.060,.021],[.93,.032,.074,.022],[1.03,0,.001,.001]],
		[[.118,0,.032,.031],[.31,-.004,.052,.034],[.55,.009,.048,.03],[.63,-.007,.082,.038],
		[.765,.023,.039,.028],[.82,-.017,.070,.027],[1.03,0,.001,.001]],
		[[.118,0,.027,.02],[.32,.002,.064,.026],[.60,-.003,.069,.023],[.79,.020,.051,.02],[1.03,0,.001,.001]],
		[[.118,0,.046,.033],[.21,0,.072,.037],[.31,0,.057,.035],[.76,0,.068,.036],[1.03,0,.001,.001]]]
	var edges := ['', '9dbacb','d3c089','e8915c','ccbddc','cda580']
	var steel := ['', '50617e','847f51','783b3e','6b6697','725364']
	_loft(p,Vector3.ZERO,profiles[boss],edges[boss])
	# The inset runs along the bevel; neither ornament crosses the original tip.
	var inset := .037 if boss in [3,5] else .028
	_foil(p,Vector3(0,.160,inset),Vector3(.010,.946,.019),.052,steel[boss],.009)
	for i in 3:
		var x := .007 if boss != 2 else .019
		var at := Vector3(x,.245+i*.115,inset+.013)
		_foil(p,at,at+Vector3(-.005,.047,-.003),.033,c[4],.006)
	for side in [-1,1]:
		var a := Vector3(side*.025,.113,0)
		var b := Vector3(side*(.122 if boss in [1,5] else .094),.143,0)
		var tip := b+Vector3(side*.036,.069 if boss != 2 else -.068,.009)
		_horn(p,PackedVector3Array([a,b,tip]),.041,c[2],c[3],.12)
	_oval(p,Vector3(0,.129,.036),Vector3(.077,.086,.031),c[3])
	F.round_part(p,Vector3(0,.129,.056),Vector3(.035,.044,.02),c[4],true)

static func _oval(p: Node3D, center: Vector3, size: Vector3, color: String) -> MeshInstance3D:
	return F.round_part(p,center,size,color)

static func _horn(p: Node3D, path: PackedVector3Array, radius: float, core: String, tip: String, end := .055) -> void:
	for i in (path.size()-1):
		var a := lerpf(1.0,end,float(i)/(path.size()-1))
		var b := lerpf(1.0,end,float(i+1)/(path.size()-1))
		F.taper(p,path[i],path[i+1],radius*a,radius*b,core if i < path.size()-2 else tip)
		if i: _oval(p,path[i],Vector3.ONE*(radius*a*1.93),core)

static func _foil(p: Node3D, a: Vector3, b: Vector3, width: float, color: String, depth := .018) -> MeshInstance3D:
	var span := a.distance_to(b)
	var node := _loft(p,a,[[0,0,width*.19,.003],[span*.25,0,width*.49,depth],
		[span*.66,-width*.06,width*.35,depth*.72],[span,0,.001,.001]],color)
	node.quaternion = Quaternion(Vector3.UP,(b-a).normalized())
	return node

# Beveled low-poly volumes, from heel-to-tip cross sections [height, x, half-width, half-depth].
static func _loft(p: Node3D, at: Vector3, cuts: Array, color: String, sides := 4) -> MeshInstance3D:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	var rings: Array[PackedVector3Array] = []
	for cut in cuts:
		var ring := PackedVector3Array()
		for j in sides:
			var angle := j*TAU/sides
			ring.append(Vector3(cut[1]+cos(angle)*cut[2],cut[0],sin(angle)*cut[3]))
		rings.append(ring)
	for i in range(rings.size()-1):
		for j in sides:
			var k := (j+1)%sides
			var a: Vector3 = rings[i][j]
			var b: Vector3 = rings[i][k]
			var c: Vector3 = rings[i+1][j]
			var d: Vector3 = rings[i+1][k]
			for v in [a,b,c,b,d,c]: surface.add_vertex(v)
	var last := rings.size()-1
	for j in range(1,sides-1):
		for v in [rings[0][0],rings[0][j+1],rings[0][j],rings[last][0],rings[last][j],rings[last][j+1]]:
			surface.add_vertex(v)
	surface.generate_normals()
	return F.mesh(p,surface.commit(),at,color)
