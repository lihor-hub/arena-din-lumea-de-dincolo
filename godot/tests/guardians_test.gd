extends SceneTree
## The six story guardians wear the same body and weapon in the valley as in their duel:
## the young Zmeu's sword, the elder Zmeu's buzdugan, and no blade on the creatures.
const Tale = preload('res://tale.gd')
var fails := 0

func _initialize() -> void:
	call_deferred('run')

func check(ok: bool, label: String) -> void:
	if not ok: fails += 1
	print('PASS ' if ok else 'FAIL ', label)

func visible_meshes(node: Node) -> int:
	var n := 1 if node is MeshInstance3D and node.is_visible_in_tree() else 0
	for child in node.get_children(): n += visible_meshes(child)
	return n

func weapon_meshes(body: Node) -> int:
	return visible_meshes(body.weapon) if body and 'weapon' in body else 0

func run() -> void:
	var game = load('res://campaign.tscn').instantiate()
	game.slot = 'user://test-guardians.json'
	root.add_child(game)
	await process_frame
	game._create()
	game.story.data.eve = game.Journey.Midsummer.STEPS.size()
	game._begin()
	var world = game.valley
	for b in 6:
		var q := -1
		for i in Tale.STEPS.size():
			if Tale.STEPS[i].get('boss',-1) == b: q = i
		game.story.data.q = q
		game.story.data.arc = 99
		game.story.data.clue = true
		world.set_task(game.story)
		var guardian = world.guardian
		check(guardian != null and world.current_boss == b,'guardian %d stands at its site' % b)
		if guardian == null: continue
		for i in 3: await process_frame
		var valley_weapon := weapon_meshes(world.guardian_body)
		check(visible_meshes(guardian.sword) == 0 or not guardian.sword.is_visible_in_tree(),'guardian %d carries no stock blade' % b)
		check((valley_weapon > 0) == (b in [0,5]),'guardian %d: only the two Zmei hold a weapon (%d meshes)' % [b,valley_weapon])
		game._fight()
		var duel = game.duel
		while duel.setup_step < 7: await process_frame
		for i in 3: await physics_frame
		check(not duel.foe.sword.is_visible_in_tree() and weapon_meshes(duel.physical_boss) == valley_weapon,'guardian %d matches its duel silhouette' % b)
		check(duel.hero.sword.is_visible_in_tree(),'hero keeps their own weapon against %d' % b)
		game.remove_child(duel)
		duel.queue_free()
		game.duel = null
		game.add_child(world)
		game._walk()
		await process_frame
	game.queue_free()
	await process_frame
	DirAccess.remove_absolute('user://test-guardians.json')
	print('Guardian failures: ',fails)
	quit(int(fails > 0))
