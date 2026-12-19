extends RefCounted

# Meshes face the camera along +Z. Long parts use local +Y between joints.
static func mesh(parent: Node3D, shape: Mesh, p: Vector3, color: String, glow := false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(color)
	paint.roughness = 0.79
	if glow:
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.material_override = paint
	node.mesh = shape
	parent.add_child(node)
	node.position = p
	return node

static func box(parent: Node3D, p: Vector3, size: Vector3, color: String, glow := false) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = size
	return mesh(parent, shape, p, color, glow)

static func round_part(parent: Node3D, p: Vector3, size: Vector3, color: String, glow := false) -> MeshInstance3D:
	var shape := SphereMesh.new()
	shape.radial_segments = 9
	shape.rings = 5
	var node := mesh(parent, shape, p, color, glow)
	node.scale = size
	return node

static func taper(parent: Node3D, a: Vector3, b: Vector3, base: float, top: float, color: String, glow := false) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.radial_segments = 8
	shape.rings = 0
	shape.bottom_radius = base
	shape.top_radius = top
	shape.height = a.distance_to(b)
	var node := mesh(parent, shape, (a + b) * 0.5, color, glow)
	node.quaternion = Quaternion(Vector3.UP, (b - a).normalized())
	return node

static func bone(node: Node3D, a: Vector3, b: Vector3) -> void:
	node.position = (a + b) * 0.5
	node.quaternion = Quaternion(Vector3.UP, (b - a).normalized())
	node.scale = Vector3(1, a.distance_to(b), 1)

# Mid-joint for two equal-length links; the pole only chooses the bend plane.
static func hinge(origin: Vector3, end: Vector3, length: float, pole: Vector3) -> Vector3:
	var span := end-origin
	var axis := span.normalized()
	var bend := pole.slide(axis).normalized()
	if bend.is_zero_approx(): bend = Vector3.BACK.slide(axis).normalized()
	return origin+span*.5+bend*sqrt(maxf(0.0,length*length-span.length_squared()*.25))
