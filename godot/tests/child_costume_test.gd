extends SceneTree

const Folk = preload("res://folk.gd")
const Journey = preload("res://journey.gd")
const Tailor = preload("res://tailor.gd")
const Valley = preload("res://valley.gd")
const Space = preload("res://regions/region_space.gd")

var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1

func check_girl(actor: Node3D, place: String) -> void:
	check(actor.torso.has_node("MarioaraBlouse"),place+" blouse")
	var hem := actor.hips.get_node("MarioaraHem") as Skeleton3D
	var skirt := hem.get_node("MarioaraSkirt") as MeshInstance3D
	check(skirt.skin.get_bind_count()==3 and skirt.skeleton==NodePath(".."),place+" bound hem")
	var primary: Material = skirt.get_surface_override_material(0)
	check(primary != null,place+" hem dye")
	var model := skirt.mesh.surface_get_arrays(0)
	var weights: PackedFloat32Array = model[Mesh.ARRAY_WEIGHTS]
	check(weights.size()==model[Mesh.ARRAY_VERTEX].size()*4,place+" authored cloth weights")
	var rest: Array[Vector3] = []
	for arm: Node3D in actor.arms:
		rest.append(arm.position)
	check(absf(rest[1].x-rest[0].x)<.280,place+" shoulder breadth")
	var observed := 0.0
	for frame in 300:
		if frame == 100: actor.react(true)
		if frame == 160: actor.speak(true)
		actor._process(1.0/60)
		hem.call("update_folds")
		for i in 2:
			var fitted := hem.get_bone_pose_rotation(i+1)
			check(fitted.is_equal_approx(actor.legs[i].quaternion),place+" hem follows walking joint")
			observed = maxf(observed,fitted.get_angle())
	check(observed>.01,place+" hem moved")
	check(actor.ankles[0].has_node("Opinca"),place+" footwear")

func run() -> void:
	var journey := Journey.new()
	var valley := Valley.new()
	root.add_child(valley)
	valley.build(journey)
	valley.process_mode = Node.PROCESS_MODE_DISABLED
	check_girl(valley.villagers.child,"Valley Mărioara")

	var legend := valley.legend
	var mihai := legend.mihai
	check(mihai.id=="child" and mihai.torso.has_node("MihaiBlouse"),"explicit Mihai outfit on the child rig")
	check(mihai.ankles[0].has_node("MihaiBoot") and not mihai.hips.has_node("MarioaraHem"),"Mihai boots and trousers")
	var mihai_hem := mihai.hips.get_node("MihaiHem") as Skeleton3D
	var shirt := mihai_hem.get_node("MihaiShirtTail") as MeshInstance3D
	check(shirt.get_aabb().size.y<.28 and shirt.skin.get_bind_count()==3,"Mihai long shirt has a separate, shorter hem")
	for chapter in [5,10,11]:
		journey.data.forest = chapter
		legend.restore(journey)
		check(mihai.visible and mihai.torso.has_node("MihaiBlouse"),"Mihai outfit at forest step %d"%chapter)
		if chapter == 5:
			check(absf(mihai.rotation.z)>1.4 and mihai.position.distance_to(legend.shore)<.22,"Mihai lake pose")
		elif chapter == 10:
			var origin := mihai.position
			var widest_step := 0.0
			for i in 50:
				legend.follow(origin+Vector3(.22*i,0,0),1.0/30)
				mihai._process(1.0/30)
				if mihai.walking:
					widest_step = maxf(widest_step,absf(mihai.legs[0].rotation.x-mihai.legs[1].rotation.x))
					mihai_hem.call("update_folds")
					check(mihai_hem.get_bone_pose_rotation(1).is_equal_approx(mihai.legs[0].quaternion),
						"Mihai shirt follows the escort stride")
					var sole := INF
					for marker in mihai.soles:
						sole = minf(sole,mihai.to_local(marker.global_position).y)
					check(absf(sole)<.003,"Mihai escort keeps a planted sole")
			check(legend.escort and mihai.position.distance_to(origin)>1.0,"Mihai escorts along breadcrumb path")
			check(widest_step>.50,"Mihai escort stride survives the child pose solve")
		else:
			check(not legend.escort and mihai.position.is_equal_approx(legend.lodge),"Mihai lodge return")
	valley.free()

	var floor := Space.new()
	root.add_child(floor)
	var data := journey.data
	data.bells.region = "beyond"
	data.bells.floor = "village"
	data.bells.events["beyond.table"] = 0
	floor.build(data)
	floor.process_mode = Node.PROCESS_MODE_DISABLED
	var marioara: Node3D = floor.people["Mărioara"]
	check_girl(marioara,"Tărâm Mărioara")
	check(marioara.tool=="shuttle" and marioara.prop.get_child_count()>0 and marioara.contact!=null,
		"Tărâm shuttle and second-hand marker")
	for actor: Node3D in [floor.people["Sânziana"],floor.people["Smaranda"]]:
		check(not actor.torso.has_node("MarioaraBlouse") and not actor.torso.has_node("MihaiBlouse"),
			"other profiles keep their original garment dispatch")
	floor.free()
	print("Child costumes: ",failures," failures")
	quit(failures)
