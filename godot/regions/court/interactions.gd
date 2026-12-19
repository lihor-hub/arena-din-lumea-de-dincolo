extends RefCounted

const BreachView = preload('res://regions/court/interactions/breach_view.gd')
const HearingView = preload('res://regions/court/interactions/hearing_view.gd')
const Hearing = preload('res://regions/court/interactions/hearing.gd')
const ANSWERS := {'court.passage':2,'court.testimony':3}

static func page(id: String, data: Dictionary) -> Dictionary:
	match id:
		'court.register':
			return {'speaker':'Pomelnicul tăcut','words':'„Clopotul Vieții, la conac. Al Morții, în cetate. Al Învoielii, în sat.” Sub ele trec anii, iar lângă câte unul stă un nume răzuit. Ultimul e întreg, în scrisul lui Mircea: „Mărioara, copila Sandei.” Cerneala e de ieri.'}
		'court.testimony':
			var answer: int = data.bells.events.get(id,-1)
			if answer>=0 and answer<Hearing.TERMS.size():
				return {'speaker':Hearing.TERMS[answer][0],'words':Hearing.TERMS[answer][2]}
	return {}

## Call before opening the stock dialogue, at the same available event and approach site.
## Both resolutions feed the existing story; neither replaces court.verdict or court.watch.
static func try_start(game: Node, id: String) -> bool:
	if not ANSWERS.has(id) or game.mode!='walk': return false
	var catalog: Script = game.Bells
	var data: Dictionary = game.story.data
	var event: Dictionary = catalog.event(id)
	if not catalog.available(data,id) or event.at!=game.valley.nearby or catalog.choices(event)!=ANSWERS[id]: return false
	if catalog.site_address(event.at)!=[data.bells.region,data.bells.floor]: return false
	game._screen('court_activity')
	var finished:=func(answer: int): game._resolve_bell(id,answer)
	var intro: Dictionary = catalog.REGIONS.court.story.page(id,data)
	if id=='court.passage':
		var view:=BreachView.new()
		view.intro=intro
		view.build(game.ui,finished,game._walk)
	else:
		var view:=HearingView.new()
		view.data=data
		view.intro=intro
		view.build(game.ui,finished,game._walk)
	return true
