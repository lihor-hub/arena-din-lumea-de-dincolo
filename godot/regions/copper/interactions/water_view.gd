extends 'res://regions/court/interactions/table.gd'

const Water = preload('res://regions/copper/interactions/water.gd')
const BED := Color('39585a')
const WATER := Color('92d3de')
const REEDS := Color('9baf83')
const GATE := Color('d29264')
const STEPS := ['−','+']

var sim: Water
var history: Label
var goal: Label
var map: Control
var valve_keys: Array[Button] = []
var plans: Array[Button] = []
var seal: Button
var fitting := ''

func build(folio: CanvasLayer, resolved: Callable, closed: Callable, kicker: String) -> void:
	super.build(folio,resolved,closed,kicker)
	utilities.append(button(self,'U · Cota anterioară',536,638,162,42,undo))
	open(lay_board)

func lay_board() -> void:
	clear_surface()
	var keys := ['A · Întărește cu aramă','D · Deschide gârla veche']
	if sim.id==Water.SLUICE:
		for i in keys.size():
			plans.append(button(surface,keys[i],20+i*568,0,550,43,pick.bind(i)))
	map=Control.new()
	map.mouse_filter=Control.MOUSE_FILTER_IGNORE
	place(surface,map,20,50,1128,187)
	map.draw.connect(draw_map)
	history=label(surface,'',20,244,1128,34,17,ASH)
	for i in 3:
		var x := 20+378*i
		button(surface,STEPS[0],x,284,48,44,turn.bind(i,-1,false))
		valve_keys.append(button(surface,'',x+55,284,258,44,turn.bind(i,1,true)))
		button(surface,STEPS[1],x+320,284,48,44,turn.bind(i,1,false))
	goal=label(surface,'',20,334,1128,53,18,BONE)
	seal=button(surface,'',695,342,453,44,seal_boards,true)
	refresh()

func summary() -> String:
	if sim.id==Water.CONVOY:
		return 'Două bătăi cu 1 în vad scot oamenii. După aceea, două cu 2 scot carul.'
	return 'La sfârșit: cel mult 2 în amonte și cel puțin 7 spre moară. Gârla cere 9 în stuf.'

func refresh() -> void:
	if not is_instance_valid(map): return
	var convoy:=sim.id==Water.CONVOY
	heading.text='Funia convoiului' if convoy else 'Stăvilarul celor două maluri'
	brief.text='1–3 schimbă zăvoarele · +/− câte o măsură · E trece o bătaie de apă. Numai pecetea se salvează.\n'+summary()
	var result:=sim.answer()
	seal.visible=result>=0
	goal.size.x=655 if seal.visible else 1128
	var last:=sim.last()
	if convoy:
		goal.text='Funia oamenilor: %d/2 · Car spre rampă: %d/2 · Stuf: până la %d.'%[last.z,last.w,sim.reeds_limit()]
		if seal.visible: seal.text='S · Adu oamenii și carul la rampă' if result==0 else 'S · Adu oamenii; ancorează carul'
	else:
		for i in plans.size():
			plans[i].disabled=sim.pulse()>0
			plans[i].modulate=AQUA if sim.plan==i else Color.WHITE
		if sim.plan<0:
			goal.text='Alege proba: arama ține pragul mai larg; gârla apără casele, dar îneacă stuful.'
		elif sim.plan==0:
			goal.text='Spre moară: %d/7. %s'%[last.z,fitting]
		else:
			goal.text='Spre moară: %d/7. Arama rămâne obștii; gârla preia viitura.'%last.z
		if seal.visible: seal.text='S · Ferecă pragul' if result==0 else 'S · Deschide gârla; păstrează arama'
	var cap:=sim.limits()
	for i in valve_keys.size():
		var channel: String = 'Pragul morii' if i==0 and not convoy else Water.CHANNELS[i]
		valve_keys[i].text='%d · %s  %d / %d'%[i+1,channel,sim.gate[i],cap[i]]
		valve_keys[i].modulate=RUST if sim.gate[i]>cap[i] else Color.WHITE
		valve_keys[i].disabled=not convoy and sim.plan<0 or sim.incoming()==0
	action.text='E · Bătaia %d · intră %d măsuri'%[sim.pulse()+1,sim.incoming()] if sim.incoming()>0 else 'E · Încheie lucrarea'
	action.disabled=(not convoy and sim.plan<0) or (sim.incoming()==0 and result<0)
	history.text='Amprenta apei: '
	for i in sim.waves().size():
		var wave: String = '%d'%sim.waves()[i]
		if sim.pulse()==i: wave='[%s]'%wave
		elif sim.pulse()>i: wave='✓ %s'%wave
		history.text+=wave+'     '
	if sim.incoming()==0: history.text+=' · proba s-a încheiat'
	notice.text=sim.warning if not sim.warning.is_empty() else (sim.hint() if help_on else sim.obstacle())
	map.queue_redraw()

func draw_map() -> void:
	map.draw_rect(Rect2(0,0,1128,187),BACK)
	var font:=get_theme_default_font()
	var pivot:=Vector2(564,58)
	map.draw_rect(Rect2(328,17,472,46),Color('263235'))
	var measured:=sim.last()
	var forecast:=sim.projected() if sim.incoming()>0 and (sim.id==Water.CONVOY or sim.plan>=0) else measured
	var crest_color:=WATER if forecast.x in [0,1,2,3] else RUST
	map.draw_string(font,Vector2(344,45),'Amonte   %d → %d    (dig: %d)'%[measured.x,forecast.x,Water.MAX_HEAD],HORIZONTAL_ALIGNMENT_LEFT,430,23,crest_color)
	for i in 3:
		var x:=196.0+368*i
		var neck:=Vector2(x,118)
		var line:=PackedVector2Array([pivot,Vector2(pivot.x,83),Vector2(x,83),neck,neck+Vector2(0,12)])
		map.draw_polyline(line,BED,16,true)
		if sim.gate[i]>0: map.draw_polyline(line,WATER,3+sim.gate[i]*2,true)
		map.draw_rect(Rect2(x-21,104,42,9),GATE if sim.gate[i]>0 else ASH)
		var fill: String=['Grindul convoiului' if sim.id==Water.CONVOY else 'Cumpăna morii', 'Stuf  %d → %d / %d'%[measured.y,forecast.y,sim.reeds_limit()], 'Malul caselor'][i]
		map.draw_rect(Rect2(x-151,134,302,42),Color('2b292a'))
		map.draw_string(font,Vector2(x-138,161),fill,HORIZONTAL_ALIGNMENT_CENTER,276,22,REEDS if i==1 else BONE)
		if i==1:
			map.draw_rect(Rect2(x-151,171,302.0*measured.y/sim.reeds_limit(),5),WATER)
		if i==0 and sim.id==Water.CONVOY:
			# Positions are confirmed work, not the forecast arrows above.
			for person in 2:
				var feet:=Vector2(x-132+measured.z*56+person*26,120)
				map.draw_circle(feet+Vector2(0,-12),4.5,BONE,true,-1,true)
				map.draw_line(feet,feet+Vector2(0,-6),BONE,5,true)
			var cart:=Vector2(x+68+measured.w*32,112)
			map.draw_rect(Rect2(cart-Vector2(13,8),Vector2(26,12)),GATE)
			for axle in [-8,8]: map.draw_circle(cart+Vector2(axle,7),4,GOLD,true,-1,true)

func turn(i: int, step: int, cycle: bool) -> void:
	if sim.id==Water.SLUICE and sim.plan<0: return
	sim.change(i,step,cycle)
	refresh()

func pick(answer: int) -> void:
	sim.choose_plan(answer)
	refresh()

func undo() -> void:
	sim.undo()
	refresh()

func seal_boards() -> void:
	var result:=sim.answer()
	if result>=0: resolve(result)

func act() -> void:
	if sim.incoming()==0:
		seal_boards()
		return
	sim.advance()
	refresh()

func reset_current() -> void:
	sim.reset()
	refresh()

func key_action(key: Key) -> bool:
	match key:
		KEY_1,KEY_2,KEY_3: turn(key-KEY_1,1,true)
		KEY_A,KEY_D: pick(0 if key==KEY_A else 1)
		KEY_U: undo()
		KEY_E: act()
		KEY_S: seal_boards()
		_: return false
	return true
