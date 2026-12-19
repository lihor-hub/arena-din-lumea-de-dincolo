extends RefCounted

const Bout = preload('res://regions/copper/encounters/bout.gd')
const Cases = preload('res://regions/copper/encounters/cases.gd')
const BOUTS := {'copper.convoy_guard':'convoy', 'copper.guardian':'guardian', 'copper.levee_guard':'levee'}

static func page(id: String, data: Dictionary) -> Dictionary:
	if BOUTS.has(id):
		var spec: Dictionary = Cases.CASES[BOUTS[id]]
		return {'speaker':spec.speaker, 'words':spec.words}
	if id != 'copper.forge': return {}
	var help := 'Ține cârligul drept, te învăț eu unde să tragi.'
	var answers: Array = data.get('answers', [])
	var pledges: Array = data.get('pledges', [])
	if data.get('oath', 0) >= 10 and pledges.size() > 1 and pledges[1] == 0 and answers.size() > 0 and answers[0] == 0:
		help = 'Așa te știu, din cântecul adus din codru. Bate-mi măsura și trag eu.'
	if answers.size() > 0 and answers[0] == 1:
		help = 'Ielele mi-au spus cum ții minte un nume spus la apă. Spune-mi când să trag.'
	return {'speaker':'Șerban, turnătorul','words':'Luca a pus peste foc o foaie cu nume, să toarne altă limbă. A luat-o din mers, când i-am strigat să se oprească, și s-a dus pe creastă. Focul ține foaia și turnătura în aceeași cumpănă. Hai să punem vatra în rânduială. După aceea hotărâm ce putem scoate. ' + help}

static func make_bout(id: String, data: Dictionary, override: String = '') -> Node3D:
	var key: String = BOUTS.get(id, '') if override.is_empty() else override
	if not Cases.CASES.has(key): return null
	var fight := Bout.new()
	fight.configure(key, data)
	return fight

static func _bout_key(id: String, event: Dictionary, answer: int) -> String:
	if event.has('combat'): return event.combat.get(answer, '')
	return BOUTS.get(id, '') if not event.has('choices') else ''

static func reward_for(id: String, event: Dictionary, answer: int) -> int:
	if not id.begins_with('copper.') or event.get('kind') != 'encounter': return 0
	if event.has('bout_rewards'): return maxi(0, event.bout_rewards.get(answer, 0))
	var combat: Dictionary = event.get('combat', {})
	for entry in combat:
		if event.get('counterplay_answers', {}).get(entry, -1) == answer:
			return Cases.CASES.get(combat[entry], {}).get('coins', 0)
	return Cases.CASES.get(_bout_key(id, event, answer), {}).get('coins', 0)

static func try_start(campaign: Node, id: String, answer: int) -> bool:
	if not id.begins_with('copper.') or campaign.mode != 'dialogue' or campaign.bell_page != id: return false
	var catalog: Script = campaign.Bells
	var data: Dictionary = campaign.story.data
	if data.bells.region != 'copper' or not catalog.available(data, id): return false
	var event: Dictionary = catalog.event(id)
	if event.get('kind') != 'encounter': return false
	if catalog.site_address(event.at) != ['copper', data.bells.floor] or campaign.valley.nearby != event.at: return false
	if answer < 0 or answer >= catalog.choices(event): return false
	var key := _bout_key(id, event, answer)
	if key.is_empty(): return false
	var fight := make_bout(id, data, key)
	if not fight: return false
	campaign._save()
	# The existing modal already hands keyboard input to the bout and keeps F2.
	campaign._screen('court_combat')
	campaign.remove_child(campaign.valley)
	fight.cue.connect(campaign.audio.cue)
	fight.finished.connect(_after_bout.bind(campaign, fight, id, answer), CONNECT_ONE_SHOT | CONNECT_DEFERRED)
	campaign.add_child(fight)
	return true

static func _after_bout(outcome: String, _coins: int, campaign: Node, fight: Node3D, id: String, answer: int) -> void:
	if not is_instance_valid(campaign) or campaign.mode != 'court_combat': return
	campaign.remove_child(fight)
	fight.queue_free()
	campaign.add_child(campaign.valley)
	var data: Dictionary = campaign.story.data
	var event: Dictionary = campaign.Bells.event(id)
	if outcome not in ['arms', 'counterplay'] or not campaign.Bells.available(data, id) or campaign.Bells.site_address(event.at) != [data.bells.region, data.bells.floor]:
		campaign._walk('Poți reveni când ești gata. Lupta se reia de la început.')
		return
	if outcome == 'counterplay': answer = event.get('counterplay_answers', {}).get(answer, answer)
	campaign._resolve_bell(id, answer)
