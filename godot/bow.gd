extends Node3D

const F = preload('res://form.gd')
const GRIP := Vector3(.80,1.37,.10)
const REST := Vector3(-.12,0,0)
const FULL_DRAW := Vector3(-.59,0,0)
const ARROW_LENGTH := .63

var string: Array[MeshInstance3D] = []
var nocked: Node3D

func _ready() -> void:
	for side in [-1,1]:
		var shoulder := Vector3(-.02,side*.23,0)
		var bend := Vector3(-.09,side*.42,0)
		var horn := Vector3(-.20,side*.49,0)
		F.taper(self,Vector3.ZERO,shoulder,.031,.023,'92502c')
		F.taper(self,shoulder,bend,.023,.014,'d89651')
		F.taper(self,bend,horn,.014,.009,'f2c583')
		string.append(F.box(self,Vector3.ZERO,Vector3(.012,1,.012),'fff0cc',true))
	nocked = make_arrow(self)

func aim(pull: float, loaded: bool) -> void:
	var tail := REST.lerp(FULL_DRAW,pull)
	for j in 2:
		var tip := Vector3(-.20,(j*2-1)*.49,0)
		F.bone(string[j],tip,tail)
	nocked.position = tail+Vector3.RIGHT*ARROW_LENGTH
	nocked.visible = loaded

static func make_arrow(parent: Node3D) -> Node3D:
	var arrow := Node3D.new()
	parent.add_child(arrow)
	F.box(arrow,Vector3(-.30,0,0),Vector3(.55,.018,.018),'f7cd78',true)
	F.taper(arrow,Vector3(-.095,0,0),Vector3.ZERO,.035,0,'fff0bf',true)
	for angle in [-.6,.6]:
		var feather := F.box(arrow,Vector3(-.565,0,0),Vector3(.13,.062,.010),'df8452',true)
		feather.rotation.x = angle
	return arrow
