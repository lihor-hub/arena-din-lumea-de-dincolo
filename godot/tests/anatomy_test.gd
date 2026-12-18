extends SceneTree

const Traveler=preload('res://traveler.gd')
const Journey=preload('res://journey.gd')
const Folk=preload('res://folk.gd')
const Tailor=preload('res://tailor.gd')
var errors:=0

func _initialize() -> void: call_deferred('run')

func check(ok:bool,label:String) -> void:
	if not ok:
		push_error(label)
		errors+=1

func run() -> void:
	var hero:=Traveler.new()
	root.add_child(hero)
	hero.build(Journey.new().data)
	var rigs:=hero.find_children('*','Skeleton3D',true,false)
	check(rigs.any(func(s): return s.get_bone_count()==22 and s.find_bone('ClavicleNear')>=0),'hero skin and support joints')
	for rate in [30,60,120]:
		var previous:=0
		for speed in [1.65,2.55,3.85,4.5,6.55]:
			var step:Vector3=Vector3.FORWARD*speed/rate
			var hits:=0
			for frame in 7*rate:
				hero.position+=step
				if hero.walk(step,1.0/rate) and frame>=rate: hits+=1
			check(hits>previous and hits<=22,'footfalls at %d Hz, %.2f m/s: %d in 6 s'%[rate,speed,hits])
			previous=hits
	for role in Folk.LOOKS:
		var actor:=Folk.new()
		root.add_child(actor)
		actor.build(role)
		Tailor.fit(actor)
		check(actor.knees.size()==2 and actor.wrists.size()==2 and actor.soles.size()==4,'joint count: '+role)
		actor.react(true)
		actor.speak(true)
		for frame in 30:
			actor._process(.05)
			var lowest:=INF
			for mark in actor.soles: lowest=minf(lowest,actor.to_local(mark.global_position).y)
			check(lowest>-.01 and (role in ['child','dance'] or lowest<.02),'sole contact: '+role)
		actor.free()
	print('Anatomy failures: ',errors)
	quit(errors)
