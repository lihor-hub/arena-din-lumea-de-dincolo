extends RefCounted

const Cases = preload("res://proofs/cases.gd")
const Marks = preload("res://proofs/marks.gd")

var selected := [-1,-1]
var cards: Array[Button] = []
var verdict_labels: Array[Label] = []
var status: Label
var aid: Label
var help_button: Button
var submit_button: Button
var hint_level := -1
var case_data: Dictionary
var testimony: String
var done: Callable
var replay: Callable
var finished := false
var verdicts := false
const VERDICTS := ['Nejudecată','Minciună','Adevăr']

func build(ui, step: Dictionary, resolved: Callable, closed: Callable, spoken: Callable) -> void:
	case_data=Cases.CASES[step.evidence]
	testimony=step.words
	verdicts=step.evidence=='iele'
	if verdicts: selected=[-1,-1,-1]
	done=resolved
	replay=spoken
	ui.box(45,34,1190,652)
	var source: String=step.speaker
	ui.text(source,76,51,1100,34,22,ui.GOLD,true)
	ui.text(case_data.question,76,87,1116,60,31,ui.BONE,true)
	if verdicts:
		for i in 3: _verdict_card(ui,i)
	else:
		for group in 2:
			ui.text(case_data.groups[group],76+568*group,153,548,39,23,ui.GOLD,true)
		for index in 4: _pair_card(ui,index)
	var instruction := "Alege câte un semn din fiecare coloană. Compară-le înainte de a verifica."
	if verdicts: instruction="Alege pe rând: adevăr, minciună sau nejudecată. Apoi verifică mărturiile."
	status=ui.text(instruction,76,454,1116,44,22,ui.AQUA)
	aid=ui.text("",76,502,1116,101,21,ui.BONE)
	submit_button=ui.button("E · Verifică dovada",76,622,280,submit,true,47)
	ui.button("R · Mărturie",366,622,232,toggle_testimony,false,47)
	help_button=ui.button("H · Indiciu",608,622,282,help,false,47)
	ui.button("Esc · Înapoi",900,622,271,closed,false,47)
	cards[0].grab_focus()

func _card(ui, index: int, x: int, y: int, width: int, height: int) -> void:
	var card: Array=case_data.cards[index]
	var label := "%d · %s"%[index+1,card[0]]
	var button: Button=ui.button("",x,y,width,choose.bind(index),false,height)
	button.toggle_mode=not verdicts
	button.tooltip_text=label+"\n"+card[1]
	button.accessibility_name=label+" · "+card[1]
	button.add_theme_stylebox_override("pressed",ui.frame(Color("#4b3430"),ui.GOLD,3))
	button.add_theme_stylebox_override("hover_pressed",ui.frame(Color("#654437"),ui.GOLD,3))
	button.add_theme_stylebox_override("focus",ui.frame(Color.TRANSPARENT,ui.AQUA,2))
	cards.append(button)

func _mark(ui, index: int, x: int, y: int, size: int) -> void:
	var icon := Marks.new()
	icon.mark=case_data.cards[index][2]
	ui.put(icon,x,y,size,size)

func _pair_card(ui, index: int) -> void:
	var card: Array=case_data.cards[index]
	var x: int=76+568*(index/2)
	var y: int=198+132*(index%2)
	_card(ui,index,x,y,548,120)
	_mark(ui,index,x+14,y+11,96)
	ui.text("%d · %s"%[index+1,card[0]],x+127,y+10,400,34,23,ui.BONE,true)
	ui.text(card[1],x+127,y+47,399,59,20,ui.BONE)

func _verdict_card(ui, index: int) -> void:
	var card: Array=case_data.cards[index]
	var x := 76+378*index
	_card(ui,index,x,170,358,272)
	_mark(ui,index,x+129,188,100)
	ui.text("%d · %s"%[index+1,card[0]],x+15,293,328,40,25,ui.GOLD,true,true)
	ui.text(card[1],x+15,336,328,50,24,ui.BONE,true,true)
	verdict_labels.append(ui.text(VERDICTS[0],x+15,388,328,38,22,ui.AQUA,false,true))

func choose(index: int) -> void:
	if finished or index>=cards.size(): return
	if verdicts:
		selected[index]=[1,-1,0][selected[index]+1]
		var verdict: String=VERDICTS[selected[index]+1]
		verdict_labels[index].text=verdict
		var card: Array=case_data.cards[index]
		cards[index].accessibility_name=card[0]+" · "+card[1]+" · "+verdict
		status.text="%s · %s"%[card[0],verdict]
		return
	var group: int=index/2
	selected[group]=index%2
	for i in cards.size():
		cards[i].set_pressed_no_signal(selected[i/2]==i%2)
	status.text="Ai ales «%s» și «%s»."%[
		case_data.cards[selected[0]][0] if selected[0]>=0 else "—",
		case_data.cards[2+selected[1]][0] if selected[1]>=0 else "—",
	]

func submit() -> void:
	if finished: return
	var contradiction := _contradiction()
	if not contradiction.is_empty():
		status.text=contradiction
		return
	finished=true
	done.call()

func _contradiction() -> String:
	if verdicts:
		if -1 in selected: return "Mai ai o mărturie fără verdict."
		if selected[0]==selected[1]: return "Prima spune că a doua minte. Cele două nu pot avea același verdict."
		if selected[2]!=selected[0]: return "A treia o susține pe prima. Cele două verdicte se contrazic."
		if selected.count(0)!=1: return "Cu verdictele astea ai prea multe minciuni. Ileana a spus că e numai una."
		return ""
	if -1 in selected: return "Alege câte un semn din fiecare coloană."
	if selected[0]!=case_data.proof[0]: return case_data.place_error
	if selected[1]!=case_data.proof[1]: return case_data.match_error
	return ""

func toggle_testimony() -> void:
	aid.text=testimony
	replay.call()

func help() -> void:
	hint_level=(hint_level+1)%case_data.hints.size()
	aid.text=case_data.hints[hint_level]
	help_button.text=["H · Încă un indiciu","H · Arată soluția","H · Primul indiciu"][hint_level]

func handle_key(key: Key) -> bool:
	match key:
		KEY_1,KEY_2,KEY_3,KEY_4: choose(key-KEY_1)
		KEY_E: submit()
		KEY_R: toggle_testimony()
		KEY_H: help()
		_: return false
	return true
