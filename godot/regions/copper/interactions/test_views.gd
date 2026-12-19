extends SceneTree
## Headless layout/draw smoke check, not a visual playtest.

const Folio = preload('res://folio.gd')
const Activity = preload('res://regions/copper/interactions.gd')
const WIDTH := 1280
const HEIGHT := 720
const PANEL := Rect2(27,20,1226,680)

var ui := Folio.new()
var checks := 0
var failures := 0
var seals := 0

func _initialize() -> void:
	call_deferred('run')

func check(ok: bool, note: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		push_error('FAIL '+note)

func inspect_tree(node: Node, buttons: Array[Button]) -> void:
	for child in node.get_children():
		if child is Control and not child.is_visible_in_tree(): continue
		if child is Button:
			buttons.append(child)
			check(PANEL.encloses(child.get_global_rect()),'button inside panel: '+child.text)
		elif child is Label:
			if not child.text.is_empty():
				check(PANEL.encloses(child.get_global_rect()),'text inside panel: '+child.text)
				check(child.get_line_height()*child.get_line_count()<=child.size.y+1,'text fits height: '+child.text)
		inspect_tree(child,buttons)

func layout(view: Control) -> void:
	await process_frame
	await process_frame
	var buttons: Array[Button]=[]
	inspect_tree(view,buttons)
	for a in buttons.size():
		for b in range(a+1,buttons.size()):
			check(not buttons[a].get_global_rect().intersects(buttons[b].get_global_rect()),'controls do not overlap: '+buttons[a].text+' / '+buttons[b].text)

func run() -> void:
	root.size=Vector2i(WIDTH,HEIGHT)
	root.add_child(ui)
	for id in ['copper.convoy','copper.sluice']:
		var view:=Activity.WaterView.new()
		view.intro=Activity.page(id,{})
		view.sim=Activity.Water.new(id)
		view.fitting='Două scoabe vin din podul vechi.'
		view.build(ui,func(_answer): seals+=1,ui.clear,'Câmpia de Aramă')
		await layout(view)
		view.confirm()
		if id=='copper.sluice': view.pick(0)
		view.act()
		await layout(view)
		if id=='copper.sluice': view.sim.states=[Vector4i.ZERO,Vector4i.ZERO,Vector4i.ZERO,Vector4i.ZERO,Vector4i.ZERO,Vector4i(2,4,11,0)]
		else: view.sim.states=[Vector4i.ZERO,Vector4i(2,4,2,1)]
		view.refresh()
		await layout(view)
		view.exit()
	var view:=Activity.ForgeView.new()
	view.intro={}
	view.sim=Activity.Forge.new(true)
	view.build(ui,func(_answer): seals+=1,ui.clear,'Vatra lui Șerban')
	view.toggle_help()
	await layout(view)
	for tile: Vector2i in view.tiles:
		view.sim.current.at=tile
		view.inspect_mark()
		check(view.report.get_line_height()*view.report.get_line_count()<=view.report.size.y+1,'rubbing note fits: '+str(tile))
	for result in [0,1]:
		view.sim.current.result=result
		view.refresh()
		await layout(view)
	view.exit()
	check(seals==0,'layout never resolves a story event')
	print('%d layout checks, %d failures'%[checks,failures])
	quit(int(failures>0))
