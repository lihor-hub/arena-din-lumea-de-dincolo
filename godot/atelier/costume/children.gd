extends RefCounted

const Wardrobe = preload("res://atelier/costume/wardrobe.gd")
const MIHAI := &"mihai"
const MARIOARA := &"marioara"

const MARIOARA_DYES := {
	"shirt":"f5e8cb", "skirt_color":"eedab6", "legs":"c1ac89",
	"apron":"9e4930", "belt":"763926", "stitch":"a05a36", "stitch2":"687046",
	"trim":"e9b65c", "shoe":"6d4931",
}
const TARAM_DYES := {
	"shirt":"e7dbc8", "skirt_color":"deceb5", "legs":"b9a58c",
	"apron":"8d4936", "belt":"73473a", "stitch":"9a664d", "stitch2":"626e51",
	"trim":"d9b469", "shoe":"695042",
}
const MIHAI_DYES := {
	"shirt":"dcd8c8", "vest":"45544a", "legs":"4a5662",
	"belt":"655346", "stitch":"66776f", "stitch2":"929b86", "trim":"bba98a",
	"shoe":"4e3e32",
}

static var _hems: Dictionary = {}
static var _hem_skin: Skin

static func variant(role: String, requested: StringName) -> StringName:
	if requested == MIHAI:
		return MIHAI
	# These are the actor IDs emitted by Valley and the Tărâm profile.
	if role in ["child", "beyond/Mărioara"]:
		return MARIOARA
	return &""


static func palette(variant_id: StringName, role: String, look: Dictionary) -> Dictionary:
	if variant_id == MIHAI:
		return look.merged(MIHAI_DYES,true)
	return look.merged(TARAM_DYES if role == "beyond/Mărioara" else MARIOARA_DYES,true)


static func mount_hem(hips: Node3D, legs: Array, look: Dictionary, variant_id: StringName) -> void:
	var hem := MovingHem.new()
	var is_girl := variant_id == MARIOARA
	hem.name = "MarioaraHem" if is_girl else "MihaiHem"
	var piece := "MarioaraSkirt" if is_girl else "MihaiShirtTail"
	hem.legs = legs
	hips.add_child(hem)
	hem.add_bone("Waist")
	var bind := Skin.new() if _hem_skin == null else null
	if bind:
		bind.add_bind(0,Transform3D.IDENTITY)
	for i in 2:
		hem.add_bone("LeftFold" if i == 0 else "RightFold")
		hem.set_bone_parent(i+1,0)
		# Both appearances use the same nominal cloth waist. The leg pose
		# angles come from the live joints, while the cloth keeps its cut.
		var rest := Transform3D(Basis.IDENTITY, Vector3(.09*(2*i-1),0,0))
		hem.set_bone_rest(i+1,rest)
		if bind:
			bind.add_bind(i+1,rest.affine_inverse())
	if bind:
		_hem_skin = bind
	hem.reset_bone_poses()
	var cloth := Wardrobe.mount(hem,piece,look,Vector3.ONE)
	var dyes: Array[Material] = []
	for i in cloth.mesh.get_surface_count():
		dyes.append(cloth.get_surface_override_material(i))
	if not _hems.has(piece):
		_hems[piece] = _weight_hem(cloth.mesh,.31 if is_girl else .175)
	cloth.mesh = _hems[piece]
	for i in dyes.size():
		cloth.set_surface_override_material(i,dyes[i])
	cloth.skin = _hem_skin
	cloth.skeleton = NodePath("..")
	hem.update_folds()


static func _weight_hem(mesh: Mesh, bend_depth: float) -> ArrayMesh:
	var weighted := ArrayMesh.new()
	for i in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(i)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones := PackedInt32Array()
		var weights := PackedFloat32Array()
		bones.resize(4*points.size())
		weights.resize(4*points.size())
		for j in points.size():
			var point := points[j]
			var fold := .88*smoothstep(.04,bend_depth,-point.y)
			var right := smoothstep(-.105,.105,point.x)
			bones[j*4+1] = 1
			bones[j*4+2] = 2
			weights[j*4] = 1-fold
			weights[j*4+1] = fold*(1-right)
			weights[j*4+2] = fold*right
		arrays[Mesh.ARRAY_BONES] = bones
		arrays[Mesh.ARRAY_WEIGHTS] = weights
		weighted.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return weighted


class MovingHem extends Skeleton3D:
	var legs: Array

	func _ready() -> void:
		process_priority = 40

	func update_folds() -> void:
		for i in 2:
			set_bone_pose_rotation(i+1,legs[i].quaternion)

	func _process(_dt: float) -> void:
		if is_visible_in_tree():
			update_folds()
