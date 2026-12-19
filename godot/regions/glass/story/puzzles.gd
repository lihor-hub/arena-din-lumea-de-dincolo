extends RefCounted
## Story-owned boards for glass: the bolniță ledger and the Zmeu's shift board (both routes).
## Wire once in Campaign._open_bell_event, after Bells.at_site and before the Workbench:
##   if GlassPuzzles.try_start(self,id): return
## A solved board resolves its event through Campaign._resolve_bell, so saving and signals stay shared.
## The lamp, the climb and Luca's mirror belong to the interactions lane (glass/interactions.gd).

const BoardView = preload('res://regions/copper/story/board_view.gd')
const Ledger = preload('res://regions/glass/story/ledger.gd')
const Shift = preload('res://regions/glass/story/shift.gd')
const BOARDS := ['glass.ledger','glass.shift','glass.tally']
const MODE := 'bell_activity'

static func sim(id: String) -> RefCounted:
	match id:
		'glass.ledger': return Ledger.new()
		'glass.shift', 'glass.tally': return Shift.new()
	return null

static func try_start(game: Node, id: String) -> bool:
	if not id in BOARDS or game.mode!='walk': return false
	var catalog: Script = game.Bells
	var data: Dictionary = game.story.data
	if not catalog.available(data,id) or catalog.event(id).at!=game.valley.nearby: return false
	if catalog.site_address(catalog.event(id).at)!=[data.bells.region,data.bells.floor]: return false
	game._screen(MODE)
	var view: Control = BoardView.new()
	view.sim=sim(id)
	view.intro=catalog.page(data,id)
	var kicker: String = game.valley.region.spec.name if game.valley.region else 'Munții de Sticlă'
	view.build(game.ui,func(_answer: int): game._resolve_bell(id,0),game._walk,kicker)
	return true
