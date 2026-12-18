extends SceneTree

const Duel = preload('res://duel.gd')
const Fighter = preload('res://fighter.gd')
const DT := 1.0 / 120
var duel := Duel.new()
var errors := 0

func _initialize() -> void:
	call_deferred('run')

func check(ok: bool, label: String) -> void:
	print(('PASS ' if ok else 'FAIL ') + label)
	if not ok: errors += 1

func setup(distance: float) -> void:
	duel.restart()
	duel.hero.position.x = -distance/2
	duel.foe.position.x = distance/2
	duel.simulate(DT,0,0,false,0,0,false)

func run() -> void:
	root.add_child(duel)
	duel.set_physics_process(false)
	for i in 420: duel._physics_process(DT)
	check(duel.challenge.visible and duel.hero.hp==2 and duel.attack_number==0,'duel waits for the player')
	var start := InputEventKey.new()
	start.keycode = KEY_ENTER
	start.pressed = true
	duel._unhandled_key_input(start)
	check(not duel.challenge.visible,'Enter accepts the challenge')
	for f in [duel.hero,duel.foe]:
		var blade := f.sword.get_node('Sword') as MeshInstance3D
		check(is_equal_approx(blade.get_aabb().end.y,f.point.position.y),'visible tip matches contact marker')
	setup(2.0)
	for i in 90:
		duel.simulate(DT,0,0,false,0,Fighter.COMMITTED if i==0 else 0,false)
		if i==50: check(duel.hero.hp==2,'wind-up cannot hurt')
	check(duel.hero.hp==0,'stationary control: heavy connects at two metres')
	setup(2.0)
	for i in 94:
		duel.simulate(DT,-1 if i>=19 and i<55 else 0,0,false,0,Fighter.COMMITTED if i==0 else 0,false)
	check(duel.hero.hp==2 and duel.foe.state=='swing' and not duel.foe.live(),'same heavy misses retreat and leaves recovery')
	for i in 81:
		duel.simulate(DT,1 if i<44 else 0,Fighter.QUICK if i==44 else 0,false,0,0,false)
	check(duel.foe.hp==1 and duel.hero.hp==2,'step back in and punish recovery once')
	for kind in [Fighter.QUICK,Fighter.COMMITTED]:
		for distance in [1.32,1.65,2.0]:
			setup(distance)
			for i in (57 if kind==Fighter.QUICK else 95):
				duel.simulate(DT,0,0,true,0,kind if i==0 else 0,false)
			check(duel.hero.hp==2 and duel.foe.state=='parried','guard vs %s at %.2f' % [kind,distance])
	setup(3.2)
	for i in 105: duel.simulate(DT,0,Fighter.COMMITTED if i==0 else 0,false,0,0,false)
	check(duel.foe.hp==2 and is_equal_approx(duel.hero.position.x,-1.6),'no attack magnetism')
	setup(1.82)
	for i in 65: duel.simulate(DT,0,Fighter.QUICK if i==0 else 0,false,0,Fighter.QUICK if i==0 else 0,false)
	check(duel.foe.hp==1 and duel.hero.hp==1,'simultaneous live blades trade once')
	setup(1.7)
	duel.hero.strike(Fighter.QUICK)
	duel.hero.clock=.24
	duel.hero.last_edge=[Vector3(-1,1.2,0),Vector3(-1,1.9,0)]
	duel.hero.edge=[Vector3(2,1.2,0),Vector3(2,1.9,0)]
	check(not Duel.contact(duel.hero,duel.foe).is_empty(),'a crossing between two clear frames registers')
	duel.restart()
	check(duel.hero.hp==2 and duel.foe.hp==2 and not duel.finished,'restart clears results')
	for i in 420: duel._physics_process(DT)
	check(duel.finished and duel.hero.hp==0,'unopposed AI closes and finishes the duel')
	duel.restart()
	var retreated := false
	for i in 430:
		var brain := duel._opponent(DT)
		var retreat := duel.foe.state=='swing' and duel.foe.clock>.12 and duel.foe.clock<.46
		retreated = retreated or retreat
		duel.simulate(DT,-1 if retreat else 0,0,false,brain.x,brain.y,brain.z==1)
	check(retreated and duel.hero.hp==2 and not duel.foe.spent,'AI commits and misses instead of tracking a retreat')
	setup(Duel.MIN_SPACE)
	var original := duel.foe.position.x
	for i in 60: duel.simulate(DT,1,0,false,0,0,false)
	check(is_equal_approx(duel.foe.position.x,original),'walking into a stationary fighter does not slide them')
	quit(errors)
