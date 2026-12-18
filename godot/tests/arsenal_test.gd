extends SceneTree

# godot --headless --path godot --script res://tests/arsenal_test.gd
const Arsenal = preload('res://arsenal.gd')
const Fighter = preload('res://fighter.gd')
const Duel = preload('res://duel.gd')
const Traveler = preload('res://traveler.gd')
const Journey = preload('res://journey.gd')
const Outfit = preload('res://outfit.gd')
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, label: String) -> void:
	if condition: return
	failures += 1
	push_error(label)

func _run() -> void:
	var a := Fighter.new()
	var b := Fighter.new()
	root.add_child(a)
	root.add_child(b)
	a.build(false)
	b.build(true)
	var original := a.sword.get_node('Sword') as MeshInstance3D
	var original_mesh := original.mesh
	var original_layers := original.layers
	var base := a.root_edge.position
	var tip := a.point.position
	for arm in range(1,Arsenal.NAMES.size()):
		a.reset(-1.7)
		Arsenal.dress(a,arm)
		var weapon := original.get_node('ArsenalWeapon') as MeshInstance3D
		Arsenal.dress(a,arm)
		var preview := Arsenal.preview(arm)
		_check(original.layers == 0 and original.mesh == original_mesh and weapon.is_visible_in_tree(), 'Only chosen mesh renders')
		_check(weapon == original.get_node('ArsenalWeapon') and preview.mesh == weapon.mesh, 'Equip is idempotent and preview matches')
		_check(preview.get_parent() == null and preview.material_override == weapon.material_override,'Inspection view owns a detached visual')
		preview.free()
		_check(original.transform * weapon.transform == Transform3D.IDENTITY,'Weapon is aligned in the animated grip')
		_check(a.root_edge.position.is_equal_approx(Arsenal.EDGE_BASE[arm]),'Correct contact base')
		_check(a.point.position.is_equal_approx(Arsenal.EDGE_TIP[arm]),'Correct contact tip')
		_check(is_equal_approx(a.point.position.y,Arsenal.LENGTHS[arm]) and is_equal_approx(weapon.get_aabb().end.y,Arsenal.LENGTHS[arm]),'Advertised tip is on the visual')
		_check(_near_vertex(weapon.mesh,a.root_edge.position) and _near_vertex(weapon.mesh,a.point.position),'Both sweep markers are on the actual mesh')
		_check(a.edge == a.last_edge,'No sweep produced by swapping')
		a.strike(Fighter.QUICK)
		a.clock = a.timing().x+.03
		a.pose(0.0)
		a.remember()
		_target(b,a.edge[0])
		_check(not Duel.contact(a,b).is_empty(),'Live sweep hits at visible contact base')
		_target(b,a.edge[1])
		_check(not Duel.contact(a,b).is_empty(),'Live sweep hits at visible tip')
		_target(b,a.edge[1]+Vector3(0,0,.80))
		_check(Duel.contact(a,b).is_empty(),'Live sweep does not hit out of reach')
		b.state = 'guard'
		b.guard_lift = 1.0
		b.edge = [a.edge[1]+Vector3.UP*.1,a.edge[1]+Vector3.DOWN*.1]
		b.remember()
		_check(Duel.contact(a,b).get('guard',false),'Live sweep can be parried at visible tip')
		b.state = 'ready'
		Arsenal.dress(a,0)
		_check(not original.has_node('ArsenalWeapon') and original.layers == original_layers and original.mesh == original_mesh,'Arm zero restores original visual')
		_check(a.root_edge.position == base and a.point.position == tip and a.edge == a.last_edge,'Arm zero restores exact contact and resyncs history')
	a.free()
	b.free()
	var walker := Traveler.new()
	root.add_child(walker)
	var data := Journey.new().data
	data.weapon = 1
	walker.build(data)
	var stock := walker.body.sword.get_node('Sword') as MeshInstance3D
	var gear := walker.body.sword.get_node('Sunsteel') as Node3D
	var count := walker.body.sword.get_child_count()
	Arsenal.dress(walker,2)
	var first := stock.get_node('ArsenalWeapon') as MeshInstance3D
	Arsenal.dress(walker.body,4)
	_check(first == stock.get_node('ArsenalWeapon') and walker.body.point.position == Arsenal.EDGE_TIP[4],'Traveler-to-fighter re-equip replaces the model in place')
	data.arm=4
	Outfit.dress(walker.body,data)
	var chosen := stock.get_node('ArsenalWeapon') as MeshInstance3D
	_check(not stock.visible and not chosen.is_visible_in_tree(),'Equipped travel blade stays sheathed')
	_check(walker.body.sword.get_child_count() == count and not gear.visible and walker.body.sword.get_node('Carried').get_child_count()>0,'Chosen weapon rides on belt without the old pommel')
	stock.show()
	_check(chosen.is_visible_in_tree() and stock.layers == 0,'Showing Sword reveals the current weapon only')
	stock.hide()
	data.arm=0
	Outfit.equip_arm(walker.body,data)
	_check(not stock.visible and not stock.has_node('ArsenalWeapon') and gear.visible,'Restore leaves sheathed state and gear intact')
	walker.free()
	if failures == 0: print('PASS: Four weapon meshes, swept contacts, previews, resets, traveller scabbard and gear')
	quit(1 if failures else 0)

func _target(foe: Fighter, center: Vector3) -> void:
	foe.hurt.fill(Vector3(90,90,90))
	foe.hurt[0] = center+Vector3.UP*.021
	foe.hurt[1] = center+Vector3.DOWN*.021
	foe.remember()

func _near_vertex(mesh: Mesh, point: Vector3) -> bool:
	for i in mesh.get_surface_count():
		for v: Vector3 in mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
			if v.distance_squared_to(point) < .009*.009: return true
	return false
