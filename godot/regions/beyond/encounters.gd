extends RefCounted

const Copper = preload('res://regions/copper/story/facts.gd')
const Glass = preload('res://regions/glass/story.gd')
const Cases = preload('res://regions/beyond/encounters/cases.gd')
const Bout = preload('res://regions/beyond/encounters/bout.gd')
const BOUTS := {
	'beyond.pages': 'ledger',
	'beyond.sluice': 'sluice',
	'beyond.bell': 'zmeu',
}


static func page(id: String, data: Dictionary) -> Dictionary:
	if BOUTS.has(id): return page_for(BOUTS[id])
	if id=='beyond.parley':
		var channel := 'Rada vine cu răbojul. Nu-mi trebuie mâini legate de sapă: plătesc fiecare zi și omul pleacă atunci când vrea.'
		if data.bells.events.get('copper.forge',0)==1: channel='Cât despre aramă, fără foaia Radei nu ne mai știm toate datoriile. Le punem de azi din nou la vedere, cu leafă și cu ziua socotită.'
		var watch := 'Dacă vreți strajă, Iovan scoate cuiul și Luca croiește un zăvor de la capăt. Eu pun omul de schimb.'
		if data.bells.events.get('copper.forge',0)==1: watch='La strajă putem pune turnătura voastră la zăvor. Iovan o potrivește, eu pun omul de schimb.'
		if Copper.echoes(data).get('watch_tongue',false): watch='Limba din luncă a chemat prima strajă. Luca și Iovan pot pune la punct zăvorul pentru al doilea schimb. Atunci vin și eu cu omul meu.'
		if data.choices.get('17')==1: watch+=' Poarta rămâne în piatră. Schimbul se face pe ambele fețe ale zidului.'
		var glass := Glass.echoes(data)
		var lead: Array = []
		if not glass.get('legacy',true):
			var debt := 'Frații ți-au spus de cei doisprezece. Eu le-am ținut drumul închis, cât am crezut că mai pot scoate aramă din galeria de jos.'
			if glass.shift_read: debt='La răsuflătoare ți-am spus câți au fost. Unul a lăsat pâinea pe traversă. Nu eu am pus-o acolo. Eu le-am ținut drumul închis.'
			lead.append({'speaker':'Zmeul cel Bătrân','words':debt+' Sânziana mi-a cerut să mă așez, că-i fac umbră. M-am așezat. Dacă ea a putut să-mi spună nu, și ai mei trebuie să poată.'})
			if glass.nistor=='closed':
				channel='Nistor ține galeria închisă. Dacă alegi arama, plătesc la zi pentru ce scoate Rada din zgură, la lumină. De troliu nu se atinge nimeni.'
			elif glass.nistor=='paid':
				channel='Cu Nistor pun plata pe masă și câte un om la fiecare capăt. Când nu răspunde cel de la ieșire, se oprește lucrul până ies toți.'
		var opening := 'Sânziana mi-a cerut să mă așez, că-i fac umbră. M-am așezat. Dacă ea a putut să-mi spună nu, și ai mei trebuie să poată. ' if lead.is_empty() else ''
		return {'speaker':'Zmeul cel Bătrân','words':opening+channel+' '+watch+' Pe care o duci la obște?','lead_in':lead}

	if id != 'beyond.name': return {}
	if not data.bells.events.has('beyond.well'):
		return {'speaker':'Mărioara','words':'Fă-mi loc lângă tine. Firul albastru îl țin eu, tu ține capătul celălalt. Când am tras ultima dată, mi se spusese să fac loc unei fete care n-o să mai vină. Eram eu? Mărioara. Ia uite ce M urât fac. Acum știu că-i al meu.'}
	return {'speaker':'Mărioara','words':'Am început un M și mi s-a oprit mâna. Nu-mi spune tu ce vine după el. Pe prispa Sânzianei mă strigă „fata cu șorțul”. Pe mine cum mă striga mama? Stai cu mine până-mi vine vocea ei.'}

static func page_for(key: String) -> Dictionary:
	var spec: Dictionary = Cases.CASES.get(key,{})
	return {} if spec.is_empty() else {'speaker':spec.speaker,'words':spec.words}

static func make_bout(id: String, data: Dictionary, override: String = '') -> Node3D:
	var key: String = BOUTS.get(id,'') if override.is_empty() else override
	if not Cases.CASES.has(key): return null
	var fight := Bout.new()
	fight.configure(key,data)
	return fight

static func reward_for(id: String, event: Dictionary, answer: int) -> int:
	if not id.begins_with('beyond.') or event.get('kind') != 'encounter': return 0
	if event.has('bout_rewards'): return maxi(0,event.bout_rewards.get(answer,0))
	for entry in event.get('combat',{}):
		if entry == answer or event.get('counterplay_answers',{}).get(entry,-1) == answer:
			return Cases.CASES.get(event.combat[entry],{}).get('coins',0)
	return 0

static func try_start(campaign: Node, id: String, answer: int) -> bool:
	if not id.begins_with('beyond.') or campaign.mode != 'dialogue' or campaign.bell_page != id: return false
	var catalog: Script = campaign.Bells
	var data: Dictionary = campaign.story.data
	if data.bells.region != 'beyond' or not catalog.available(data,id): return false
	var event: Dictionary = catalog.event(id)
	if event.get('kind') != 'encounter' or answer < 0 or answer >= catalog.choices(event): return false
	if catalog.site_address(event.at) != ['beyond',data.bells.floor] or campaign.valley.nearby != event.at: return false
	var key: String = event.get('combat',{}).get(answer,'')
	if key.is_empty(): return false
	var counter: int = event.get('counterplay_answers',{}).get(answer,answer)
	if counter < 0 or counter >= catalog.choices(event): return false
	var fight := make_bout(id,data,key)
	if not fight: return false
	campaign._save()
	campaign._screen('court_combat')
	campaign.remove_child(campaign.valley)
	fight.cue.connect(campaign.audio.cue)
	fight.finished.connect(_after_bout.bind(campaign,fight,id,answer),CONNECT_ONE_SHOT | CONNECT_DEFERRED)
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
	if outcome not in ['arms','counterplay'] or not catalog.available(data,id) or catalog.site_address(event.at) != [data.bells.region,data.bells.floor]:
		campaign._walk('Poți reveni când ești gata. Încercarea se reia de la început.')
		return
	if outcome == 'counterplay': answer = event.get('counterplay_answers',{}).get(answer,answer)
	campaign._resolve_bell(id,answer)
