extends RefCounted

const CastHouse = preload("res://atelier/cast_house/layers.gd")

const Fighter = preload('res://fighter.gd')
const Looks = preload('res://enemies/looks.gd')
const Mood = preload('res://enemies/mood.gd')

static func dress(foe: Node3D, boss: int, arena: Node3D, with_weapon := true) -> void:
	var rig := foe as Fighter
	var dressed := boss >= 1 and boss <= 5
	if arena: Mood.set_scene(arena, boss if dressed else 0)
	var head := _layer(rig.head, rig.head.get_child(0), dressed)
	var blade := _layer(rig.sword, rig.sword.get_node('Sword'), dressed and with_weapon)
	if not with_weapon: rig.sword.get_node('Sword').hide()
	var chest := _layer(rig.chest, rig.chest.get_node('Doublet'), dressed)
	rig.scarf.visible = not dressed
	if dressed:
		Looks.body(chest, boss)
		Looks.face(head, boss)
		if blade: Looks.weapon(blade, boss)
	for i in 2:
		for j in 3:
			var leg := rig.legs[3*i+j]
			var outfit := _layer(leg, leg.get_child(0), dressed)
			if dressed: Looks.limb(outfit, boss, j)
		for j in 2:
			var arm := rig.arms[3*i+j]
			var outfit := _layer(arm, arm.get_child(0), dressed)
			if dressed: Looks.limb(outfit, boss, j+3)

	if boss >= 0 and boss < CastHouse.BOSS_KEYS.size():
		CastHouse.fighter(rig, CastHouse.BOSS_KEYS[boss], "duel")

# Only replace render children. The original joints and markers still drive every sweep.
static func _layer(joint: Node3D, original: Node3D, dressed: bool) -> Node3D:
	var old := joint.get_node_or_null('BestiaryOutfit')
	if old:
		joint.remove_child(old)
		old.queue_free()
	original.visible = not dressed
	if not dressed: return null
	var outfit := Node3D.new()
	outfit.name = 'BestiaryOutfit'
	joint.add_child(outfit)
	return outfit
