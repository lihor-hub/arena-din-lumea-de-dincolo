extends RefCounted
## Bake small, faceted set dressing into a few surfaces rather than thousands of nodes.

var surface := SurfaceTool.new()

func _init() -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)

func tri(a: Vector3, b: Vector3, c: Vector3, ink: Color, outward: Vector3) -> void:
	var n := (c-a).cross(b-a).normalized()
	if n.dot(outward)<0:
		var temp := b
		b=c
		c=temp
		n=-n
	for vertex in [a,b,c]:
		surface.set_normal(n)
		surface.set_color(ink)
		surface.add_vertex(vertex)

func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, ink: Color, outward: Vector3) -> void:
	tri(a,b,c,ink,outward)
	tri(a,c,d,ink,outward)

func box(p: Vector3, s: Vector3, ink: Color, yaw := 0.0) -> void:
	var corners: Array[Vector3] = []
	for y in [-.5,.5]:
		for v in [Vector3(-.5,y,-.5),Vector3(.5,y,-.5),Vector3(.5,y,.5),Vector3(-.5,y,.5)]:
			corners.append(p+(v*s).rotated(Vector3.UP,yaw))
	for i in 4:
		var j := (i+1)%4
		quad(corners[i],corners[j],corners[j+4],corners[i+4],ink,(corners[i]+corners[j])*.5-p)
	quad(corners[4],corners[5],corners[6],corners[7],ink,Vector3.UP)
	quad(corners[0],corners[1],corners[2],corners[3],ink,Vector3.DOWN)

func beam(a: Vector3, b: Vector3, width: float, ink: Color) -> void:
	var run := b-a
	if run.length_squared()<.0001: return
	var u := run.normalized()
	var v := u.cross(Vector3.UP if absf(u.y)<.98 else Vector3.FORWARD).normalized()*width*.5
	var w := u.cross(v)
	var sides := [v+w,v-w,-v-w,-v+w]
	for i in 4:
		var j := (i+1)%4
		quad(a+sides[i],a+sides[j],b+sides[j],b+sides[i],ink,sides[i]+sides[j])
	quad(a+sides[0],a+sides[1],a+sides[2],a+sides[3],ink,-u)
	quad(b+sides[0],b+sides[1],b+sides[2],b+sides[3],ink,u)

func taper(a: Vector3, b: Vector3, r0: float, r1: float, sides: int, ink: Color, capped := true) -> void:
	var u := a.direction_to(b)
	var v := u.cross(Vector3.UP if absf(u.y)<.98 else Vector3.FORWARD).normalized()
	var w := u.cross(v)
	for i in sides:
		var ca := float(i)*TAU/sides
		var cb := float(i+1)*TAU/sides
		var x := v*cos(ca)+w*sin(ca)
		var y := v*cos(cb)+w*sin(cb)
		quad(a+x*r0,a+y*r0,b+y*r1,b+x*r1,ink,x+y)
		if capped:
			tri(a,a+x*r0,a+y*r0,ink,-u)
			tri(b,b+y*r1,b+x*r1,ink,u)

func plate(x: float, z: float, width: float, length: float, y: float, ink: Color) -> void:
	quad(Vector3(x-width*.5,y,z-length*.5),Vector3(x+width*.5,y,z-length*.5),Vector3(x+width*.5,y,z+length*.5),Vector3(x-width*.5,y,z+length*.5),ink,Vector3.UP)

func bake() -> ArrayMesh:
	return surface.commit()

func mount(parent: Node3D, label: String, material: Material = null) -> MeshInstance3D:
	return mount_mesh(parent,label,bake(),material)

static func mount_mesh(parent: Node3D, label: String, model: ArrayMesh, material: Material = null) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name=label
	node.mesh=model
	if not material:
		var solid := StandardMaterial3D.new()
		solid.vertex_color_use_as_albedo=true
		solid.roughness=.87
		material=solid
	node.material_override=material
	parent.add_child(node)
	return node
