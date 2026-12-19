extends RefCounted
## Each marked floor area is also the hit shape. Once outlined it never tracks the player.

const Form = preload('res://form.gd')
const HALF := Vector2(6.0, 4.25)
const BODY := .17
const STRIKE_TIME := .18

enum Pattern {CHANNEL, CROSS, RING, FORK}

var root: Node3D
var pattern := Pattern.CHANNEL
var age := 0.
var lead := 0.
var hit := false
var areas: Array[Rect2] = []
var inner := 0.
var outer := 0.
var active := false
var ink: StandardMaterial3D

func build(parent: Node3D) -> void:
	root = Node3D.new()
	parent.add_child(root)
	ink = StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.cull_mode = BaseMaterial3D.CULL_DISABLED

func start(shape: Pattern, target: Vector3) -> void:
	reset()
	pattern = shape
	active = true
	match pattern:
		Pattern.CHANNEL:
			lead = .98
			areas.append(Rect2(clampf(target.x,-5.3,5.3)-.65,-HALF.y,1.3,HALF.y*2))
		Pattern.CROSS:
			lead = 1.17
			areas.append(Rect2(clampf(target.x,-5.3,5.3)-.61,-HALF.y,1.22,HALF.y*2))
			areas.append(Rect2(-HALF.x,clampf(target.z,-3.6,3.6)-.58,HALF.x*2,1.16))
		Pattern.RING:
			lead = 1.22
			inner = 1.72
			outer = 3.32
		Pattern.FORK:
			lead = 1.25
			for x in [-5., -2., 1., 4.]:
				areas.append(Rect2(x-.70,-HALF.y,1.4,HALF.y*2))
	_draw()
	_paint()

func reset() -> void:
	active = false
	age = 0.
	hit = false
	areas.clear()
	inner = 0.
	outer = 0.
	for piece in root.get_children():
		root.remove_child(piece)
		piece.queue_free()

func tick(dt: float, point: Vector3) -> bool:
	if not active: return false
	var was_live := age <= lead+STRIKE_TIME
	age += dt
	var strike := not hit and was_live and age >= lead and covers(point, BODY)
	if strike: hit = true
	_paint()
	if age >= lead+STRIKE_TIME: active = false
	return strike

func covers(point: Vector3, margin := 0.) -> bool:
	var flat := Vector2(point.x,point.z)
	if pattern == Pattern.RING:
		return flat.length() >= inner-margin and flat.length() <= outer+margin
	for rect in areas:
		var nearest := flat.clamp(rect.position,rect.end)
		if flat.distance_squared_to(nearest) <= margin*margin: return true
	return false

func _paint() -> void:
	var live := age >= lead
	var opacity := .34 + .30*clampf(age/lead,0.,1.)
	if live: opacity = 1.-.72*clampf((age-lead)/STRIKE_TIME,0.,1.)
	ink.albedo_color = Color(1.,.51,.21,opacity) if not live else Color(1.,.93,.72,opacity)

func fade() -> void:
	root.hide()

func _draw() -> void:
	root.show()
	if pattern == Pattern.RING:
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 96:
			var a := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/96.)
			var b := Vector3.RIGHT.rotated(Vector3.UP,TAU*(i+1)/96.)
			for p in [a*inner,b*inner,b*outer,a*inner,b*outer,a*outer]:
				surface.add_vertex(p+Vector3.UP*.029)
		var arc := MeshInstance3D.new()
		arc.mesh = surface.commit()
		arc.material_override = ink
		root.add_child(arc)
		return
	for rect in areas:
		var at := rect.get_center()
		var marker := Form.box(root,Vector3(at.x,.028,at.y),Vector3(rect.size.x,.007,rect.size.y),'ffb355',true)
		marker.material_override = ink
		marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
