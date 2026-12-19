extends RefCounted

const Bout = preload('res://regions/court/encounters/bout.gd')

# The story declares the sites, prerequisites and indexed answers.
const BOUTS := {
	'court.postern': 'postern',
	'court.ledger_guard': 'ledger',
	'court.belfry': 'bell',
}

## A story may put the stable bout key in its own event (including renamed sites).
## With no override, BOUTS provides the defaults for the three encounter pages above.
static func make_bout(id: String, data: Dictionary, override: String = '') -> Node3D:
	var key: String = BOUTS.get(id, '') if override.is_empty() else override
	if not Bout.CASES.has(key): return null
	var fight := Bout.new()
	fight.configure(key,data)
	return fight

## Derive gold from the same saved answer both when resolving and when validating.
## When a dialogue answer can also be the result of a bout, use bout_rewards to
## declare its reward explicitly. All ways to reach that answer then pay equally.
static func reward_for(id: String, event: Dictionary, answer: int) -> int:
	if not id.begins_with('court.') or event.get('kind') != 'encounter': return 0
	if event.has('bout_rewards'): return maxi(0,event.bout_rewards.get(answer,0))
	var key: String = _bout_key(id,event,answer)
	if key.is_empty(): return 0
	return Bout.CASES.get(key,{}).get('coins',0)

static func _bout_key(id: String, event: Dictionary, answer: int) -> String:
	if event.has('combat'): return event.combat.get(answer,'')
	return BOUTS.get(id,'') if not event.has('choices') else ''

## Call from Campaign._advance before resolving a court bell page.
## A choice event can specify combat: {answer_index: bout_key}; omitted answers use dialogue.
## A single-answer event with a BOUTS ID starts its default bout.
static func try_start(campaign: Node, id: String, answer: int) -> bool:
	if not id.begins_with('court.') or campaign.mode != 'dialogue' or campaign.bell_page != id: return false
	var catalog: Script = campaign.Bells
	var data: Dictionary = campaign.story.data
	var event: Dictionary = catalog.event(id)
	if not catalog.available(data,id) or data.bells.region != 'court': return false
	var at: Array = catalog.site_address(event.at)
	if at != [data.bells.region,data.bells.floor] or campaign.valley.nearby != event.at: return false
	if answer < 0 or answer >= catalog.choices(event): return false
	var key := _bout_key(id,event,answer)
	if key.is_empty(): return false
	var fight := make_bout(id,data,key)
	if not fight: return false
	campaign._save()
	campaign._screen('court_combat')
	campaign.remove_child(campaign.valley)
	fight.cue.connect(campaign.audio.cue)
	fight.finished.connect(_after_bout.bind(campaign,fight,id,answer),CONNECT_ONE_SHOT|CONNECT_DEFERRED)
	campaign.add_child(fight)
	return true

static func _after_bout(outcome: String, _coins: int, campaign: Node, fight: Node3D, id: String, answer: int) -> void:
	if not is_instance_valid(campaign) or campaign.mode != 'court_combat': return
	campaign.remove_child(fight)
	fight.queue_free()
	campaign.add_child(campaign.valley)
	var data: Dictionary = campaign.story.data
	var event: Dictionary = campaign.Bells.event(id)
	var at: Array = campaign.Bells.site_address(event.get('at',''))
	var fallback: int = event.get('resolve',{}).get('lose',-1)
	if outcome == 'retreat' or (outcome == 'defeat' and fallback<0) or not campaign.Bells.available(data,id) or at != [data.bells.region,data.bells.floor]:
		campaign._walk('Te-ai retras. Poți încerca din nou când ești gata.')
		return
	if outcome == 'counterplay': answer=event.get('counterplay_answers',{}).get(answer,answer)
	if outcome == 'defeat': answer=fallback
	campaign._resolve_bell(id,answer)
