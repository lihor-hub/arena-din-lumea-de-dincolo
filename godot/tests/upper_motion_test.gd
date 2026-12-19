extends SceneTree

const Traveler = preload('res://traveler.gd')
const Journey = preload('res://journey.gd')
const Outfit = preload('res://outfit.gd')

var failures := 0
var measure_only := false

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if ok or measure_only: return
	failures += 1
	push_error(message)

func run() -> void:
	measure_only = '--measure' in OS.get_cmdline_user_args()
	var data := Journey.new().data
	var hero := Traveler.new()
	root.add_child(hero)
	hero.build(data)
	hero.body.get_node('TailoredBody').set_process(false)
	for style in Outfit.STYLES.size():
		data.style = style
		data.arm = [0,2,4][style]
		Outfit.dress(hero.body,data)
		for rate in [30,60,120]:
			check_gait(hero,style,rate)
	for arm in 5:
		data.arm = arm
		Outfit.dress(hero.body,data)
		check_carry(hero,arm)
	hero.free()
	print('Upper motion: %d failures' % failures)
	quit(failures)

func check_gait(hero: Traveler, style: int, rate: int) -> void:
	hero.global_position = Vector3(0,0,float(style*20+rate))
	hero.global_rotation.y = 0.0
	hero.walk(Vector3.ZERO,0.0)
	var dt := 1.0/rate
	var elbow_min := INF
	var elbow_max := 0.0
	var wrist_max := 0.0
	var head_max := 0.0
	var length_error := 0.0
	var counter_samples := 0
	var total_samples := 0
	for tick in 5*rate:
		var step := Vector3.RIGHT*(3.85*dt)
		hero.position += step
		hero.walk(step,dt)
		if tick < rate: continue
		var b := hero.body
		var head_world := (b.chest.basis*b.head.basis).orthonormalized()
		head_max = maxf(head_max,rad_to_deg(head_world.get_rotation_quaternion().get_angle()))
		for i in 2:
			var upper := b.arms[3*i].basis.y
			var lower := b.arms[3*i+1].basis.y
			var bend := rad_to_deg(upper.angle_to(lower))
			var wrist := rad_to_deg(lower.angle_to(b.arms[3*i+2].basis.y))
			elbow_min = minf(elbow_min,bend)
			elbow_max = maxf(elbow_max,bend)
			wrist_max = maxf(wrist_max,wrist)
			length_error = maxf(length_error,absf(upper.length()-.333))
			length_error = maxf(length_error,absf(lower.length()-.323))
		var phase := hero._stride_phase(0)
		if phase < .085 or absf(phase-.5) < .085:
			total_samples += 1
			var in_front := b.arms[2].position.x > b.arms[5].position.x
			if in_front == (phase > .25): counter_samples += 1
	var label := '%s %d Hz' % [Outfit.STYLES[style],rate]
	print('%s: elbow %.1f–%.1f°, wrist %.1f°, head %.1f°, counter-phase %d/%d' %
		[label,elbow_min,elbow_max,wrist_max,head_max,counter_samples,total_samples])
	check(elbow_min>9.0 and elbow_max<50.0,label+' carries a relaxed elbow through the swing')
	check(wrist_max<12.0,label+' keeps the wrist along the forearm')
	check(length_error<.001,label+' preserves both arm segment lengths')
	check(head_max<4.0,label+' keeps the head steady at cruising speed')
	check(total_samples>10 and counter_samples==total_samples,label+' swings opposite the landing foot')

func check_carry(hero: Traveler, arm: int) -> void:
	var max_error := 0.0
	var maximum_turn := 0.0
	for tick in 190:
		var t := tick/60.0
		var velocity := Vector3.RIGHT.rotated(Vector3.UP,smoothstep(.7,1.9,t)*1.20)
		velocity *= 3.85*smoothstep(0.0,.2,t)*(1.0-smoothstep(2.4,2.68,t))
		var step := velocity/60.0
		hero.position += step
		hero.walk(step,1.0/60)
		var b := hero.body
		var pelvis: Transform3D = b.get_meta('tailor_pelvis')
		var carried := pelvis.affine_inverse()*(b.chest.transform*b.sword.transform)
		max_error = maxf(max_error,carried.origin.distance_to(hero.CARRY_POSITION))
		maximum_turn = maxf(maximum_turn,absf(hero.turn))
		check(b.sword.get_parent()==b.chest,'Carry keeps the existing weapon mount')
	check(maximum_turn>.07,'Carry exercise includes a turn')
	check(max_error<.001,'Arm %d follows the belt during travel, turn and settle' % arm)
	print('Arm %d carry drift %.2f mm' % [arm,max_error*1000])
