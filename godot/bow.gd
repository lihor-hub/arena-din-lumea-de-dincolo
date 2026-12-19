extends Node3D

const F = preload('res://form.gd')
const GRIP := Vector3(.80,1.37,.10)
const REST := Vector3(-.20,0,0)
const FULL_DRAW := Vector3(-.59,0,0)
const ARROW_LENGTH := .63

var string: Array[MeshInstance3D] = []
var limbs: Array[Node3D] = []
var nocked: Node3D

func _ready() -> void:
	for side in [-1,1]:
		var shoulder := Vector3(-.02,side*.23,0)
		var bend := Vector3(-.07,side*.19,0)
		var limb := Node3D.new()
		add_child(limb)
		limb.position = shoulder
		limbs.append(limb)
		F.taper(self,Vector3.ZERO,shoulder,.031,.023,'92502c')
		F.taper(limb,Vector3.ZERO,bend,.023,.014,'d89651')
		F.taper(limb,bend,_horn(side),.014,.009,'f2c583')
		string.append(F.box(self,Vector3.ZERO,Vector3(.012,1,.012),'fff0cc',true))
	nocked = make_arrow(self)

func aim(pull: float, loaded: bool) -> void:
	var tail := nock_at(pull)
	for j in 2:
		var side := j*2-1
		limbs[j].rotation.z = side*.24*pull
		F.bone(string[j],limbs[j].transform*_horn(side),tail)
	nocked.position = tail+Vector3.RIGHT*ARROW_LENGTH
	nocked.visible = loaded

static func _horn(side: int) -> Vector3:
	return Vector3(-.18,side*.26,0)

static func nock_at(pull: float) -> Vector3:
	return REST.lerp(FULL_DRAW,pull)

# Identical to the visible full-draw arrow tip, in world space.
func release_origin() -> Vector3:
	return to_global(FULL_DRAW+Vector3.RIGHT*ARROW_LENGTH)

static func make_arrow(parent: Node3D) -> Node3D:
	var arrow := Node3D.new()
	parent.add_child(arrow)
	F.box(arrow,Vector3(-.30,0,0),Vector3(.55,.018,.018),'f7cd78',true)
	F.taper(arrow,Vector3(-.095,0,0),Vector3.ZERO,.035,0,'fff0bf',true)
	for angle in [-.6,.6]:
		var feather := F.box(arrow,Vector3(-.565,0,0),Vector3(.13,.062,.010),'df8452',true)
		feather.rotation.x = angle
	return arrow
