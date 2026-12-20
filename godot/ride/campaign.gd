extends 'res://campaign.gd'

const RideWorld = preload('res://ride/valley.gd')
const RideJourney = preload('res://ride/journey.gd')
const SouthAtlas = preload('res://ride/atlas.gd')
const Spring = preload('res://ride/spring.gd')
const L = preload('res://ride/layout.gd')
const HoofSample = preload('res://ride/assets/copita.wav')
var ride_world: RideWorld
var _restoring := false
const SPRING_CLEAR := 'Apa curge limpede în căuș. Spre piață poți ocoli pe la fâneață, iar spre târg drumul merge pe sub coastă.'
const SPRING_LEAVES := 'Sub fag, apa se strecoară printre frunzele adunate în căuș. Două crestături în piatră arată drumurile spre piață și spre târg.'
var _field_action: Button
var _field_target := ''
var _hoof_players: Array[AudioStreamPlayer3D] = []

func _ready() -> void:
	RideWorld.free_unbuilt(valley)
	ride_world = RideWorld.new()
	valley = ride_world
	super._ready()
	ride_world.transfer_finished.connect(_save)
	ride_world.mount_reached.connect(_mount_reached)
	for i in 4:
		var player := AudioStreamPlayer3D.new()
		player.stream = HoofSample
		player.volume_db = -8.0
		player.pitch_scale = [.96,1.04,.98,1.06][i]
		player.unit_size = 3.0
		player.max_distance = 23.0
		add_child(player)
		_hoof_players.append(player)
	ride_world.horse.hoof_contact.connect(_play_hoof)

func _play_hoof(index: int, point: Vector3) -> void:
	if muted or mode != 'walk' or not ride_world.mounted: return
	var player := _hoof_players[index]
	player.global_position = point
	player.play()

func _title() -> void:
	if is_instance_valid(ride_world.horse.model): ride_world.reset_horse(null)
	_field_target = ''
	super._title()
	_extend_story()

func _create() -> void:
	super._create()
	_extend_story()

func _extend_story() -> void:
	var extended := RideJourney.new()
	extended.data = story.data
	extended.mount_state = _parked_horse
	story = extended

func _begin() -> void:
	# Every entry (title, slots, creator, chapter fixtures) starts from the extended journey.
	if not story is RideJourney: _extend_story()
	var position_data: Variant = (story as RideJourney).country_position()
	ride_world.reset_horse(story.data.get('calare_horse'))
	ride_world.spring.restore(story.data.get(Spring.FIELD,false)==true)
	_restoring = true
	super._begin()
	_restoring = false
	ride_world.restore_position(position_data)
	_track_field('',0)
	_save()

func _save() -> bool:
	return true if _restoring or ride_world.transfer_time > 0.0 else super._save()

func _parked_horse() -> Array:
	var horse := ride_world.horse
	if L.flat(horse.position).distance_to(L.flat(L.HORSE_HOME)) < .02 and absf(horse.rotation.y)<.02: return []
	return [horse.position.x,horse.position.z,horse.rotation.y]

func _walk(note: String = '') -> void:
	super._walk(note)
	_refresh_mount_gate()
	_field_action = ui.button('',878,647,365,_interact,false,43)
	_field_action.hide()
	if not valley.region and not valley.room and valley.hero.position.z >= 9 and valley.hero.position.z < 14:
		if note.is_empty(): ui.toast('M deschide harta. Alege Drumul de fân pentru a găsi grajdul.')

func _refresh_mount_gate() -> void:
	# Re-evaluated every frame so finishing the prologue or an escort unlocks the horse at once.
	var prologue: bool = story.in_prologue()
	var escort: bool = valley.legend.escort
	ride_world.mount_available = not prologue and not escort
	if prologue: ride_world.mount_block = 'Murgul poate fi încălecat după prolog. Termină întâi Noaptea de Sânziene: urmează sarcina din stânga sus.'
	elif escort: ride_world.mount_block = 'Du-l pe Mihai acasă pe jos, apoi întoarce-te la murg.'
	else: ride_world.mount_block = ''

func _track_field(near: String, dt: float) -> void:
	_refresh_mount_gate()
	var in_country := not valley.region and not valley.room and valley.hero.position.z >= 14
	var action := ''
	if in_country:
		var prompt := ride_world.mount_prompt()
		action = prompt.get('action','')
		var stop := ride_world.country_stop()
		if action.is_empty() and not stop.is_empty(): action = L.STOPS[stop][1]
		if action.is_empty(): action = prompt.get('short','')
		if ride_world.mount_pending: action = 'Urcă pe murg'
		near = ''
	if is_instance_valid(_field_action):
		_field_action.visible = not action.is_empty()
		_field_action.text = 'E   ·   '+action
	super._track_field(near,dt)
	ui.hint.size.x = 810.0 if not action.is_empty() else 1202.0
	if not in_country: return
	if ride_world.mounted:
		ui.hint.text = 'WASD / săgeți · Hățuri    Ctrl · Pas    Shift · Galop'
	elif valley.route.is_empty():
		ui.hint.text = 'WASD / săgeți · Mers    M · Drumul de fân    Alt (Option) · Cursor'
	if valley.route.is_empty(): _field_target = ''
	if not _field_target.is_empty():
		var delta: Vector3 = valley.destination-valley.hero.position
		ui.compass.rotation = atan2(delta.x,-delta.z)+valley.yaw
		ui.compass.visible = true
		ui.info.text = '%s  ·  %d m'%[_field_target,roundi(L.flat(delta).length())]

func _interact() -> void:
	if ride_world.transfer_time > 0.0: return
	_refresh_mount_gate()
	var prompt := ride_world.mount_prompt()
	if prompt.has('action') and not ride_world.mounted and ride_world.interaction().is_empty():
		if ride_world.mount_pending: return
		if ride_world.approach_mount():
			ui.toast('Mergi lângă șa. Urci singur când ajungi; orice tastă de mers te oprește.')
		else:
			ui.toast('Lângă murg nu e loc liber pentru urcat. Ocolește-l sau mută-te pe drum.')
		return
	if not ride_world.interaction().is_empty():
		_toggle_mount()
		return
	var stop := ride_world.country_stop()
	if stop.is_empty() and prompt.has('reason'):
		ui.toast(prompt.reason)
		return
	_interact_stop_or_field(stop)

func _mount_reached(ready: bool) -> void:
	if mode != 'walk': return
	if ready: _toggle_mount()
	else: ui.toast('Drumul spre șa s-a blocat. Apasă din nou E lângă murg.')

func _toggle_mount() -> void:
	var was_mounted := ride_world.mounted
	if ride_world.toggle_mount():
		if was_mounted:
			var at_gate := L.flat(valley.hero.position).distance_to(SouthAtlas.PARK[0])<2.1 or L.flat(valley.hero.position).distance_to(SouthAtlas.PARK[1])<2.1
			ui.toast('Treci pe jos prin poartă. Drumul se vede și pe hartă.' if at_gate else 'Murgul rămâne aici.')
		else:
			ui.toast('Ctrl pentru pas, Shift pentru galop. Oprește calul ca să cobori.')
		_field_target = ''
		_save()
	else:
		ui.toast('Oprește murgul înainte să cobori.' if ride_world.horse.speed>.20 else 'Caută loc liber lângă cal.')

func _interact_stop_or_field(stop: String) -> void:
	if not stop.is_empty():
		var row: Array = L.STOPS[stop]
		if stop == 'calare_grajd':
			valley.villagers[stop] = ride_world.ride_ground.country.farm.villager
			valley.nearby = stop
		if stop == 'calare_izvor':
			_spring_dialogue()
		else:
			_read_stop(row[1],row[2])
		if stop == 'calare_grajd':
			valley.villagers.erase(stop)
			valley.nearby = ''
		return
	if not valley.region and not valley.room and valley.hero.position.z >= 14:
		ui.toast(_far_hint())
		return
	super._interact()

func _far_hint() -> String:
	var offset := L.flat(ride_world.horse.position-valley.hero.position)
	var metres := roundi(offset.length())
	if metres > 40 or ride_world.mounted: return 'Aici nu e nimic de făcut. Deschide harta cu M: acolo sunt murgul, Grigore și popasurile.'
	if not ride_world.mount_available and not ride_world.mount_block.is_empty(): return ride_world.mount_block
	return 'Murgul e la %d m. Apropie-te de el; când jos în dreapta scrie „E · Urcă pe murg”, apasă E.'%metres

func _pause() -> void:
	if ride_world.transfer_time > 0.0:
		ride_world._advance_transfer(ride_world.TRANSFER_SECONDS)
	super._pause()

func _fight() -> void:
	# Never carry a seat transfer or a walk to the saddle into a duel.
	if ride_world.transfer_time > 0.0: ride_world._advance_transfer(ride_world.TRANSFER_SECONDS)
	ride_world.cancel_mount_approach()
	super._fight()

func _draw_weapon() -> void:
	if ride_world.mounted or ride_world.transfer_time > 0.0:
		ui.toast('Coboară din șa înainte să scoți arma.')
		return
	super._draw_weapon()

func _unhandled_key_input(event: InputEvent) -> void:
	if mode=='walk' and event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_KP_ENTER:
		_interact()
		get_viewport().set_input_as_handled()
		return
	super._unhandled_key_input(event)

func _map() -> void:
	if not valley.region and not valley.room and valley.hero.position.z >= 14:
		_south_map()
	else:
		_classic_map()

func _classic_map() -> void:
	super._map()
	if not valley.region and not valley.room: _map_link()

func _map_link() -> void:
	# The inherited tabs redraw the page. Put the southern-sheet link back on each.
	for button in ui.actions:
		if button.text in ['Valea și plaiul','Codrul care șoptește']:
			button.pressed.connect(_map_link,CONNECT_DEFERRED | CONNECT_ONE_SHOT)
	ui.button('Drumul de fân',36,648,200,_south_map,false,41)

func _south_map() -> void:
	_screen('map')
	SouthAtlas.show_map(ui,ride_world,_route,_classic_map,_resume_exploration)

func _help() -> void:
	super._help()
	ui.button('Drumul de fân și călăria',91,526,456,_ride_help,false,45)

func _ride_help() -> void:
	_screen('help')
	ui.open_panel('Drumul de fân','Cum se joacă')
	ui.text('Din vale, deschide harta cu M și alege Drumul de fân. Grajdul lui Grigore e dincolo de zid. După prolog, apropie-te de murg din orice parte. Când jos în dreapta scrie „E · Urcă pe murg”, apasă E sau Enter: eroul trece singur lângă șa și urcă.\n\nȚine hățurile cu WASD sau săgețile. Ctrl pentru pas, Shift pentru galop; altfel calul merge la trap. Lasă tastele și apasă E când calul s-a oprit.\n\nLa izvor și la ambele treceri către sat, coboară și continuă pe jos.',91,174,457,354,20,ui.BONE)
	ui.button('Înapoi',91,583,456,_help_from_ride,true)

func _help_from_ride() -> void:
	mode = 'title' if return_to_title else 'pause'
	_help()

# On foot, end the market return past the two conifers at the gap's inner mouth. Their view
# occluders cover the old end point, where the lens collapsed to a top-down view in most directions.
const WALK_IN := [Vector2(0,-1.25), Vector2(0,-4.0)]

func _route(id: String) -> bool:
	var gate := SouthAtlas.RETURN_IDS.find(id)
	if not L.STOPS.has(id) and gate < 0:
		if ride_world.mounted:
			if mode!='walk': _walk()
			ui.toast('Alege o trecere de pe planșa Drumul de fân. Intrarea în sat se face pe jos.')
			return false
		_field_target = ''
		return super._route(id)
	if valley.room or valley.region: return false
	if mode!='walk': _walk()
	var q: Vector2
	var label: String
	if gate >= 0:
		q = SouthAtlas.PARK[gate] if ride_world.mounted else L.GATES[gate]+WALK_IN[gate]
		label = SouthAtlas.NAMES[gate]
	else:
		q = L.STOPS[id][0]
		label = L.STOPS[id][1]
		if ride_world.mounted: q = SouthAtlas.APPROACH[id]
		elif id == 'calare_grajd': q = Vector2(7.7,32.8)
	valley.route.clear()
	_field_target = ''
	if valley.plot(L.point(q),true):
		_field_target = label
		return true
	ui.toast('Drumul e blocat. Fă loc și încearcă din nou.')
	return false

func _read_stop(speaker: String, words: String, next := Callable()) -> void:
	_dialogue({'speaker':speaker, 'words':words, 'voice_speaker':stop_voice(speaker)},false,'',next)

# Grigore speaks for himself at the stable. Every other stop caption names a place: the narrator reads it.
static func stop_voice(speaker: String) -> String:
	for row in L.STOPS.values():
		if row[1]==speaker: return speaker if row==L.STOPS.calare_grajd else ''
	return speaker

func _spring_dialogue() -> void:
	var name: String = L.STOPS.calare_izvor[1]
	if story.data.get(Spring.FIELD,false)==true:
		_read_stop(name,SPRING_CLEAR)
		return
	_read_stop(name,SPRING_LEAVES,_clear_spring)
	ui.actions[0].text = 'Dă frunzele la o parte   ·   Enter'
	ui.actions[0].size.x = 451
	ui.button('Lasă izvorul așa',642,602,450,_walk)

func _clear_spring() -> void:
	var previous: Variant = story.data.get(Spring.FIELD)
	story.data[Spring.FIELD] = true
	if not _save():
		if previous == null: story.data.erase(Spring.FIELD)
		else: story.data[Spring.FIELD] = previous
		_walk('Nu am putut salva schimbarea. Încearcă din nou.')
		return
	ride_world.spring.restore(true)
	_walk('Ai scos frunzele din căuș. Apa curge din nou limpede.')

func _read_aloud(speaker: String, words: String) -> void:
	super._read_aloud(stop_voice(speaker),words)
