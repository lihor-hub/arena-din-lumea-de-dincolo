extends Node3D

signal resolved(won: bool)
signal cue(event: String)

const Fighter = preload('res://fighter.gd')
const Bridge = preload('res://bridge.gd')
const F = preload('res://form.gd')
const Bow = preload('res://bow.gd')
const Powers = preload('res://powers.gd')
const SteelContact = preload('res://physics/steel_contact.gd')
const CombatInput = preload('res://controls/combat_input.gd')
const MIN_SPACE := 1.17
const START_X := 1.87
const EDGE := Fighter.ARENA_EDGE
const BLADE_RADIUS := .034
const ARROW_RADIUS := .028
const ARROW_SPEED := 10.0
const ARROW_RANGE := 4.1
const ARROW_DAMAGE := 18
const GUARD := 4
const RETREAT := 5
const RIPOSTE := 11
# Approach targets for each cut and weapon ID, with room for a moving defender.
const CUT_DISTANCE := {
	Fighter.QUICK: [1.84,1.63,1.51,1.35,1.99],
	Fighter.COMMITTED: [1.87,1.67,1.52,1.37,2.04],
	Fighter.HIGH: [1.74,1.58,1.52,1.33,1.92],
	Fighter.LOW: [1.67,1.48,1.40,1.29,1.84],
}
const RIPOSTE_TELLS := {
	1:'Strigoiul își înfige călcâiele · Fă loc!',
	3:'Balaurul își înalță lama · Parează!',
	5:'Zmeul își proptește paloșul · Pas înapoi!',
}
const STYLES := ['Voinic','Arcaș','Descântător']

# Indexed by story boss ID. Health increases in story order: 0, 1, 2, 4, 3, 5.
const BOSSES := [
	{ 'name': 'Zmeul cel Tânăr', 'place': 'Podul de Piatră',
	  'hint': 'Când ridică sabia, fă un pas înapoi. Lovește după ce taie în gol.',
	  'hp': 92, 'stamina': 114.0, 'mana': 52.0, 'damage': Vector2i(12,24),
	  'walk': 1.46, 'wind': 1.16, 'recovery': 1.1, 'pause': .54,
	  'pattern': [Fighter.COMMITTED,Fighter.QUICK,GUARD,Fighter.POWER,Fighter.COMMITTED,Fighter.QUICK,Fighter.WARD] },
	{ 'name': 'Strigoiul', 'place': 'Cimitirul Vechi',
	  'hint': 'Când își înfige călcâiele, parează sau fă loc. Tăietura lui străpunge pavăza magică.',
	  'hp': 111, 'stamina': 118.0, 'mana': 62.0, 'damage': Vector2i(15,26),
	  'walk': 1.92, 'wind': .92, 'recovery': .95, 'pause': .35,
	  'pattern': [Fighter.QUICK,Fighter.LOW,RETREAT,Fighter.POWER,Fighter.COMMITTED,Fighter.WARD,Fighter.QUICK] },
	{ 'name': 'Muma Pădurii', 'place': 'Codrul Întunecat',
	  'hint': 'Când ține garda, taie jos de aproape sau prinde-o când lasă arma.',
	  'hp': 130, 'stamina': 133.0, 'mana': 78.0, 'damage': Vector2i(16,30),
	  'walk': 1.5, 'wind': 1.06, 'recovery': 1.03, 'pause': .44,
	  'pattern': [GUARD,Fighter.HIGH,GUARD,Fighter.POWER,Fighter.QUICK,Fighter.WARD,Fighter.COMMITTED,Fighter.QUICK] },
	{ 'name': 'Balaurul cu Trei Capete', 'place': 'Prăpastia Focului',
	  'hint': 'Balaurul ține sabia sus înainte de tăietură. Așteaptă-i lovitura, apoi răspunde.',
	  'hp': 169, 'stamina': 142.0, 'mana': 88.0, 'damage': Vector2i(18,39),
	  'walk': 1.65, 'wind': 1.1, 'raise': .57, 'recovery': 1.02, 'pause': .34,
	  'pattern': [Fighter.COMMITTED,Fighter.POWER,Fighter.QUICK,Fighter.WARD,Fighter.COMMITTED,GUARD,Fighter.QUICK] },
	{ 'name': 'Zgripțuroaica', 'place': 'Cuibul din Nori',
	  'hint': 'Pasărea se trage înapoi. Ține pasul și prinde-o cu tăietura scurtă.',
	  'hp': 149, 'stamina': 126.0, 'mana': 77.0, 'damage': Vector2i(17,32),
	  'walk': 2.12, 'wind': .85, 'recovery': .87, 'pause': .31,
	  'pattern': [RETREAT,Fighter.QUICK,Fighter.POWER,Fighter.COMMITTED,Fighter.WARD,Fighter.QUICK,Fighter.QUICK] },
	{ 'name': 'Zmeul cel Bătrân', 'place': 'Poarta de Aramă',
	  'hint': 'Când îi scade viața, zmeul grăbește atacurile. Păstrează suflu pentru final.',
	  'hp': 196, 'stamina': 151.0, 'mana': 104.0, 'damage': Vector2i(20,37),
	  'walk': 1.88, 'wind': .91, 'recovery': .92, 'pause': .31,
	  'pattern': [GUARD,Fighter.HIGH,Fighter.LOW,Fighter.POWER,Fighter.WARD,RETREAT,Fighter.QUICK,Fighter.COMMITTED],
	  'fury': [Fighter.QUICK,Fighter.COMMITTED,Fighter.POWER,Fighter.LOW,GUARD,Fighter.HIGH,Fighter.QUICK] },
]
const VITAL_NAMES := ['Viață','Suflu','Mană']
const VITAL_COLORS := [Color('ce505e'),Color('dcb351'),Color('55bbd8')]
const CREAM := Color('fff0d4')
const GOLD := Color('e5bb79')
const DAMAGE_COLOR := Color('ff997e')
const MANA_COLOR := Color('94ecfa')

var campaign: Dictionary = {}
var hero: Fighter
var foe: Fighter
var camera: Camera3D
var arrow: Node3D
var arrow_left := 0.0
var power_bolt: Node3D
var power_left := 0.0
var finished := false
var result_sent := false
var boss := 0
var profile: Dictionary
var ai_time := 0.0
var ai_mode := 0
var attack_number := 0
var last_hero_cut := 0
var repeated_cuts := 0
var bait_left := 0.0
var rushed_riposte := false
var riposte := false
var ripostes_cleared := 0
var controls := CombatInput.new()
var queued: int:
	get: return CombatInput.fighter_command(controls.pending)
var banner: Label
var guide: Label
var challenge: Label
const GIFTS := ['Fier de foc','Pană de argint','Leacul zorilor']
const GIFT_COST := 35.0
var gift_label: Label
var gift_time:=0.0
var gift_cooldown:=0.0
var gifted_arrow:=false
var discipline:=0
var prompt_panel: Panel
var bars: Array[ProgressBar] = []
var values: Array[Label] = []
var statuses: Array[Label] = []
var feedback: Array[Label] = []
var feedback_left := [0.0,0.0]
var elapsed := 0.0

var staged := false
var dress_campaign_hero := false
var arena: Bridge
var setup_step := 0

func _ready() -> void:
	if not staged:
		finish_setup()

func finish_setup() -> void:
	while not prepare_next():
		pass

# A staged duel is disabled in its own viewport. The same setup runs to
# completion in _ready for standalone duels and immediate challenges.
func prepare_next() -> bool:
	if setup_step == 7:
		return true
	match setup_step:
		0:
			boss = clampi(int(campaign.get('boss',0)),0,BOSSES.size()-1)
			discipline = clampi(int(campaign.get('style',0)),0,2)
			profile = BOSSES[boss]
			arena = Bridge.new()
			arena.name = 'Arena'
			add_child(arena)
			camera = Camera3D.new()
			add_child(camera)
			camera.fov = 42
			camera.current = true
			_frame_camera(0, START_X * 2, 1)
		1:
			if not arena.build_next():
				return false
		2:
			hero = Fighter.new()
			hero.name = 'Hero'
			hero.position.x = -START_X
			add_child(hero)
			hero.build(false)
		3:
			foe = Fighter.new()
			foe.name = 'Foe'
			foe.position.x = START_X
			add_child(foe)
			foe.build(true)
		4:
			_configure_fighters()
		5:
			controls.side_on = true
			controls.allow_bow = hero.bow != null
			controls.allow_gift = true
			controls.gift_requested.connect(invoke_gift)
			_interface()
			restart()
			_dress_enemy()
			if campaign.is_empty(): _show_challenge()
		6:
			if dress_campaign_hero:
				preload('res://outfit.gd').dress(hero, campaign)
	setup_step += 1
	return setup_step == 7

func _dress_enemy() -> void:
	# The campaign art can arrive independently of the standalone duel.
	if ResourceLoader.exists('res://enemies.gd'):
		var enemies := load('res://enemies.gd') as Script
		if enemies and enemies.has_method('dress'):
			enemies.dress(foe,boss,arena)

func _configure_fighters() -> void:
	var style := clampi(int(campaign.get('style',0)),0,STYLES.size()-1)
	match style:
		0:
			hero.max_hp += 15
			hero.damage += Vector2i(3,4)
		1:
			hero.walk_speed = 2.46
			hero.strike_cost.x = 13.0
			hero.wind_scale = .88
			hero.equip_bow()
			arrow = Bow.make_arrow(self)
		2:
			hero.max_mana = 96.0
			hero.mana_rate = 7.0
			hero.ward_cost = 31.0
			hero.ward_duration = 3.0
	hero.recovery_scale = .90
	match int(campaign.get('talent',-1)):
		0: hero.max_hp += 20
		1: hero.max_stamina += 24.0
		2: hero.max_mana += 25.0
	if int(campaign.get('weapon',0)) == 1: hero.damage += Vector2i(5,7)
	if int(campaign.get('armor',0)) == 1:
		hero.max_hp += 12
		hero.protection = 3
		hero.guard_cost_scale = .75
	if int(campaign.get('charm',0)) == 1:
		hero.max_mana += 16.0
		hero.mana_rate += 2.0
		hero.ward_cost -= 4.0
	preload('res://smith.gd').apply(hero,campaign)
	preload('res://arsenal.gd').dress(hero,int(campaign.get('arm',0)))
	foe.max_hp = profile.hp
	foe.max_stamina = profile.stamina
	foe.max_mana = profile.mana
	foe.damage = profile.damage
	foe.walk_speed = profile.walk
	foe.wind_scale = profile.wind
	foe.wind_raise = profile.get('raise',1.0)
	foe.recovery_scale = profile.recovery
	foe.ward_cost = 28.0
	foe.ward_duration = 1.9
	foe.stamina_rate = 29.0 + boss
	foe.equip_power(Powers.MOVES[boss])
	if foe.power.has('bolt'):
		power_bolt = Powers.bolt(self,foe.power)

func restart() -> void:
	gift_time=0.0
	gift_cooldown=0.0
	gifted_arrow=false
	_clear_arrow()
	_clear_power()
	hero.reset(-START_X)
	foe.reset(START_X)
	challenge.hide()
	finished = false
	result_sent = false
	ai_time = .65 if boss == 0 else .38
	attack_number = 0
	last_hero_cut = 0
	repeated_cuts = 0
	bait_left = 0.0
	rushed_riposte = false
	riposte = false
	ripostes_cleared = 0
	ai_mode = 0
	clear_combat_input()
	elapsed = 0
	banner.text = ''
	for i in 2:
		feedback_left[i] = 0.0
		feedback[i].text = ''
	_show_controls()
	_update_hud(0)
	_camera(1)

func _show_challenge() -> void:
	clear_combat_input()
	challenge.show()
	prompt_panel.show()
	guide.text = 'Enter / Spațiu / clic    ·    Începe duelul'

func _show_controls() -> void:
	prompt_panel.hide()
	guide.text = 'Clic / J · Taie     Clic secundar / L · Gardă     Spațiu · Eschivă     Esc · Popas'
	if hero.bow: guide.text += '     U · Arc'

func invoke_gift() -> void:
	if finished or challenge.visible or gift_cooldown>0 or hero.state not in ['ready','guard']: return
	if hero.mana<GIFT_COST:
		_feedback(hero,'Mană insuficientă',MANA_COLOR)
		return
	if discipline==2 and hero.hp>=hero.max_hp:
		_feedback(hero,'Viață deplină',GOLD)
		return
	hero.mana-=GIFT_COST
	gift_cooldown=10.0
	match discipline:
		0: gift_time=4.0
		1:
			hero.bow_cooldown=0
			gift_time=5.0
		2: hero.hp=mini(hero.max_hp,hero.hp+30)
	_sparks(hero.global_position+Vector3.UP*1.35,'88ecff')
	_feedback(hero,GIFTS[discipline],MANA_COLOR)
	cue.emit('bell')

func _input(event: InputEvent) -> void:
	controls.observe_release(event)

func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or finished:
		return
	if challenge.visible:
		if event.pressed and not event.is_canceled() and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_MIDDLE]:
			get_viewport().set_input_as_handled()
			challenge.hide()
			_show_controls()
		return
	if controls.handle_event(event):
		get_viewport().set_input_as_handled()

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey: return
	if not challenge.visible and not finished:
		if controls.handle_event(event):
			get_viewport().set_input_as_handled()
		return
	if not event.pressed or event.echo or event.is_canceled(): return
	var enter: bool = event.keycode in [KEY_ENTER,KEY_KP_ENTER]
	if challenge.visible:
		if enter or event.keycode == KEY_SPACE:
			get_viewport().set_input_as_handled()
			challenge.hide()
			_show_controls()
		return
	if result_sent or elapsed < .45: return
	var won := hero.hp > 0
	if event.keycode == KEY_R and not won:
		get_viewport().set_input_as_handled()
		restart()
	elif enter:
		get_viewport().set_input_as_handled()
		result_sent = true
		guide.text = ''
		resolved.emit(won)
		if campaign.is_empty() and not is_queued_for_deletion():
			restart()
			_show_challenge()

func clear_combat_input() -> void:
	controls.clear()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT,
		NOTIFICATION_PAUSED, NOTIFICATION_DISABLED, NOTIFICATION_EXIT_TREE]:
		clear_combat_input()

func _physics_process(dt: float) -> void:
	if challenge.visible:
		hero.pose(dt)
		foe.pose(dt)
		return
	var step := controls.movement().x
	var action := controls.consume(dt, hero.can_act(dt))
	var command := CombatInput.fighter_command(action)
	if command == Fighter.STEP:
		step = controls.step_direction.x
		if is_zero_approx(step):
			step = -hero.facing
	var ai := _opponent(dt)
	simulate(dt,step,command,controls.guarding(),ai.x,ai.y,ai.z==1)
	_camera(dt)

func _riposte_due() -> bool:
	return RIPOSTE_TELLS.has(boss) and (ripostes_cleared==0 or (ripostes_cleared==1 and foe.hp*2<=foe.max_hp))

static func cut_distance(fighter: Fighter, cut: int) -> float:
	var arm := fighter.sword.get_node_or_null('Sword/ArsenalWeapon')
	var id := int(arm.get_meta('arm',0)) if arm else 0
	return CUT_DISTANCE[cut][id]

# Read spacing and the opponent's own state. Once a swing starts it never tracks a retreat.
func _opponent(dt: float) -> Vector3i:
	if finished or foe.state not in ['guard','ready']: return Vector3i.ZERO
	ai_time -= dt
	var distance := foe.position.x-hero.position.x
	if distance > 2.45 or hero.blocking():
		bait_left = 0.0
	bait_left = maxf(0.0,bait_left-dt)
	if foe.exhausted:
		return Vector3i(1 if distance < 2.25 else 0,0,0)
	if bait_left > 0.0:
		if hero.state == 'parried' and hero.clock < .08:
			var counter := Fighter.LOW
			if hero.ward_left > 0.0 and foe.stamina >= foe.cut_cost(Fighter.COMMITTED):
				counter = RIPOSTE
			elif foe.can_power() and not foe.power.has('bolt'):
				counter = Fighter.POWER
			var cut := Fighter.COMMITTED if counter == RIPOSTE else counter
			var reach := float(foe.power.reach) if counter == Fighter.POWER else cut_distance(foe,cut)+.20
			if distance <= reach and (counter == Fighter.POWER or foe.stamina >= foe.cut_cost(cut)):
				bait_left = 0.0
				ai_time = float(profile.pause)
				ai_mode = 0
				return Vector3i(0,counter,0)
		var danger := hero.state == 'swing' and not hero.cut_recovering()
		return Vector3i(0,0,1 if danger else 0)
	# Later guardians can raise a real guard against repeated quick cuts.
	# Their finite hold still spends stamina and exposes the low line.
	if rushed_riposte and last_hero_cut == Fighter.QUICK and repeated_cuts >= 1:
		if distance <= 2.15 and foe.stamina < 35.0 and foe.mana >= foe.ward_cost and foe.ward_left <= 0.0:
			return Vector3i(0,Fighter.WARD,0)
		if distance <= 2.15 and foe.stamina >= 40.0 and not hero.blocking():
			bait_left = .87
			repeated_cuts = 0
			return Vector3i(0,0,1)
	if ai_time > 0.0:
		match ai_mode:
			GUARD: return Vector3i(0,0,1)
			RETREAT: return Vector3i(1 if distance < 2.65 else 0,0,0)
		return Vector3i.ZERO
	ai_mode = 0
	# These two watch the archer's hands. They hold their ground long enough
	# for a shot, spending suflu even if the player closes behind it.
	if boss in [2,5] and distance >= 2.4 and distance <= 3.8 and foe.stamina >= 28.0:
		if hero.state == 'draw' and hero.clock >= .19 and hero.clock < Fighter.DRAW_TIME:
			ai_mode = GUARD
			ai_time = .57
			return Vector3i(0,0,1)
	var fury := boss == 5 and foe.hp*2 <= foe.max_hp
	var pattern: Array = profile.fury if fury else profile.pattern
	var action: int = pattern[attack_number % pattern.size()]
	if _riposte_due():
		if distance>1.78: return Vector3i(-1,0,0)
		if foe.stamina>=foe.cut_cost(Fighter.COMMITTED):
			ai_time=.18
			return Vector3i(0,RIPOSTE,0)
	if action == Fighter.WARD and (foe.mana < foe.ward_cost or foe.ward_left > 0):
		action = Fighter.QUICK
	if action == Fighter.POWER and not foe.can_power(): action = Fighter.QUICK
	if Fighter.is_cut(action) and foe.stamina < foe.cut_cost(action):
		return Vector3i.ZERO
	var reach := 2.04
	if Fighter.is_cut(action):
		reach = cut_distance(foe,action)
		if hero.speed < -.4: reach -= .09
	elif action == Fighter.POWER:
		reach = float(foe.power.reach)
	if distance > reach: return Vector3i(-1,0,0)
	attack_number += 1
	ai_time = float(profile.pause)*(.58 if fury else 1.0)
	match action:
		GUARD:
			ai_mode = GUARD
			ai_time = .83 if boss == 2 else .45
			return Vector3i(0,0,1)
		RETREAT:
			if boss == 4 and foe.stamina >= Fighter.STEP_COST and distance < 2.25:
				ai_time = .08
				return Vector3i(1,Fighter.STEP,0)
			ai_mode = RETREAT
			ai_time = .18
			return Vector3i(1,0,0)
		_:
			ai_time *= 1.25 if action == Fighter.COMMITTED else (.65 if boss in [1,4] else 1.0)
			return Vector3i(0,action,0)

func simulate(dt: float, move: float, strike: int, guard: bool, rival_move: float, rival_strike: int, rival_guard: bool) -> void:
	if dt <= 0.0: return
	if finished:
		elapsed += dt
		for f in [hero,foe]:
			f.clock += dt
			f.pose(dt)
		if elapsed >= .45 and not result_sent:
			banner.text = 'Amândoi ați căzut' if hero.hp == 0 and foe.hp == 0 else ('Victorie!' if hero.hp else 'Ai fost învins')
			guide.text = 'ENTER   •   Înapoi' if hero.hp else 'R   •   Revanșă        ENTER   •   Înapoi'
		_update_hud(dt)
		return
	gift_cooldown=maxf(0,gift_cooldown-dt)
	gift_time=maxf(0,gift_time-dt)
	var drawing := hero.state == 'draw' and hero.clock < Fighter.DRAW_TIME
	var power_winding := foe.power_winding()
	var bow_clock := hero.clock
	var power_clock := foe.clock
	var bow_origin := hero.bow.release_origin() if drawing else Vector3.ZERO
	var bolt_origin := Powers.bolt_origin(foe) if power_bolt and power_winding else Vector3.ZERO
	var hero_was_live := hero.live()
	var foe_was_live := foe.live()
	var hero_was_recovering := hero.cut_recovering()
	var foe_was_recovering := foe.cut_recovering()
	var can_step := strike == Fighter.STEP and not is_zero_approx(move) and not hero.exhausted and hero.stamina >= Fighter.STEP_COST
	var rival_cut := Fighter.COMMITTED if rival_strike == RIPOSTE else rival_strike
	hero.update(dt,move,strike,guard and not can_step)
	foe.update(dt,rival_move,rival_cut,rival_guard)
	if rival_strike == RIPOSTE and RIPOSTE_TELLS.has(boss) and foe.state == 'swing' and foe.clock == 0.0:
		riposte = true
		_feedback(foe,RIPOSTE_TELLS[boss],GOLD)
		cue.emit('guard')
	if hero.state == 'swing' and hero.clock == 0.0 and Fighter.is_cut(hero.attack):
		repeated_cuts = repeated_cuts+1 if last_hero_cut == hero.attack else 1
		last_hero_cut = hero.attack
		if hero.attack != Fighter.QUICK:
			bait_left = 0.0
	elif hero.clock == 0.0 and hero.state == 'draw':
		repeated_cuts = 0
		bait_left = 0.0
	if not power_winding and foe.power_winding():
		_feedback(foe,foe.power.hint,Color(foe.power.color))
	if strike == Fighter.WARD and hero.ward_left == 0.0 and hero.mana < hero.ward_cost:
		_feedback(hero,'Mană insuficientă',MANA_COLOR)
	var tired_shot := strike == Fighter.SHOT and hero.bow != null and hero.bow_cooldown == 0.0
	var tired_step := strike == Fighter.STEP and not is_zero_approx(move)
	if tired_step and not can_step:
		_feedback(hero,'Suflu insuficient pentru pas',GOLD)
	elif hero.state == 'ready' and (Fighter.is_cut(strike) or tired_shot):
		_feedback(hero,'Suflu insuficient',GOLD)
	if not hero_was_live and hero.steel_interval.x >= 0.0: cue.emit('blade')
	if not foe_was_live and foe.steel_interval.x >= 0.0: cue.emit('blade')
	_space_fighters()
	hero.pose(dt)
	foe.pose(dt)
	var arrow_from := 0.0
	var bolt_from := 0.0
	if drawing and hero.state == 'draw' and hero.clock >= Fighter.DRAW_TIME:
		arrow_from = clampf((Fighter.DRAW_TIME-bow_clock)/dt,0.0,1.0)
		arrow.global_transform = Transform3D(hero.bow.global_basis,bow_origin.lerp(hero.bow.release_origin(),arrow_from))
		gifted_arrow=discipline==1 and gift_time>0
		if gifted_arrow: gift_time=0
		arrow_left = ARROW_RANGE
		arrow.show()
		cue.emit('blade')
	if power_bolt and power_winding and foe.state == 'swing' and not foe.power_winding():
		bolt_from = clampf((foe.timing().x-power_clock)/dt,0.0,1.0)
		power_bolt.global_position = bolt_origin.lerp(Powers.bolt_origin(foe),bolt_from)
		power_left = float(foe.power.range)
		power_bolt.show()
		cue.emit('blade')
	# Snapshot contacts before applying recoil or defeat.
	var first := contact(hero,foe)
	var second := contact(foe,hero)
	var shot := _fly_arrow(dt,arrow_from)
	var spell := _fly_power(dt,bolt_from)
	if riposte and first and not first.guard and hero.attack == Fighter.QUICK and foe.clock < foe.timing().x:
		rushed_riposte = true
	if first: resolve(hero,foe,first)
	if second: resolve(foe,hero,second)
	if shot: resolve(hero,foe,shot,true)
	if spell: resolve(foe,hero,spell,true,true)
	if not hero_was_recovering and hero.cut_recovering() and not hero.spent:
		_feedback(hero,'Ratat',GOLD)
	var foe_whiff := foe.cut_recovering() and not foe.spent and (foe.attack != Fighter.POWER or not foe.power.has('bolt'))
	if not foe_was_recovering and foe_whiff:
		_feedback(foe,'Ratat',GOLD)
	if riposte and (foe_whiff or foe.state != 'swing'):
		if foe_whiff or foe.state in ['parried','stun','broken']:
			ripostes_cleared += 1
		riposte = false
	if hero.hp == 0 or foe.hp == 0:
		finished = true
		clear_combat_input()
		_clear_arrow()
		_clear_power()
		elapsed = 0
		for f in [hero,foe]:
			f.ward_left = 0.0
			f.guard_lift = 0.0
			f.begin('won' if f.hp > 0 else 'dead')
	_update_hud(dt)

func _space_fighters() -> void:
	var overlap := MIN_SPACE-(foe.position.x-hero.position.x)
	if overlap <= 0.0: return
	var closing := maxf(hero.speed,0)+maxf(-foe.speed,0)
	var share := maxf(hero.speed,0)/closing if closing > 0 else .5
	# Take any separation the wall prevents from the other fighter.
	var left := clampf(hero.position.x-overlap*share,-EDGE,EDGE-MIN_SPACE)
	foe.position.x = left+MIN_SPACE
	hero.position.x = left

func _clear_arrow() -> void:
	arrow_left = 0.0
	if arrow: arrow.hide()

func _fly_arrow(dt: float, from: float) -> Dictionary:
	if arrow_left <= 0.0: return {}
	var step := minf(ARROW_SPEED*dt*(1.0-from),arrow_left)
	arrow_left -= step
	var hit := _flight_contact(arrow,foe,step,Bow.ARROW_LENGTH,ARROW_RADIUS,Vector2(from,from+step/(ARROW_SPEED*dt)))
	if hit:
		_clear_arrow()
	elif arrow_left <= 0.0:
		_clear_arrow()
		_feedback(hero,'Săgeată ratată',GOLD)
	return hit

func _clear_power() -> void:
	power_left = 0.0
	if power_bolt: power_bolt.hide()

func _fly_power(dt: float, from: float) -> Dictionary:
	if power_left <= 0.0: return {}
	var speed := float(foe.power.speed)
	var step := minf(speed*dt*(1.0-from),power_left)
	power_left -= step
	var hit := _flight_contact(power_bolt,hero,step,foe.power.length,foe.power.radius,Vector2(from,from+step/(speed*dt)))
	if hit:
		_clear_power()
	elif power_left <= 0.0:
		_clear_power()
		_feedback(foe,'Vrajă ratată',GOLD)
	return hit

static func _flight_contact(shot: Node3D, target: Fighter, step: float, length: float, radius: float, interval: Vector2) -> Dictionary:
	var previous := shot.global_position
	var direction := shot.global_basis.x.normalized()
	var tip := previous+direction*step
	shot.global_position = tip
	var shaft := direction*length
	return _sweep([previous-shaft,previous],[tip-shaft,tip],target,radius,interval)

static func near_segment(a: Vector3,b: Vector3,c: Vector3,d: Vector3,r: float) -> Variant:
	var pair := Geometry3D.get_closest_points_between_segments(a,b,c,d)
	if pair[0].distance_squared_to(pair[1]) <= r*r: return pair[0]
	return null

static func contact(a: Fighter, b: Fighter) -> Dictionary:
	if a.steel_interval.x >= 0.0:
		return SteelContact.contact(a,b,BLADE_RADIUS)
	# Directly posed live rigs have no simulated interval.
	if not a.live(): return {}
	return _sweep(a.last_edge,a.edge,b,BLADE_RADIUS)

static func _sweep(previous: Array[Vector3], current: Array[Vector3], b: Fighter, radius: float, interval := Vector2(0,1)) -> Dictionary:
	# A directly posed guard has no raise fraction. Updated rigs always set it.
	if b.blocking() and is_inf(b.steel_guard_from):
		b.steel_guard_from = 0.0
		var hit := SteelContact.flight(previous,current,b,radius,BLADE_RADIUS,interval)
		b.steel_guard_from = INF
		return hit
	return SteelContact.flight(previous,current,b,radius,BLADE_RADIUS,interval)

func resolve(attacker: Fighter, defender: Fighter, hit: Dictionary, ranged := false, spell := false) -> void:
	if not ranged: attacker.spent = true
	var damage := ARROW_DAMAGE if ranged else attacker.cut_damage()
	if spell: damage = int(attacker.power.damage)
	var fire_cut := attacker == hero and not ranged and discipline == 0 and gift_time > 0
	if attacker == hero and ranged and gifted_arrow:
		damage += 19
		gifted_arrow = false
	if bool(hit.guard):
		var cost := (18.0 if spell else (14.0 if ranged else attacker.parry_cost()))*defender.guard_cost_scale
		defender.spend_stamina(cost)
		defender.block_kick = 1.0
		if not defender.exhausted:
			if not ranged: attacker.begin('parried')
			_sparks(hit.at,'ffe998')
			_feedback(defender,'Parat  −%d suflu' % ceili(cost),GOLD)
			cue.emit('guard')
			return
	if fire_cut:
		damage += 16
		gift_time = 0.0
	# The Strigoi punishes cutting into the announced sweep. Its normal
	# attacks and a sweep met with a guard retain their usual damage.
	if boss == 1 and riposte and attacker == foe and not ranged and not hit.guard:
		damage += 40
	damage = maxi(1,damage-defender.protection)
	if bool(hit.guard):
		damage = ceili(damage*.65)
		defender.begin('broken')
		_feedback(defender,'Gardă ruptă  −%d' % damage,DAMAGE_COLOR)
	elif defender.ward_left > 0.0 and not (riposte and attacker==foe and not ranged):
		defender.ward_left = 0.0
		damage = ceili(damage*.20)
		defender.hp = maxi(0,defender.hp-damage)
		_sparks(hit.at,'8deaff')
		_feedback(defender,'Scut magic  −%d' % damage,MANA_COLOR)
		cue.emit('guard')
		return
	else:
		var shattered:=riposte and attacker==foe and not ranged and defender.ward_left>0.0
		if shattered: defender.ward_left=0.0
		# The telegraphed stance lets the guardian finish a counter through a short cut.
		var braces:=defender==foe and riposte and not ranged and attacker.attack==Fighter.QUICK
		if braces and boss == 1:
			damage = ceili(damage / 3.0)
		if not braces: defender.begin('stun')
		# Later guardians answer a hit instead of finishing an old wait after recoil.
		if defender==foe and boss!=0:
			ai_time=minf(ai_time,.09 if boss==1 else .025)
		var drain := float(attacker.power.get('drain',0.0)) if not ranged and attacker.attack == Fighter.POWER else 0.0
		if drain > 0.0:
			defender.spend_stamina(drain)
			_feedback(defender,'−%d viață  •  −%d suflu' % [damage,int(drain)],DAMAGE_COLOR)
		else:
			var report:='Scut străpuns · −%d' if shattered else ('Ține piept · −%d' if braces else '−%d viață')
			_feedback(defender,report % damage,DAMAGE_COLOR)
		if not ranged and attacker.attack == Fighter.POWER and attacker.power.has('heal') and attacker.hp > 0:
			var heal := mini(attacker.max_hp-attacker.hp,mini(defender.hp,int(attacker.power.heal)))
			attacker.hp += heal
			if heal > 0: _feedback(attacker,'+%d viață' % heal,MANA_COLOR)
	defender.hp = maxi(0,defender.hp-damage)
	_sparks(hit.at,'ff614a')
	cue.emit('impact')

func _feedback(fighter: Fighter, words: String, tint: Color) -> void:
	var i := 0 if fighter == hero else 1
	feedback[i].text = words
	feedback[i].add_theme_color_override('font_color',tint)
	feedback_left[i] = .86

func _camera(dt: float) -> void:
	var mid := (hero.position.x+foe.position.x)*.5
	_frame_camera(mid, foe.position.x - hero.position.x, dt)

func _frame_camera(mid: float, gap: float, dt: float) -> void:
	var z := maxf(4.98,(gap+2.55)/1.21)
	var target := Vector3(mid+.31,1.76,z)
	camera.position = camera.position.lerp(target,clampf(dt*9,0,1))
	camera.look_at(to_global(Vector3(camera.position.x-.31,1.33,0)))

func _sparks(p: Vector3,ink: String) -> void:
	var at := to_local(p)
	for i in 9:
		var angle := TAU*i/9
		var d := Vector3(cos(angle),sin(angle),.15)
		var spark := F.box(self,at,Vector3(.095,.018,.02),ink,true)
		spark.rotation.z = angle
		var anim := spark.create_tween()
		anim.tween_property(spark,'position',at+d*(.25+.06*(i%4)),.16)
		anim.parallel().tween_property(spark,'scale',Vector3.ONE*.01,.18)
		anim.tween_callback(spark.queue_free)

func _plate(parent: Node, rect: Rect2, background: Color, border: Color) -> Panel:
	var panel := Panel.new()
	panel.position = rect.position
	panel.size = rect.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	panel.add_theme_stylebox_override('panel',style)
	parent.add_child(panel)
	return panel

func _label(parent: Node, label: Label, rect: Rect2, size: int, tint: Color) -> void:
	label.position = rect.position
	label.size = rect.size
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.add_theme_font_size_override('font_size',size)
	label.add_theme_color_override('font_color',tint)
	label.add_theme_constant_override('outline_size',4)
	label.add_theme_color_override('font_outline_color',Color('171320'))
	parent.add_child(label)

func _diamond(parent: Node, at: Vector2, radius: float, tint: Color) -> void:
	var gem := Polygon2D.new()
	gem.polygon = PackedVector2Array([Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT])
	gem.position = at
	gem.scale = Vector2.ONE*radius
	gem.color = tint
	parent.add_child(gem)

func _interface() -> void:
	banner = Label.new()
	guide = Label.new()
	challenge = Label.new()
	gift_label = Label.new()
	var canvas := CanvasLayer.new()
	add_child(canvas)
	var shade := ColorRect.new()
	shade.size = Vector2(1280,720)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ink := ShaderMaterial.new()
	ink.shader = Shader.new()
	ink.shader.code = '''shader_type canvas_item;
	void fragment(){
		vec2 uv=UV*2.0-1.0;
		float fade=0.46*smoothstep(0.44,1.9,dot(uv,uv));
		float border=0.39*smoothstep(0.74,1.0,abs(uv.y));
		COLOR=vec4(0.028,0.015,0.072,fade+border);
	}'''
	shade.material = ink
	canvas.add_child(shade)

	var style := clampi(int(campaign.get('style',0)),0,STYLES.size()-1)
	var traveler := str(campaign.get('name','')).strip_edges()
	_vitals(canvas,24,traveler if not traveler.is_empty() else STYLES[style],false)
	_vitals(canvas,916,profile.name,true)

	var title := Label.new()
	title.text = str(profile.place).to_upper()
	_label(canvas,title,Rect2(392,24,496,37),22,CREAM)
	for x in [624,640,656]:
		_diamond(canvas,Vector2(x,69),5 if x == 640 else 3,GOLD)
	var hint := Label.new()
	hint.text = profile.hint
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label(canvas,hint,Rect2(389,81,502,55),17,CREAM)

	_label(canvas,banner,Rect2(240,149,800,65),45,CREAM)
	_plate(canvas,Rect2(24,166,340,36),Color('1c1726f3'),Color('aa8054'))
	_label(canvas,gift_label,Rect2(24,167,340,34),17,MANA_COLOR)
	prompt_panel = _plate(canvas,Rect2(36,605,1208,53),Color('211828ed'),Color('9d714c'))
	challenge.text = 'Zmeul cel Tânăr: „Dacă-l vrei pe Luca, încrucișăm fierul!”' if boss == 0 else '%s te provoacă.' % profile.name
	_label(canvas,challenge,Rect2(50,607,1180,49),23,CREAM)
	_plate(canvas,Rect2(36,666,1208,39),Color('171320ed'),Color('9d714c'))
	_label(canvas,guide,Rect2(46,666,1188,39),19,CREAM)
	for x in [52,1228]:
		_diamond(canvas,Vector2(x,685),5,GOLD)

func _vitals(canvas: CanvasLayer, x: int, title: String, mirrored: bool) -> void:
	var plaque := _plate(canvas,Rect2(x,17,340,145),Color('1c1726f3'),Color('aa8054'))
	var nameplate := Label.new()
	nameplate.text = title
	_label(plaque,nameplate,Rect2(27,4,286,34),22,CREAM)
	for corner in [Vector2(12,21),Vector2(328,21)]:
		_diamond(plaque,corner,5,GOLD)
		_diamond(plaque,corner,2,Color('6b3540'))
	for i in 3:
		var y := 40+i*24
		var text_label := Label.new()
		text_label.text = VITAL_NAMES[i]
		_label(plaque,text_label,Rect2(12,y,52,21),15,CREAM)
		text_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var bar := ProgressBar.new()
		bar.position = Vector2(67,y+4)
		bar.show_percentage = false
		bar.fill_mode = ProgressBar.FILL_END_TO_BEGIN if mirrored else ProgressBar.FILL_BEGIN_TO_END
		bar.step = .01
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var track := StyleBoxFlat.new()
		track.bg_color = Color('100e18')
		track.border_color = Color('725943')
		track.set_border_width_all(1)
		track.set_corner_radius_all(2)
		bar.add_theme_stylebox_override('background',track)
		var fill := StyleBoxFlat.new()
		fill.bg_color = VITAL_COLORS[i]
		fill.border_color = VITAL_COLORS[i].lightened(.28)
		fill.border_width_top = 1
		fill.set_corner_radius_all(2)
		bar.add_theme_stylebox_override('fill',fill)
		plaque.add_child(bar)
		bar.size = Vector2(178,15)
		bars.append(bar)
		var value := Label.new()
		_label(plaque,value,Rect2(248,y,79,21),15,CREAM)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		values.append(value)
	var status := Label.new()
	_label(plaque,status,Rect2(12,115,316,24),16,GOLD)
	statuses.append(status)
	var notice := Label.new()
	_label(canvas,notice,Rect2(x,167,340,28),19,CREAM)
	feedback.append(notice)

func _update_hud(dt: float) -> void:
	var status:='35 mană'
	if gift_time>0: status='activ · %d s'%ceili(gift_time)
	elif gift_cooldown>0: status='%d s'%ceili(gift_cooldown)
	gift_label.text='Q   ·   '+GIFTS[discipline]+'   ·   '+status
	gift_label.visible=not finished
	for i in 2:
		var f := hero if i == 0 else foe
		var current := [float(f.hp),f.stamina,f.mana]
		var maximum := [float(f.max_hp),f.max_stamina,f.max_mana]
		for j in 3:
			var idx := i*3+j
			bars[idx].max_value = maximum[j]
			bars[idx].value = current[j]
			values[idx].text = '%d / %d' % [floori(current[j]),roundi(maximum[j])]
		if finished:
			statuses[i].text = ''
		elif f.power_winding():
			statuses[i].text = f.power.name
		elif f.state == 'broken':
			statuses[i].text = 'Gardă ruptă'
		elif f.state == 'parried':
			statuses[i].text = 'Dezechilibrat'
		elif f.cut_recovering():
			statuses[i].text = 'Își revine' if i == 1 else 'Îți revii'
		elif f.state == 'swing' and f.clock < f.timing().x:
			match f.attack:
				Fighter.HIGH, Fighter.COMMITTED: statuses[i].text = 'Ridică arma' if i == 1 else 'Ridici arma'
				Fighter.LOW: statuses[i].text = 'Taie jos' if i == 1 else 'Tai jos'
				_: statuses[i].text = 'Pregătește tăietura' if i == 1 else 'Pregătești tăietura'
		elif f.exhausted:
			statuses[i].text = 'Fără suflu'
		elif f.blocking():
			statuses[i].text = 'Ține garda' if i == 1 else 'Ții garda'
		elif f.ward_left > 0.0:
			statuses[i].text = 'Scut magic  •  %.1f s' % f.ward_left
		elif f.bow and f.state == 'draw' and f.clock < Fighter.DRAW_TIME:
			statuses[i].text = 'Întinzi arcul'
		elif f.bow and f.bow_cooldown > 0.0:
			statuses[i].text = 'Arc  •  %.1f s' % f.bow_cooldown
		else:
			statuses[i].text = ''
		feedback_left[i] = maxf(0.0,feedback_left[i]-dt)
		feedback[i].visible = feedback_left[i] > 0.0
