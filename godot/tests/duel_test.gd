extends SceneTree

const Duel = preload('res://duel.gd')
const Fighter = preload('res://fighter.gd')
const DT := 1.0 / 120
var duel: Duel
var errors := 0
var results: Array[bool] = []
var sounds: Array[String] = []

func _initialize() -> void:
	call_deferred('run')

func check(ok: bool, label: String) -> void:
	print(('PASS ' if ok else 'FAIL ') + label)
	if not ok: errors += 1

func mount(data: Dictionary = {}) -> void:
	if is_instance_valid(duel): duel.free()
	duel = Duel.new()
	duel.campaign = data
	duel.resolved.connect(func(won: bool) -> void: results.append(won))
	duel.cue.connect(func(event: String) -> void: sounds.append(event))
	root.add_child(duel)
	duel.set_physics_process(false)

func press(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	duel._unhandled_key_input(event)

func setup(distance: float) -> void:
	duel.restart()
	duel.hero.reset(-distance/2)
	duel.foe.reset(distance/2)
	sounds.clear()

func ticks(count: int, strike := 0, guard := false, rival_strike := 0) -> void:
	for i in count:
		duel.simulate(DT,0,strike if i==0 else 0,guard,0,rival_strike if i==0 else 0,false)

func run() -> void:
	mount()
	for i in 420: duel._physics_process(DT)
	check(duel.challenge.visible and duel.hero.hp==duel.hero.max_hp and duel.attack_number==0,'duel waits for the player')
	press(KEY_ENTER)
	check(not duel.challenge.visible,'Enter accepts the challenge')
	for f in [duel.hero,duel.foe]:
		var blade := f.sword.get_node('Sword') as MeshInstance3D
		check(is_equal_approx(blade.get_aabb().end.y,f.point.position.y),'visible tip matches contact marker')

	test_spacing()
	test_directional_cuts()
	test_committed_step()
	test_resources()
	test_bow()
	test_ai()
	test_campaign()
	test_powers()
	test_world_fighter()
	test_gifts()
	test_armed_routes()
	quit(errors)

func test_armed_routes() -> void:
	var driver=preload('res://tests/duel_driver.gd')
	for boss in Duel.BOSSES.size():
		for style in 3:
			for arm in 5:
				mount({'boss':boss,'style':style,'arm':arm})
				var reach: float = [1.58,1.56,1.48,1.44,1.72][arm] if Duel.RIPOSTE_TELLS.has(boss) else [1.73,1.56,1.48,1.44,1.91][arm]
				driver.play(duel,reach)
				check(duel.finished and duel.hero.hp > 0,
					'armed duel boss=%d style=%d arm=%d hp=%d rival=%d' %
					[boss,style,arm,duel.hero.hp,duel.foe.hp])

func test_gifts() -> void:
	for style in 3:
		mount({'style':style})
		var attack:=Fighter.SHOT if style==1 else Fighter.QUICK
		setup(1.55)
		ticks(115,attack)
		var normal:=duel.foe.hp
		setup(1.55)
		duel.hero.hp-=40
		press(KEY_Q)
		press(KEY_Q)
		check(duel.hero.mana==duel.hero.max_mana-35,'gift spends mana only once during cooldown')
		ticks(115,attack)
		if style==2: check(duel.hero.hp==duel.hero.max_hp-10,'healer restores 30 life')
		else: check(duel.foe.hp==normal-(19 if style==1 else 16),'gift increases actual contact damage')
		duel.restart()
		check(duel.gift_cooldown==0 and duel.gift_time==0 and not duel.gifted_arrow,'rematch clears gift')
	var click:=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT
	click.pressed=true
	duel._unhandled_input(click)
	check(duel.queued==Fighter.QUICK,'left mouse queues a cut')
	duel._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(duel.queued == 0,'window focus loss clears a buffered cut')
	mount({'style':0})
	setup(1.70)
	duel.invoke_gift()
	for i in 100:
		duel.simulate(DT,0,Fighter.HIGH if i == 0 else 0,false,0,0,true)
	check(duel.foe.hp == duel.foe.max_hp and duel.gift_time > 0.0,'parried blade keeps Fier de foc for the next contact')

func test_spacing() -> void:
	setup(2.0)
	ticks(55,0,false,Fighter.COMMITTED)
	check(duel.hero.hp==duel.hero.max_hp,'wind-up cannot hurt')
	ticks(45)
	check(duel.hero.hp==duel.hero.max_hp-duel.foe.damage.y,'stationary control: heavy connects at two metres once')
	check(sounds == ['blade','impact'],'swish and impact audio cues fire once')

	setup(2.0)
	for i in 104:
		duel.simulate(DT,-1 if i>=19 and i<64 else 0,0,false,0,Fighter.COMMITTED if i==0 else 0,false)
	check(duel.hero.hp==duel.hero.max_hp and duel.foe.state=='swing' and not duel.foe.live(),'same heavy misses retreat and leaves recovery')
	check(duel.feedback[1].text=='Ratat' and sounds==['blade'],'a miss has visible feedback and a swish')
	for i in 100:
		duel.simulate(DT,1 if i<65 else 0,Fighter.QUICK if i==65 else 0,false,0,0,false)
	check(duel.foe.hp==duel.foe.max_hp-duel.hero.damage.x and duel.hero.hp==duel.hero.max_hp,'step back in and punish recovery once')

	setup(3.2)
	ticks(105,Fighter.COMMITTED)
	check(duel.foe.hp==duel.foe.max_hp and is_equal_approx(duel.hero.position.x,-1.6),'no attack magnetism')
	setup(1.82)
	duel.foe.wind_scale = duel.hero.wind_scale
	ticks(65,Fighter.QUICK,false,Fighter.QUICK)
	check(duel.foe.hp==duel.foe.max_hp-duel.hero.damage.x and duel.hero.hp==duel.hero.max_hp-duel.foe.damage.x,'simultaneous live blades trade once')
	setup(1.7)
	duel.hero.strike(Fighter.QUICK)
	duel.hero.clock=.24
	duel.hero.last_edge=[Vector3(-1,1.2,0),Vector3(-1,1.9,0)]
	duel.hero.edge=[Vector3(2,1.2,0),Vector3(2,1.9,0)]
	check(not Duel.contact(duel.hero,duel.foe).is_empty(),'a crossing between two clear frames registers')

	setup(Duel.MIN_SPACE)
	var original := duel.foe.position.x
	for i in 60: duel.simulate(DT,1,0,false,0,0,false)
	check(is_equal_approx(duel.foe.position.x,original),'walking into a stationary fighter does not slide them')
	duel.hero.reset(Duel.EDGE-Duel.MIN_SPACE)
	duel.foe.reset(Duel.EDGE)
	for i in 60: duel.simulate(DT,1,0,false,0,0,false)
	check(duel.foe.position.x<=Duel.EDGE and is_equal_approx(duel.foe.position.x-duel.hero.position.x,Duel.MIN_SPACE),'spacing holds against the arena boundary')

func test_resources() -> void:
	for kind in [Fighter.QUICK,Fighter.COMMITTED]:
		for distance in [1.32,1.65,2.0]:
			setup(distance)
			ticks(57 if kind==Fighter.QUICK else 95,0,true,kind)
			check(duel.hero.hp==duel.hero.max_hp and duel.foe.state=='parried' and duel.hero.stamina<duel.hero.max_stamina,'guard spends suflu vs %s at %.2f' % [kind,distance])
			check(sounds==['blade','guard'],'parry plays one guard cue')
	setup(1.65)
	duel.hero.stamina = 27.0
	ticks(95,0,true,Fighter.COMMITTED)
	check(duel.hero.state=='broken' and duel.hero.exhausted and duel.hero.hp<duel.hero.max_hp,'heavy depletes a low guard and breaks through')
	ticks(70,Fighter.QUICK)
	check(duel.hero.attack==0 and duel.hero.stamina>0.0 and duel.hero.exhausted,'exhaustion persists while early suflu returns')
	ticks(120)
	check(not duel.hero.exhausted and duel.hero.stamina>=Fighter.EXHAUSTED_UNTIL,'rest clears exhaustion')
	duel.hero.stamina = 4.0
	ticks(1,Fighter.COMMITTED)
	check(duel.hero.state=='ready' and duel.hero.stamina<5.0,'unaffordable heavy spends no suflu')
	ticks(55,0,true)
	check(duel.hero.exhausted and not duel.hero.blocking(),'holding guard empties suflu')

	setup(3.0)
	ticks(1,Fighter.QUICK)
	var quick_left := duel.hero.stamina
	var quick_time := duel.hero.timing()
	setup(3.0)
	ticks(1,Fighter.COMMITTED)
	var heavy_time := duel.hero.timing()
	check(duel.hero.stamina<quick_left and heavy_time.x>quick_time.x and heavy_time.z>quick_time.z,'committed cut costs more and exposes longer openings')

	setup(1.8)
	press(KEY_I)
	duel._physics_process(DT)
	check(is_equal_approx(duel.hero.mana,duel.hero.max_mana-duel.hero.ward_cost) and duel.hero.ward_left>0.0,'I spends mana on a visible ward')
	check(duel.bars[2].value==duel.hero.mana and duel.bars[5].value==duel.foe.mana,'both mana bars reflect fighter resources')
	ticks(54,0,false,Fighter.QUICK)
	check(duel.hero.ward_left==0 and duel.hero.hp==duel.hero.max_hp-ceili(duel.foe.damage.x*.20) and duel.hero.state=='ready','ward absorbs most of one hit and prevents stagger')
	ticks(1,Fighter.WARD)
	check(duel.hero.ward_left==0.0,'mana limits repeat casting')
	var mana_after_cast := duel.hero.mana
	ticks(300)
	check(duel.hero.mana>mana_after_cast,'mana recovers after casting delay')

func test_ai() -> void:
	mount()
	duel.restart()
	for i in 3000:
		duel._physics_process(DT)
		if duel.finished: break
	check(duel.finished and duel.hero.hp==0,'unopposed AI closes and finishes the duel')

	duel.restart()
	var retreats := 0
	var countering := false
	var dealt := 0
	for i in 3000:
		var ai := duel._opponent(DT)
		var distance := duel.foe.position.x-duel.hero.position.x
		var move := 0
		var strike := 0
		if duel.foe.state=='swing' and duel.foe.attack==Fighter.COMMITTED:
			var t := duel.foe.timing()
			if duel.foe.clock>.14 and duel.foe.clock<t.x+t.y:
				if not countering: retreats += 1
				countering = true
				move = -1
			elif duel.foe.clock>=t.x+t.y:
				move = 1 if distance>1.82 else 0
				if distance<=1.82: strike = Fighter.QUICK
		elif duel.foe.state in ['ready','guard','stun','parried','cast']:
			move = 1 if distance>1.82 else 0
			if distance<=1.82 and retreats>0:
				strike = Fighter.COMMITTED if duel.foe.state=='stun' else Fighter.QUICK
			countering = false
		var before := duel.foe.hp
		duel.simulate(DT,move,strike,false,ai.x,ai.y,ai.z==1)
		if duel.foe.hp<before: dealt += 1
		if duel.finished: break
	print('First duel — retreats=%d, landed=%d, life=%d/%d, opponent=%d' % [retreats,dealt,duel.hero.hp,duel.hero.max_hp,duel.foe.hp])
	check(retreats>0 and dealt>=2 and duel.finished and duel.hero.hp>0,'retreat and counter wins the first duel with basic attacks')

func test_campaign() -> void:
	var previous_hp := 0
	var patterns := {}
	for boss in [0,1,2,4,3,5]:
		mount({'boss':boss,'style':2,'name':'Ileana Îndrăzneață','coat':3,'weapon':1,'armor':1,'charm':1})
		duel.restart()
		check(duel.foe.max_hp>previous_hp and duel.profile.name==Duel.BOSSES[boss].name,'campaign opponent matches story ID %d' % boss)
		previous_hp = duel.foe.max_hp
		patterns[str(duel.profile.pattern)] = true
	check(patterns.size()==6,'all six opponents have distinct tactical patterns')
	check(duel.hero.damage==Vector2i(26,45) and duel.hero.hp==152 and duel.hero.protection==3 and duel.hero.guard_cost_scale==.75,'weapon and armor improve campaign combat')
	check(duel.hero.mana==112 and duel.hero.mana_rate==9 and duel.hero.ward_cost==27 and duel.hero.ward_duration==3,'Descântător and talisman improve ward economy')
	setup(1.70)
	duel.ai_time = 0.0
	var calm := duel._opponent(DT)
	setup(1.70)
	duel.foe.hp = floori(duel.foe.max_hp*.5)
	duel.ripostes_cleared = 2
	duel.ai_time = 0.0
	var furious := duel._opponent(DT)
	check(calm.y==Duel.RIPOSTE and furious.y==Fighter.QUICK and duel.ai_time<.25,'final opponent changes its opener and pace below half life')
	mount({'boss':4})
	setup(1.82)
	duel.ai_time = 0.0
	var backstep := duel._opponent(DT)
	check(backstep.x==1 and backstep.y==Fighter.STEP,'Zgripțuroaica opens with a committed backstep')
	mount({'boss':1})
	setup(1.65)
	duel.ripostes_cleared = 1
	duel.attack_number = 1
	duel.ai_time = 0.0
	check(duel._opponent(DT).y==Fighter.LOW,'past the counter, Strigoiul still follows the quick slash with a low cut')
	mount({'boss':2})
	setup(1.65)
	duel.attack_number = 1
	duel.ai_time = 0.0
	check(duel._opponent(DT).y==Fighter.HIGH,'Muma Pădurii follows her guard with a high cut')
	for boss in [2,5]:
		mount({'boss':boss,'style':1})
		setup(3.0)
		ticks(26,Fighter.SHOT)
		duel.ai_time = 0.0
		for i in 90:
			var ai := duel._opponent(DT)
			duel.simulate(DT,0,0,false,ai.x,ai.y,ai.z==1)
		check(duel.foe.hp == duel.foe.max_hp and 'guard' in sounds,
			'guardian %d reads a drawn bow and parries from ready' % boss)
	mount({'boss':3})
	setup(2.0)
	ticks(42,0,false,Fighter.COMMITTED)
	var raised_tip := duel.foe.edge[1]
	ticks(12)
	check(duel.foe.edge[1].is_equal_approx(raised_tip) and not duel.foe.live() and duel.hero.hp==duel.hero.max_hp,'Balaurul visibly holds the wind-up before the heavy cut')
	mount({'style':1})
	check(duel.hero.walk_speed>2.18 and duel.hero.strike_cost.x<17 and duel.hero.wind_scale<1,'Arcaș moves and cuts more readily')

	results.clear()
	press(KEY_ENTER)
	setup(1.82)
	duel.hero.hp = 1
	duel.foe.hp = 1
	duel.foe.wind_scale = duel.hero.wind_scale
	ticks(100,Fighter.QUICK,false,Fighter.QUICK)
	check(duel.finished and duel.hero.hp==0 and duel.foe.hp==0 and results.is_empty(),'simultaneous lethal hits draw without resolving early')
	var original_hero := duel.hero
	press(KEY_R)
	check(not duel.finished and duel.hero==original_hero and duel.hero.hp==duel.hero.max_hp and results.is_empty(),'R rematches without emitting and preserves the dressed rig')
	setup(1.82)
	duel.foe.hp = 1
	ticks(100,Fighter.QUICK)
	check(duel.finished and results.is_empty(),'victory waits for explicit action')
	press(KEY_R)
	check(duel.finished,'R cannot replay a victory')
	press(KEY_ENTER)
	press(KEY_ENTER)
	check(results==[true],'Enter resolves a victory exactly once')

	mount({'style':0})
	setup(1.82)
	duel.hero.hp = 1
	ticks(100,0,false,Fighter.QUICK)
	press(KEY_ENTER)
	press(KEY_ENTER)
	check(results==[true,false],'Enter resolves defeat exactly once')

func test_world_fighter() -> void:
	var walker := Fighter.new()
	root.add_child(walker)
	walker.build(false)
	walker.attacks_enabled = false
	walker.pose(DT)
	check(walker.facing==1.0 and walker.point.global_position.x>walker.global_position.x and not walker.strike(Fighter.QUICK),'world can pose the +X fighter with attacks disabled')
	walker.free()

func test_bow() -> void:
	for style in [0,2]:
		mount({'style':style})
		setup(3.2)
		press(KEY_U)
		check(duel.queued==0 and duel.arrow==null and not duel.guide.text.contains('U  Trage'),'bow input and hint are exclusive to Arcaș')

	mount({'style':1})
	setup(3.2)
	duel.ai_time = 100.0
	press(KEY_U)
	duel._physics_process(DT)
	ticks(40)
	check(duel.guide.text.contains('U  Trage') and duel.hero.bow.visible and duel.hero.bow.nocked.visible,'U raises the bow and shows a drawn arrow')
	check(is_equal_approx(duel.hero.stamina,duel.hero.max_stamina-Fighter.BOW_COST),'draw spends stamina up front')
	check(not duel.arrow.visible and duel.foe.hp==duel.foe.max_hp,'draw never deals damage')
	ticks(14)
	var shot_x := duel.arrow.position.x
	check(duel.arrow.visible and not duel.hero.bow.nocked.visible and duel.foe.hp==duel.foe.max_hp,'release launches a visible arrow before damage')
	ticks(9)
	check(duel.arrow.visible and duel.arrow.position.x>shot_x and duel.foe.hp==duel.foe.max_hp,'arrow flies in the lane over multiple frames')
	ticks(70)
	check(duel.foe.hp==duel.foe.max_hp-Duel.ARROW_DAMAGE and sounds==['blade','impact'] and not duel.arrow.visible,'flight hits only once outside sword range')
	var stamina_before := duel.hero.stamina
	ticks(1,Fighter.SHOT)
	check(duel.hero.state=='ready' and duel.hero.stamina>=stamina_before,'cooldown rejects repeated shots without spending stamina')
	ticks(140)
	ticks(1,Fighter.SHOT)
	check(duel.hero.state=='draw','bow can fire again after cooldown')

	setup(6.2)
	ticks(115,Fighter.SHOT)
	check(duel.foe.hp==duel.foe.max_hp and not duel.arrow.visible and duel.feedback[0].text=='Săgeată ratată','arrow expires with a visible miss beyond its range')

	setup(4.5)
	for i in 115:
		duel.simulate(DT,0,Fighter.SHOT if i==0 else 0,false,1,0,false)
	check(duel.foe.hp==duel.foe.max_hp and not duel.arrow.visible,'retreat can carry a target out of arrow range before impact')

	setup(3.2)
	for i in 115:
		duel.simulate(DT,0,Fighter.SHOT if i==0 else 0,false,0,0,true)
	check(duel.foe.hp==duel.foe.max_hp and sounds==['blade','guard'] and not duel.arrow.visible,'raised sword intercepts an arrow')
	setup(3.2)
	ticks(1,Fighter.SHOT,false,Fighter.WARD)
	ticks(114)
	check(duel.foe.ward_left==0 and duel.foe.hp==duel.foe.max_hp-ceili(Duel.ARROW_DAMAGE*.20) and sounds==['blade','guard'],'ward intercepts an arrow once')

	setup(1.7)
	ticks(104,Fighter.SHOT,false,Fighter.QUICK)
	check(sounds==['blade','impact'] and duel.foe.hp==duel.foe.max_hp,'taking a sword hit before release interrupts the draw')
	setup(1.7)
	ticks(75,Fighter.QUICK)
	check(duel.foe.hp==duel.foe.max_hp-duel.hero.damage.x,'Arcaș retains the quick sword cut')
	setup(3.2)
	ticks(55,Fighter.SHOT)
	check(duel.arrow.visible,'arrow in flight before reset')
	duel.restart()
	check(not duel.arrow.visible and duel.arrow_left==0 and duel.hero.bow_cooldown==0.0 and not duel.hero.bow.visible,'rematch clears flight and cooldown')
	ticks(1,Fighter.SHOT)
	check(duel.hero.state=='draw','a rematch opens with the bow ready')

	setup(3.2)
	duel.hero.stamina=10.0
	ticks(1,Fighter.SHOT)
	check(duel.hero.state=='ready' and not duel.arrow.visible,'insufficient stamina prevents a shot')

func hold(key: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func test_directional_cuts() -> void:
	setup(1.70)
	hold(KEY_W,true)
	press(KEY_J)
	hold(KEY_W,false)
	check(duel.queued==Fighter.HIGH,'W plus J queues the high cut')
	ticks(35,duel.queued)
	var high_tip := duel.hero.edge[1].y
	var high_cost := duel.hero.max_stamina-duel.hero.stamina
	var high_timing := duel.hero.timing()
	check(duel.foe.hp==duel.foe.max_hp and high_tip>2.2,'high cut shows the blade raised with no wind-up damage')
	ticks(95)
	check(duel.foe.hp==duel.foe.max_hp-duel.hero.damage.x-5 and sounds==['blade','impact'],'high sweep lands once with extra damage')

	setup(1.70)
	hold(KEY_S,true)
	press(KEY_J)
	hold(KEY_S,false)
	check(duel.queued==Fighter.LOW,'S plus J queues the low cut')
	ticks(15,duel.queued)
	var low_cost := duel.hero.max_stamina-duel.hero.stamina
	var low_timing := duel.hero.timing()
	check(duel.foe.hp==duel.foe.max_hp and duel.hero.edge[1].y<.45,'low cut dips the blade before its live swing')
	check(high_cost>low_cost and high_timing.x>low_timing.x and high_timing.z>low_timing.z,'directional cuts have distinct costs and timing')
	ticks(115)
	check(duel.foe.hp==duel.foe.max_hp-duel.hero.damage.x+5 and sounds==['blade','impact'],'low sweep lands once for lighter damage')

	setup(1.70)
	for i in 100:
		duel.simulate(DT,0,Fighter.HIGH if i==0 else 0,false,0,0,true)
	check(duel.foe.hp==duel.foe.max_hp and sounds==['blade','guard'] and duel.feedback[1].text.contains('26'),'high cut strains a raised blade without bypassing it')
	setup(1.70)
	for i in 100:
		duel.simulate(DT,0,Fighter.LOW if i==0 else 0,false,0,0,true)
	check(duel.foe.hp==duel.foe.max_hp-duel.hero.damage.x+5 and sounds==['blade','impact'],'low blade reaches below a standing guard at close range')

	setup(2.10)
	ticks(120,Fighter.LOW)
	check(duel.foe.hp==duel.foe.max_hp and duel.feedback[0].text=='Ratat','low cut falls short where high cut reaches')
	for kind in [Fighter.HIGH,Fighter.LOW]:
		setup(2.6)
		ticks(130,kind)
		check(duel.foe.hp==duel.foe.max_hp and is_equal_approx(duel.hero.position.x,-1.3),'directional cut misses beyond reach without closing the gap')

func test_committed_step() -> void:
	setup(2.0)
	press(KEY_SHIFT)
	duel._physics_process(DT)
	check(duel.queued==Fighter.STEP and duel.hero.state=='ready','Shift tap waits for a direction')
	hold(KEY_A,true)
	duel._physics_process(DT)
	hold(KEY_A,false)
	check(duel.hero.state=='step' and duel.hero.stamina==duel.hero.max_stamina-Fighter.STEP_COST,'Shift plus direction commits and pays once')
	var start := duel.hero.position.x
	var largest_move := 0.0
	for i in 47:
		var old := duel.hero.position.x
		duel.simulate(DT,1,Fighter.QUICK,true,0,0,false)
		largest_move = maxf(largest_move,absf(duel.hero.position.x-old))
	check(start-duel.hero.position.x>.70 and largest_move<=Fighter.STEP_SPEED*DT+.0001,'step moves continuously in its original direction')
	check(duel.hero.state=='step' and duel.hero.speed==0.0 and not duel.hero.blocking() and duel.hero.attack==0,'step recovery prevents guarding, steering and sword cancels')
	ticks(10)
	check(duel.hero.state=='ready','footwork returns to normal after recovery')

	setup(2.0)
	ticks(16,0,true)
	check(duel.hero.blocking(),'held guard reaches the raised blade')
	hold(KEY_L,true)
	hold(KEY_A,true)
	press(KEY_SHIFT)
	duel._physics_process(DT)
	hold(KEY_A,false)
	hold(KEY_L,false)
	check(duel.hero.state=='step' and not duel.hero.blocking(),'Shift commits a retreat before the guard key is released')

	setup(2.0)
	for i in 111:
		duel.simulate(DT,-1 if i==45 else 0,Fighter.STEP if i==45 else 0,false,0,Fighter.COMMITTED if i==0 else 0,false)
	check(duel.hero.hp==duel.hero.max_hp and duel.foe.state=='swing' and not duel.foe.spent,'timed retreat step makes the committed swing miss')
	setup(1.70)
	for i in 43:
		duel.simulate(DT,1 if i==16 else 0,Fighter.STEP if i==16 else 0,false,0,Fighter.QUICK if i==0 else 0,false)
	check(duel.hero.hp==duel.hero.max_hp-duel.foe.damage.x and duel.hero.state=='stun','a blade can interrupt a step in range')

	setup(Duel.MIN_SPACE)
	var rival_x := duel.foe.position.x
	for i in 55:
		duel.simulate(DT,1,Fighter.STEP if i==0 else 0,false,0,0,false)
	check(is_equal_approx(duel.foe.position.x,rival_x) and is_equal_approx(duel.foe.position.x-duel.hero.position.x,Duel.MIN_SPACE),'step cannot cross or move a planted opponent')

	setup(2.0)
	duel.hero.stamina = Fighter.STEP_COST-1
	duel.hero.stamina_delay = .1
	duel.simulate(DT,-1,Fighter.STEP,false,0,0,false)
	check(duel.hero.state=='ready' and is_equal_approx(duel.hero.stamina,Fighter.STEP_COST-1),'insufficient stamina refuses the burst')
	duel.restart()
	check(duel.hero.state=='ready' and duel.hero.step_direction==0.0,'restart clears committed footwork')

func test_powers() -> void:
	var talent_stats := [
		Vector3(160,138,70),Vector3(140,162,70),Vector3(140,138,95),
	]
	for talent in 3:
		mount({'style':1,'talent':talent})
		var totals := Vector3(duel.hero.max_hp,duel.hero.max_stamina,duel.hero.max_mana)
		check(totals==talent_stats[talent],'talent %d improves only its resource' % talent)
		check(Vector3(duel.hero.hp,duel.hero.stamina,duel.hero.mana)==totals,'talent %d starts full' % talent)

	for boss in 6:
		mount({'boss':boss})
		check(not duel.challenge.visible and not duel.prompt_panel.visible,'boss %d starts after one campaign confirmation' % boss)
		setup(2.1)
		var spell := duel.foe.power
		var clock: Vector3 = spell.timing
		var entry_x := duel.foe.position.x
		ticks(floori(clock.x*.7/DT),0,false,Fighter.POWER)
		check(duel.foe.power_winding() and duel.foe.power_glow.visible and duel.statuses[1].text==spell.name
			and duel.hero.hp==duel.hero.max_hp and not (duel.power_bolt and duel.power_bolt.visible),
			'boss %d telegraphs its special before contact' % boss)
		check(is_equal_approx(duel.foe.mana,duel.foe.max_mana-float(spell.cost)),'boss %d spends mana on wind-up' % boss)
		ticks(160)
		check(duel.hero.hp==duel.hero.max_hp-int(spell.damage) and sounds==['blade','impact'],
			'boss %d power hits once through sweep contact' % boss)
		if spell.has('lunge'):
			check(duel.foe.position.x<entry_x-.35,'boss %d closes with a physical lunge' % boss)
		if spell.has('retreat'):
			check(duel.foe.position.x>entry_x+.45,'Zgripțuroaica backs away before throwing')
		duel.foe.mana = duel.foe.max_mana
		ticks(1,0,false,Fighter.POWER)
		check(duel.foe.state=='ready' and is_equal_approx(duel.foe.mana,duel.foe.max_mana),
			'boss %d cannot recast through cooldown' % boss)
		setup(5.5)
		ticks(215,0,false,Fighter.POWER)
		check(duel.hero.hp==duel.hero.max_hp and sounds==['blade'],'boss %d special misses from outside reach' % boss)
		duel.restart()
		check(duel.foe.can_power() and duel.power_left==0.0 and not duel.foe.power_glow.visible,
			'boss %d rematch clears the projectile and cooldown' % boss)

	mount({'boss':1})
	setup(1.7)
	duel.foe.hp = 60
	ticks(148,0,false,Fighter.POWER)
	check(duel.foe.hp==71,'Strigoiul heals only after its cut lands')
	setup(5.5)
	duel.foe.hp = 60
	ticks(160,0,false,Fighter.POWER)
	check(duel.foe.hp==60,'Strigoiul gains no life from a miss')

	mount({'boss':2})
	setup(2.4)
	for i in 200:
		duel.simulate(DT,-1,0,false,0,Fighter.POWER if i==0 else 0,false)
	check(duel.hero.hp==duel.hero.max_hp,'retreat outpaces a root cast')
	setup(1.4)
	ticks(174,Fighter.QUICK,false,Fighter.POWER)
	check(duel.hero.hp==duel.hero.max_hp and duel.power_left==0.0 and duel.foe.hp<duel.foe.max_hp,
		'interrupting a spell during wind-up stops its projectile')

	mount({'boss':3})
	setup(2.4)
	ticks(150,0,true,Fighter.POWER)
	check(duel.hero.hp==duel.hero.max_hp and sounds==['blade','guard'],'raised guard intercepts Balaurul’s fire')
	setup(2.4)
	ticks(150,Fighter.WARD,false,Fighter.POWER)
	check(duel.hero.hp==duel.hero.max_hp-ceili(float(duel.foe.power.damage)*.2) and duel.hero.ward_left==0.0,
		'ward absorbs the projectile on contact')

	mount({'boss':5})
	setup(2.1)
	ticks(150,0,false,Fighter.POWER)
	check(duel.hero.stamina<duel.hero.max_stamina,'the bronze seal drains suflu only on a hit')
	setup(5.5)
	ticks(150,0,false,Fighter.POWER)
	check(duel.hero.stamina==duel.hero.max_stamina,'a missed seal spends no hero suflu')
