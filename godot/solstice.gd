extends Node3D

# One continuous valley; the same light state also reconstructs the night on reload.
const Festival = preload('res://festival.gd')
const Fighter = preload('res://fighter.gd')
const Form = preload('res://form.gd')
const Revel = preload('res://revel.gd')
const TOLL_TWO := Revel.OMEN_TIMING.toll_2
const SILENCE := Revel.OMEN_TIMING.silence_beat_start
const END := Revel.OMEN_DURATION
var festival:=Festival.new()
var ground:Node3D
var phase:=''
var sky:Environment
var original:Dictionary
var sunlight:Dictionary
var wreath:=Node3D.new()
var phantom:Fighter
var drift:Node3D
var elapsed:=0.0
var active:=false
var shade:=0.0
var caption:Label
var veil:ColorRect

func build(world, dress:Callable) -> void:
	ground=world.ground
	sky=ground.find_children('*','WorldEnvironment',true,false)[0].environment
	for key in ['ambient_light_energy','ambient_light_color','fog_light_color','fog_density','background_energy_multiplier']:
		original[key]=sky.get(key)
	for light in ground.find_children('*','DirectionalLight3D',true,false):
		sunlight[light]=[light.light_energy,light.light_color]
	add_child(festival)
	festival.build(world,dress)
	add_child(wreath)
	var band:=TorusMesh.new()
	band.inner_radius=.144
	band.outer_radius=.173
	band.rings=18
	band.ring_segments=6
	Form.mesh(wreath,band,Vector3.ZERO,'67813b')
	for i in 16:
		var p:=Vector3(.16,.008*sin(i*2),0).rotated(Vector3.UP,i*TAU/16)
		Form.round_part(wreath,p,Vector3(.056,.046,.054),['ffd63d','f7aa1d','ffec94'][i%3],true)
	wreath.hide()

func restore(world,journey) -> void:
	var bells: Dictionary=journey.data.bells
	var state:='normal'
	if journey.in_prologue(): state='feast' if journey.celebrating() else 'silence'
	elif journey.data.q>=19 and not bells.active: state='ending'
	set_phase(state)
	var given:bool=journey.data.vow==1 and not bells.active
	var parent:Node3D=world.villagers.child.head if given else self
	if wreath.get_parent()!=parent: wreath.reparent(parent,false)
	wreath.position=Vector3(0,.224,0) if given else Vector3(-5.4,3.54,-1.15)
	wreath.rotation.x=.1 if given else .62
	wreath.scale=Vector3.ONE*(.93 if given else 1.65)
	wreath.visible=journey.data.vow>=0
	if bells.active:
		wreath.position=Vector3(1.7,.12,7.04)
		wreath.rotation.x=PI*.5
		wreath.scale=Vector3.ONE*1.23
		wreath.visible=not bells.events.has('valley.wreath') or bells.events.has('valley.reunion')

func set_phase(value:String) -> void:
	if phase==value: return
	phase=value
	shade=0.0
	festival.phase(value,active)
	var night:=value=='silence'
	var dusk:=value=='feast'
	for k in original: sky.set(k,original[k])
	for light in sunlight:
		light.light_energy=sunlight[light][0]*(.26 if night else (.63 if dusk else 1.0))
		light.light_color=Color('99b4ff') if night else sunlight[light][1]
	if night or dusk:
		sky.background_energy_multiplier=.58 if night else .85
		sky.ambient_light_color=Color('889de2') if night else Color('d7b6dc')
		sky.ambient_light_energy=.42 if night else .49
		sky.fog_light_color=Color('34456b') if night else Color('926980')
		sky.fog_density=.024 if night else .009
	for lamp in ground.lamps: lamp.visible=not night
	ground.sky_paint.set_shader_parameter('midnight',1.0 if night else (.43 if dusk else 0.0))
	ground.brook.set_shader_parameter('reversed',night)

func forest_light(x:float) -> void:
	if phase not in ['normal','ending']: return
	var weight:=.58*smoothstep(29,59,x)+.42*smoothstep(72,101,x)
	if is_equal_approx(weight,shade): return
	shade=weight
	sky.fog_density=lerpf(original.fog_density,.021,shade)
	sky.fog_light_color=Color(original.fog_light_color).lerp(Color('334563'),shade)
	sky.ambient_light_color=Color(original.ambient_light_color).lerp(Color('84b3c9'),shade)
	sky.background_energy_multiplier=lerpf(original.background_energy_multiplier,.54,shade)
	for light in sunlight:
		light.light_energy=sunlight[light][0]*(1.0-shade*.52)
		light.light_color=Color(sunlight[light][1]).lerp(Color('aac7ff'),shade*.76)
	ground.sky_paint.set_shader_parameter('midnight',shade*.84)

func start(world,ui) -> void:
	active=true
	elapsed=0
	world.hero.hide()
	world.marker.hide()
	ui.box(-8,-12,1296,74,Color('0c0914'))
	ui.box(-8,636,1296,102,Color('0c0914'))
	caption=ui.text('',70,645,1140,60,26,ui.BONE,true,true)
	ui.text('Esc  ·  Sari peste scenă',977,11,266,34,15,ui.FADED,false,true)
	veil=ColorRect.new()
	veil.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.put(veil,0,0,1280,720)
	drift=Node3D.new()
	add_child(drift)
	for i in 32:
		var p:=Vector3(3.1+(i*37%83)*.093,-.54,-6.8+1.15*sin(i*3.7))
		var leaf:=Form.round_part(drift,p,Vector3(.17,.037,.075),['ffce4d','daeeca','ffc878'][i%3],true)
		leaf.rotation.y=sin(i*4.6)
	phantom=Fighter.new()
	add_child(phantom)
	phantom.build(true)
	phantom.attacks_enabled=false
	phantom.position=Vector3(0,0,-7.55)
	# The beast faces local -X. Preserve the mirrored basis when scaling the apparition.
	phantom.basis=Basis(Vector3.UP,PI/2-.23).scaled_local(Vector3(-1.35,1.35,1.35))
	var glow:=OmniLight3D.new()
	glow.position=Vector3(0,2.1,-6.5)
	glow.light_color=Color('ed502d')
	glow.light_energy=2.3
	glow.omni_range=2.6
	drift.add_child(glow)
	drift.hide()
	phantom.hide()
	tick(world,0)

func tick(world,dt:float) -> bool:
	elapsed+=dt
	var t:=elapsed
	var camera:Camera3D=world.lens
	var fade:=0.0
	if t<SILENCE:
		var centre:=festival.dance_centre
		if t<TOLL_TWO:
			camera.position=centre+Vector3(1.2-t*.5,2.2,4.4-t*.36)
			camera.look_at(centre+Vector3.UP*.95)
			caption.text='Dinspre conac bate primul clopot.'
		else:
			camera.position=Vector3(2.94+(t-TOLL_TWO)*.26,1.38,9.18)
			camera.look_at(Vector3(3.38,1.22,7.92))
			caption.text='Din cetate îi răspunde al doilea.'
	else:
		set_phase('silence')
		if t<3.75:
			camera.position=Vector3(3.32,1.38,9.18)
			camera.look_at(Vector3(3.38,1.22,7.92))
			caption.text='Al treilea tace.'
			fade=.88*exp(-(t-SILENCE)*5.5)
		elif t<5.55:
			drift.show()
			drift.position.x=-(t-3.75)*1.24
			camera.position=Vector3(7.7-(t-3.75)*.83,1.52,-5.18)
			camera.look_at(Vector3(4.5,-.35,-7.48))
			caption.text='Apa curge înapoi, spre pod.'
		else:
			drift.show()
			phantom.show()
			phantom.pose(dt)
			camera.position=Vector3(.25,1.04,-1.12-(t-5.55)*1.25)
			camera.look_at(Vector3(0,1.47,-7.55))
			caption.text='Printre sălcii, doi ochi de jar.'
			fade=smoothstep(6.68,END,t)
	veil.color=Color(.018,.014,.046,fade)
	return t>=END

func finish(world) -> void:
	active=false
	set_phase('silence')
	drift.free()
	phantom.free()
	world.hero.show()
	world._update_camera(1)
