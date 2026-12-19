extends RefCounted

# Take a close shot from the player's side. Never rotate the exploration camera or move either actor.
const NAMES := {'Mărioara':'child','Sanda':'hamlet','Costea':'costea','Bătrânul clopotar':'villager','Fierarul Manea':'forge','Ilinca':'ilinca','Judele Toader':'toader','Boierul Radu':'manor','Voievodul Mircea':'fort',
	'Morărița Safta':'mill','Vraciul Neagu':'spring','Păstorița Ana':'shrine','Străjerul Dinu':'watch',
	'Vătaful Costea':'costea','Grăjdarul conacului':'villager',
	'Manea':'forge','Toader':'toader','Dinu':'sanziana_father','Sânziana':'bells_sanziana','Vânătorul Petru':'lodge'}
var actor: Node3D
var original_yaw := 0.0
var start := Vector3.ZERO
var focus := Vector3.ZERO
var elapsed := 0.0

func begin(world, speaker:String, site:String, named_only := false) -> void:
	if speaker.is_empty() or (not world.region and speaker in ['Fârtatul','Nefârtatul']): return
	var key: String=NAMES.get(speaker,'' if named_only else site)
	if speaker=='Ileana Ielelor': key='dance'
	if speaker.begins_with('Luca'): key='luca'
	if speaker.begins_with('Ionuț'): key='ionut'
	var candidate:Node3D=world.residents.get(speaker) if world.room else world.villagers.get(key)
	if world.region: candidate=world.region.people.get(speaker)
	if not candidate or not candidate.visible: return
	if not world.room and candidate.position.distance_to(world.hero.position)>5: return
	var toward:Vector3=world.hero.position-candidate.position
	toward.y=0
	toward=toward.normalized()
	# Check the complete sight line, including short stretches beside a wall.
	for angle in [.45,-.45,.85,-.85,0.0,1.3,-1.3]:
		var direction:=toward.rotated(Vector3.UP,angle)
		var clear:=true
		for i in range(1,10):
			var point:=candidate.position+direction*(i*.22)
			if world.region:
				if i>2 and not world.region.clear_view(point+Vector3.UP*1.53):
					clear=false
					break
				continue
			if world.room:
				if i>2 and not world.room.clear_view(point+Vector3.UP*1.53):
					clear=false
					break
				continue
			if not world.ground.clear_view(point):
				clear=false
				break
			for other in world.villagers.values():
				if other!=candidate and other.visible and other.position.distance_squared_to(point)<.28:
					clear=false
					break
		if not clear: continue
		actor=candidate
		original_yaw=actor.rotation.y
		actor.rotation.y=atan2(direction.x,direction.z)-angle*.32
		var eyes:float=actor.head.global_position.y-actor.global_position.y+.12
		var distance:=1.52 if actor.look.hat=='caciula' else 1.26
		start=actor.position+direction*distance+Vector3.UP*(eyes+.015)
		focus=actor.position+Vector3.UP*(eyes-distance*.196)+direction.cross(Vector3.UP)*.09
		world.marker.hide()
		# Normally the hero's shoulder frames the shot. Cut it if it would block the speaker.
		var occluder:=Geometry3D.get_closest_point_to_segment(world.hero.position,actor.position,actor.position+direction*2.15)
		world.hero.body.show()
		world.hero.visible=occluder.distance_to(world.hero.position)>.84
		elapsed=0
		update(world.lens,0)
		return

func update(lens:Camera3D, dt:float) -> void:
	elapsed+=dt
	lens.position=start.lerp(focus,.075*(1-exp(-elapsed*.86)))
	lens.look_at(focus)

func finish(world) -> void:
	if not actor: return
	actor.speak(false)
	actor.rotation.y=original_yaw
	actor=null
	world.hero.show()
	world.marker.visible=world.show_marker and not world.room
	world._update_camera(1)
