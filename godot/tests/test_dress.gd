extends SceneTree

# godot --headless --path godot --script res://tests/test_dress.gd
const Duel = preload('res://duel.gd')
const Fighter = preload('res://fighter.gd')
const Enemies = preload('res://enemies.gd')
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, label: String) -> void:
	if condition: return
	failures += 1
	push_error(label)

func _run() -> void:
	for boss in 6:
		var duel := Duel.new()
		duel.campaign = {'boss':boss}
		root.add_child(duel)
		duel.set_physics_process(false)
		var arena := duel.get_node('Arena') as Node3D
		var dressed := boss != 0
		_check(not duel.foe.sword.visible and not duel.foe.sword.has_node('BestiaryOutfit'),
			'Campaign boss %d hides the stock weapon and its outfit' % boss)
		_check(arena.has_node('BestiaryAtmosphere') == dressed, 'Duel attaches the selected atmosphere: boss %d' % boss)
		var atmosphere_count := arena.get_child_count()
		duel.restart()
		_check(arena.get_child_count() == atmosphere_count, 'Restart does not stack atmosphere')
		var foe := Fighter.new()
		duel.add_child(foe)
		foe.build(true)
		var blade := foe.sword.get_node('Sword') as Node3D
		foe.strike(foe.COMMITTED)
		foe.clock = 0.62
		foe.pose(0.0)
		var hurt := foe.hurt.duplicate()
		var edge := foe.edge.duplicate()
		Enemies.dress(foe,0,arena)
		_check(blade.visible and foe.scarf.visible, 'Young zmeu gets its original costume back')
		Enemies.dress(foe,boss,arena)
		Enemies.dress(foe,boss,arena)
		foe.pose(0.0)
		for i in hurt.size():
			_check(hurt[i].is_equal_approx(foe.hurt[i]), 'Dressing cannot change the hurt rig')
		for i in edge.size():
			_check(edge[i].is_equal_approx(foe.edge[i]), 'Dressing cannot change the animated sweep')
		_check(arena.get_child_count() == atmosphere_count, 'Redressing replaces, rather than stacks, atmosphere')
		if dressed:
			var outfit := foe.sword.get_node('BestiaryOutfit')
			var tip := -INF
			for part: MeshInstance3D in outfit.get_children():
				var bounds: AABB = part.transform * part.get_aabb()
				tip = maxf(tip,bounds.end.y)
			_check(is_equal_approx(tip,foe.point.position.y), 'Visible blade ends at the original tip')
		duel.free()
		await process_frame
	if failures == 0: print('PASS: Campaign weapon visibility, legacy costume geometry, and atmosphere lifecycle')
	quit(1 if failures else 0)
