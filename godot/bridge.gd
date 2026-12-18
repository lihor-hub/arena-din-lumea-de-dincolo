extends Node3D

const F = preload('res://form.gd')
var lamps: Array[OmniLight3D] = []
var elapsed := 0.0

func _ready() -> void:
	var sky := QuadMesh.new()
	sky.size = Vector2(32,14.4)
	var panel := F.mesh(self,sky,Vector3(0,1.8,-11),'ffffff',true)
	panel.material_override.albedo_texture = preload('res://dusk.svg')
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color('94a5df')
	env.ambient_light_energy = 0.36
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-36,-50,0)
	sun.light_color = Color('ffd79b')
	sun.light_energy = 1.04
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 18
	var rim := DirectionalLight3D.new()
	add_child(rim)
	rim.rotation_degrees = Vector3(9,148,0)
	rim.light_color = Color('52bfff')
	rim.light_energy = 1.35
	var gorge := OmniLight3D.new()
	add_child(gorge)
	gorge.position = Vector3(0,.66,1.94)
	gorge.light_color = Color('4ca6ff')
	gorge.light_energy = 1.15
	gorge.omni_range = 5.2
	var rng := RandomNumberGenerator.new()
	rng.seed = 3187
	F.box(self,Vector3(0,-.28,0),Vector3(17,.46,3.8),'171728')
	for row in range(-2,3):
		for i in range(-9,10):
			var p := Vector3((i+.5*(row & 1))*.9,-.084,row*.74)
			var color: String = ['484661','434460','55516a','514962'][rng.randi_range(0,3)]
			F.box(self,p,Vector3(.886,.165,.725),color)
	for i in range(-10,11):
		var x := i*.8
		F.box(self,Vector3(x,.13,-1.62),Vector3(.79,.29,.36),'39374a')
		F.box(self,Vector3(x,.305,-1.62),Vector3(.8,.09,.43),'83748a')
		F.box(self,Vector3(x,.15,-1.435),Vector3(.105,.105,.02),'987458').rotation.z = PI/4
		if i%4 == 0 and i != 0:
			_lantern(x)
	for x in [-3.88,3.88]:
		F.box(self,Vector3(x,1.44,-1.55),Vector3(.1,2.88,.1),'633a2c')
		F.box(self,Vector3(x,2.65,-1.54),Vector3(.79,.06,.07),'c68d48')
		F.box(self,Vector3(x,1.93,-1.52),Vector3(.64,1.4,.03),'8d1727')
		for y in [1.4,1.55,2.42]:
			F.box(self,Vector3(x,y,-1.49),Vector3(.64,.048,.03),'f6b54d')
		for i in 4:
			F.box(self,Vector3(x,2,-1.48),Vector3(.075,.48,.03),'ffc865').rotation.z = i*PI/4

func _lantern(x: float) -> void:
	var p := Vector3(x,0,-1.61)
	F.box(self,p+Vector3.UP*.43,Vector3(.42,.85,.44),'413649')
	F.box(self,p+Vector3.UP*.82,Vector3(.51,.12,.51),'a07049')
	F.taper(self,p+Vector3.UP*.87,p+Vector3.UP*1.27,.14,.12,'ffad43',true)
	F.taper(self,p+Vector3.UP*1.26,p+Vector3.UP*1.48,.24,.025,'613d30')
	for side in [-1,1]:
		F.box(self,p+Vector3(side*.1,1.07,.095),Vector3(.025,.39,.025),'39222a')
	var light := OmniLight3D.new()
	add_child(light)
	light.position = p + Vector3(0,1.1,.22)
	light.light_color = Color('ff8633')
	light.omni_range = 2.85
	lamps.append(light)

func _process(dt: float) -> void:
	elapsed += dt
	for lamp in lamps:
		lamp.light_energy = 2.2 + .22*sin(elapsed*8+lamp.position.x)
