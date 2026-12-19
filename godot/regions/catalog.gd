extends RefCounted
## Stable IDs identify sites, events and paired portal landings. Coordinates are floor-local.

const Opening = preload('res://regions/opening.gd')
const Home = preload('res://regions/return_home.gd')
const Cases = preload('res://regions/cases.gd')
const Winter = preload('res://regions/winter.gd')
const Relay = preload('res://regions/relay.gd')
const REGIONS := {
	'court': {
		'story':preload('res://regions/court/story.gd'), 'world':preload('res://regions/court/world.gd'),
		'people':preload('res://regions/court/people.gd'), 'inspect':preload('res://regions/court/interactions.gd'),
		'encounter':preload('res://regions/court/encounters.gd'),
	},
	'copper': {
		'story':preload('res://regions/copper/story.gd'), 'world':preload('res://regions/copper/world.gd'),
		'people':preload('res://regions/copper/people.gd'), 'inspect':preload('res://regions/copper/interactions.gd'),
		'encounter':preload('res://regions/copper/encounters.gd'),
	},
	'glass': {
		'story':preload('res://regions/glass/story.gd'), 'world':preload('res://regions/glass/world.gd'),
		'people':preload('res://regions/glass/people.gd'), 'inspect':preload('res://regions/glass/interactions.gd'),
		'encounter':preload('res://regions/glass/encounters.gd'),
	},
	'beyond': {
		'story':preload('res://regions/beyond/story.gd'), 'world':preload('res://regions/beyond/world.gd'),
		'people':preload('res://regions/beyond/people.gd'), 'inspect':preload('res://regions/beyond/interactions.gd'),
		'encounter':preload('res://regions/beyond/encounters.gd'),
	},
}
# A doorway pair shares an unlock. 'seal' selects the old q17 ending.
const LINKS := [
	{'doors':['market','court.entry'], 'needs':['valley.slate']},
	{'doors':['court.copper','copper.entry'], 'needs':['court.watch'], 'seal':0},
	{'doors':['well','copper.well'], 'needs':['court.watch'], 'seal':1},
	{'doors':['copper.glass','glass.entry'], 'needs':['copper.trail']},
	{'doors':['glass.beyond','beyond.entry'], 'needs':['glass.brothers']},
	{'doors':['beyond.home','square'], 'needs':['beyond.vigil']},
]

static func fresh() -> Dictionary:
	return {'active':false,'tracking':false,'events':{},'region':'valley','floor':'exterior','anchor':''}

static func floor_spec(region: String, floor: String) -> Dictionary:
	if not REGIONS.has(region): return {}
	return REGIONS[region].world.FLOORS.get(floor,{})

static func site_address(id: String) -> Array:
	if not id.contains('.'): return ['valley','exterior']
	var region:=id.get_slice('.',0)
	if REGIONS.has(region):
		for floor in REGIONS[region].world.FLOORS:
			if floor_spec(region,floor).sites.has(id): return [region,floor]
	return []

static func site_name(id: String) -> String:
	var address:=site_address(id)
	if address.is_empty() or address[0]=='valley': return ''
	return floor_spec(address[0],address[1]).sites[id][0]

static func event(id: String) -> Dictionary:
	return events_by_region.get(id.get_slice('.',0),{}).get(id,{})

static var events_by_region := _collect_events()

static func _collect_events() -> Dictionary:
	var by_region := {'valley':Opening.EVENTS.merged(Home.EVENTS)}
	for region in REGIONS: by_region[region]=REGIONS[region].story.EVENTS.duplicate()
	for extension in [Winter.EVENTS,Cases.events,Relay.EVENTS]:
		for id in extension: by_region[id.get_slice('.',0)][id]=extension[id]
	return by_region

static func events(region: String) -> Dictionary:
	return events_by_region[region]

static func meets(record: Dictionary, needs: Array) -> bool:
	for id in needs:
		if not record.has(id): return false
	return true

static func available(d: Dictionary, id: String) -> bool:
	var region:=id.get_slice('.',0)
	if REGIONS.has(region) and not Cases.events.has(id) and not Winter.EVENTS.has(id) and not Relay.EVENTS.has(id): return REGIONS[region].story.ready(d,id)
	var step:=event(id)
	return d.bells.active and not step.is_empty() and not d.bells.events.has(id) and meets(d.bells.events,step.get('needs',[]))

static func at_site(d: Dictionary, site: String) -> String:
	# Hear Lina's decision while it can still affect the sluice trial at the same site.
	if d.bells.region=='copper' and site=='copper.sluice' and available(d,'copper.flour'): return 'copper.flour'
	for id in Winter.EVENTS:
		if Winter.EVENTS[id].at==site and id.begins_with(d.bells.region+'.') and available(d,id): return id
	var regional:=events(d.bells.region)
	for id in regional:
		if regional[id].at==site and available(d,id): return id
	return ''

static func page(d: Dictionary, id: String) -> Dictionary:
	if not available(d,id): return {}
	var details:=event(id).duplicate(true)
	var region:=id.get_slice('.',0)
	if Cases.events.has(id):
		details.merge(Cases.page(id))
	elif Winter.EVENTS.has(id):
		details.merge(Winter.page(id,d))
	elif Relay.EVENTS.has(id):
		details.merge(Relay.page(id))
	elif region=='valley':
		details.merge(Home.page(id,d) if Home.EVENTS.has(id) else Opening.page(id,d),true)
	else:
		details.merge(REGIONS[region].story.page(id,d))
		var witnesses:=Cases.hearing(id,d.bells.events)
		if not witnesses.is_empty(): details.lead_in=details.get('lead_in',[])+witnesses
	var relay:=Relay.lead(id,d.bells.events)
	if not relay.is_empty(): details.lead_in=details.get('lead_in',[])+relay
	return details

static func choices(step: Dictionary) -> int:
	return step.get('choices',['']).size()

static func reward(id: String, answer: int) -> int:
	if Cases.events.has(id) or Winter.EVENTS.has(id) or Relay.EVENTS.has(id): return 0
	var region:=id.get_slice('.',0)
	return REGIONS[region].encounter.reward_for(id,event(id),answer) if REGIONS.has(region) else 0

static func portal(d: Dictionary, site: String) -> String:
	for link in LINKS:
		if site in link.doors and open(d,link): return link.doors[1-link.doors.find(site)]
	return ''

static func open(d: Dictionary, link: Dictionary) -> bool:
	return d.bells.active and meets(d.bells.events,link.needs) and (not link.has('seal') or d.choices.get('17')==link.seal)

static func route_to(d: Dictionary, site: String) -> String:
	var destination:=site_address(site)
	var start: Array = [d.bells.region,d.bells.floor]
	if destination==start: return site
	if destination.is_empty(): return ''
	var queue: Array = [[start,'']]
	var visited: Array = [start]
	while not queue.is_empty():
		var leg: Array = queue.pop_front()
		for link in LINKS:
			if not open(d,link): continue
			for i in 2:
				var door: String = link.doors[i]
				if site_address(door)!=leg[0]: continue
				var next:=site_address(link.doors[1-i])
				if next in visited: continue
				var first: String = door if leg[1].is_empty() else leg[1]
				if next==destination: return first
				visited.append(next)
				queue.append([next,first])
	return ''

static func task(d: Dictionary) -> Dictionary:
	if not d.bells.active: return {}
	for region in ['valley','court','copper','glass','beyond']:
		# Foundation saves that already made the copies keep their onward objective.
		if region=='court' and d.bells.events.has('court.watch'): continue
		for id in events(region):
			if not event(id).get('optional',false) and available(d,id):
				var step:=event(id).duplicate()
				step.chapter=Home.TITLE if Home.EVENTS.has(id) else (Opening.TITLE if region=='valley' else REGIONS[region].story.TITLE)
				step.at=route_to(d,step.at)
				return step
	if d.bells.events.has('valley.winter'):
		for id in ['beyond.winter','valley.winter_done','valley.winter_yard','valley.winter_witness']:
			if available(d,id):
				return {'chapter':'Prima iarnă','title':event(id).title,'at':route_to(d,event(id).at)}
	if d.bells.region!='valley':
		return {'chapter':Home.TITLE,'title':'Spre piața satului','at':route_to(d,'square')}
	var home: Script=REGIONS.beyond.story.Homecoming
	var title: String=home.ENDINGS.get(home.ending(d),Home.ENDS[d.bells.events['valley.oath']])
	return {'chapter':Home.TITLE,'title':title,'at':''}

static func valid(d: Dictionary, eligible: bool) -> bool:
	if not d.has('bells'): d.bells=fresh()
	if not d.bells is Dictionary: return false
	var b: Dictionary = d.bells
	if not b.get('active') is bool or not b.get('tracking') is bool or not b.get('events') is Dictionary: return false
	for field in ['region','floor','anchor']:
		if not b.get(field) is String: return false
	if not b.active: return b==fresh()
	if not eligible: return false
	for id in b.events:
		if not id is String: return false
		var step:=event(id)
		var answer=b.events[id]
		if step.is_empty() or typeof(answer) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(answer): return false
		if answer<0 or answer>=choices(step) or int(answer)!=answer or not meets(b.events,step.get('needs',[])): return false
		if id.begins_with('court.') and (step.has('route') or step.has('either')) and not REGIONS.court.story.allows(b.events,id): return false
		b.events[id]=int(answer)
	if b.has('nae_paid') and (b.nae_paid is not bool or not b.nae_paid or b.events.get('court.nae',-1)!=0): return false
	if not REGIONS.copper.story.valid(d) or not REGIONS.glass.story.valid(d) or not REGIONS.beyond.story.valid(d): return false
	if b.events.get('valley.oath',-1)==2 and not Home.can_covenant(d): return false
	if b.has('kept_achim_payment') and (b.kept_achim_payment!=true or b.kept_achim_payment is not bool or b.events.get('valley.oath',-1)!=1 or not REGIONS.copper.story.echoes(d).get('border_paid',false)): return false
	if b.events.has('beyond.lucaafter') and not Home.luca_taken(d): return false
	if b.events.has('beyond.achim') and not REGIONS.copper.story.echoes(d).get('achim_taken',false): return false
	if b.region=='valley': return b.floor=='exterior' and b.anchor.is_empty()
	if not b.tracking or site_address(b.anchor)!=[b.region,b.floor]: return false
	return not portal(d,b.anchor).is_empty()
