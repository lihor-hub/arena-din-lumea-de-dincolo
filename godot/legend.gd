extends Node3D

const Journey=preload('res://journey.gd')
const Folk=preload('res://folk.gd')
const Tailor=preload('res://tailor.gd')
const Form=preload('res://form.gd')

class Mihai extends Folk:
	var walking := false
	var swing := 0.0

	func _head(kid: bool, _sculpt_role := '') -> void:
		super(kid,'mihai')

	func _joints(hello: float) -> void:
		super(hello)
		if not walking: return
		# Follow supplies the stride phase before Folk processes this child.
		# Apply it after the idle knee solve, then plant the swinging shoes.
		body.position.y = 0.0
		for i in 2:
			var step := swing*(1.0-2*i)
			legs[i].rotation.x += step
			knees[i].rotation.x += maxf(0.0,-step)*.52
			ankles[i].basis = knees[i].global_basis.inverse()*global_basis.scaled_local(body.scale*legs[i].scale)
		_plant(false)

var mihai:=Mihai.new()
var hearths:=Node3D.new()
var spring:=Node3D.new()
var trail:Array[Vector3]=[]
var escort:=false
var stride:=0.0
var lodge:Vector3
var shore:Vector3

func build(ground) -> void:
	lodge=ground.surface(Journey.SITES.lodge+Vector3(-1.3,0,-.8))
	shore=ground.surface(Journey.SITES.lake+Vector3(-1.6,0,-.46))
	add_child(mihai)
	mihai.build('child')
	Tailor.fit(mihai,Tailor.MIHAI)
	mihai.scale*=1.08
	add_child(hearths)
	hearths.position=ground.surface(Journey.SITES.ruin)
	var puff:=SphereMesh.new()
	puff.radial_segments=7
	puff.rings=3
	var ash:=StandardMaterial3D.new()
	ash.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	ash.albedo_color=Color(.73,.71,.79,.19)
	puff.material=ash
	for x in [-3.1,3.2]:
		var smoke:=CPUParticles3D.new()
		hearths.add_child(smoke)
		smoke.position=Vector3(x,2.1,-5.3)
		smoke.mesh=puff
		smoke.amount=18
		smoke.lifetime=5.0
		smoke.preprocess=4.0
		smoke.gravity=Vector3(.32,.44,.02)
		smoke.direction=Vector3.UP
		smoke.initial_velocity_min=.35
		smoke.initial_velocity_max=.7
		smoke.scale_amount_min=.5
		smoke.scale_amount_max=1.1
		var light:=OmniLight3D.new()
		hearths.add_child(light)
		light.position=Vector3(x,1.3,-3.3)
		light.light_color=Color('ff8d38')
		light.omni_range=4
		light.light_energy=2.1
	add_child(spring)
	spring.position=ground.surface(Journey.SITES.well)
	for i in 12:
		Form.round_part(spring,Vector3.ZERO,Vector3.ONE*.083,'8df5e0',true)

func restore(journey:Journey) -> void:
	var d:=journey.data
	hearths.visible=d.answers.size()==2 and d.answers[1]==1
	spring.visible=d.answers.size()==2 and d.answers[1]==0
	mihai.visible=d.forest>=5
	escort=d.forest==10
	mihai.walking=false
	if not escort:
		trail.clear()
		mihai.position=lodge if d.forest>10 else shore
		mihai.rotation=Vector3(0,0,-1.47) if d.forest<10 else Vector3.ZERO
		if d.forest<10: mihai.position.y+=.21
	else:
		mihai.rotation.z=0

func follow(hero:Vector3,dt:float) -> void:
	if spring.visible:
		for i in spring.get_child_count():
			var t:=mihai.clock*1.6+i*2.4
			spring.get_child(i).position=Vector3(1.33*sin(t),1.6+.6*sin(i+t*2),-4.3+1.33*cos(t))
	mihai.walking=false
	if not escort: return
	# Retrace the hero's footsteps rather than taking shortcuts through trees or the lake.
	if trail.is_empty() or hero.distance_to(trail.back())>3:
		trail.assign([hero])
		if mihai.position.distance_to(hero)>5: mihai.position=hero
	if hero.distance_to(trail.back())>.19: trail.append(hero)
	if trail.size()<7: return
	var before:=mihai.position
	mihai.position=before.move_toward(trail[0],dt*minf(8,3.9+.35*(trail.size()-7)))
	var step:=mihai.position-before
	if step.length_squared()>.000001:
		mihai.rotation.y=lerp_angle(mihai.rotation.y,atan2(step.x,step.z),minf(1,dt*11))
		stride+=step.length()*5.4
		mihai.walking=true
		mihai.swing=sin(stride)*.52
	if mihai.position.distance_to(trail[0])<.045: trail.pop_front()
