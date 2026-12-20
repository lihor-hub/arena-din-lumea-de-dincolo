extends Node3D
## Original articulated eagle. The foreclaw markers follow the visible hooked toes.

const Form = preload('res://form.gd')
const DARK := '33253c'
const UMBER := '69413c'
const BRONZE := 'b36c43'
const GOLD := 'daa865'
const CREAM := 'f1dec0'
const HORN := 'f8cf82'
const SCALES := '906342'

var shoulders: Array[Node3D] = []
var pinions: Array[Node3D] = []
var thighs: Array[Node3D] = []
var shins: Array[Node3D] = []
var feet: Array[Node3D] = []
var balls: Array[Marker3D] = []
var hooks: Array[Marker3D] = []
var crown: Node3D
var jaw: Node3D
var tail: Node3D

func build(chest: Node3D, head: Node3D) -> void:
	var barrel := Form.round_part(chest,Vector3(-.06,.29,0),Vector3(.66,.75,.55),UMBER)
	barrel.rotation.z = -.27
	Form.round_part(chest,Vector3(.161,.35,0),Vector3(.36,.67,.47),BRONZE).rotation.z = -.35
	for row in 3:
		for i in range(-2,3):
			var z := i*.081
			var x := .319-absf(z)*.47-row*.035
			var y := .49-row*.132+absf(z)*.21
			feather(chest,Vector3(x,y,z),Vector3(x-.04,y-.168,z*1.12),.112,
				GOLD if (i+row)%3 else BRONZE)
	crown = Node3D.new()
	head.add_child(crown)
	Form.round_part(crown,Vector3(-.025,-.145,0),Vector3(.31,.38,.34),GOLD)
	Form.round_part(crown,Vector3(.02,.012,0),Vector3(.382,.354,.353),CREAM)
	for side in [-1,1]:
		for i in 4:
			var a := Vector3(-.065,.128-i*.061,side*(.14+i*.004))
			feather(crown,a,a+Vector3(-.22,-.089-i*.016,side*.008),.086,
				CREAM if i < 2 else GOLD)
		var eye := Vector3(.105,.058,side*.161)
		Form.round_part(crown,eye,Vector3(.11,.091,.041),DARK)
		Form.round_part(crown,eye+Vector3(.013,0,side*.017),Vector3(.064,.061,.024),'e6a336',true)
		Form.round_part(crown,eye+Vector3(.019,0,side*.027),Vector3(.025,.049,.014),'1d1b25')
		Form.taper(crown,eye+Vector3(-.066,.054,0),eye+Vector3(.044,.017,0),.026,.018,CREAM)
	Form.taper(crown,Vector3(.12,.02,0),Vector3(.313,-.014,0),.093,.052,GOLD)
	Form.taper(crown,Vector3(.29,-.006,0),Vector3(.366,-.06,0),.06,.041,HORN)
	Form.taper(crown,Vector3(.366,-.06,0),Vector3(.325,-.139,0),.042,.006,DARK)
	jaw = Node3D.new()
	crown.add_child(jaw)
	jaw.position = Vector3(.14,-.066,0)
	Form.taper(jaw,Vector3.ZERO,Vector3(.179,-.032,0),.062,.021,SCALES)
	tail = Node3D.new()
	chest.add_child(tail)
	tail.position = Vector3(-.32,.19,0)
	for i in range(-3,4):
		var z := i*.037
		feather(tail,Vector3(0,0,z),Vector3(-.68+absf(z),-.22,z*2.7),.136,
			UMBER if i%2 else DARK)
	for side in [-1,1]:
		build_wing(chest,side)
		build_leg()

func build_wing(chest: Node3D, side: int) -> void:
	var shoulder := Node3D.new()
	chest.add_child(shoulder)
	shoulder.position = Vector3(-.10,.44,side*.213)
	shoulders.append(shoulder)
	Form.round_part(shoulder,Vector3(-.09,.007,side*.20),Vector3(.44,.221,.61),UMBER)
	for i in 6:
		var a := Vector3(.055-i*.013,.023,side*(.05+i*.100))
		feather(shoulder,a,Vector3(-.49-i*.014,-.02,side*(.18+i*.105)),.147,
			UMBER if i%2 else DARK)
		feather(shoulder,a+Vector3(.049,.030,0),a+Vector3(-.23,.032,side*.064),.124,
			GOLD if i%2 else BRONZE)
	var wrist := Node3D.new()
	shoulder.add_child(wrist)
	wrist.position = Vector3(-.065,0,side*.58)
	pinions.append(wrist)
	for i in 7:
		var a := Vector3(-.05-i*.046,.01,side*(.16-i*.018))
		var b := Vector3(-.22-i*.139,-.04,side*(.78-i*.075))
		feather(wrist,a,b,.149,DARK if i%2 else UMBER)
		feather(wrist,a+Vector3(.002,.021,0),a.lerp(b,.59)+Vector3(0,.026,0),.119,
			BRONZE if i%2 else GOLD)

func build_leg() -> void:
	var thigh := Node3D.new()
	var shin := Node3D.new()
	var foot := Node3D.new()
	add_child(thigh)
	add_child(shin)
	add_child(foot)
	thighs.append(thigh)
	shins.append(shin)
	feet.append(foot)
	Form.taper(thigh,Vector3.UP*.5,Vector3.DOWN*.5,.135,.064,UMBER)
	Form.taper(shin,Vector3.UP*.5,Vector3.DOWN*.5,.069,.050,SCALES)
	Form.round_part(foot,Vector3(.037,.013,0),Vector3(.181,.112,.147),SCALES)
	for i in range(-1,2):
		var root := Vector3(.047,.006,i*.043)
		var knuckle := Vector3(.157-absf(i)*.026,.014,i*.062)
		var bend := knuckle+Vector3(.074,-.028,i*.02)
		var tip := bend+Vector3(.025,-.055,i*.005)
		Form.taper(foot,root,knuckle,.038,.033,SCALES)
		Form.taper(foot,knuckle,bend,.033,.024,CREAM,true)
		Form.taper(foot,bend,tip,.024,.004,HORN,true)
		if i == 0:
			balls.append(marker(foot,root))
			hooks.append(marker(foot,tip))
	Form.taper(foot,Vector3(-.024,.016,0),Vector3(-.113,-.043,0),.036,.008,HORN)

func marker(parent: Node3D, at: Vector3) -> Marker3D:
	var node := Marker3D.new()
	parent.add_child(node)
	node.position = at
	return node

# Beveled feather with a raised shaft and a colored vane.
func feather(parent: Node3D, start: Vector3, tip: Vector3, width: float, color: String) -> void:
	var axis := tip-start
	var across := axis.normalized().cross(Vector3.UP)
	var middle := start+axis*.46
	var left := middle+across*width*.5
	var right := middle-across*width*.5
	var ridge := middle+Vector3.UP*.023
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_smooth_group(-1)
	for vertex in [start,left,ridge,left,tip,ridge,tip,right,ridge,right,start,ridge,
			start,right,left,left,right,tip]:
		mesh.add_vertex(vertex)
	mesh.generate_normals()
	Form.mesh(parent,mesh.commit(),Vector3.ZERO,color)

func pose(spread: float, beat: float, crouch: float, pitch: float, gape: float,
		reach: Vector2, stride: float, walk: float, fallen: float) -> void:
	for i in 2:
		var side := 2*i-1
		var fold := 1.0-spread
		shoulders[i].rotation = Vector3(side*(.76*fold+beat),-side*(fold*.86+.09),.13*crouch)
		pinions[i].rotation = Vector3(side*(-.81*fold-.38*beat),-side*(.59*fold),-.12)
		var z := side*.195
		var phase := stride+i*PI
		var walk_x := cos(phase)*walk*.18
		var lift := maxf(0.0,sin(phase))*walk*.12
		var leg_drive := reach.x if i == 1 else reach.y
		var ankle := Vector3(.13+walk_x+leg_drive*.69,.103+lift+leg_drive*.43,z)
		var hip := Vector3(-.115,.92-crouch*.29,z*.83)
		var hock := hip.lerp(ankle,.55)+Vector3(-.19,.015,side*.029)
		hip.y -= fallen*.53
		hock.y -= fallen*.21
		Form.bone(thighs[i],hock,hip)
		Form.bone(shins[i],ankle,hock)
		feet[i].position = ankle
		feet[i].rotation.z = -.16*leg_drive-.18*lift
	tail.rotation.z = -.28*spread+.47*crouch
	crown.rotation.z = pitch
	jaw.rotation.z = -.53*gape
