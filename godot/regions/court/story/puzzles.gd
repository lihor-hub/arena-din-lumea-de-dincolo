extends RefCounted
## Story-owned hands-on clue boards. Wire once in Campaign._interact_bells, before the stock dialogue:
##   if CourtPuzzles.try_start(self,id): return true
## A solved board resolves its event through Campaign._resolve_bell, so saving and signals stay shared.

const SignsView = preload('res://regions/court/story/signs_view.gd')
const CradleView = preload('res://regions/court/story/cradle_view.gd')
const BOARDS := {'court.habits': SignsView,'court.cradle': CradleView}
const MODE := 'court_story'

static func try_start(game: Node, id: String) -> bool:
	if not BOARDS.has(id) or game.mode!='walk': return false
	var catalog: Script = game.Bells
	var data: Dictionary = game.story.data
	if not catalog.available(data,id) or catalog.event(id).at!=game.valley.nearby: return false
	game._screen(MODE)
	var view: Control = BOARDS[id].new()
	view.build(game.ui,func(): game._resolve_bell(id,0),game._walk)
	return true
