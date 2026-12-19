extends RefCounted
## Story-owned hands-on boards for copper: the convoy's tracks, the joined tally and the
## work at the forge after the assembly. Wire once in Campaign._interact_bells, after
## Bells.at_site and before Workbench and the stock dialogue:
##   if CopperPuzzles.try_start(self,id): return true
## A solved board resolves its event through Campaign._resolve_bell, so saving and signals stay shared.

const BoardView = preload('res://regions/copper/story/board_view.gd')
const Tally = preload('res://regions/copper/story/tally.gd')
const Tracks = preload('res://regions/copper/story/tracks.gd')
const Cast = preload('res://regions/copper/story/cast.gd')
const BOARDS := ['copper.tracks','copper.join','copper.cast']

## The simulation for a board, built from the saved record (cast follows the assembly).
static func sim(id: String, record: Dictionary) -> RefCounted:
	match id:
		'copper.tracks': return Tracks.new()
		'copper.join': return Tally.new()
		'copper.cast': return Cast.new(record)
	return null
const MODE := 'bell_activity'

static func try_start(game: Node, id: String) -> bool:
	if not id in BOARDS or game.mode!='walk': return false
	var catalog: Script = game.Bells
	var data: Dictionary = game.story.data
	if not catalog.available(data,id) or catalog.event(id).at!=game.valley.nearby: return false
	if catalog.site_address(catalog.event(id).at)!=[data.bells.region,data.bells.floor]: return false
	game._screen(MODE)
	var view: Control = BoardView.new()
	view.sim=sim(id,data.bells.events)
	view.intro=catalog.page(data,id)
	var kicker: String = game.valley.region.spec.name if game.valley.region else 'Câmpia de Aramă'
	view.build(game.ui,func(_answer: int): game._resolve_bell(id,0),game._walk,kicker)
	return true
