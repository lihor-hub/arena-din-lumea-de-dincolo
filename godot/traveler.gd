extends Node3D

const Fighter = preload('res://fighter.gd')
const Outfit = preload('res://outfit.gd')
const F = preload('res://form.gd')
var body := Fighter.new()
var phase := 0.0
var blend := 0.0
var time := 0.0
var stride := 0.0

func build(data: Dictionary) -> void:
	add_child(body)
	body.build(false)
	body.attacks_enabled=false
	body.scarf.position=Vector3(-.218,.51,0)
	body.scarf.material_override.set_shader_parameter('road',true)
	Outfit.dress(body,data)
	# In exploration the sword hangs along the belt, outside both walking legs.
	body.sword.reparent(body.chest,false)
	body.sword.position=Vector3(.158,.234,-.263)
	body.sword.rotation.z=2.57
	F.taper(body.sword,Vector3.UP*.15,Vector3.UP*1.04,.054,.034,'462431')
	F.taper(body.sword,Vector3.UP*.97,Vector3.UP*1.045,.04,.031,'c89048')
	rotation.y=PI/2
	walk(Vector3.ZERO,0)

func walk(displacement: Vector3, dt: float) -> bool:
	time+=dt
	var distance := displacement.length()
	var step := false
	if distance>.00001:
		var yaw := atan2(-displacement.z,displacement.x)
		rotation.y=lerp_angle(rotation.y,yaw,minf(1,17*dt))
		phase = fposmod(phase+distance/1.82,1)
		stride += distance
		if stride>=.91:
			stride-=.91
			step=true
	blend=move_toward(blend,1 if distance>.00001 else 0,dt*9)
	var wave := cos(phase*TAU)
	var bob := .015*sin(time*3.1)+.055*absf(sin(phase*TAU))*blend
	var hip := Vector3(0,.914+bob,0)
	body.chest.position=hip
	body.chest.rotation=Vector3(.035*wave*blend,-.18*wave*blend,-.05-.135*blend)
	body.head.rotation=Vector3(0,.15*wave*blend,.035+blend*.064)
	body.scarf.material_override.set_shader_parameter('breeze',blend*.96)
	for i in 2:
		var s := 1-2*i
		var j := i*3
		var cycle := fposmod(phase+.5*i,1)
		var slide := (.25-cycle)*1.82 if cycle<.5 else -.455+.91*smoothstep(.5,1,cycle)
		var lift := maxf(0,-sin(cycle*TAU))*.245*blend
		var ankle := Vector3(lerpf(.133*s,slide,blend),.109+lift,s*.126)
		var thigh := hip+Vector3(0,0,s*.105)
		var axis := thigh-ankle
		var knee := thigh.lerp(ankle,.5)+Vector3(axis.y,-axis.x,0).normalized()*sqrt(maxf(.003,.457*.457-axis.length_squared()*.25))
		F.bone(body.legs[j],knee,thigh)
		F.bone(body.legs[j+1],ankle,knee)
		body.legs[j+2].position=ankle+Vector3(.054,-.034,0)
		body.legs[j+2].rotation.z=lift*cos(cycle*TAU)*3.2
		body.shadows[i].position=Vector3(ankle.x+.065,.005,ankle.z)
		body.shadows[i].scale=Vector3.ONE*(1-lift*2)
		var shoulder := body.chest.transform*Vector3(0,.45,.201*s)
		var swing := -.91*wave*blend*s
		var elbow := shoulder+Vector3(sin(swing-.26)*.35,-cos(swing-.26)*.35,.098*s)
		var palm := elbow+Vector3(sin(swing+.35+.56*blend)*.358,-cos(swing+.35+.56*blend)*.358,.015*s)
		F.bone(body.arms[j],elbow,shoulder)
		F.bone(body.arms[j+1],palm,elbow)
		body.arms[j+2].position=palm
	return step
