extends RefCounted

# Footprints are X/Z in world metres. Roof overhangs and low edging are visual only.
const CHURCH := Rect2(-15.2, -20.15, 5.6, 2.9)
const APSE := Rect2(-9.6, -19.77, 1.05, 2.14)
const PORCH := Rect2(-16.79, -19.68, 1.59, 1.96)
const COTTAGES := [
	Rect2(-24.9, -21.15, 3.4, 2.7),
	Rect2(-31.8, -19.0, 3.0, 2.8),
	Rect2(-26.5, -25.5, 3.0, 2.9),
]
const SHED := Rect2(-31.8, -22.65, 2.6, 2.35)
const RACK := Rect2(-30.925, -20.09, 1.45, .58)
const KILN := Rect2(-31.64, -24.24, 1.22, 1.42)
const WELL := Rect2(-24.43, -27.42, 1.25, 1.25)
const FENCES := [
	Rect2(-19.1, -13.4, 4.2, .15), Rect2(-9.4, -13.4, .85, .15),
	Rect2(-19.18, -17.0, .16, 3.75), Rect2(-19.18, -22.12, .16, 1.85),
	Rect2(-19.1, -22.2, 10.55, .16),
]
const PLOT := Vector3(-30.27, 0, -13.91)
const PLOT_FENCES := [
	Rect2(-1.715, -.06, .64, .12), Rect2(.675, -.06, .70, .12),
	Rect2(-1.44, -1.325, .12, 1.33), Rect2(1.32, -1.325, .12, 1.33),
]
const HOUSE_MODELS := [
	preload("res://art/horezu/plaster_house.glb"),
	preload("res://art/horezu/timber_house.glb"),
	preload("res://art/horezu/orchard_house.glb"),
]
const HOUSE_HIPS := [.98, 1.12, .89]


static func build(ground) -> void:
	var quarter := Node3D.new()
	quarter.name = "ParishQuarter"
	ground.add_child(quarter)
	_place(quarter, preload("res://art/horezu/parish.glb"), _center(CHURCH))
	for i in COTTAGES.size():
		_place(quarter, HOUSE_MODELS[i], _center(COTTAGES[i]))
	_place(quarter, preload("res://art/horezu/workshop.glb"), _center(SHED))
	_place(quarter, preload("res://art/horezu/rack.glb"), _center(RACK))
	_place(quarter, preload("res://art/horezu/kiln.glb"), Vector3(-31.03, 0, -23.63))
	_place(quarter, preload("res://art/horezu/well.glb"), _center(WELL))
	_place(quarter, preload("res://art/horezu/churchyard.glb"), Vector3(-19.1, 0, -22.2))
	_place(quarter, preload("res://art/horezu/plots.glb"), PLOT)
	for area: Rect2 in [CHURCH, APSE, PORCH, SHED, RACK, KILN, WELL] + COTTAGES + FENCES:
		ground._solid(_center(area), area.size.x, area.size.y)
	for fence: Rect2 in PLOT_FENCES:
		ground._solid(PLOT + _center(fence), fence.size.x, fence.size.y)


static func blocks_view(p: Vector3) -> bool:
	var q := Vector2(p.x, p.z)
	if p.y < 2.68 and CHURCH.has_point(q): return true
	if p.y < 2.10 and APSE.has_point(q): return true
	if p.y < 1.62 and SHED.has_point(q): return true
	if p.y < .66 and WELL.has_point(q): return true
	if _roof(p, CHURCH.get_center(), Vector2(6.05, 3.48), 2.67, 4.15, .66): return true
	if _roof(p, Vector2(-9.23, -18.7), Vector2(1.64, 2.48), 2.10, 2.87, .53): return true
	if _roof(p, Vector2(-15.91, -18.7), Vector2(1.89, 2.16), 2.18, 2.81, .22): return true
	if _roof(p, SHED.get_center(), Vector2(2.86, 2.66), 1.60, 2.45): return true
	if _roof(p, WELL.get_center(), Vector2(1.52, 1.47), 1.90, 2.40): return true
	for z in [-19.56, -17.84]:
		if p.y < 2.18 and Rect2(-16.65, z - .10, .20, .20).has_point(q): return true
	for i in COTTAGES.size():
		var body: Rect2 = COTTAGES[i]
		var wall := Rect2(body.position, body.size - Vector2(0, .56))
		if p.y < 1.88 and wall.has_point(q): return true
		if _roof(p, body.get_center(), body.size + Vector2(.39, .37), 1.86, 2.96, HOUSE_HIPS[i]):
			return true
	return false


static func _roof(p: Vector3, center: Vector2, width: Vector2, eave: float,
		ridge: float, hip := 0.0) -> bool:
	if p.y < eave - .12 or p.y > ridge: return false
	var q := (Vector2(p.x, p.z) - center).abs()
	var inset := width * .5 - q
	if inset.x < 0 or inset.y < 0: return false
	var fraction := inset.y * 2.0 / width.y
	if hip > 0.0:
		fraction = minf(fraction, inset.x / hip)
	return p.y <= lerpf(eave, ridge, fraction)


static func _center(rect: Rect2) -> Vector3:
	var p := rect.get_center()
	return Vector3(p.x, 0, p.y)


static func _place(parent: Node3D, scene: PackedScene, position: Vector3) -> void:
	var prop := scene.instantiate() as Node3D
	prop.name = scene.resource_path.get_file().get_basename().to_pascal_case()
	prop.position = position
	parent.add_child(prop)
