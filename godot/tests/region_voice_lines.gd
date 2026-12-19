extends RefCounted
## Enumerate the runtime page builders, not hand-copied subtitle text. Each group varies
## only the facts its text reads; -1 clears a fact (old saves/unfinished optional arcs).
const Bells = preload('res://regions/catalog.gd')
const CourtVoices = preload('res://regions/court/story/voices.gd')
const CopperVoices = preload('res://regions/copper/story/voices.gd')
const Homecoming = preload('res://regions/beyond/story/homecoming.gd')
const BeyondVoices = preload('res://regions/beyond/people/voices.gd')
const GlassVoices = preload('res://regions/glass/people/voices.gd')
const GlassProfiles = preload('res://regions/glass/people/profiles.gd')

const GLASS := {
	'shelter':['bronze'], 'ilinca':['c19','plate','court.verdict','court.belfry','court.ilinca'], 'dobra':['glass.ruxandra'],
	'reflection':['plate','glass.ruxandra'], 'keepsake':['glass.ruxandra','c19'],
	'ascent':['bronze','glass.keepsake','c19','glass.hospice'], 'pass_guard':['court.watch','court.verdict'], 'cairn':['lake','copper.petru','court.verdict'],
	'guardian':['glass.veta'], 'shift':['glass.nistor'], 'tally':['glass.nistor'],
	'luca':['copper.forge','plate','glass.keepsake','c19'], 'costea':['court.verdict','d15'],
	'brothers':[], # Independent line branches: see GLASS_BROTHERS below.
	'gavril':['glass.pass_guard','glass.mine_guard'], 'petru':['lake'],
	'signal':['glass.guardian','glass.ruxandra'], 'lamp':['glass.guardian','glass.veta','glass.pass_guard','glass.mine_guard','glass.signal'],
}
const GLASS_BROTHERS := [['glass.shift','glass.tally'],['glass.guardian','glass.veta','glass.costea','plate'],
	['glass.nistor','court.ilinca','court.belfry','court.verdict'],['copper.brothers','plate']]
const BEYOND := {
	'threshold':['plate','glass.brothers','blood','lake','copper.petru'],
	'name':['vow'], 'table':['glass.keepsake','glass.brothers','glass.ruxandra'], 'sluice':['beyond.promise','glass.brothers'], 'wall':['glass.brothers','beyond.promise'],
	'life':['glass.brothers','beyond.promise','beyond.cradle','beyond.sanziana'], 'death':['beyond.iovan'],
	'bell':['beyond.promise','glass.brothers'], 'vigil':['glass.costea','beyond.death','beyond.smaranda','court.verdict','court.farewell','plate','glass.ascent','glass.ruxandra'],
	'parley':['beyond.bell','c17','plate','copper.forge','glass.nistor','glass.shift','glass.tally','glass.brothers','glass.ruxandra'], 'petru':['lake'], 'spindle':['court.habits'], 'cradle':['song'],
	'fartatul':['glass.brothers','beyond.sluice','copper.brothers','copper.sheet'], 'nefartatul':['glass.brothers','beyond.wall','plate'],
	'dawn':['beyond.life','beyond.bell','beyond.ignat'], 'brothers':['beyond.bell','glass.brothers','valley.oath','beyond.parley'],
	'lucaafter':['beyond.life'], 'achim':['copper.achim','plate'], 'veta':['glass.veta','glass.guardian'],
	'sima':['glass.signal'], 'sanziana':['court.godchild','court.pie'],
	'smaranda':['beyond.vigil','valley.oath'], 'iovan':['court.belfry','plate'],
}
const HOME := {
	'valley.reunion':['beyond.name'], 'valley.sanda':['court.watch'],
	'valley.lucahome':['c17','beyond.vigil','plate','copper.lucanote','copper.forge'],
	'valley.oath':['plate','beyond.parley','beyond.life','c19'],
	'valley.after':['valley.oath','plate','c17','beyond.parley','payment','court.ilinca','copper.copies','copper.achim'],
}
const STOPS := {
	'mill':['valley.oath','beyond.life','beyond.bell','beyond.death','beyond.parley','payment','vow','d1'],
	'hamlet':['valley.oath','beyond.life','beyond.promise','beyond.spindle'],
	'forge':['valley.oath','beyond.death','beyond.ignat','beyond.toma','payment'],
	'toader':['valley.oath','beyond.life','beyond.bell','beyond.parley'],
	'grave':['valley.oath','beyond.death'], 'ruts':['beyond.life','beyond.cradle'],
	'manor':['beyond.life'], 'bridge':['valley.oath','payment','beyond.death'], 'lodge':['song','beyond.petru'],
}
const COURT_AMBIENT := {
	'mircea':['c9'], 'costea':['d15','court.farewell'], 'ilinca':['c19','court.watch'], 'watch':['c19','court.watch'],
	'stanca':['court.verdict','court.watch'], 'dinu':['d15'], 'iana':['court.watch'], 'sava':['court.watch'],
	'beds':['court.vochita'], 'keys':['court.nae'], 'bell_guardian':['court.belfry'], 'cell':['court.verdict','court.testimony','court.rebuttal'],
}
const COPPER_AMBIENT := {
	'toll':['valley.oath','payment','beyond.parley','copper.join'], 'forge':['valley.oath','payment','glass.luca','copper.forge'],
	'wheel':['copper.sluice'], 'watch':['copper.convoy','copper.achim','plate','copper.cast'], 'workers':['copper.sluice','copper.ilinca','copper.tudora','copper.forge','copper.guardian'],
	'silt':['copper.sluice'], 'shelter':['copper.convoy','copper.achim','copper.sheet','copper.obste','copper.cast'],
	'names':['c19','court.watch','glass.luca','valley.oath','payment'], 'trail':['d15','copper.trail'],
	'petru':['lake','copper.petru','copper.petruvoice'],
}
const BEYOND_AMBIENT := {
	'threshold':['valley.oath'], 'table':['c19','valley.oath'], 'sanziana':['valley.oath','glass.gavril'],
	'smaranda':['beyond.vigil'], 'iovan':['beyond.parley'], 'achim':['valley.oath','payment'],
	'fartatul':['beyond.fartatul'], 'nefartatul':['beyond.nefartatul'], 'parley':['beyond.parley'],
}

static func base() -> Dictionary:
	return {'vow':-1,'choices':{},'decisions':{},'answers':[],'pledges':[],'bronze':-1,'style':0,'gold':0,
		'forest':0,'oath':0,'bells':{'active':true,'tracking':true,'events':{}}}

static func variants(dims: Array, visit: Callable, data: Dictionary, i := 0) -> void:
	if i==dims.size():
		visit.call(data)
		return
	var dim: String = dims[i]
	var step := Bells.event(dim)
	var values: Array = range(-1,step.get('choices',['']).size())
	match dim:
		'plate': values=[-1,0,1,2,3]
		'bronze','vow','c9','c17','c19','d1','d15','lake','blood': values=[-1,0,1]
		'song': values=[-1,0,1,2]
		'payment': values=[0,1]
		'style': values=[0,1,2]
	for v in values:
		var d := data.duplicate(true)
		var r: Dictionary = d.bells.events
		match dim:
			'plate':
				if v>=0: r['copper.sheet']=0
				if v in [0,1,2]: r['copper.obste']=v
				if v==3: r.merge({'copper.convoy':0,'copper.braces':1,'copper.sluice':0},true)
			'bronze','vow','style': d[dim]=v
			'c9','c17','c19':
				if v>=0: d.choices[dim.substr(1)]=v
			'd1','d15':
				if v>=0: d.decisions[dim.substr(1)]=v
			'lake': d.answers=[] if v<0 else [v,0]
			'blood': d.pledges=[] if v<0 else [0,v]
			'payment': d.bells.kept_achim_payment=v==1
			'song':
				d.forest=preload('res://forest_tale.gd').STEPS.size()
				d.oath=preload('res://oath_tale.gd').STEPS.size()
				d.answers=[1 if v==2 else 0,0] if v>=0 else []
				d.pledges=[0,0 if v==1 else 1]
			_:
				if v>=0: r[dim]=v
				else: r.erase(dim)
		variants(dims,visit,d,i+1)

static func emit(page: Dictionary, add: Callable) -> void:
	for line in page.get('lead_in',[]): emit(line,add)
	if page.has('words'): add.call(page.get('speaker',''),page.words)

static func collect(add: Callable) -> void:
	for bank in [CourtVoices.bank(),CopperVoices.bank()]:
		for row in bank: add.call(row.speaker,row.words)
	# Nae has a distinct line on the paid route as well as pie and empty purse.
	var rich := base()
	rich.gold=5
	emit(Bells.REGIONS.court.story.page('court.nae',rich),add)
	for id in Bells.Opening.EVENTS:
		variants(['c17','c19','vow'],func(d): emit(Bells.Opening.page(id,d),add),base())
	for region in ['glass','beyond']:
		var story: Script = Bells.REGIONS[region].story
		for id in story.EVENTS:
			var dims: Array = (GLASS if region=='glass' else BEYOND).get(id.get_slice('.',1),[])
			var modern := base()
			modern.bells.events[story.MARKER]=0
			if region=='beyond': modern.bells.events.merge({'glass.ruxandra':0,'glass.brothers':0})
			# Separate permutations for the legacy builders (no expansion marker).
			var legacy := base()
			legacy.bells.events['glass.reflection' if region=='glass' else 'beyond.threshold']=0
			if region=='beyond': legacy.bells.events.merge({'glass.brothers':0,'beyond.table':0})
			variants(dims,func(d):
				emit(story.page(id,d),add)
				for answer in Bells.choices(story.EVENTS[id]):
					d.bells.events[id]=answer
					for line in story.reaction(id,answer,d): emit(line,add)
				d.bells.events.erase(id),modern)
			variants(dims,func(d): emit(story.page(id,d),add),legacy)
			if id=='glass.brothers':
				for group in GLASS_BROTHERS:
					variants(group,func(d): emit(story.page(id,d),add),modern)
					variants(group,func(d): emit(story.page(id,d),add),legacy)
	for id in HOME:
		for legacy in [false,true]:
			var home := base()
			home.bells.events.merge({'beyond.threshold':0,'beyond.name':0,'court.watch':0,'copper.forge':0})
			if not legacy: home.bells.events["beyond.well"]=0
			variants(HOME[id],func(d):
				# Legacy saves admitted at this point always have these entries.
				for key in ['beyond.name','court.watch','copper.forge','valley.oath']:
					if not d.bells.events.has(key): d.bells.events[key]=0
				emit(Bells.Home.page(id,d),add),home)
	for site in STOPS:
		var home := base()
		home.bells.events.merge({'beyond.well':0,'beyond.bell':0,'valley.oath':0,'beyond.vigil':0})
		variants(STOPS[site],func(d):
			if not d.bells.events.has('beyond.bell'): d.bells.events['beyond.bell']=0
			emit(Homecoming.stop(site,d),add),home)
	# Copper's water board intro calls the lane directly, not the catalog fallback.
	variants(['copper.convoy','copper.braces'],func(d): emit(Bells.REGIONS.copper.inspect.page('copper.sluice',d),add),base())
	ambient(add)
	for id in Bells.Cases.events: emit(Bells.Cases.page(id),add)
	for id in Bells.Cases.CASES:
		for answer in 2:
			emit(Bells.Cases.consequence(id,answer),add)
			emit(Bells.Cases.report(id,answer),add)
	for id in Bells.Relay.PAGES: emit(Bells.Relay.page(id),add)
	for id in Bells.Relay.START:
		for line in Bells.Relay.lead(id,{}): emit(line,add)
	for id in Bells.Relay.DELIVERY:
		for answer in 2:
			for line in Bells.Relay.lead(id,{Bells.Relay.DELIVERY[id][0]:answer}): emit(line,add)
	for oath in 3:
		for supply in 2:
			for exit in 2:
				var d := base()
				d.bells.events={'valley.oath':oath,'valley.winter':supply,'beyond.winter':exit,'valley.winter_yard':exit}
				for id in Bells.Winter.EVENTS: emit(Bells.Winter.page(id,d),add)
	variants(['d1'],func(d): emit(Bells.Winter.page('valley.winter',d),add),base())
	var petru: Script=Bells.REGIONS.beyond.story.Scenes
	variants(['song'],func(d): emit(petru._petru_at_vigil(d),add),base())
	for answer in 2:
		for line in petru.vigil_testaments({'glass.brothers':answer}): emit(line,add)
	for year_step in [0,10,11]:
		var d := base()
		d.forest=year_step
		for lake in [0,1]:
			d.answers=[lake,0]
			emit(petru._petru_at_vigil(d),add)

static func ambient(add: Callable) -> void:
	for region in Bells.REGIONS:
		var spec: Dictionary = Bells.REGIONS[region]
		for floor in spec.world.FLOORS.values():
			for id in floor.sites:
				var dims: Array = { 'court':COURT_AMBIENT, 'copper':COPPER_AMBIENT, 'beyond':BEYOND_AMBIENT }.get(region,{}).get(id.get_slice('.',1),[])
				var data := base()
				if region=='beyond':
					var cast := {}
					for speaker in ['Luca','Ilinca','Mărioara','Smaranda','Costea','Achim','Veta','Sima','Fârtatul','Nefârtatul']:
						cast[speaker]=['',id]
					variants(dims,func(d):
						emit(BeyondVoices.ambient(id,d,cast),add)
						emit(BeyondVoices.ambient(id,d,{'Ilinca':['',id],'Smaranda':['',id]}),add),data)
				elif region!='glass':
					variants(dims,func(d): emit(spec.people.ambient_page(id,d),add),data)
					if region=='court': emit(spec.world.inspect(id),add)
					if region=='copper' and id=='copper.petru':
						for lake in [0,1]: for clay in [0,1]:
							data.answers=[lake,clay]
							data.bells.events.merge({'copper.petru':0,'copper.petruvoice':0})
							emit(spec.people.page('copper.petruvoice',data),add)
	var profiles := {
		GlassProfiles.GUIDE:['bronze','glass.signal','glass.luca','glass.pass_guard','glass.reflection'],
		GlassProfiles.KEEPER:['beyond.veta','glass.veta','valley.oath','glass.mine_guard','glass.pass_guard'],
		GlassProfiles.MINER:['glass.mine_guard','glass.nistor'],
		GlassProfiles.RESCUED:['beyond.sima','glass.mine_guard','glass.pass_guard'],
		'Ilinca':['c19','court.watch','glass.luca'], 'Luca':['glass.luca','copper.forge','glass.brothers'],
		'Costea':['glass.costea','glass.cairn'], GlassProfiles.PETRU:['lake','glass.luca'],
		'Fârtatul':['glass.brothers'], 'Nefârtatul':['glass.brothers'],
	}
	for speaker in profiles:
		for site in (['glass.ledge','glass.signal',''] if speaker==GlassProfiles.GUIDE else ['']):
			variants(profiles[speaker],func(d): add.call(speaker,GlassVoices.ambient(speaker,d,d.bells.events,site)),base())
