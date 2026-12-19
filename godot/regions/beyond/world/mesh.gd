extends RefCounted
## Flat normals and vertex colour keep all the masonry, wood and small objects in a few draw calls.

var surface := SurfaceTool.new()

func _init() -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)

func tri(a: Vector3,b: Vector3,c: Vector3,tone: Color,out: Vector3) -> void:
	var n := (c-a).cross(b-a).normalized()
	if n.dot(out)<0:
		var swap := c
		c=b
		b=swap
		n=-n
	for p in [a,b,c]:
		surface.set_normal(n)
		surface.set_color(tone)
		surface.add_vertex(p)

func quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,tone: Color,out: Vector3) -> void:
	tri(a,b,c,tone,out)
	tri(a,c,d,tone,out)

func tile(a: Vector3,b: Vector3,c: Vector3,d: Vector3,colors: Array) -> void:
	var points := [a,b,c,d]
	for index in [0,1,2,0,2,3]:
		surface.set_normal(Vector3.UP)
		surface.set_color(colors[index])
		surface.add_vertex(points[index])

func box(p: Vector3,s: Vector3,tone: Color,yaw := 0.0) -> void:
	var ring: Array[Vector3] = []
	for y in [-.5,.5]:
		for v in [Vector3(-.5,y,-.5),Vector3(.5,y,-.5),Vector3(.5,y,.5),Vector3(-.5,y,.5)]:
			ring.append(p+(v*s).rotated(Vector3.UP,yaw))
	for i in 4:
		var j := (i+1)%4
		quad(ring[i],ring[j],ring[j+4],ring[i+4],tone.darkened(.04*(i%2)),(ring[i]+ring[j])*.5-p)
	quad(ring[4],ring[5],ring[6],ring[7],tone.lightened(.045),Vector3.UP)
	quad(ring[0],ring[1],ring[2],ring[3],tone,Vector3.DOWN)

func span(a: Vector3,b: Vector3,width: float,tone: Color,sides := 4,tip := 1.0) -> void:
	var axis := a.direction_to(b)
	var across := axis.cross(Vector3.UP if absf(axis.y)<.98 else Vector3.BACK).normalized()*width*.5
	var normal := across.cross(axis)
	for i in sides:
		var q := across*cos(TAU*(i+.5)/sides)+normal*sin(TAU*(i+.5)/sides)
		var r := across*cos(TAU*(i+1.5)/sides)+normal*sin(TAU*(i+1.5)/sides)
		quad(a+q,a+r,b+r*tip,b+q*tip,tone,q+r)
		tri(a,a+r,a+q,tone,-axis)
		tri(b,b+q*tip,b+r*tip,tone,axis)

func stone(p: Vector3,s: Vector3,tone: Color,phase: float) -> void:
	var lower: Array[Vector3]=[]
	var upper: Array[Vector3]=[]
	for i in 7:
		var a := TAU*i/7.+phase
		var v:=Vector3(cos(a)*s.x*.5,0,sin(a)*s.z*.5)
		lower.append(p+v*(.90+.10*cos(i*3.2+phase))+Vector3.DOWN*s.y*.49)
		upper.append(p+v*(.73+.15*sin(i*1.7+phase))+Vector3.UP*s.y*(.18+.16*sin(a*2.7)))
	var top:=p+Vector3(.094*s.x,.5*s.y,-.038*s.z)
	for i in 7:
		var j := (i+1)%7
		var ink := tone.lightened(.09*sin(i*2.4+phase))
		quad(lower[i],lower[j],upper[j],upper[i],ink,upper[i]-p)
		tri(upper[i],upper[j],top,ink.lightened(.09),Vector3.UP)

func lathe(p: Vector3,profile: Array,tone: Color,sides := 14) -> void:
	for i in sides:
		var a:=Vector3(cos(TAU*i/sides),0,sin(TAU*i/sides))
		var b:=Vector3(cos(TAU*(i+1)/sides),0,sin(TAU*(i+1)/sides))
		for j in profile.size()-1:
			var q: Vector2=profile[j]
			var r: Vector2=profile[j+1]
			quad(p+a*q.x+Vector3.UP*q.y,p+b*q.x+Vector3.UP*q.y,
				p+b*r.x+Vector3.UP*r.y,p+a*r.x+Vector3.UP*r.y,tone.lightened(.055*cos(i*2.4+j)),a+b)

static func mount(host: Node3D,label: String,mesh: Mesh,material: Material,shadow := true) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name=label
	instance.mesh=mesh
	instance.material_override=material
	instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(instance)
	return instance
