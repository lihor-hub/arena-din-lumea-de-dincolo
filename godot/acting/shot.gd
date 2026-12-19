extends RefCounted

# Mouth and eyes sit above the subtitle panel, with room for hats and shoulders.
static func find(world, eyes: Vector3, toward: Vector3, distance: float, subject: Node3D) -> Dictionary:
	var side := toward.cross(Vector3.UP)
	var sign_of_side := -1.0 if (world.lens.global_position-eyes).dot(side)<0.0 else 1.0
	for reach in [distance,distance*.82,distance*.66]:
		for offset in [.53,.80,.30,-.53,-.80,-.30,0.0,1.12,-1.12]:
			var direction := toward.rotated(Vector3.UP,offset*sign_of_side)
			var right := direction.cross(Vector3.UP)
			var origin: Vector3 = eyes+direction*reach+Vector3.UP*.055
			var focus: Vector3 = eyes-Vector3.UP*(reach*tan(deg_to_rad(world.lens.fov*.5))*.51)+right*.06
			if _clear(world,eyes,origin,right,subject):
				return {'origin':origin,'focus':focus,'direction':direction}
	return {}

static func _clear(world, eyes: Vector3, origin: Vector3, right: Vector3, subject: Node3D) -> bool:
	var space: Node3D = world.region if world.region else world.room if world.room else world.ground
	var people: Dictionary = world.region.people if world.region else world.residents if world.room else world.villagers
	var direction := (origin-eyes).normalized()
	# The speaker's collision volume occupies the start of the ray.
	for step in range(1,11):
		var point := eyes.lerp(origin,float(step)/10)
		var local := space.to_local(point)
		if not world.region and not world.room and local.y < space.height(local)+.15: return false
		if point.distance_to(eyes)>.43 and not space.clear_view(local): return false
		for other: Node3D in people.values():
			if other==subject or other==world.hero or not other.is_visible_in_tree(): continue
			var gap := point-other.global_position
			if gap.y>0.0 and gap.y<2.1 and Vector2(gap.x,gap.z).length_squared()<.115: return false
	# Allow for the near plane and the final fraction of the slow push-in.
	for shift in [right*.13,-right*.13,Vector3.UP*.13,Vector3.DOWN*.13,-direction*.13]:
		if not space.clear_view(space.to_local(origin+shift)): return false
	return true

static func hero_blocks(hero: Node3D, eyes: Vector3, origin: Vector3) -> bool:
	var a := Vector2(eyes.x,eyes.z)
	var b := Vector2(origin.x,origin.z)
	var hero_position := Vector2(hero.global_position.x,hero.global_position.z)
	var along := (hero_position-a).dot(b-a)/a.distance_squared_to(b)
	if along < 0.0 or along > 1.20: return false
	var ray_height := lerpf(eyes.y,origin.y,clampf(along,0,1))
	if ray_height < hero.global_position.y+.40 or ray_height > hero.global_position.y+1.91: return false
	return hero_position.distance_to(a.lerp(b,clampf(along,0,1))) < lerpf(.42,.61,clampf(along,0,1))
