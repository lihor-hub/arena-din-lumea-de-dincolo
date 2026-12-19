extends RefCounted

const Fighter = preload('res://fighter.gd')
const NAMES := ['Sabie de oțel','Sabie de brâu','Bardă de hotar','Buzdugan cu aripi','Paloș de strajă']
# Tip height from the grip (metres). EDGE_BASE/EDGE_TIP are the exact local sweep endpoints.
const LENGTHS := [1.03,.86,.81,.72,1.30]
const EDGE_BASE := [Vector3(0,.118,0),Vector3(.055,.128,0),Vector3(.185,.470,0),Vector3(.054,.477,0),Vector3(.053,.154,0)]
const EDGE_TIP := [Vector3(0,1.03,0),Vector3(.126,.86,0),Vector3(.193,.81,0),Vector3(0,.72,0),Vector3(0,1.30,0)]
# Handling only: carry-through and support-hand marker (no change to damage or timings).
const FOLLOW := [1.0,.62,1.30,1.43,1.22]
const SUPPORT_GRIP := Vector3(0,-.183,0)
const META := 'arsenal_original'
const VISUAL := 'ArsenalWeapon'

static var _meshes: Dictionary = {}
static var _finish: StandardMaterial3D

# Detached, grip-centered and pointing along local +Y. Caller owns placement and lifetime.
static func preview(arm: int) -> MeshInstance3D:
	if arm < 1 or arm >= NAMES.size(): return null
	var item := MeshInstance3D.new()
	item.mesh = _model(arm)
	item.material_override = _paint()
	return item

static func dress(fighter: Node3D, arm: int) -> void:
	var user := fighter as Fighter
	if not user and fighter and 'body' in fighter:
		user = fighter.get('body') as Fighter
	if not user: return
	var original := user.sword.get_node_or_null('Sword') as MeshInstance3D
	if not original: return
	if arm < 0 or arm >= NAMES.size(): arm = 0
	user.weapon_follow = FOLLOW[arm]
	user.support_grip = SUPPORT_GRIP if arm == 4 else Vector3.ZERO
	var weapon := original.get_node_or_null(VISUAL) as MeshInstance3D
	if arm == 0:
		if not original.has_meta(META): return
		var state: Dictionary = original.get_meta(META)
		original.layers = state.layers
		original.remove_meta(META)
		if weapon: weapon.free()
		_contact(user,state.base,state.tip)
		return
	if not original.has_meta(META):
		original.set_meta(META,{'layers':original.layers,'base':user.root_edge.position,'tip':user.point.position})
	if not weapon:
		weapon = MeshInstance3D.new()
		weapon.name = VISUAL
		original.add_child(weapon)
		weapon.transform = original.transform.affine_inverse()
		weapon.layers = original.get_meta(META).layers
		weapon.material_override = _paint()
	if weapon.get_meta('arm',0) == arm: return
	# The old mesh stays available to Outfit. Render layers silence only that mesh;
	# the replacement inherits Sword.visible, including the travel/scabbard state.
	original.layers = 0
	weapon.mesh = _model(arm)
	weapon.set_meta('arm',arm)
	_contact(user,EDGE_BASE[arm],EDGE_TIP[arm])

static func _contact(user: Fighter, base: Vector3, tip: Vector3) -> void:
	user.root_edge.position = base
	user.point.position = tip
	# An equipment swap is not a swing from the last weapon's tip to the new one.
	user.edge = [user.root_edge.global_position,user.point.global_position]
	user.last_edge = user.edge.duplicate()
	user.clear_trail()

static func _paint() -> StandardMaterial3D:
	if not _finish:
		_finish = StandardMaterial3D.new()
		_finish.vertex_color_use_as_albedo = true
		_finish.vertex_color_is_srgb = true
		_finish.roughness = .49
		_finish.metallic_specular = .62
	return _finish

static func _model(arm: int) -> ArrayMesh:
	if not _meshes.has(arm):
		var smith := Forge.new()
		match arm:
			1: _hanger(smith)
			2: _axe(smith)
			3: _mace(smith)
			4: _palos(smith)
		_meshes[arm] = smith.finish()
	return _meshes[arm]

const DARK := '353743'
const BLACK := '242331'
const STEEL := ['88a3a6','c8d8d1','779294','5a737f','d6e4da','839aa4','a5bcbc','475d6b']
const AXE_STEEL := ['839b9b','b8ccc2','5e7375','677782','ccdbd1','8ca3a2','8caaa3','4b5865']
const GOLD := 'b5884e'
const BRASS := 'dfb979'
const BRONZE := '80583f'
const LEATHER := '563335'

static func _hanger(f: Forge) -> void:
	_grip(f,-.17,.095,.037,LEATHER)
	f.lathe(Vector3(0,-.185,0),[[0,.040,1.02],[.025,.054,.90],[.044,.045,1.0]],[BRONZE,GOLD,BRASS],10)
	f.lathe(Vector3(0,.090,0),[[0,.046,.74],[.021,.067,.80],[.048,.053,.68]],[GOLD,BRASS,BRONZE],10)
	var bow := [Vector3(-.072,.141,0),Vector3(-.104,.097,.003),Vector3(-.133,.008,.007),
		Vector3(-.124,-.109,.011),Vector3(-.088,-.156,.009),Vector3(-.032,-.170,0)]
	for i in range(bow.size()-1):
		f.beam(bow[i],bow[i+1],.015,.014,BRONZE)
		f.beam(bow[i]+Vector3(0,0,.013),bow[i+1]+Vector3(0,0,.013),.006,.005,GOLD)
	f.beam(Vector3(-.080,.138,0),Vector3(.091,.123,0),.026,.018,GOLD)
	f.beam(Vector3(.091,.123,0),Vector3(.125,.157,0),.018,.006,BRASS)
	f.rivet(Vector3(-.087,-.143,.031),.015,GOLD)
	f.rivet(Vector3(.003,.111,.063),.023,'46817b')
	# Slender forged back, single bright cutting bevel, and a rising point.
	f.blade([[.128,-.046,.055,.006,.020],[.27,-.052,.057,.003,.022],[.47,-.028,.084,.013,.022],
		[.64,.008,.129,.048,.019],[.74,.046,.158,.087,.015],[.807,.094,.156,.118,.009],
		[.86,.1259,.1261,.126,.0002]],STEEL)
	var fuller := [Vector3(-.019,.18,.018),Vector3(-.021,.33,.021),Vector3(.003,.54,.017),
		Vector3(.047,.69,.012),Vector3(.092,.777,.008)]
	_inlay(f,fuller,.004,'48747a')
	_flower(f,Vector3(.031,.245,.023),.021,'d5b078')
	for i in 4:
		var q := Vector3(.030+i*.006,.285+i*.043,.022-i*.001)
		f.diamond(q,.009,.018,BRASS)

static func _axe(f: Forge) -> void:
	f.lathe(Vector3.ZERO,[[-.19,.035,.83],[-.12,.041,.88],[.12,.041,.87],[.31,.033,.88],
		[.50,.037,.92],[.69,.048,.92],[.762,.043,1.0]],[DARK,'654737','936340','a97a4e','775035','593b32'],10)
	for side: int in [-1,1]:
		for i in 7:
			var q := Vector3(side*(.014+.003*sin(i*1.6)),.14+i*.056,.032)
			f.beam(q,q+Vector3(-side*.004,.041,-.003),.003,.002,'b78a5b')
	_grip(f,-.173,.096,.043,'473739')
	f.lathe(Vector3(0,-.196,0),[[0,.047,.89],[.021,.050,1.0],[.045,.042,1.0]],[DARK,GOLD,BRONZE],10)
	f.lathe(Vector3(0,.535,0),[[0,.053,1.0],[.040,.069,1.05],[.144,.063,1.1],[.204,.052,1.05]],[DARK,'6c7d80','9aa6a6'],10)
	# Beard and toe meet the two markers on the forward crescent.
	f.blade([[.470,.1848,.1852,.185,.0002],[.493,.126,.238,.179,.019],[.553,.074,.280,.17,.032],
		[.642,-.056,.297,.049,.043],[.730,-.076,.267,.048,.038],[.786,.075,.227,.147,.020],
		[.810,.1928,.1932,.193,.0002]],AXE_STEEL)
	f.blade([[.552,-.116,-.036,-.074,.020],[.579,-.153,-.031,-.088,.034],
		[.665,-.153,-.034,-.087,.043],[.701,-.113,-.035,-.068,.022]],['667681','8d9f9e','607380','586b76','9baaad','7d9296','879795','495a68'])
	_inlay(f,[Vector3(.153,.501,.017),Vector3(.202,.561,.025),Vector3(.213,.644,.027),
		Vector3(.189,.730,.028),Vector3(.185,.778,.019)],.0035,'dee4cb')
	for side: int in [-1,1]:
		_flower(f,Vector3(.116,.653,.037*side),.042,GOLD,side)
		for p in [Vector2(.065,.596),Vector2(.087,.706),Vector2(.169,.695)]:
			f.rivet(Vector3(p.x,p.y,.038*side),.009,BRASS,side)
		f.rivet(Vector3(-.006,.662,.069*side),.020,BRONZE,side)
		f.rivet(Vector3(-.006,.662,.075*side),.009,BRASS,side)

static func _mace(f: Forge) -> void:
	f.lathe(Vector3.ZERO,[[-.195,.033,.81],[-.10,.041,.86],[.090,.035,.91],[.26,.031,.93],
		[.42,.045,.95],[.498,.061,1]],[DARK,'664d3c','987151','a78660','624435'],10)
	_grip(f,-.173,.083,.037,'493831')
	f.lathe(Vector3(0,-.183,0),[[0,.045,1],[.019,.052,.96],[.033,.045,.96]],[BRONZE,BRASS,GOLD],10)
	for y in [.121,.392,.435]:
		f.lathe(Vector3(0,y,0),[[0,.046,1],[.011,.053,1],[.026,.047,1]],[DARK,GOLD,BRONZE],10)
	f.lathe(Vector3.ZERO,[[.459,.034,1],[.475,.053,1],[.505,.067,1],[.545,.075,1],
		[.626,.071,1],[.674,.055,1],[.691,.038,1],[.72,.0001,1]],[DARK,'53636d','7e9198','637783','89989c','64747b','b6c8c0'],12)
	for i in 6:
		var angle := TAU*i/6.0
		var blade := [[.477,.044,.054,.052,.012],[.501,.044,.092,.072,.020],
			[.546,.046,.131,.079,.023],[.626,.044,.131,.078,.024],[.665,.041,.101,.063,.017],
			[.685,.038,.058,.049,.009]]
		f.blade(blade,['536774','7d9299','abb9b8','2f3c4b','bdc9c4','758991','84989a','475866'],angle)
		var n := Vector3(cos(angle),0,-sin(angle))
		for y in [.504,.651]:
			f.lathe(n*.076+Vector3.UP*y,[[-.014,.012,1],[0,.016,1],[.014,.012,1]],[BRONZE,GOLD,BRASS],8)
	for y in [.465,.679]:
		f.lathe(Vector3.UP*y,[[0,.047,1],[.007,.056,1],[.017,.053,1]],[BRONZE,BRASS,GOLD],12)

static func _palos(f: Forge) -> void:
	_grip(f,-.282,.104,.040,'373042')
	f.lathe(Vector3.ZERO,[[-.320,.026,.64],[-.301,.050,.67],[-.271,.071,.66],[-.238,.066,.70],
		[-.213,.046,.73],[-.195,.040,.89]],[BRONZE,GOLD,BRASS,'925a47',GOLD],12)
	for side: int in [-1,1]:
		f.rivet(Vector3(0,-.265,.046*side),.028,BRONZE,side)
		f.rivet(Vector3(0,-.265,.056*side),.019,'a84c50',side)
		f.diamond(Vector3(-.003,-.267,.067*side),.006,.009,'eb947b',side)
	for s: int in [-1,1]:
		var a := Vector3(.025*s,.119,0)
		var b := Vector3(.106*s,.115,0)
		var c := Vector3(.170*s,.086,.009)
		var d := Vector3(.216*s,.101,.024)
		f.beam(a,b,.038,.032,BRONZE)
		f.beam(b,c,.032,.024,GOLD)
		f.beam(c,d,.024,.016,BRASS)
		f.rivet(d+Vector3.BACK*.016,.013,GOLD)
	f.lathe(Vector3.ZERO,[[.078,.056,.82],[.096,.080,.67],[.136,.081,.67],[.156,.064,.63]],[BRONZE,BRASS,GOLD],12)
	f.blade([[.154,-.053,.053,0,.027],[.218,-.076,.076,0,.031],[.302,-.067,.067,0,.026],
		[.588,-.057,.057,0,.022],[.899,-.048,.048,0,.016],[1.087,-.034,.034,0,.011],
		[1.212,-.018,.018,0,.006],[1.30,-.00015,.00015,0,.0001]],
		['adbfba','d3ded5','7d9499','58707e','e0e9df','a0b7b7','9ab3b4','4d6474'])
	for s: int in [-1,1]:
		var grooves := [Vector3(s*.020,.283,.021),Vector3(s*.017,.462,.019),Vector3(s*.013,.719,.015),Vector3(s*.010,.928,.011)]
		_inlay(f,grooves,.0036,'557485')
	for side: int in [-1,1]:
		_flower(f,Vector3(0,.23,.033*side),.035,BRASS,side)
		for i in 5:
			f.diamond(Vector3(0,.293+i*.036,(.027-i*.001)*side),.010,.018,'ba9c67',side)

static func _grip(f: Forge, heel: float, collar: float, r: float, color: String) -> void:
	var span := collar-heel
	f.lathe(Vector3.ZERO,[[heel,r*.85,.91],[heel+span*.20,r,1],[heel+span*.80,r*.93,.94],
		[collar,r*.79,.94]],[color,'6a4543','402c35','865b4e'],12)
	var winds := roundi(span/.037)
	for turn in winds:
		for i in 14:
			var a := i*TAU/14.0
			var b := (i+1)*TAU/14.0
			var y := heel+.012+(turn+float(i)/14.0)*(span-.018)/winds
			var radius := r*(.92+.10*sin((y-heel)/span*PI))
			f.beam(Vector3(cos(a)*radius,y,sin(a)*radius*.95),
				Vector3(cos(b)*radius,y+.0017,sin(b)*radius*.95),.0040,.0040,'a17b5f' if turn%4==0 else '815c53',4)

static func _inlay(f: Forge, path: Array, radius: float, color: String) -> void:
	for s: int in [-1,1]:
		for i in range(path.size()-1):
			var a: Vector3 = path[i]*Vector3(1,1,s)
			var b: Vector3 = path[i+1]*Vector3(1,1,s)
			f.beam(a,b,radius,radius*.98,color,4)

static func _flower(f: Forge, p: Vector3, r: float, color: String, side := 1) -> void:
	for i in 8:
		var a := i*TAU/8.0
		var d := Vector3(cos(a),sin(a),0)
		var q := p+d*r*.64
		f.diamond(q,r*.22,r*.26,color,side,a-PI*.5)
	f.rivet(p+Vector3.BACK*.003*side,r*.27,color,side)

class Forge:
	var surf := SurfaceTool.new()

	func _init() -> void:
		surf.begin(Mesh.PRIMITIVE_TRIANGLES)
		surf.set_smooth_group(-1)

	func finish() -> ArrayMesh:
		surf.generate_normals()
		surf.index()
		return surf.commit()

	func face(a: Vector3,b: Vector3,c: Vector3,color: String) -> void:
		surf.set_color(Color(color))
		surf.add_vertex(a)
		surf.add_vertex(b)
		surf.add_vertex(c)

	func _join(rings: Array[PackedVector3Array], colors: Array) -> void:
		var n := rings[0].size()
		for i in range(rings.size()-1):
			for j in n:
				var k := (j+1)%n
				var color: String = colors[j%colors.size()]
				var a := rings[i][j]
				var b := rings[i][k]
				var c := rings[i+1][j]
				var d := rings[i+1][k]
				face(a,b,c,color)
				face(b,d,c,color)
		var end := rings.size()-1
		for i in range(1,n-1):
			face(rings[0][0],rings[0][i+1],rings[0][i],colors[0])
			face(rings[end][0],rings[end][i],rings[end][i+1],colors[0])

	func blade(rows: Array, colors: Array, turn := .0) -> void:
		var rings: Array[PackedVector3Array] = []
		for row in rows:
			var y: float = row[0]
			var l: float = row[1]
			var r: float = row[2]
			var x: float = row[3]
			var d: float = row[4]
			var bevel := (r-l)*.18
			var ring := PackedVector3Array([
				Vector3(l,y,0),Vector3(l+bevel,y,-d*.61),Vector3(x,y,-d),Vector3(r-bevel,y,-d*.68),
				Vector3(r,y,0),Vector3(r-bevel,y,d*.68),Vector3(x,y,d),Vector3(l+bevel,y,d*.61)])
			if turn:
				for i in ring.size(): ring[i] = ring[i].rotated(Vector3.UP,turn)
			rings.append(ring)
		_join(rings,colors)

	func lathe(at: Vector3, rows: Array, colors: Array, n: int, rotation := Quaternion.IDENTITY) -> void:
		var rings: Array[PackedVector3Array] = []
		for row in rows:
			var ring := PackedVector3Array()
			for i in n:
				var angle := (i+.5)*TAU/n
				ring.append(at+rotation*Vector3(cos(angle)*row[1],row[0],sin(angle)*row[1]*row[2]))
			rings.append(ring)
		_join(rings,colors)

	func beam(a: Vector3,b: Vector3,r: float,s: float,color: String,n := 7) -> void:
		if a.is_equal_approx(b): return
		lathe(a,[[0,r,1],[a.distance_to(b),s,1]],[color],n,Quaternion(Vector3.UP,(b-a).normalized()))

	func diamond(p: Vector3,w: float,h: float,color: String,side := 1,angle := .0) -> void:
		var corners := [Vector3(0,h,0),Vector3(w,0,0),Vector3(0,-h,0),Vector3(-w,0,0)]
		var ridge := p+Vector3.BACK*.0025*side
		for i in 4:
			var a: Vector3 = p+corners[i].rotated(Vector3.BACK,angle)
			var b: Vector3 = p+corners[(i+1)%4].rotated(Vector3.BACK,angle)
			if side>0: face(a,b,ridge,color)
			else: face(b,a,ridge,color)

	func rivet(p: Vector3,r: float,color: String,side := 1) -> void:
		lathe(p,[[-r*.23,r*.96,1],[r*.24,r,1],[r*.46,r*.63,1],[r*.53,r*.35,1]],
			[color],9,Quaternion(Vector3.UP,Vector3.BACK*side))
