extends RefCounted

const F = preload('res://form.gd')
const SKY = preload('res://enemies/sky.gdshader')
# Overhead, horizon, mountain, foreground, moon/sun, arena fill.
const TINT := [[], ['161a37','697799','495471','313d59','b7cce3','9cb6ff'],
	['17282b','5b7760','3c594d','253b39','efc98b','acdb8e'],
	['21172f','ad513e','70364b','482b41','ffc678','ff8252'],
	['302448','a485aa','756489','5c5579','fce1c3','cdcbff'],
	['20152e','8e665c','563c56','3f2a47','edac72','efa36f']]

static func set_scene(arena: Node3D, boss: int) -> void:
	var old := arena.get_node_or_null('BestiaryAtmosphere')
	if old:
		arena.remove_child(old)
		old.queue_free()
	if boss == 0: return
	var p := Node3D.new()
	p.name = 'BestiaryAtmosphere'
	arena.add_child(p)
	var c: Array = TINT[boss]
	var sky := QuadMesh.new()
	sky.size = Vector2(32,14.4)
	var backdrop := F.mesh(p,sky,Vector3(0,1.8,-10.75),'ffffff',true)
	var paint := ShaderMaterial.new()
	paint.shader = SKY
	for i in 5:
		paint.set_shader_parameter(['zenith','horizon','distant','near_ridge','disc_color'][i],Color(c[i]))
	paint.set_shader_parameter('disc_at',Vector2(.59 if boss in [1,4] else .40,.385 if boss != 3 else .482))
	paint.set_shader_parameter('disc_size',.033 if boss == 1 else .043)
	paint.set_shader_parameter('clouds',.72 if boss == 4 else .48)
	paint.set_shader_parameter('crags',.85 if boss in [3,4] else .29)
	paint.set_shader_parameter('stars',.38 if boss == 1 else .08)
	backdrop.material_override = paint
	var fill := OmniLight3D.new()
	p.add_child(fill)
	fill.position = Vector3(1.0,1.78,-.60)
	fill.light_color = Color(c[5])
	fill.light_energy = .70
	fill.omni_range = 5.5
	match boss:
		1: _graveyard(p)
		2: _wood(p)
		3: _ravine(p)
		4: _nest(p)
		5: _gate(p)

static func _graveyard(p: Node3D) -> void:
	F.round_part(p,Vector3(0,-.82,-6.11),Vector3(24,1.04,7.85),'313a4b')
	for i in 12:
		var cross := Node3D.new()
		p.add_child(cross)
		cross.position = Vector3((i-5.7)*1.12,-.33,-4.5-2.2*absf(sin(i*12.7)))
		cross.rotation = Vector3(.10*sin(i),i*.48,.18*sin(i*2.7))
		var y := .71+.77*absf(cos(i*3.57))
		var color: String = ['434a63','393e53','5b566c'][i%3]
		F.box(cross,Vector3(0,.15,0),Vector3(.61,.44,.47),color)
		if i%3:
			F.taper(cross,Vector3(0,.24,0),Vector3(0,y+.34,0),.128,.074,color)
			F.box(cross,Vector3(0,y,0),Vector3(.63,.13,.175),color)
			_rock(cross,Vector3(0,y,.014),Vector3(.28,.28,.19),'69667c')
		else:
			F.box(cross,Vector3(0,.56,0),Vector3(.48,.72,.24),color)
			_rock(cross,Vector3(0,.89,0),Vector3(.48,.40,.25),color)
			F.box(cross,Vector3(0,.70,.124),Vector3(.25,.023,.014),'888298')
		if i%4 == 2:
			F.box(cross,Vector3(.25,.43,.08),Vector3(.057,.16,.053),'b0a896')
			F.round_part(cross,Vector3(.25,.544,.08),Vector3(.069,.091,.069),'aabdf3',true)

static func _wood(p: Node3D) -> void:
	F.round_part(p,Vector3(0,-.87,-6.22),Vector3(23,1.20,7.95),'2d3f32')
	for i in 19:
		var x := (i-9)*.92
		var z := -5.0-3.1*absf(cos(i*15.3))
		var y := 2.0+1.66*absf(sin(i*10.2))
		if absf(x) < 1.8: y *= .66
		var base := Vector3(x,-.37,z)
		F.taper(p,base,base+Vector3(.04,y,0),.116,.032,'41372d')
		for j in 4:
			var spread := (.70-j*.123)*(y/2.5)
			var a := base+Vector3(j*.021,y*(.25+j*.155),0)
			F.taper(p,a,a+Vector3(j*.021,y*.49,0),spread*.95,.016,
				['344b3b','405940','496247','5b7350'][j])
			if j < 3 and i%3:
				var side := -1 if i%2 else 1
				F.taper(p,a+Vector3(side*spread*.56,.013,.087),a+Vector3(side*.03,y*.35,.016),
					spread*.51,.013,'405538')
	for i in 15:
		var q := Vector3(6.6*sin(i*29.31),.45+.95*absf(cos(i*17.9)),-3.3-.13*i)
		F.round_part(p,q,Vector3.ONE*(.038+.013*sin(i)),'d0db83',true)

static func _ravine(p: Node3D) -> void:
	for i in 17:
		var x := (i-8)*.89
		var y := .8+absf(sin(i*8.15))*1.89
		var base := Vector3(x,-.49,-4.6-.99*absf(sin(i)))
		F.taper(p,base,base+Vector3(.46*sin(i),y,0),.48,.21,['4b344d','392938','603948'][i%3])
		if i%2:
			var a := base+Vector3(-.25,.25,.40)
			var b := base+Vector3(.11,.68*y,.29)
			F.taper(p,a,b,.023,.012,'be624b',true)
			F.taper(p,b,b+Vector3(-.16,.19,.015),.012,.003,'e48b57',true)
	for i in 3:
		var q := Vector3((i-1)*.86,1.09,-3.46)
		_rock(p,q,Vector3(.51,1.013,.35),'6d4948')
		_seal(p,q+Vector3(0,.12,.17),.129,'f5ac60')

static func _nest(p: Node3D) -> void:
	for i in 13:
		var x := (i-6)*1.32
		var y := .76+absf(x)*.109+absf(sin(i*7.5))*.74
		_rock(p,Vector3(x,.23,-5.7-.81*absf(cos(i))),Vector3(1.65,y*1.6,1.58),
			['625470','7e6687','594d68'][i%3]).rotation.z = .56*cos(i*1.7)
	var nest := Vector3(.35,1.24,-5.02)
	_rock(p,nest-Vector3(0,.54,0),Vector3(2.26,1.58,1.57),'6d5f80')
	for i in 26:
		var t := i*TAU/26
		var a := nest+Vector3(cos(t)*.91,sin(i*2.3)*.10,sin(t)*.54)
		var b := nest+Vector3(cos(t+.57)*.87,sin(i*2.9)*.13+.081,sin(t+.57)*.56)
		F.taper(p,a,b,.039,.013,['70607d','b49793','654e59'][i%3])
	for i in range(-1,2):
		F.round_part(p,nest+Vector3(i*.36,.16,-absf(i)*.07),Vector3(.36,.49,.33),'edcdbb').rotation.z = i*.22

static func _gate(p: Node3D) -> void:
	var center := Vector3(0,1.15,-7.0)
	F.box(p,center,Vector3(5.47,3.8,.65),'543446')
	for side in [-1,1]:
		F.box(p,center+Vector3(side*1.165,.12,.329),Vector3(2.29,3.75,.12),'754951')
		for i in 5:
			var x: float = side*(.17+i*.472)
			F.box(p,center+Vector3(x,.16,.42),Vector3(.043,3.5,.10),'aa6957')
			for y in [-.59,.34,1.30]:
				_rock(p,center+Vector3(x,y,.49),Vector3(.118,.118,.10),'d19a68')
		for y in [-.78,.53,1.62]:
			F.box(p,center+Vector3(side*1.16,y,.429),Vector3(2.35,.105,.10),'b87760')
		var column := center+Vector3(side*2.71,0,.26)
		F.box(p,column,Vector3(.69,4.21,.82),'4b374b')
		for y in [-.99,-.10,.88,1.89]:
			F.box(p,column+Vector3(0,y,0),Vector3(.83,.128,.92),'9b6b66')
		_seal(p,center+Vector3(side*.73,.78,.529),.24,'e0a270')
		F.box(p,center+Vector3(side*.195,.08,.56),Vector3(.10,.395,.12),'d28e61')
	F.box(p,center+Vector3(0,2.01,.24),Vector3(6.17,.30,.87),'663e4c')
	for i in range(-4,5):
		_seal(p,center+Vector3(i*.59,2.01,.70),.09,'d19b76')

static func _rock(p: Node3D, at: Vector3, size: Vector3, color: String) -> MeshInstance3D:
	return F.round_part(p,at,size,color)

static func _seal(p: Node3D, at: Vector3, r: float, color: String) -> void:
	for i in 4:
		var angle := TAU*i/4
		var a := Vector3(cos(angle),sin(angle),0)
		var b := Vector3(-a.y,a.x,0)
		F.taper(p,at+a*r,at+b*r,r*.080,r*.080,color,true)
	F.round_part(p,at,Vector3(r*.48,r*.48,.019),color,true)
