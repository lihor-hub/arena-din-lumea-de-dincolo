extends RefCounted
## Glass combat follows the regional encounter contract. Luca's page here is for the legacy workbench.

const Cases = preload('res://regions/glass/encounters/cases.gd')
const Bout = preload('res://regions/glass/encounters/bout.gd')
const BOUTS := {'glass.pass_guard': 'pass', 'glass.mine_guard': 'mine', 'glass.guardian': 'guardian'}

static func page(id: String, data: Dictionary) -> Dictionary:
	if BOUTS.has(id): return page_for(BOUTS[id])
	if id != 'glass.luca': return {}
	var reply := 'I-ai salvat foaia Radei. Mărioara m-ar fi pus s-o duc eu înapoi.'
	if data.get('bells', {}).get('events', {}).get('copper.forge', 0) == 1:
		reply = 'Ai păstrat turnătura. Când ies, o duc Radei eu însumi. Ea știe ce se mai poate scoate din ea.'
	return {'speaker':'Luca','words':'Am rămas aici să o văd cum se ceartă cu suveica. Dacă pun mâna pe ea, sticla o ia de la capăt. Îmi arăți cum scotea Mărioara firul? Acum știu că mă uit la o urmă. Mă ajuți să ies? '+reply}

static func page_for(key: String) -> Dictionary:
	var spec: Dictionary = Cases.CASES.get(key, {})
	return {} if spec.is_empty() else {'speaker': spec.speaker, 'words': spec.words}

static func make_bout(id: String, data: Dictionary, override: String = '', assisted := false) -> Node3D:
	var key: String = BOUTS.get(id, '') if override.is_empty() else override
	if not Cases.CASES.has(key): return null
	var fight := Bout.new()
	fight.configure(key, data)
	fight.assisted = assisted
	return fight

static func reward_for(id: String, event: Dictionary, answer: int) -> int:
	if not id.begins_with('glass.') or event.get('kind') != 'encounter': return 0
	if event.has('bout_rewards'): return maxi(0, event.bout_rewards.get(answer, 0))
	# Answer 2 had no payout in existing records.
	if answer == 2: return 0
	var combat: Dictionary = event.get('combat', {})
	for entry in combat:
		if event.get('counterplay_answers', {}).get(entry, -1) == answer:
			return Cases.CASES.get(combat[entry], {}).get('coins', 0)
	return Cases.CASES.get(combat.get(answer, ''), {}).get('coins', 0)

static func try_start(campaign: Node, id: String, answer: int) -> bool:
	if not id.begins_with('glass.') or campaign.mode != 'dialogue' or campaign.bell_page != id: return false
	var catalog: Script = campaign.Bells
	var data: Dictionary = campaign.story.data
	if data.bells.region != 'glass' or not catalog.available(data, id): return false
	var event: Dictionary = catalog.event(id)
	if event.get('kind') != 'encounter' or answer < 0 or answer >= catalog.choices(event): return false
	if not catalog.REGIONS.glass.story.allows_answer(data.bells.events,id,answer): return false
	if catalog.site_address(event.at) != ['glass', data.bells.floor] or campaign.valley.nearby != event.at: return false
	var key: String = event.get('combat', {}).get(answer, '')
	if key.is_empty(): return false
	var counter: int = event.get('counterplay_answers', {}).get(answer, answer)
	if counter < 0 or counter >= catalog.choices(event): return false
	var fight := make_bout(id, data, key, answer == 2)
	if not fight: return false
	campaign._save()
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
	var catalog: Script = campaign.Bells
	var event: Dictionary = catalog.event(id)
	if outcome not in ['arms', 'counterplay'] or not catalog.available(data, id) or catalog.site_address(event.at) != [data.bells.region, data.bells.floor]:
		campaign._walk('Poți reveni când ești gata. Lupta se reia de la început.')
		return
	answer = event.get('counterplay_answers', {}).get(answer, answer) if outcome == 'counterplay' else 0
	campaign._resolve_bell(id, answer)
