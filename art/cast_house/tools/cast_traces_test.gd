extends SceneTree
## Every trace.ground key mounts in its real station across story progress (valley q/forest; court; glass).
const Game = preload('res://campaign.gd')
const Layers = preload('res://atelier/cast_house/layers.gd')
var failures := 0
func _initialize() -> void:
	call_deferred('_run')
func _run() -> void:
	var game := Game.new()
	game.slot = 'user://cast-traces.json'
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	game._begin()
	game.valley.set_physics_process(false)
	var seen := {}
	var data: Dictionary = game.story.data
	for forest in [0, 4, 7, 8]:
		for q in range(0, 20):
			data.q = q
			data.forest = forest
			game.valley.set_task(game.story)
			var group: Node = game.valley.ground.get_node_or_null('CastHouseTraces')
			if group:
				for child in group.get_children():
					seen[str(child.name)] = seen.get(str(child.name), 0) + 1
	for region in [['court', 'court.iana'], ['glass', 'glass.signal']]:
		data.bells.merge({'region': region[0], 'floor': preload('res://regions/catalog.gd').site_address(region[1])[1], 'active': true, 'events': {'glass.guardian': 0}}, true)
		await game.valley.load_floor(game.story, region[1])
		var group: Node = game.valley.region.get_node_or_null('CastHouseTraces')
		if group:
			for child in group.get_children(): seen[str(child.name)] = seen.get(str(child.name), 0) + 1
		game.valley.unload_floor()
	var missing := []
	for id in Layers.Index.ROLES:
		if Layers.Index.ROLES[id].visual.has('trace') and not seen.has(id): missing.append(id)
	failures = missing.size()
	if failures: push_error('FAIL urme nemontate: ' + str(missing))
	print('Urme montate: ', seen, ' lipsă: ', missing)
	DirAccess.remove_absolute('user://cast-traces.json')
	game.free()
	quit(1 if failures else 0)
