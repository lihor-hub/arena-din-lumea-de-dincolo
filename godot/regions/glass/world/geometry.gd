extends RefCounted
## One vertex-colored surface for opaque scenery, one for lamp glass, one for mirrors.

var st := SurfaceTool.new()

func _init() -> void:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

func tri(a: Vector3,b: Vector3,c: Vector3,ink: Color,out: Vector3) -> void:
	var n := (c-a).cross(b-a).normalized()
	if n.dot(out)<0.0:
		var swap := c
		c=b
		b=swap
		n=-n
	for p in [a,b,c]:
		st.set_normal(n)
		st.set_color(ink)
		st.add_vertex(p)

func quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,ink: Color,out: Vector3) -> void:
	tri(a,b,c,ink,out)
	tri(a,c,d,ink,out)

func tread(a: Vector2,b: Vector2,inks: Array) -> void:
	var points := [a,Vector2(b.x,a.y),b,Vector2(a.x,b.y)]
	for i in [0,1,2,0,2,3]:
		st.set_normal(Vector3.UP)
		st.set_color(inks[i])
		st.add_vertex(Vector3(points[i].x,.001,points[i].y))

func box(p: Vector3,s: Vector3,ink: Color,yaw := 0.0) -> void:
	var v: Array[Vector3] = []
	for y in [-.5,.5]:
		for q in [Vector3(-.5,y,-.5),Vector3(.5,y,-.5),Vector3(.5,y,.5),Vector3(-.5,y,.5)]:
			v.append(p+(q*s).rotated(Vector3.UP,yaw))
	for i in 4:
		var j := (i+1)%4
		quad(v[i],v[j],v[j+4],v[i+4],ink,(v[i]+v[j])*.5-p)
	quad(v[4],v[5],v[6],v[7],ink,Vector3.UP)
	quad(v[0],v[1],v[2],v[3],ink,Vector3.DOWN)

func spar(a: Vector3,b: Vector3,width: float,ink: Color,sides := 4,tip := 1.0) -> void:
	var axis := a.direction_to(b)
	var side := axis.cross(Vector3.UP if absf(axis.y)<.98 else Vector3.BACK).normalized()*width*.5
	var up := side.cross(axis)
	for i in sides:
		var aa := TAU*float(i)/sides+PI/sides
		var bb := aa+TAU/sides
		var q := side*cos(aa)+up*sin(aa)
		var r := side*cos(bb)+up*sin(bb)
		quad(a+q,a+r,b+r*tip,b+q*tip,ink,q+r)
		tri(a,a+r,a+q,ink,-axis)
		tri(b,b+q*tip,b+r*tip,ink,axis)

func stone(p: Vector3,s: Vector3,ink: Color,seed_value: int) -> void:
	var v: Array[Vector3] = []
	for i in 7:
		var a := i*TAU/7+.42
		var r := .86+.12*sin(i*1.67+seed_value)
		v.append(p+Vector3(cos(a)*s.x*r*.5,-s.y*.43,sin(a)*s.z*r*.5))
		v.append(p+Vector3(cos(a)*s.x*(r-.11)*.5,s.y*(.16+.11*cos(i*2.7+seed_value)),sin(a)*s.z*(r-.11)*.5))
	var crown := p+Vector3(s.x*.085,s.y*.5,s.z*.02)
	for i in 7:
		var j := (i+1)%7
		var l := v[i*2]
		var h := v[i*2+1]
		var n := (h-p)*Vector3(1,0,1)
		var tone := ink.lightened(.13*sin(i*2.4+seed_value))
		quad(l,v[j*2],v[j*2+1],h,tone,n)
		tri(h,v[j*2+1],crown,tone.lightened(.10),Vector3.UP)

func bake() -> ArrayMesh:
	return st.commit()

static func mount(parent: Node3D,label: String,model: Mesh,material: Material,shadow := true) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name=label
	node.mesh=model
	node.material_override=material
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node
