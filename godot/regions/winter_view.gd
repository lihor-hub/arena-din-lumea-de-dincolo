extends 'res://regions/court/interactions/table.gd'
## Untimed relay. Only a tested, sealed disposition is written to the story.

var plan: Dictionary
var done := 0
var choice := -1
var feedback := ''
var tools: Array[Button] = []
var result: Label

func build(folio: CanvasLayer, resolved: Callable, closed: Callable, kicker: String) -> void:
	super.build(folio,resolved,closed,kicker)
	open(_lay_out)

func _lay_out() -> void:
	clear_surface()
	label(surface,'Lucrarea',21,9,1080,35,20,GOLD)
	label(surface,'Alege o singură încheiere',21,128,1080,35,20,GOLD)
	for i in 5:
		var width:=355 if i<3 else 540
		var x:=21+(width+24)*(i if i<3 else i-3)
		tools.append(button(surface,'%d · %s'%[i+1,plan.labels[i]],x,52 if i<3 else 172,width,60,_use.bind(i)))
	result=label(surface,'',21,238,1110,48,21,AQUA)
	label(surface,'Lucrează cu 1–5 sau clic. E pecetluiește. R reia fără să schimbe salvarea.',21,291,1110,81,20,BONE)
	refresh()

func refresh() -> void:
	if tools.is_empty(): return
	heading.text=plan.title
	brief.text=plan.brief
	for i in tools.size():
		tools[i].disabled=choice>=0 or (done & (1<<i))!=0
	result.text='Ales: '+plan.labels[choice+3] if choice>=0 else ''
	notice.text=feedback if not feedback.is_empty() else ('Citește rânduiala. Fiecare unealtă se folosește o singură dată.' if help_on else '')
	action.text='E · Pecetluiește lucrarea'
	action.disabled=choice<0

func _use(index: int) -> void:
	if choice>=0 or (done & (1<<index))!=0: return
	var required: int=plan.needs[index]
	if (required & done)!=required:
		feedback=plan.hints[index]
	else:
		feedback=''
		if index<3: done|=1<<index
		else: choice=index-3
	refresh()

func act() -> void:
	if choice>=0: resolve(choice)

func reset_current() -> void:
	done=0
	choice=-1
	feedback=''
	refresh()

func key_action(key: Key) -> bool:
	if key==KEY_E: act()
	elif key>=KEY_1 and key<=KEY_5: _use(key-KEY_1)
	else: return false
	return true
