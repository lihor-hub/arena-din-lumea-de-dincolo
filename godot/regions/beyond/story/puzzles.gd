extends RefCounted
## Story-owned boards for the forgotten village: the reversed well and the names board.
## Wire once in Campaign._open_bell_event, after Bells.at_site and before generic dialogue:
##   if BeyondPuzzles.try_start(self,id): return
## A solved board resolves its event through Campaign._resolve_bell, so saving and signals stay shared.
## The loom (beyond.table) and the crossing (beyond.parley) belong to the interactions lane.

const BoardView = preload('res://regions/copper/story/board_view.gd')
const Well = preload('res://regions/beyond/story/well.gd')
const Wall = preload('res://regions/beyond/story/wall.gd')
const F = preload('res://regions/beyond/story/facts.gd')
const BOARDS := ['beyond.well','beyond.wall']
const MODE := 'bell_activity'

static func sim(id: String, data: Dictionary = {}) -> RefCounted:
	match id:
		'beyond.well': return Well.new()
		'beyond.wall': return Wall.new(F.signs_known(F.events(data)))
	return null

static func try_start(game: Node, id: String) -> bool:
	if not id in BOARDS or game.mode!='walk': return false
	var catalog: Script = game.Bells
	var data: Dictionary = game.story.data
	if not catalog.available(data,id) or catalog.event(id).at!=game.valley.nearby: return false
	if catalog.site_address(catalog.event(id).at)!=[data.bells.region,data.bells.floor]: return false
	game._screen(MODE)
	var view: Control = BoardView.new()
	view.sim=sim(id,data)
	view.intro=catalog.page(data,id)
	var kicker: String = game.valley.region.spec.name if game.valley.region else 'Tărâmul Celălalt'
	view.build(game.ui,func(_answer: int): game._resolve_bell(id,0),game._walk,kicker)
	return true
