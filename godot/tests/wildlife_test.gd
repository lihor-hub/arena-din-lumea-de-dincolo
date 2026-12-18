extends SceneTree

const Wildlife = preload('res://wildlife.gd')

class Field extends Node3D:
	func height(p: Vector3) -> float:
		return .034*p.x + .08*sin(p.z*.27)

	func can_stand(p: Vector3) -> bool:
		return p.x >= -85 and p.x <= 145 and p.z >= -62 and p.z <= -10 and not Rect2(51,-35,2.4,8).has_point(Vector2(p.x,p.z))

var failures := 0

func _initialize() -> void:
	call_deferred('run')

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func run() -> void:
	var field := Field.new()
	root.add_child(field)
	var wildlife := Wildlife.new()
	field.add_child(wildlife)
	wildlife.build(field)
	check(wildlife.get_child_count()==0,'build should leave out-of-range animals unrendered')
	check(wildlife.observe(Vector3.ZERO).is_empty(),'nothing should be observable in town')
	var deer: Wildlife.Animal
	var hare: Wildlife.Animal
	var ravens: Array[Wildlife.Animal] = []
	for a in wildlife._animals:
		check(field.can_stand(a.pos),'spawned on impassable terrain')
		if a.herd==2 and a.stag: deer=a
		if a.herd==9 and hare==null: hare=a
		if a.herd==13: ravens.append(a)
	if deer==null or hare==null or ravens.size()<3:
		check(false,'missing encounter species')
		quit(failures)
		return
	var starting := deer.pos
	wildlife.update_world(starting,1.0/60)
	check(deer.state==Wildlife.ALERT,'nearby deer did not notice player')
	check(not wildlife.observe(starting).is_empty(),'deer encounter missing')
	for i in 145:
		wildlife.update_world(starting,1.0/60)
		check(field.can_stand(deer.pos),'fleeing deer entered obstacle')
		check(is_equal_approx(deer.pos.y,field.height(deer.pos)),'deer did not follow grade')
	check(deer.pos.distance_to(starting)>2.0,'deer did not flee')
	check(not wildlife.observe(starting).is_empty(),'fleeing animal left no discoverable trace')
	var burrow := hare.pos
	wildlife.update_world(burrow,.05)
	check(hare.state==Wildlife.ALERT,'hare did not freeze')
	for i in 25:
		wildlife.update_world(burrow,.05)
	check(hare.pos.distance_to(burrow)>1.0,'hare did not bolt')
	var roost := ravens[0].pos
	for i in 26:
		wildlife.update_world(roost,.04)
	for raven in ravens:
		check(raven.state==Wildlife.FLIGHT and raven.pos.y>field.height(raven.pos)+.75,'raven failed to launch with flock')
	var elsewhere := roost+Vector3(0,0,20)
	var roosted := false
	for i in 750:
		wildlife.update_world(elsewhere,.04)
		if ravens.all(func(a: Wildlife.Animal) -> bool: return a.state!=Wildlife.FLIGHT):
			roosted = true
			break
	check(roosted,'airborne flock did not return to a roost')
	var previous := deer.pos
	for i in 12:
		wildlife.update_world(Vector3(140,0,-12),.05)
	check(deer.pos==previous and not deer.model.root.visible,'distant wildlife did not sleep and hide')
	print('Wildlife checks: ',wildlife._animals.size(),' animals; ',failures,' failures')
	quit(failures)
