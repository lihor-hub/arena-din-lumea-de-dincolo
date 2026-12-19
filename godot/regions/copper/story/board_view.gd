extends 'res://regions/court/interactions/table.gd'
## A story board driven by a steps.gd simulation. Keys 1–3 or click choose, E confirms
## at the end, R restarts, H hints, Esc leaves without saving anything.

var sim: RefCounted
var buttons: Array[Button] = []
var status: Label
var diagram: Control

func build(folio: CanvasLayer, resolved: Callable, closed: Callable, kicker: String='Câmpia de Aramă') -> void:
	super.build(folio,resolved,closed,kicker)
	open(lay_board)

func lay_board() -> void:
	clear_surface()
	buttons.clear()
	status=label(surface,'',35,8,1098,96,23,BONE,true)
	diagram=Control.new()
	diagram.mouse_filter=Control.MOUSE_FILTER_IGNORE
	place(surface,diagram,85,112,998,168)
	diagram.draw.connect(func(): sim.draw(diagram,self))
	for i in 3:
		buttons.append(button(surface,'',20+382*i,300,366,68,choose.bind(i)))
	refresh()

func refresh() -> void:
	if not is_instance_valid(status): return
	heading.text=sim.title
	brief.text=sim.brief
	if not sim.warning.is_empty(): notice.text=sim.warning
	elif help_on: notice.text=sim.help()
	else: notice.text=''
	status.text=sim.prompt()
	var labels: Array = sim.options()
	for i in buttons.size():
		buttons[i].visible=i<labels.size()
		if buttons[i].visible: buttons[i].text='%d · %s'%[i+1,labels[i]]
	action.visible=sim.action_visible()
	action.text=sim.action_label()
	diagram.queue_redraw()

func choose(index: int) -> void:
	sim.choose(index)
	refresh()

func act() -> void:
	if sim.commit(): resolve(0)
	else: refresh()

func reset_current() -> void:
	sim.reset()
	refresh()

func key_action(key: Key) -> bool:
	if key==KEY_E:
		act()
		return true
	if key<KEY_1 or key>KEY_3: return false
	choose(key-KEY_1)
	return true
