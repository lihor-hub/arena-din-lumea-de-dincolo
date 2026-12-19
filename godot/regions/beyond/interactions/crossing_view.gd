extends 'res://regions/court/interactions/table.gd'

const Crossing = preload('res://regions/beyond/interactions/crossing.gd')
const LEGEND := {'e':'Casă','s':'Manetă','a':'I','b':'II','x':'Car','d':'Talere','w':'Răboj','!':'Șubred','h':'Pedală','i':'Pedală','g':'Grindă','f':'Grindă','l':'Foc','j':'Foc'}
const MOVES := [Vector2i.UP,Vector2i.LEFT,Vector2i.DOWN,Vector2i.RIGHT]

var sim: RefCounted
var map: Control
var tiles := {}
var sidebar: Label
var detail: Label
var lever: Button
var switch: Button
var change_path: Button
var undo_move: Button
var offers: Array[Button] = []
var sealed := false
var watch_tongue := false

func build(folio: CanvasLayer, resolved: Callable, closed: Callable, kicker: String) -> void:
	super.build(folio,resolved,closed,kicker)
	open(lay_crossing)

func lay_crossing() -> void:
	clear_surface()
	map = Control.new()
	map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(surface,map,0,0,720,380)
	map.draw.connect(draw_map)
	tiles.clear()
	for y in sim.board.size():
		for x in sim.board[y].length():
			var cell := Vector2i(x,y)
			if sim.tile(cell)=='#': continue
			var p := middle(cell) - Vector2(30,21)
			tiles[cell] = button(surface,'',p.x,p.y,60,42,move_to.bind(cell))
	sidebar = label(surface,'',743,0,425,135,22,BONE,true)
	detail = label(surface,'',743,137,425,107,17,ASH)
	lever = button(surface,'',743,254,425,40,operate)
	switch = button(surface,'',743,301,425,40,take_turn)
	change_path = button(surface,'N · Încearcă cealaltă învoială',743,348,425,40,change_offer)
	offers = [button(surface,'1 · Aramă și leafă',752,258,403,46,choose.bind(0)),button(surface,'2 · Strajă și zăvor',752,328,403,46,choose.bind(1))]
	if not is_instance_valid(undo_move): undo_move = button(self,'U · Desfă',537,638,155,42,undo)
	refresh()

func middle(cell: Vector2i) -> Vector2:
	var left: float = (720.0 - 64*sim.board[0].length())*.5
	var top: float = (380.0 - 50*sim.board.size())*.5
	return Vector2(left+32+64*cell.x,top+25+50*cell.y)

func draw_map() -> void:
	map.draw_rect(Rect2(0,0,720,380),Color('272332'))
	map.draw_rect(Rect2(9,9,702,362),Color('34313c'),false,2)
	# Scratched waterways and rope marks stay faint behind the buttons.
	for band in 8:
		var water := PackedVector2Array()
		for x in range(21,705,12): water.append(Vector2(x,26+band*46+6*sin(x*.057+band*1.6)+3*cos(x*.031-band)))
		map.draw_polyline(water,Color('6f879c65'),2,true)
	for at: Vector2i in tiles:
		for step: Vector2i in [Vector2i.RIGHT,Vector2i.DOWN]:
			if tiles.has(at+step): map.draw_line(middle(at),middle(at+step),Color('a46d58'),4,true)
	for i in sim.tokens.size():
		var pos := middle(sim.tokens[i])
		map.draw_rect(Rect2(pos-Vector2(32,23),Vector2(64,46)),GOLD if i==sim.actor else AQUA,false,2)

func refresh() -> void:
	if not is_instance_valid(map): return
	var vote: bool = sim.waiting_choice()
	var branch: int = sim.branch
	heading.text = ['Masa celor două hotare · Scoate cuiul','Masa celor două hotare · Aramă cu leafă','Masa celor două hotare · Oameni la schimb'][branch+1]
	if vote: heading.text = 'Masa celor două hotare · După cui'
	brief.text = 'WASD, săgeți sau clic pe locul vecin: mută. E: lucrează. U: întoarce o mutare.'
	if branch == 1: brief.text += ' Q: dă mutarea celuilalt.'
	if vote: brief.text = 'Alege ce pui la probă. Încercarea nu hotărăște jurământul satului.'
	if branch < 0 and not vote:
		sidebar.text = 'Iovan așază pionul lângă pârghie. „Cuiul cu care prindeam numele îl scoatem dacă trece omul și fără el.”'
		detail.text = 'La manetă, E coboară puntea cu un cioc (I) și o ridică pe cealaltă (II). Dincolo e adăpostul.'
	elif vote:
		sidebar.text = 'Zmeul își pune mâinile pe masă. „Eu am ținut poarta. Eu fac proba cu el. După asta mai pot să zic nu și eu, și Iovan.”'
		detail.text = 'Aramă: du o greutate la cântar și trece o zi de leafă în răboj. Strajă: ține grinda pentru cel de pe malul opus.'
	elif branch == 0:
		var progress: String = ['Greutatea e în car.','Greutatea e cu tine.','Greutatea e la cântar.'][sim.weight]
		sidebar.text = 'Arama se cântărește la lumină. Plata stă în răboj unde o pot vedea și oamenii care n-au venit la lucru.\n\n'+progress
		detail.text = 'Ia greutatea → Talere → Răboj → Casă. Podul %s e jos.' % ('I' if sim.phase else 'II')
		if sim.achim_seen and not sim.plank: detail.text += ' Încearcă la scândura goală ce ți-a arătat roata lui Achim.'
		if sim.stamped: detail.text = 'Răbojul e scris. Du proba în adăpost.'
	else:
		sidebar.text = 'Sus, %s. Jos, %s. Ține pedala cât îi trebuie celuilalt ca să ajungă pe loc tare.' % ['Iovan are mutarea' if sim.actor==0 else 'Iovan așteaptă','Zmeul are mutarea' if sim.actor==1 else 'Zmeul așteaptă']
		detail.text = 'Aprinde ambele felinare și ajungeți fiecare la adăpost. %d/2 semne.' % (int(sim.lamps[0])+int(sim.lamps[1]))
		if sealed: detail.text += ' Zidul rămâne: fiecare păzește pe partea lui.'
		elif watch_tongue: detail.text += ' Limba din luncă a chemat cel dintâi schimb.'
	var at: Vector2i = sim.tokens[sim.actor]
	if not vote: detail.text += '\nSub pion: '+ Crossing.NAMES[sim.tile(at)] + '.'
	for cell: Vector2i in tiles:
		var tab: Button = tiles[cell]
		var mark: String = sim.tile(cell)
		var who: int = sim.tokens.find(cell)
		var blocked: String = sim.reason(cell)
		tab.text = Crossing.PEOPLE[who] if who >= 0 else LEGEND.get(mark,'·')
		if mark in ['g','f'] and who<0: tab.text = 'Grindă' if blocked.is_empty() else 'Sus'
		if mark in ['a','b'] and not blocked.is_empty() and who<0: tab.text += ' ↑'
		if mark in ['l','j'] and sim.lamps[0 if mark=='l' else 1] and who<0: tab.text += ' ✓'
		if mark=='!' and sim.plank and who<0: tab.text = 'Ține'
		tab.tooltip_text = Crossing.NAMES[mark] + (': '+blocked if not blocked.is_empty() else '')
		tab.disabled = vote or cell-at not in MOVES
		tab.add_theme_color_override('font_color',RUST if not blocked.is_empty() else BONE)
	lever.visible = not vote
	lever.disabled = sim.verb().is_empty()
	lever.text = 'E · '+sim.verb() if not lever.disabled else 'Nicio piesă de lucrat aici'
	switch.visible = branch == 1
	switch.text = 'Q · Mută-l pe %s' % Crossing.PEOPLE[1-sim.actor] if branch==1 else ''
	change_path.visible = branch >= 0
	undo_move.disabled = vote or sim.history.is_empty()
	utilities[0].disabled = vote
	for offer in offers: offer.visible = vote
	action.visible = sim.done()
	action.text = 'C · Du la obște învoiala pentru %s' % ('aramă și leafă' if branch==0 else 'strajă și zăvor')
	notice.text = sim.message
	if help_on:
		var hint := 'Lasă omul de pe malul de jos pe o pedală. Treci cu cel de sus și caută altă pedală de partea cealaltă.'
		if branch < 0: hint = 'Mergi până la manetă și coboară podul I.' if not vote else 'Poți încerca amândouă. Numai C trimite proba terminată la obște.'
		if branch == 0: hint = 'Cu greutatea, întâi treci podul I. La a doua manetă lasă jos podul II către cântar.'
		notice.text = hint if notice.text.is_empty() else notice.text + '\n' + hint
	map.queue_redraw()

func move_to(cell: Vector2i) -> void:
	sim.move(cell)
	refresh()

func operate() -> void:
	sim.use()
	refresh()

func take_turn() -> void:
	sim.switch_actor()
	refresh()

func choose(branch: int) -> void:
	sim.choose(branch)
	lay_crossing()

func change_offer() -> void:
	if sim.branch >= 0:
		sim.set_aside()
		lay_crossing()

func undo() -> void:
	sim.undo()
	refresh()

func act() -> void:
	if sim.done(): resolve(sim.branch)

func reset_current() -> void:
	if not sim.waiting_choice(): sim.reset_board()
	refresh()

func key_action(key: Key) -> bool:
	if sim.waiting_choice():
		if key in [KEY_1,KEY_2]: choose(key-KEY_1)
		return key in [KEY_1,KEY_2]
	var at: Vector2i = sim.tokens[sim.actor]
	match key:
		KEY_W,KEY_UP: move_to(at+Vector2i.UP)
		KEY_A,KEY_LEFT: move_to(at+Vector2i.LEFT)
		KEY_S,KEY_DOWN: move_to(at+Vector2i.DOWN)
		KEY_D,KEY_RIGHT: move_to(at+Vector2i.RIGHT)
		KEY_E: operate()
		KEY_Q: take_turn()
		KEY_N: change_offer()
		KEY_U: undo()
		KEY_C: act()
		_: return false
	return true
