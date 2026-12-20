extends Node3D
## A small, persistent change at the spring. All meshes and colours are original.

const L = preload('res://ride/layout.gd')
const Form = preload('res://form.gd')
const FIELD := 'calare_izvor_curatat'
var leaves: Node3D
var clear_water: Node3D

func build(ground) -> void:
	position = ground.surface(L.point(L.STOPS.calare_izvor[0]+Vector2(.62,0)))
	leaves = Node3D.new()
	clear_water = Node3D.new()
	add_child(leaves)
	add_child(clear_water)
	for i in 19:
		var drift := Vector3(sin(i*2.35)*.176,.312+i*.0004,cos(i*2.77)*.42)
		var leaf := Form.box(leaves,drift,Vector3(.080,.006,.035),'855336' if i%2 else 'aa773c')
		leaf.rotation.y = i*1.76
	for i in 5:
		var ripple := Form.box(clear_water,Vector3(sin(i*2.34)*.11,.309,-.47+i*.22),Vector3(.115+i*.017,.003,.012),'98b4ac')
		ripple.rotation.y = .09
	restore(false)

func restore(clean: bool) -> void:
	leaves.visible = not clean
	clear_water.visible = clean
