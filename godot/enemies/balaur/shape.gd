extends Node3D

const Form = preload('res://form.gd')
const Fighter = preload('res://fighter.gd')
const SCALES := ['52877b','93784b','a9624b']
const RIDGES := ['a1bf9c','d4ad6b','e9a47a']
const SOCK := [Vector3(.09,.42,-.19),Vector3(.09,.49,0),Vector3(.09,.41,.19)]
const REST := [Vector3(-.085,.84,-.43),Vector3(.16,1.10,0),Vector3(.43,.64,.40)]
const UPPER_TOOTH := Vector3(.31,-.057,0)
const LOWER_TOOTH := Vector3(.263,.036,0)

var heads: Array[Node3D] = []
var jaws: Array[Node3D] = []
var upper_necks: Array[MeshInstance3D] = []
var lower_necks: Array[MeshInstance3D] = []
var throat: MeshInstance3D

func build(foe: Fighter) -> void:
	foe.chest.add_child(self)
	foe.chest.get_node('Doublet').hide()
	foe.chest.get_node('BestiaryOutfit').hide()
	foe.head.hide()
	foe.scarf.hide()
	Form.round_part(self,Vector3(-.065,.25,0),Vector3(.78,.78,.70),'385b50')
	Form.round_part(self,Vector3(.203,.19,0),Vector3(.34,.58,.47),'a78d60')
	for i in 4:
		var y := .02+i*.147
		Form.round_part(self,Vector3(.236,y,.065),Vector3(.30,.105,.48),'c4a377')
		Form.taper(self,Vector3(-.30,y,0),Vector3(-.52,y+.14,0),.10,.009,'89967b')
	_tail()
	for i in 2:
		var j := i*3
		for k in 2:
			_replace_limb(foe.legs[j+k], .125 if k == 0 else .094)
			_replace_limb(foe.arms[j+k], .108 if k == 0 else .080)
		var foot := foe.legs[j+2]
		_hide_children(foot)
		Form.round_part(foot,Vector3(.016,.01,0),Vector3(.27,.16,.22),'39584a')
		for k in 3:
			var toe := Vector3(.084,.012,(k-1)*.067)
			Form.taper(foot,toe,toe+Vector3(.109,-.035,(k-1)*.026),.029,.003,'e1c594')
		foe.arms[j+2].hide()
	for i in 3:
		_build_head(i)
	throat = Form.round_part(heads[1],Vector3(.155,-.078,0),Vector3(.22,.15,.24),'ff9839',true)
	throat.hide()

func _hide_children(joint: Node3D) -> void:
	for child in joint.get_children():
		if child is Node3D: child.hide()

func _replace_limb(joint: Node3D, radius: float) -> void:
	_hide_children(joint)
	Form.taper(joint,Vector3.DOWN*.51,Vector3.UP*.51,radius*.73,radius,'496d57')
	for side in [-1,1]:
		Form.taper(joint,Vector3(0,.14,side*radius*.63),Vector3(-.03,-.33,side*radius),radius*.40,.009,'96a17d')

func _tail() -> void:
	var a := Vector3(-.25,.12,-.06)
	var points := [Vector3(-.56,-.02,-.04),Vector3(-.82,-.26,.14),
		Vector3(-1.04,-.34,.40),Vector3(-1.36,-.25,.49),Vector3(-1.51,-.14,.42)]
	for i in points.size():
		var b: Vector3 = points[i]
		var radius := .171-i*.031
		Form.taper(self,a,b,radius,radius-.028,'3e6555')
		Form.taper(self,a+Vector3.UP*radius,a+Vector3(-.13,radius+.13,0),radius*.55,.004,'9aaf89')
		a = b

func _build_head(index: int) -> void:
	var color: String = SCALES[index]
	var ridge: String = RIDGES[index]
	lower_necks.append(Form.taper(self,Vector3.ZERO,Vector3.UP,.165,.135,'3e6657'))
	upper_necks.append(Form.taper(self,Vector3.ZERO,Vector3.UP,.136,.105,color))
	var head := Node3D.new()
	head.name = ['Capul de aramă verde','Capul văpăii','Capul roșu'][index]
	add_child(head)
	heads.append(head)
	Form.round_part(head,Vector3(.02,.015,0),Vector3(.35,.29,.29),color)
	Form.round_part(head,Vector3(.185,.008,0),Vector3(.32,.147,.245),color)
	Form.round_part(head,Vector3(.289,.004,0),Vector3(.133,.151,.22),ridge)
	var jaw := Node3D.new()
	head.add_child(jaw)
	jaw.position = Vector3(.042,-.108,0)
	jaws.append(jaw)
	Form.round_part(jaw,Vector3(.135,0,0),Vector3(.32,.078,.23),ridge)
	Form.round_part(jaw,Vector3(.133,.026,0),Vector3(.23,.026,.148),'74352f')
	for side in [-1,1]:
		var z: float = side*.122
		Form.round_part(head,Vector3(.122,.061,z),Vector3(.091,.077,.037),'202d28')
		Form.round_part(head,Vector3(.139,.061,z*1.12),Vector3(.061,.047,.020),'ffd581',true)
		Form.round_part(head,Vector3(.147,.061,z*1.18),Vector3(.015,.045,.009),'252325',true)
		Form.round_part(head,Vector3(.283,.044,z*.75),Vector3(.040,.027,.024),'46362c')
		Form.taper(head,Vector3(-.01,.108,z*.8),Vector3(-.165,.246+index*.019,z*1.48),.053,.004,ridge)
		for k in 3:
			var x := .14+k*.066
			Form.taper(head,Vector3(x,-.027,z*.70),Vector3(x+.017,-.103,z*.60),.023,.002,'f4dfac')
			Form.taper(jaw,Vector3(x-.071,.016,z*.65),Vector3(x-.064,.062,z*.58),.014,.002,'f4dfac')

func place_head(index: int, joint: Vector3, angles: Vector3, opening: float) -> void:
	var head := heads[index]
	head.position = joint
	head.rotation = angles
	jaws[index].rotation.z = -opening
	var base: Vector3 = SOCK[index]
	var bend := base.lerp(joint,.53)+Vector3(-.143,.055,(index-1)*.044)
	Form.bone(lower_necks[index],base,bend)
	Form.bone(upper_necks[index],bend,joint)

func teeth(index: int) -> Array[Vector3]:
	return [heads[index].to_global(UPPER_TOOTH),jaws[index].to_global(LOWER_TOOTH)]
