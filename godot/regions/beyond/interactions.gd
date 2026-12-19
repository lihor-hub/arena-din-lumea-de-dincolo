extends RefCounted

const Glass = preload('res://regions/glass/story.gd')
const Copper = preload('res://regions/copper/story/facts.gd')
const LoomView = preload('res://regions/beyond/interactions/loom_view.gd')
const Crossing = preload('res://regions/beyond/interactions/crossing.gd')
const CrossingView = preload('res://regions/beyond/interactions/crossing_view.gd')
const LOOM := 'beyond.table'
const CROSSING := 'beyond.parley'

## Call before generic dialogue in Campaign._open_bell_event (after any lead-in).
static func try_start(game: Node, id: String) -> bool:
	if id not in [LOOM,CROSSING] or game.mode!='walk' or not game.valley.region: return false
	var data: Dictionary = game.story.data
	var catalog: Script = game.Bells
	if not data.bells.tracking or data.bells.region!='beyond' or not catalog.available(data,id): return false
	# Older Beyond saves keep the dialogue-only agreement they started with.
	if catalog.REGIONS.beyond.story.Facts.legacy(data.bells.events): return false
	var step: Dictionary = catalog.event(id)
	if step.at!=game.valley.nearby or catalog.site_address(step.at)!=['beyond',data.bells.floor]: return false
	if catalog.choices(step)!=(1 if id==LOOM else 2): return false
	var view: Control
	if id==LOOM:
		view = LoomView.new()
		view.used_lamp = data.bells.events.has('glass.hospice')
	else:
		view = CrossingView.new()
		view.sim = Crossing.new(data.bells.events.has('beyond.achim'))
		view.sealed = data.choices.get('17')==1
		view.watch_tongue = Copper.echoes(data).get('watch_tongue',false)
	view.intro = catalog.page(data,id)
	game._screen('bell_activity')
	view.build(game.ui,func(answer: int): game._resolve_bell(id,answer),
		func(): game._walk('Poți relua lucrarea. Rămâne numai ce ai pecetluit.'),game.valley.region.spec.name)
	return true

static func page(id: String, data: Dictionary) -> Dictionary:
	if id!=LOOM: return {}
	var words := 'Lasă cununa lângă suveică, pe urma rotundă din praf. În lemn e scrijelită aceeași literă șchioapă ca în marginea pânzei.'
	match Glass.echoes(data).get('keepsake',''):
		'home': words+=' Pe dosul pânzei e cusut un pod. Îl recunoști din șirul scris de Ilinca, chiar dacă fata i-a pus o arcadă în plus.'
		'luca': words+=' La fierărie, Luca ținea cleștele cu degetul mare îndoit. Îți revine în minte când vezi sârma cu care e legată suveica.'
		'bond': words+=' Marginea pânzei se desface. O prinzi cu mâna ca pe foaia Ilincăi, acolo unde a scris ce vă ține împreună.'
	return {'speaker':'Masa de la război','words':words+' Dintre case vine o fată și scutură șorțul. Îți pune suveica în palmă. „Eu țin pânza. Nu trage de ea până nu-ți spun.”'}
