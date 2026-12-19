extends 'res://regions/court/interactions/table.gd'

const Ascent = preload('res://regions/glass/interactions/ascent.gd')
const UP := Vector2i.UP
const LEGS := [UP,Vector2i.LEFT,Vector2i.DOWN,Vector2i.RIGHT]
const DIR := ['↑','←','↓','→']
const TYPES := ['▰','◆','~','◎']
const INK := Color('172832')

var sim: RefCounted
var drawing: Control
var tiles := {}
var pose: Label
var moves: Label
var brace_button: Button
var traces: Array[Button] = []

func build(folio: CanvasLayer, resolved: Callable, closed: Callable, kicker: String) -> void:
	super.build(folio,resolved,closed,kicker)
	open(lay_ascent)

func lay_ascent() -> void:
	clear_surface()
	drawing=Control.new()
	drawing.mouse_filter=Control.MOUSE_FILTER_IGNORE
	place(surface,drawing,0,0,727,395)
	drawing.draw.connect(draw_ridge)
	for cell: Vector2i in Ascent.TILES:
		var pos:=point(cell)
		tiles[cell]=button(surface,'',pos.x-44,pos.y-22,88,44,move_to.bind(cell))
		var name: String=Ascent.TILES[cell][1]
		tiles[cell].tooltip_text=name+' · '+Ascent.FLAGS[Ascent.TILES[cell][0]]
	pose=label(surface,'',755,1,405,100,21,BONE,true)
	moves=label(surface,'',755,105,405,197,18,ASH)
	brace_button=button(surface,'',755,324,405,49,brace)
	traces.clear()
	for i in Ascent.TRACES.size():
		traces.append(button(surface,'%d · %s'%[i+1,Ascent.TRACES[i]],755,152+i*68,405,51,recognize.bind(i)))
	refresh()

func point(cell: Vector2i) -> Vector2:
	return Vector2(48+cell.x*119,34+cell.y*63)

func draw_ridge() -> void:
	drawing.draw_rect(Rect2(0,0,727,395),INK)
	# Layered faces run across the route; none encode a safe foothold.
	var faces := [
		[[0,315],[160,104],[274,4],[404,4],[727,244],[727,395],[0,395]],
		[[0,366],[198,142],[276,25],[367,0],[566,186],[486,395],[0,395]],
		[[22,395],[225,195],[314,38],[358,25],[405,395]],
		[[387,395],[575,197],[643,149],[727,211],[727,395]],
	]
	var shades := [Color('263c47'),Color('344c58'),Color('3e5b69'),Color('2c444d')]
	for i in faces.size():
		var poly := PackedVector2Array()
		for xy: Array in faces[i]: poly.append(Vector2(xy[0],xy[1]))
		drawing.draw_colored_polygon(poly,shades[i])
	if sim.in_fog():
		drawing.draw_rect(Rect2(0,0,727,395),Color('9aadb8a0'))
		var ridge := point(Ascent.JOIN)
		drawing.draw_circle(ridge,22,Color('35434c'))
		drawing.draw_circle(ridge,10,Color('6f6f65'))
		return
	for i in 12:
		var y:=float(i*31+12)
		drawing.draw_line(Vector2(4,y),Vector2(720,y-10*sin(i*.7)),Color('7d9eae36'),1,true)
	for cell: Vector2i in Ascent.TILES:
		for step: Vector2i in [Vector2i.RIGHT,Vector2i.DOWN]:
			var other:=cell+step
			if not Ascent.TILES.has(other): continue
			var near: bool=sim.at in [cell,other]
			var a:=point(cell)
			var b:=point(other)
			drawing.draw_line(a,b,Color('132028'),11,true)
			drawing.draw_line(a,b,AQUA if near else Color('89a6b0'),3 if near else 2,true)
	if sim.reach>0:
		drawing.draw_dashed_line(point(sim.anchor),point(sim.at),GOLD,4,7,true)
	var here:=point(sim.at)
	drawing.draw_rect(Rect2(here-Vector2(49,27),Vector2(98,54)),GOLD,false,3)

func refresh() -> void:
	if not is_instance_valid(pose): return
	var fog: bool=sim.in_fog()
	for trace in traces: trace.visible=fog
	brief.text='Ai ajuns la ramificație și nu mai știi de ce ai urcat. Alege urma cu 1–3 sau cu clic.' if fog else 'Mergi cu WASD, săgeți sau clic pe pasul vecin. E leagă funia la un inel sau îți adună răsuflarea. Rafalele se schimbă la fiecare gest, nu după ceas.'
	if fog:
		heading.text='Piatra fără nume'
		pose.text=Ascent.THREADS[sim.keepsake]
		moves.hide()
		brace_button.hide()
		for tile in tiles.values(): tile.hide()
		drawing.queue_redraw()
		action.hide()
		notice.text='Ilinca ți-a păstrat un lucru la vatră. Alege urma care duce la el.' if help_on else sim.message
		return
	moves.show()
	brace_button.show()
	heading.text='Funia peste muchie'
	var kind: int=Ascent.TILES[sim.at][0]
	pose.text='%s  ·  %s\nPriză %d/%d   |   Funie: %d pași\n%s  →  %s'%[
		Ascent.TILES[sim.at][1],Ascent.FLAGS[kind],sim.grip,Ascent.MAX_GRIP,sim.reach,
		Ascent.WEATHER[sim.wind()],Ascent.WEATHER[sim.wind(1)]]
	var exits: Array[String]=[]
	for i in LEGS.size():
		var cell: Vector2i=sim.at+LEGS[i]
		if Ascent.TILES.has(cell): exits.append('%s  %s\n     %s'%[DIR[i],Ascent.TILES[cell][1],sim.verdict(cell)])
	moves.text='\n'.join(exits)
	brace_button.text='E · Leagă la inel' if kind==3 else 'E · Sprijină-te / trage suflet'
	for cell: Vector2i in tiles:
		var tile: Button=tiles[cell]
		tile.show()
		var i:=LEGS.find(cell-sim.at)
		tile.disabled=i<0
		tile.text=('%s '%DIR[i] if i>=0 else '')+TYPES[Ascent.TILES[cell][0]]
		if cell==sim.at: tile.text='Aici  '+tile.text
		elif cell==Ascent.HIGH: tile.text+=' Sus'
		elif cell==Ascent.LEE: tile.text+=' Ocnă'
		elif cell==Ascent.HOSPICE: tile.text+=' Firidă'
	notice.text=sim.message
	if help_on:
		var advice: String
		if sim.result()>=0: advice='Poți lega urcarea aici sau poți coborî câțiva pași ca să încerci cealaltă ieșire.'
		elif sim.at.y<=3 and not sim.tied_high: advice='Spre corn, caută inelul de deasupra. Spre ocnă, la dreapta, găsești troliul ferit.'
		elif sim.hospice_lit: advice='Oblonul bolniței e deschis: cerdacul luminat îți arată unde piatra e uscată.'
		else: advice='Pe gheață costă mai mult. Poți prinde acalmia sau poți ocoli pe la firidă și lega la inele.'
		if not notice.text.is_empty(): notice.text+='\n'
		notice.text+=advice
	action.visible=sim.result()>=0
	action.text='C · Lasă funia la corn' if sim.result()==0 else 'C · Marchează ieșirea din ocnă'
	drawing.queue_redraw()

func move_to(cell: Vector2i) -> void:
	sim.step(cell)
	refresh()

func brace() -> void:
	sim.brace()
	refresh()

func recognize(index: int) -> void:
	sim.recognize(index)
	refresh()

func act() -> void:
	var answer: int=sim.result()
	if answer>=0: resolve(answer)

func reset_current() -> void:
	sim.reset()
	refresh()

func key_action(key: Key) -> bool:
	if sim.in_fog():
		if key>=KEY_1 and key<=KEY_3: recognize(key-KEY_1)
		return true
	match key:
		KEY_W,KEY_UP: move_to(sim.at+Vector2i.UP)
		KEY_A,KEY_LEFT: move_to(sim.at+Vector2i.LEFT)
		KEY_S,KEY_DOWN: move_to(sim.at+Vector2i.DOWN)
		KEY_D,KEY_RIGHT: move_to(sim.at+Vector2i.RIGHT)
		KEY_E: brace()
		KEY_C: act()
		_: return false
	return true
