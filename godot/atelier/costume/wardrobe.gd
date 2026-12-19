extends RefCounted

const GARMENTS := preload("res://art/atelier/costume/wardrobe.glb")
const TEXTILES := "res://atelier/textiles.gd"
const TORSOS := {
	"luca": "Luca", "forge": "Manea",
	"ilinca": "Ilinca", "costea": "Costea",
}
const SLEEVES := {
	"ilinca": "Festive", "shrine": "Festive", "dance": "Festive",
	"hamlet": "Sunday", "sheep": "Sunday", "mill": "Sunday",
	"forge": "Forge", "luca": "Apprentice",
	"hermit": "Habit", "abbey": "Habit",
	"bailey": "Guard", "fort": "Guard", "watch": "Guard",
}

static var _meshes: Dictionary = {}
static var _materials: Dictionary = {}
static var _textiles: Script
static var _checked_textiles := false


static func sleeves(role: String, look: Dictionary) -> String:
	if look.get("kid", false):
		return "Child"
	if SLEEVES.has(role):
		return SLEEVES[role]
	if look.get("coat", false):
		return "Coat"
	return "Sunday" if look.get("skirt", false) else "Plain"


static func mount(joint: Node3D, piece: String, look: Dictionary, size: Vector3) -> MeshInstance3D:
	if _meshes.is_empty():
		var library := GARMENTS.instantiate()
		for node in library.get_children():
			if node is MeshInstance3D:
				_meshes[node.name] = node.mesh
		library.free()
	var mesh: Mesh = _meshes[piece]
	var part := MeshInstance3D.new()
	part.name = piece
	part.mesh = mesh
	part.scale = size
	for surface in mesh.get_surface_count():
		var slot := mesh.surface_get_material(surface).resource_name
		part.set_surface_override_material(surface, _dye(slot, look))
	joint.add_child(part)
	return part


static func finish(material: StandardMaterial3D, kind: String) -> void:
	if not _checked_textiles:
		_checked_textiles = true
		if ResourceLoader.exists(TEXTILES, "Script"):
			_textiles = load(TEXTILES) as Script
	if _textiles and _textiles.has_method("apply"):
		_textiles.call("apply", material, kind)


static func _dye(slot: String, look: Dictionary) -> StandardMaterial3D:
	var fields := slot.split("_")
	var kind := fields[0]
	var key := fields[1]
	var base: String = look.get("shirt", "d9cdb4")
	var hex: String
	match key:
		"skirt": hex = look.get("skirt_color", base)
		"apron": hex = look.get("apron", look.vest)
		"fur": hex = look.get("fur", look.trim)
		_: hex = look.get(key, base)
	var cache_key := "%s/%s" % [slot, hex]
	if _materials.has(cache_key):
		return _materials[cache_key]
	var paint := StandardMaterial3D.new()
	paint.resource_name = slot
	paint.albedo_color = Color(hex)
	if fields[-1] == "dark":
		paint.albedo_color = paint.albedo_color.darkened(.23)
	elif slot == "thread_shoe":
		paint.albedo_color = paint.albedo_color.lightened(.20)
	paint.roughness = .86
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	if kind in ["linen", "wool", "leather", "iron"]:
		paint.uv1_scale = Vector3(4,4,1)
		finish(paint, kind)
	_materials[cache_key] = paint
	return paint
