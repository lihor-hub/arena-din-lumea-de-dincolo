extends Node3D

const CastHouse = preload("res://atelier/cast_house/layers.gd")

const Horezu = preload('res://horezu/layout.gd')
const Journey = preload('res://journey.gd')
const RegionSpace = preload('res://regions/region_space.gd')
const Interior = preload('res://interior.gd')
const Conversation = preload('res://conversation.gd')
const Traveler = preload('res://traveler.gd')
const Folk = preload('res://folk.gd')
const Tailor = preload('res://tailor.gd')
const Solstice = preload('res://solstice.gd')
const Yard = preload('res://living/yard.gd')
const Homecoming = preload('res://regions/beyond/story/homecoming.gd')
const Landscape = preload('res://landscape.gd')
const F = preload('res://form.gd')
const Fighter = preload('res://fighter.gd')
const Personal = preload('res://atelier/portraits/encounters.gd')
const Bestiary = preload('res://enemies.gd')
const BossCombat = preload('res://duel.gd').PHYSICAL_BOSSES
const AREA := Rect2i(-170,-124,461,153)
const Legend = preload('res://legend.gd')
var legend:=Legend.new()
var hunt:=preload('res://skirmish.gd').new()
var wildlife:=preload('res://wildlife.gd').new()
var oath_art:=preload('res://oath_art.gd').new()
var manual_velocity:=Vector3.ZERO
var forest_paths:Dictionary={}
var endurance:=100.0
const HAIL := 2.45
signal footstep
signal arrival
var ground := Landscape.new()
var summer:=Solstice.new()
var living: Yard
var hero := Traveler.new()
var lens := Camera3D.new()
var villagers := {}
var marker := Node3D.new()
var bronze:MeshInstance3D
var homecoming_art:=Node3D.new()
var homecoming_rows: Array=[]
var homecoming_stops: Dictionary={}
var trail := AStarGrid2D.new()
var trail_guardian := Vector3.INF
var trail_grazing := false
var route: Array[Vector3] = []
var goal := ''
var nearby := ''
const DEFAULT_PITCH := .29
var yaw := 0.0
var face_route := false
var pitch := DEFAULT_PITCH
var zoom := 5.2
var portrait_yaw := 0.0
var portrait_pitch := .054
var portrait_zoom := 3.15
var boom_length := 5.2
var seconds := 0.0
var active := false
var running := false
var portrait := false
var sprint := 100.0
var winded := false
var show_marker := false
var guardian: Fighter
# The duel's own body and weapon for this boss, held at rest: sword, buzdugan, or bare claws and heads.
var guardian_body: Node3D
var current_boss := -1
var destination := Vector3.ZERO
var conversation:=Conversation.new()
var region: RegionSpace
var room: Interior
var room_id:=''
var objects:Dictionary
var residents:Dictionary={}
var doors:Dictionary
var outside_pose:Transform3D
var outside_view:Vector3
var indoor_trail:=AStarGrid2D.new()

func build(journey: Journey) -> void:
	add_child(ground)
	ground.build(Journey.SITES)
	preload('res://painter.gd').apply(ground)
	Landscape.Uplands.build(ground)
	ground.build_woods()
	for path in Landscape.Forest.TRAILS:
		for i in range(1,path.size()):
			var a:Vector2=path[i-1]
			var b:Vector2=path[i]
			var steps:=ceili(a.distance_to(b)*4)
			for j in steps:
				var cell:=Vector2i((a.lerp(b,float(j)/steps)*2).round())
				for offset in [Vector2i.ZERO,Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
					forest_paths[cell+offset]=true
	Landscape.HighlandArt.build(ground,Journey.SITES,ground.height)
	bronze=ground.find_child('Bronze',true,false)
	hero.terrain_height=ground.height
	doors=ground.doors()
	add_child(hero)
	hero.build(journey.data)
	add_child(lens)
	lens.fov=52
	lens.near=.08
	lens.far=265
	lens.current=true
	for id in ['toader','forge','manor','fort','ilinca','mill','spring','shrine','watch','hamlet','market','bailey','sheep','hermit','abbey','lodge','dance']:
		_add_person(id,Journey.SITES[id]+Vector3(0,0,-.7))
	_add_person('luca',Journey.SITES.forge+Vector3(-1.25,0,-.35))
	_add_person('villager',Vector3(-2.2,0,6.6))
	_add_person('ionut',Journey.SITES.mill+Vector3(0,0,-.7))
	_add_person('costea',Journey.SITES.manor+Vector3(0,0,-.7))
	_add_person('child',Vector3(2.4,0,5))
	_add_person('bells_sanziana',Journey.SITES.mill+Vector3(-1.3,0,-.45))
	_add_person('watch',Journey.SITES.ruts+Vector3(-1.3,0,-.45),'sanziana_father')
	ground.add_child(homecoming_art)
	ground.woods.add_child(legend)
	legend.build(ground)
	CastHouse.folk(legend.mihai, "mihai", "vale")
	ground.woods.add_child(oath_art)
	oath_art.build(ground)
	ground.add_child(wildlife)
	wildlife.build(ground)
	add_child(hunt)
	hunt.build(self)
	ground.add_child(summer)
	summer.build(self,Tailor.fit)
	living=Yard.new()
	ground.add_child(living)
	living.build(self,Tailor.fit)
	add_child(marker)
	for i in 4:
		var p := Vector3(sin(i*PI/2)*.225,cos(i*PI/2)*.315,0)
		var b := Vector3(sin((i+1)*PI/2)*.225,cos((i+1)*PI/2)*.315,0)
		F.taper(marker,p,b,.025,.025,'ffd67b',true)
	F.round_part(marker,Vector3.ZERO,Vector3.ONE*.138,'fff3b6',true)
	var saved := Vector3(journey.data.x,0,journey.data.z)
	hero.position = ground.surface(saved)
	set_task(journey)
	hero.position = valley_landing(saved)
	_navigate(false)
	_update_camera(1)

## Ambient work advances only in free exploration; it never runs under a scene or a talk.
func life_enabled() -> bool:
	return active and not (portrait or room or region or summer.active or conversation.actor or hunt.drawn)

func mute_life(off: bool) -> void:
	if living: living.mute(off)

func _add_person(id: String, p: Vector3, key: String = '') -> void:
	var actor := Folk.new()
	add_child(actor)
	actor.build(id)
	Tailor.fit(actor)
	actor.position=ground.surface(p)
	var slot := id if key.is_empty() else key
	villagers[slot]=actor
	CastHouse.folk(actor, Personal.outdoor_id(slot, ""), "vale")

func load_floor(journey: Journey, landing: String, frame_budget_usec := 0) -> void:
	unload_floor()
	if journey.data.bells.region=='valley':
		hero.position=ground.surface(Journey.SITES[landing])
	else:
		region=RegionSpace.new()
		add_child(region)
		await region.build(journey.data,frame_budget_usec)
		Personal.stage_traces(self, journey.data, region)
		ground.hide()
		ground.process_mode=Node.PROCESS_MODE_DISABLED
		for person in villagers.values():
			person.hide()
			person.process_mode=Node.PROCESS_MODE_DISABLED
		lens.environment=region.environment
		hero.terrain_height=region.height
		hero.position=region.point(landing)
	yaw=0
	pitch=DEFAULT_PITCH
	zoom=5.2
	boom_length=zoom
	hero.walk(Vector3.ZERO,0)
	_update_camera(1)

func unload_floor() -> void:
	if not region: return
	hero.terrain_height=ground.height
	lens.environment=null
	region.free()
	region=null
	ground.show()
	ground.process_mode=Node.PROCESS_MODE_INHERIT
	for person in villagers.values():
		person.show()
		person.process_mode=Node.PROCESS_MODE_INHERIT

func _set_goal(site: String, visible_goal: bool) -> void:
	goal=site
	show_marker=visible_goal and not site.is_empty()
	marker.visible=show_marker and not portrait
	route.clear()
	face_route=false
	manual_velocity=Vector3.ZERO
	_position_marker()
	_navigate(false)

func set_task(journey: Journey, bell_task: Dictionary = {}) -> void:
	if region:
		Personal.stage_traces(self, journey.data, region)
		_set_goal(bell_task.get('at',''),not bell_task.is_empty())
		return
	var q: int = journey.data.q
	manual_velocity=Vector3.ZERO
	endurance=100.0+minf(4,floorf(Journey.experience(journey.data)/50.0))*5.0
	legend.restore(journey)
	oath_art.restore(journey.data)
	var dancer_at:String='lake' if journey.data.forest in [5,9] or journey.data.oath==9 else 'dance'
	villagers.dance.position=ground.surface(Journey.SITES[dancer_at]+Vector3(0,0,-.82))
	goal=journey.goal()
	var main_site:String=journey.task().get('at','square')
	summer.restore(self,journey)
	bronze.visible=journey.data.mountain<=2 or (journey.data.bronze==1 and journey.data.mountain>=7)
	var grazing:bool=journey.data.bronze!=0 or journey.data.mountain<Journey.Mountain.STEPS.size()
	ground.flock.visible=grazing
	ground.mill_running=journey.celebrating() or q>1 or (q==1 and journey.data.arc>=2)
	show_marker=not journey.tracked().is_empty()
	marker.visible=show_marker and not portrait
	var speaker:String=journey.task().get('speaker','')
	villagers.ionut.visible=speaker.begins_with('Ionuț')
	villagers.mill.visible=not villagers.ionut.visible
	villagers.costea.visible=speaker=='Vătaful Costea'
	if villagers.costea.visible: villagers.costea.position=Journey.SITES[main_site]+Vector3(0,0,-.7)
	CastHouse.folk(villagers.villager, Personal.outdoor_id("villager", speaker), "vale")
	var groom:=speaker=='Grăjdarul conacului'
	villagers.manor.visible=not groom and not (villagers.costea.visible and main_site=='manor')
	villagers.villager.position=Journey.SITES.manor+Vector3(0,0,-.7) if groom else Vector3(-2.2,0,6.6)
	villagers.luca.visible=q>=2
	villagers.luca.position = Journey.SITES.bridge+Vector3(-.9,0,-.4) if q==2 else Journey.SITES.forge+Vector3(-1.25,0,-.35)
	villagers.ilinca.position=Journey.SITES.ilinca+Vector3(0,0,-.7)
	if q in [12,13,14,15,16,17]: villagers.ilinca.position=Journey.SITES[main_site]+Vector3(-1.46,0,.1)
	if q>=18:
		villagers.ilinca.position=Journey.SITES.square+Vector3(-1.1,0,-.6)
		villagers.luca.position=Journey.SITES.square+Vector3(1.1,0,-.6)
	var bells: Dictionary = journey.data.bells
	var reunited: bool = bells.events.has('beyond.vigil')
	villagers.child.visible=not bells.active or reunited
	if reunited: villagers.child.position=ground.surface(Journey.SITES.square+Vector3(.85,0,-1.05))
	if bells.active:
		villagers.luca.visible=not bells.events.has('valley.slate') or (reunited and not Journey.Bells.Home.luca_taken(journey.data))
		villagers.luca.position=Journey.SITES.forge+Vector3(-1.25,0,-.35)
		villagers.ilinca.visible=not bells.events.has('valley.slate') or bells.events.has('court.watch')
		if bells.events.has('valley.lucahome') and not bells.events.has('valley.oath'):
			villagers.ilinca.position=ground.surface(Journey.SITES.toader+Vector3(1.38,0,-.96))
	else:
		villagers.ilinca.show()
	var forge_meeting: bool = bells.events.has('valley.reunion') and not bells.events.has('valley.lucahome')
	if forge_meeting:
		villagers.child.position=ground.surface(Journey.SITES.forge+Vector3(1.40,0,-.55))
	if bells.events.has('valley.reunion') and bells.events.get('beyond.vigil')==0:
		villagers.costea.show()
		villagers.costea.position=ground.surface(Journey.SITES.forge+Vector3(-1.85,0,.70) if forge_meeting else Journey.SITES.square+Vector3(-1.9,0,.9))
	_restore_homecoming(journey.data)
	Personal.stage_traces(self, journey.data, ground)
	living.restore(summer.phase,bells)
	ground.celebrate(q>=19 and not bells.active)
	var boss:int=journey.task().get('boss',-1)
	if current_boss!=boss:
		if guardian:
			guardian.free()
			guardian=null
			guardian_body=null
		current_boss=boss
		if boss>=0:
			guardian=Fighter.new()
			add_child(guardian)
			guardian.position=Journey.SITES[main_site]+Vector3(.32,0,-.83)
			guardian.rotation.y=PI/2
			guardian.build(true)
			guardian.attacks_enabled=false
			Bestiary.dress(guardian,boss,null,not BossCombat.has(boss))
			guardian_body=null
			if BossCombat.has(boss):
				guardian_body=BossCombat[boss].new()
				guardian.add_child(guardian_body)
				guardian_body.setup(guardian,null)
				guardian.pose(0.0)
				guardian_body.contact(0.0)
	if bell_task.is_empty():
		_set_goal(goal,show_marker)
	else:
		_set_goal(bell_task.get('at',''),true)

func _restore_homecoming(data: Dictionary) -> void:
	var after: bool=data.bells.events.has('valley.after')
	var ending := Homecoming.ending(data) if after else ''
	homecoming_stops.clear()
	if not ending.is_empty():
		for stop in Homecoming.stops(data): homecoming_stops[stop.at]=stop
	var life := Homecoming.F.life(data.bells.events) if not ending.is_empty() else ''
	villagers.bells_sanziana.visible=life=='sanziana'
	villagers.sanziana_father.visible=life=='sanziana'
	if not ending.is_empty():
		villagers.ilinca.position=ground.surface(Journey.SITES.grave+Vector3(-1.15,0,-.55))
		if ending not in ['table','sanziana']:
			villagers.child.position=ground.surface(Journey.SITES.mill+Vector3(1.50,0,.45))
		if life=='sanziana' and ending!='sanziana':
			villagers.bells_sanziana.position=ground.surface(Journey.SITES.ruts+Vector3(1.3,0,-.45))
		if villagers.costea.visible:
			villagers.costea.position=ground.surface(Journey.SITES.bridge+Vector3(1.25,0,.48))
	villagers.mill.set_meta('winter_cart',Journey.Bells.available(data,'valley.winter'))
	_stage_safta()
	var rows := Homecoming.props(data) if not ending.is_empty() else []
	if after: rows.append_array(Journey.Bells.Winter.props(data.bells.events,Journey.SITES))
	if rows==homecoming_rows: return
	homecoming_rows=rows
	for prop in homecoming_art.get_children(): prop.free()
	for row in rows:
		F.box(homecoming_art,ground.surface(row[0])+Vector3.UP*row[0].y,row[1],row[2])

func entrance() -> String:
	if room or region: return ''
	if doors.has(nearby): return nearby
	for id in doors:
		if hero.position.distance_to(doors[id])<2.1: return id
	return ''

func enter(id:String) -> void:
	hero.terrain_height=Callable()
	outside_pose=hero.transform
	outside_view=Vector3(yaw,pitch,zoom)
	room_id=id
	room=Interior.new()
	add_child(room)
	room.build(id)
	objects=room.points()
	match id:
		'toader':
			_host('Judele Toader','toader',Vector3(1.95,0,-3.6))
			_host('Grigore, grămăticul','scribe',Vector3(-1.6,0,-4.31))
		'forge': _host('Fierarul Manea','forge',Vector3(-.64,0,-2.16))
		'manor':
			_host('Boierul Radu','manor',Vector3(1.45,0,-3.25))
			_host('Logofătul conacului','steward',Vector3(-2.2,0,-1.62))
	ground.hide()
	for person in villagers.values(): person.hide()
	if guardian: guardian.hide()
	marker.hide()
	route.clear()
	face_route=false
	hero.position=Vector3(0,0,3)
	hero.rotation.y=PI/2
	yaw=0
	pitch=.28
	zoom=3.65
	indoor_trail.region=Rect2i(-20,-24,41,44)
	indoor_trail.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	indoor_trail.update()
	for x in range(-20,21):
		for z in range(-24,20):
			indoor_trail.set_point_solid(Vector2i(x,z),not room.can_stand(Vector3(x*.25,0,z*.25)))
	_navigate(false)
	_update_camera(1)

func _host(speaker:String,id:String,p:Vector3) -> void:
	var person:=Folk.new()
	room.add_child(person)
	person.build(id)
	Tailor.fit(person)
	person.position=p
	CastHouse.folk(person, Personal.speaker_id(speaker), "interior")
	residents[speaker]=person
	room.solids.append(AABB(p-Vector3(.32,0,.32),Vector3(.64,1.9,.64)))

func leave(journey:Journey) -> void:
	residents.clear()
	room.free()
	room=null
	room_id=''
	ground.show()
	for person in villagers.values(): person.show()
	if guardian: guardian.show()
	hero.terrain_height=ground.height
	hero.transform=outside_pose
	yaw=outside_view.x
	pitch=outside_view.y
	zoom=outside_view.z
	set_task(journey)
	_update_camera(1)

func set_portrait(on: bool) -> void:
	portrait=on
	marker.visible=show_marker and not on
	if on:
		portrait_yaw=0
		portrait_pitch=.054
		portrait_zoom=3.15
		hero.position=Journey.START
		hero.rotation.y=-1.05
	else:
		hero.rotation.y=PI/2
	_update_camera(1)

func orbit(delta: Vector2) -> void:
	face_route=false
	hunt.focused=false
	if portrait:
		portrait_yaw=wrapf(portrait_yaw-delta.x,-PI,PI)
		portrait_pitch=clampf(portrait_pitch+delta.y,-.2,.72)
	else:
		yaw=wrapf(yaw-delta.x,-PI,PI)
		pitch=clampf(pitch+delta.y,-.105,.98)

func dolly(amount:float) -> void:
	if portrait: portrait_zoom=clampf(portrait_zoom+amount*.5,1.45,3.83)
	else: zoom=clampf(zoom+amount,2.7,9)

func face_quarry() -> void:
	var foe:=hunt.target()
	if not foe:
		recenter()
		return
	var away:=hero.global_position-foe.global_position
	var center:=atan2(away.x,away.z)
	pitch=.28
	zoom=4.8
	var best:=-INF
	# Frame both fighters from an unobstructed shoulder, then leave mouse-look free.
	for offset in [.22,-.22,0.0,.42,-.42]:
		var angle:float=center+offset
		var arm:=Vector3(sin(angle),tan(pitch),cos(angle))
		var score:=-absf(absf(offset)-.22)*3.0
		for i in range(1,20):
			var point:=hero.position+Vector3.UP*1.18+arm*i*.25
			if ground.height(point)+.28>point.y: break
			if not ground.clear_view(point) and (i>10 or Landscape.WoodArt.blocked(point)): break
			score+=.25
		if score>best:
			best=score
			yaw=angle
	hunt.focused=true
	_update_camera(1)

func recenter() -> void:
	face_route=false
	if portrait:
		portrait_yaw=0
		portrait_pitch=.054
		portrait_zoom=3.15
	else:
		yaw=hero.rotation.y-PI/2
		pitch=DEFAULT_PITCH
		zoom=5.2

func _position_marker() -> void:
	if goal.is_empty(): return
	var target:=region.point(goal) if region else ground.surface(Journey.SITES[goal])
	marker.position=target+Vector3(0,2.77+.09*sin(seconds*3),0)
	marker.rotation.y=yaw+.28*sin(seconds*2)

func _process(dt: float) -> void:
	seconds+=dt
	living.step(dt,hero.position,lens.position,life_enabled())
	if summer.active: return
	if region:
		if portrait: hero.walk(Vector3.ZERO,dt)
		if conversation.actor: conversation.update(lens,dt)
		elif active or portrait: _update_camera(dt)
		_position_marker()
		return
	summer.forest_light(hero.position.x)
	ground.woods.visible=hero.position.x> -32
	if not room and active:
		legend.follow(hero.position,dt)
		wildlife.update_world(hero.position,dt)
	if not active: manual_velocity=Vector3.ZERO
	if portrait:
		hero.walk(Vector3.ZERO,dt)
		_update_camera(dt)
		return
	if conversation.actor:
		conversation.update(lens,dt)
		return
	if room:
		if active: _update_camera(dt)
		return
	_position_marker()
	if guardian:
		var offset := hero.position-guardian.position
		guardian.rotation.y=lerp_angle(guardian.rotation.y,atan2(offset.z,-offset.x),minf(1,dt*4))
		guardian.guard_lift=move_toward(guardian.guard_lift,1 if offset.length()<4 else 0,dt*2)
		guardian.pose(dt)
		if guardian_body: guardian_body.contact(0.0)
	if not active: return
	if hunt.drawn and hunt.focused:
		var foe:=hunt.target()
		if foe:
			var away:=hero.global_position-foe.global_position
			yaw=lerp_angle(yaw,atan2(away.x,away.z)+.32,1-exp(-5*dt))
		else: hunt.focused=false
	if face_route:
		var delta:=hero.position-destination
		delta.y=0
		if absf(destination.x)>Landscape.MAX_X or hero.position.x>Landscape.MAX_X:
			# Look down the next bend; at a site frame the landmark behind its marker.
			if route.size()>10:
				delta=hero.position-route[9]
				delta.y=0
			else: delta.z+=2.6
		if delta.length_squared()>2:
			yaw=lerp_angle(yaw,atan2(delta.x,delta.z),1-exp(-4*dt))
		face_route=not route.is_empty()
	_update_camera(dt)

func _update_camera(dt: float) -> void:
	var p := hero.position
	if portrait:
		hero.body.show()
		var focus := p+Vector3.UP*lerpf(1.09,1.55,clampf((3.15-portrait_zoom)/1.7,0,1))
		var arm := Vector3(.10,sin(portrait_pitch),cos(portrait_pitch)).rotated(Vector3.UP,portrait_yaw)
		lens.position=focus+arm*portrait_zoom
		lens.look_at(focus+Vector3.LEFT.rotated(Vector3.UP,portrait_yaw)*portrait_zoom*.355)
		return
	var boom := Vector3(sin(yaw),0,cos(yaw))
	var distance := zoom*cos(pitch)
	var parish := not room and not region and p.x>=-Landscape.MAX_X and Horezu.LIMIT.grow(zoom).has_point(Vector2(p.x,p.z))
	# Around the parish, keep the retracted lens on the checked sightline, not in the roof above it.
	for i in range(1,ceili(distance*4)+1):
		var sample:=p+boom*(i*.25)
		if region:
			sample.y+=1.21+i*.25*tan(pitch)
			if not region.clear_view(sample):
				distance=maxf(.06,i*.25-.38)
				break
			continue
		if room: sample.y=clampf(1.21+i*.25*tan(pitch),.65,room.height-.48)
		elif absf(sample.x)>Landscape.MAX_X:
			sample.y+=1.18+i*.25*tan(pitch)
			if ground.height(sample)+.28>sample.y or (sample.x<0 and Landscape.Uplands.obscures(sample)):
				distance=maxf(.06,i*.25-.48)
				break
		else: sample.y+=(1.21 if parish else 1.18)+i*.25*tan(pitch)
		# Near foliage is cut away by the shaders; don't crush the camera against the hero.
		if sample.x>Landscape.MAX_X and i<=10 and not Landscape.WoodArt.blocked(sample): continue
		if not (room.clear_view(sample) if room else ground.clear_view(sample)):
			distance=maxf(.06,i*.25-.48)
			break
	boom_length=minf(distance,lerpf(boom_length,distance,minf(dt*5,1)))
	var tight := 1.0-smoothstep(.1,2.65,boom_length)
	var height := lerpf(1.21+zoom*sin(pitch),maxf(3.9,1.21+zoom*sin(pitch)),tight)
	# Keep the forest lens on the tested ray instead of lifting it into another crown.
	if not room and not region and p.x>Landscape.MAX_X:
		height=maxf(1.21+boom_length*tan(pitch)+tight*1.35,ground.height(p+boom*boom_length)-p.y+.32)
	if room: height=clampf(height,.65,room.height-.48)
	if region: height=1.21+boom_length*tan(pitch)
	if parish: height=1.21+boom_length*tan(pitch)
	lens.position=p+boom*boom_length+Vector3.UP*height
	lens.look_at(p+Vector3.UP*1.18-boom*lerpf(.72,.12,tight))
	# Hide the body in close view across renderers. Regional walls keep the
	# lens at shoulder height, where the mantle fills the frame sooner.
	var body_clearance := 1.65 if region else .72
	hero.body.visible=boom_length>=body_clearance or height>=2.25

func _physics_process(dt: float) -> void:
	if not active or portrait: return
	if hunt.drawn:
		hunt.tick(dt)
		return
	var dx := int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	var dz := int(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-int(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	var input := Vector2(dx,dz).limit_length()
	if input==Vector2.ZERO: input=Input.get_vector('ui_left','ui_right','ui_up','ui_down')
	var direction := Vector3(input.x,0,input.y).rotated(Vector3.UP,yaw)
	var manual:=direction!=Vector3.ZERO
	if direction!=Vector3.ZERO:
		face_route=false
		route.clear()
	elif not route.is_empty():
		var planar:=hero.position*Vector3(1,0,1)
		while not route.is_empty() and planar.distance_to(route.front())<.12: route.pop_front()
		if not route.is_empty(): direction=planar.direction_to(route.front())
	running=not room and Input.is_key_pressed(KEY_SHIFT) and not winded and direction!=Vector3.ZERO
	sprint=clampf(sprint+(-24 if running else 16)*dt,0,endurance)
	if sprint<=0: winded=true
	if sprint>=28: winded=false
	var before := hero.position
	var pace:=2.55 if room else (6.55 if running else 3.85)
	if not running and Input.is_key_pressed(KEY_CTRL): pace=1.65
	var change:=direction*dt*pace
	if manual or (route.is_empty() and not manual_velocity.is_zero_approx()):
		manual_velocity=manual_velocity.move_toward(direction*pace,dt*(30.0 if manual else 48.0))
		change=manual_velocity*dt
	else: manual_velocity=Vector3.ZERO
	for axis in [Vector3.AXIS_X,Vector3.AXIS_Z]:
		if not change[axis]: continue
		var next := hero.position
		next[axis]+=change[axis]
		if can_walk(next): hero.position=next
	if region: hero.position.y=region.height(hero.position)
	elif not room: hero.position.y=ground.height(hero.position)
	if hero.walk(hero.position-before,dt): footstep.emit()
	if before==hero.position and direction!=Vector3.ZERO: route.clear()
	_navigate(true)

func valley_landing(saved: Vector3) -> Vector3:
	var p := ground.surface(saved)
	if can_walk(p): return p
	# Old saves can land inside new scenery in the parish or by the abbey.
	var point := Vector2(p.x,p.z)
	if not Horezu.LIMIT.has_point(point) and not Landscape.HighlandArt.covers_abbey_addition(point):
		return Journey.START
	var center := Vector2i((point*2).round())
	var best := Journey.START
	var nearest := INF
	for x in range(-8,9):
		for z in range(-8,9):
			var cell := Vector2(center+Vector2i(x,z))*.5
			var distance := point.distance_squared_to(cell)
			if distance>=nearest or distance>16: continue
			var candidate := ground.surface(Vector3(cell.x,0,cell.y))
			if can_walk(candidate):
				nearest=distance
				best=candidate
	return best

func can_walk(p: Vector3) -> bool:
	if region: return region.can_stand(p)
	if room: return room.can_stand(p)
	if not ground.can_stand(p): return false
	p.y=ground.height(p)
	if guardian and guardian.position.distance_squared_to(p)<.56: return false
	if living and living.blocks(p): return false
	for actor in villagers.values():
		if actor.visible and p.distance_squared_to(actor.position)<.44: return false
	return true

func _stage_safta() -> void:
	# The mill visit remains available while Safta has work waiting at the cart.
	var at_cart: bool=villagers.mill.get_meta('winter_cart',false) and hero.position.distance_squared_to(Journey.SITES.cart)<64.0
	var point:=Journey.SITES.cart+Vector3(1.05,0,-.55) if at_cart else Journey.SITES.mill+Vector3(0,0,-.7)
	villagers.mill.position=ground.surface(point)

func _navigate(allow_arrival: bool) -> void:
	var last := nearby
	nearby=''
	var nearest := HAIL
	if region:
		nearby=region.nearest(hero.position)
		for person in region.people.values():
			var offset: Vector3 = hero.position-person.position
			var close := offset.length()<3.35
			if close: person.rotation.y=atan2(offset.x,offset.z)
			if close!=person.near: person.react(close)
		if not goal.is_empty() and nearby!=last and nearby==goal and allow_arrival: arrival.emit()
		return
	if room:
		for person in residents.values():
			var offset:Vector3=hero.position-person.position
			var close:=offset.length()<3.35
			if close: person.rotation.y=atan2(offset.x,offset.z)
			if close!=person.near: person.react(close)
		nearest=1.48
		for id in objects:
			var distance:=hero.position.distance_to(objects[id])
			if distance<nearest:
				nearest=distance
				nearby=id
		return
	if villagers.mill.get_meta('winter_cart',false): _stage_safta()
	for id in Journey.SITES:
		var d := hero.position.distance_to(ground.surface(Journey.SITES[id]))
		if d<nearest:
			nearest=d
			nearby=id
	for id in villagers:
		var actor = villagers[id]
		if not actor.visible: continue
		var close := hero.position.distance_to(actor.position)<3.15
		if actor.get_meta('close',false)!=close:
			actor.set_meta('close',close)
			actor.react(close)
		if close: actor.rotation.y=atan2(hero.position.x-actor.position.x,hero.position.z-actor.position.z)
	if nearby!=last and nearby==goal and allow_arrival and Journey.SITES.has(goal):
		if destination==Journey.SITES[goal]: route.clear()
		arrival.emit()

func plot(end: Vector3, follow:=false) -> bool:
	if region:
		route=region.path(hero.position,end)
		destination=end
		face_route=false
		return not route.is_empty()
	if room:
		if not room.can_stand(end): return false
		var origin:=Vector2i(roundi(hero.position.x*4),roundi(hero.position.z*4))
		var target:=Vector2i(roundi(end.x*4),roundi(end.z*4))
		var path:=indoor_trail.get_id_path(_floor_cell(origin,hero.position),_floor_cell(target,end))
		if path.is_empty(): return false
		route.clear()
		for cell in path: route.append(Vector3(cell.x*.25,0,cell.y*.25))
		return true
	if not ground.can_stand(end): return false
	face_route=follow
	var rebuild:=trail.region!=AREA
	if rebuild:
		trail.region=AREA
		trail.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		trail.update()
		for x in range(AREA.position.x,AREA.end.x):
			for z in range(AREA.position.y,AREA.end.y):
				var cell:=Vector2i(x,z)
				var p:=Vector3(x*.5,0,z*.5)
				if not ground.can_stand(p) or _clips_tree(p): trail.set_point_solid(cell)
				if x< -66 and not Landscape.Uplands.path_cells.has(cell): trail.set_point_weight_scale(cell,2.4)
				elif x>66 and not forest_paths.has(cell): trail.set_point_weight_scale(cell,1.9)
		_weight_parish_roads()
		trail_grazing=ground.flock.visible
	if trail_grazing!=ground.flock.visible:
		for sheep in Landscape.Flock.ANIMALS: _refresh_trail(ground.flock.position+sheep[0])
		trail_grazing=ground.flock.visible
	var boss_at := guardian.position if guardian else Vector3.INF
	if boss_at!=trail_guardian:
		if trail_guardian.is_finite(): _refresh_trail(trail_guardian)
		if boss_at.is_finite(): _refresh_trail(boss_at)
		trail_guardian=boss_at
	# Refresh only the patches around actors whose position or visibility changed.
	for actor in villagers.values():
		if rebuild or actor.get_meta('cell',Vector3.INF)!=actor.position or actor.get_meta('shown',false)!=actor.visible:
			var previous: Vector3=actor.get_meta('cell',actor.position)
			if previous!=actor.position: _refresh_trail(previous)
			_refresh_trail(actor.position)
			actor.set_meta('cell',actor.position)
			actor.set_meta('shown',actor.visible)
	var a := Vector2i(roundi(hero.position.x*2),roundi(hero.position.z*2))
	var b := Vector2i(roundi(end.x*2),roundi(end.z*2))
	if not AREA.has_point(a) or not AREA.has_point(b): return false
	route.clear()
	destination=end
	var start:=_outside_cell(a,hero.position)
	var finish:=_outside_cell(b,end)
	if trail.is_point_solid(start) or trail.is_point_solid(finish): return false
	for cell in trail.get_id_path(start,finish): route.append(Vector3(cell.x*.5,0,cell.y*.5))
	return not route.is_empty()

func _refresh_trail(p: Vector3) -> void:
	var center := Vector2i(roundi(p.x*2),roundi(p.z*2))
	for x in range(center.x-2,center.x+3):
		for z in range(center.y-2,center.y+3):
			var cell := Vector2i(x,z)
			if AREA.has_point(cell):
				var point := Vector3(x*.5,0,z*.5)
				trail.set_point_solid(cell,not can_walk(point) or _clips_tree(point))

func _weight_parish_roads() -> void:
	var limit := Rect2i(Vector2i(Horezu.LIMIT.position*2),Vector2i((Horezu.LIMIT.size*2).ceil()))
	for x in range(limit.position.x,limit.end.x):
		for z in range(limit.position.y,limit.end.y):
			trail.set_point_weight_scale(Vector2i(x,z),1.85)
	for points: Array in [Horezu.ROAD,Horezu.COURT,Horezu.GRAVES,Journey.SHRINE_APPROACH,Journey.SHRINE_TRAIL]:
		for i in range(1,points.size()):
			var a: Vector2=points[i-1]
			var b: Vector2=points[i]
			var lo := Vector2i(((a.min(b)-Vector2.ONE)*2).floor())
			var hi := Vector2i(((a.max(b)+Vector2.ONE)*2).ceil())
			for x in range(lo.x,hi.x+1):
				for z in range(lo.y,hi.y+1):
					var cell := Vector2i(x,z)
					var p := Vector2(cell)*.5
					if limit.has_point(cell) and p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,a,b))<=.81:
						trail.set_point_weight_scale(cell,1.0)

# A curved trunk can clip the middle of a half-metre edge even with both endpoints clear.
func _clips_tree(p:Vector3) -> bool:
	if p.x<=33: return false
	return Landscape.Forest.blocked(p+Vector3.RIGHT*.25) or Landscape.Forest.blocked(p+Vector3.BACK*.25)

func _outside_cell(cell:Vector2i,p:Vector3) -> Vector2i:
	if not trail.is_point_solid(cell): return cell
	var best:=cell
	var distance:=1.0
	for y in range(cell.y-1,cell.y+2):
		for x in range(cell.x-1,cell.x+2):
			var option:=Vector2i(x,y)
			if not AREA.has_point(option) or trail.is_point_solid(option): continue
			var gap:=Vector2(p.x-x*.5,p.z-y*.5).length()
			if gap<distance:
				best=option
				distance=gap
	return best

func _floor_cell(cell:Vector2i,p:Vector3) -> Vector2i:
	if not indoor_trail.is_point_solid(cell): return cell
	var best:=cell
	var distance:=.45
	for y in range(cell.y-1,cell.y+2):
		for x in range(cell.x-1,cell.x+2):
			var option:=Vector2i(x,y)
			if not indoor_trail.is_in_boundsv(option) or indoor_trail.is_point_solid(option): continue
			var gap:=p.distance_to(Vector3(x*.25,0,y*.25))
			if gap<distance:
				best=option
				distance=gap
	return best

func click(screen: Vector2) -> void:
	if region:
		if marker.visible and not lens.is_position_behind(marker.position) and lens.unproject_position(marker.position).distance_to(screen)<32:
			plot(region.point(goal))
			return
		var point=Plane(Vector3.UP,0).intersects_ray(lens.project_ray_origin(screen),lens.project_ray_normal(screen))
		if point!=null: plot(point)
		return
	if room:
		var floor_hit=Plane(Vector3.UP,0).intersects_ray(lens.project_ray_origin(screen),lens.project_ray_normal(screen))
		if floor_hit!=null: plot(floor_hit)
		return
	if marker.visible and not lens.is_position_behind(marker.position) and lens.unproject_position(marker.position).distance_to(screen)<32 and _parish_pin_visible(marker.position):
		plot(Journey.SITES[goal])
		return
	var nearest: String=''
	var radius:=43.0
	for id in Journey.SITES:
		var site: Vector3=Journey.SITES[id]
		# The two new stops are ground targets, not floating world markers.
		if site==Horezu.POTTERY or site==Horezu.WELL: continue
		var point: Vector3 = ground.surface(site)+Vector3.UP
		if lens.is_position_behind(point): continue
		var distance:=lens.unproject_position(point).distance_to(screen)
		if distance<radius and _parish_pin_visible(point):
			radius=distance
			nearest=id
	if not nearest.is_empty():
		plot(Journey.SITES[nearest])
		return
	# Find the first terrain crossing, not the valley plane behind the slope.
	var origin:=lens.project_ray_origin(screen)
	var ray:=lens.project_ray_normal(screen)
	for i in range(1,961):
		var p:=origin+ray*(i*.25)
		if Horezu.LIMIT.has_point(Vector2(p.x,p.z)) and not ground.clear_view(p): return
		if p.y>ground.height(p): continue
		var low:=p-ray*.25
		for j in 7:
			var mid:=(low+p)*.5
			if mid.y>ground.height(mid): low=mid
			else: p=mid
		p.y=0
		plot(p)
		return

func _parish_pin_visible(target: Vector3) -> bool:
	if not Horezu.LIMIT.has_point(Vector2(target.x,target.z)): return true
	var origin := lens.global_position
	var samples := ceili(origin.distance_to(target)*4)
	for i in range(1,samples+1):
		if not ground.clear_view(origin.lerp(target,float(i)/samples)): return false
	return true
