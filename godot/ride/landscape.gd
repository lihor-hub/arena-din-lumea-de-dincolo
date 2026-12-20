extends 'res://landscape.gd'

const RideLayout = preload('res://ride/layout.gd')
const Country = preload('res://ride/country.gd')
var country := Country.new()

func build(sites: Dictionary) -> void:
	super.build(sites)
	add_child(country)
	country.build()

func height(p: Vector3) -> float:
	if p.z >= 14 and RideLayout.LAND.has_point(RideLayout.flat(p)):
		return country.height(RideLayout.flat(p))
	return super.height(p)

func can_stand(p: Vector3) -> bool:
	if p.z >= 13.76:
		if p.z < 14:
			return country.at_gate(RideLayout.flat(p),.24) and super.can_stand(p)
		return country.can_stand(RideLayout.flat(p))
	return super.can_stand(p)

func clear_view(p: Vector3) -> bool:
	if p.z >= 13.75:
		return country.clear_view(p)
	return super.clear_view(p)

func _ridges(radius: float, peak: float, base: String, summit: String, phase: float) -> void:
	super._ridges(radius,peak,base,summit,phase)
	var ridge := _root.get_child(_root.get_child_count()-1) as MeshInstance3D
	var arrays := ridge.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	# The original decoration wraps around the village at radii as short as 57 m.
	# Move its southern arc behind the new playable land, keeping the other views.
	var center := Vector2(0,-24)
	for i in vertices.size():
		var radial := Vector2(vertices[i].x,vertices[i].z)-center
		var ray := radial.normalized()
		if ray.y<=.12: continue
		var edge_x := RideLayout.LAND.end.x if ray.x>=0 else RideLayout.LAND.position.x
		var x_limit := absf(edge_x/ray.x) if absf(ray.x)>.001 else INF
		var edge := minf(x_limit,(RideLayout.LAND.end.y-center.y)/ray.y)
		var inner := radius*.83*.91
		var stretch := maxf(1.0,(edge+12.0+radius*.17)/inner)
		var q := center+radial*lerpf(1.0,stretch,smoothstep(.12,.32,ray.y))
		vertices[i].x = q.x
		vertices[i].z = q.y
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.surface_set_material(0,ridge.mesh.surface_get_material(0))
	ridge.mesh = mesh
