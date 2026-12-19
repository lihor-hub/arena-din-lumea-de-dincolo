extends 'res://regions/court/interactions/table.gd'

const Loom = preload('res://regions/beyond/interactions/loom.gd')
const THREAD := Color('dbc3a0')
const DYE := [Color('7abcbc'),Color('bd715f'),Color('a7ac83'),Color('c89662'),Color('7eb0a7'),Color('d2a379')]

var sim := Loom.new()
var area: Control
var note: Label
var rule: Label
var extra: Button
var undo_pick: Button
var tabs: Array[Button] = []
var used_lamp := false

func build(folio: CanvasLayer, resolved: Callable, closed: Callable, kicker: String) -> void:
	super.build(folio,resolved,closed,kicker)
	open(lay_loom)

func lay_loom() -> void:
	clear_surface()
	area = Control.new()
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(surface,area,0,0,720,385)
	area.draw.connect(draw_loom)
	for i in Loom.WIDTH:
		var x := column_x(i) - 41.0
		tabs.append(button(surface,'',x,270,82,50,stitch.bind(i,1)))
		tabs.append(button(surface,'',x,324,82,50,stitch.bind(i,-1)))
	note = label(surface,'',747,1,421,151,23,BONE,true)
	rule = label(surface,'',747,153,421,158,18,ASH)
	extra = button(surface,'',747,324,421,41,extra_pick)
	undo_pick = button(self,'U · Desfă',537,638,155,42,undo)
	utilities[0].text = 'R · Reia rândul'
	refresh()

func column_x(i: int) -> float:
	return 83.0 + 92.0 * i

func draw_loom() -> void:
	area.draw_rect(Rect2(0,0,720,385),Color('302323'))
	area.draw_rect(Rect2(35,19,650,233),Color('442e30'))
	if not sim.finished(): area.draw_rect(Rect2(column_x(sim.cursor)-44,222,88,154),Color('755748'))
	for x in [24.0,696.0]:
		area.draw_line(Vector2(x,6),Vector2(x,377),Color('17141c'),21)
		area.draw_line(Vector2(x-3,6),Vector2(x-3,377),Color('9a6d50'),3,true)
	for i in Loom.WIDTH:
		var x := column_x(i)
		area.draw_line(Vector2(x,23),Vector2(x,256),THREAD,2,true)
	for row in sim.cloth.size(): draw_pick(row,sim.cloth[row],false)
	if not sim.finished(): draw_pick(sim.cloth.size(),sim.pick,true)
	for y in [16.0,251.0]:
		area.draw_line(Vector2(28,y),Vector2(692,y),Color('684733'),14,true)
		area.draw_line(Vector2(29,y-4),Vector2(691,y-4),Color('ad7855'),3,true)

func draw_pick(row: int, pick: Array, current: bool) -> void:
	var y := 38.0 + row*32.0
	var dye: Color = DYE[row]
	if current: area.draw_dashed_line(Vector2(38,y),Vector2(682,y),Color('b38f7c'),2,6,true)
	else: area.draw_line(Vector2(38,y),Vector2(682,y),dye.darkened(.41),15,true)
	for i in Loom.WIDTH:
		if pick[i] == 0: continue
		var x := column_x(i)
		area.draw_line(Vector2(x-42,y),Vector2(x+42,y),dye,8,true)
		if pick[i] == -1: area.draw_line(Vector2(x,y-10),Vector2(x,y+10),THREAD,5,true)
		else: area.draw_line(Vector2(x-9,y-2),Vector2(x+9,y-2),dye.lightened(.42),2,true)
	if current:
		var x := column_x(sim.cursor)
		area.draw_colored_polygon(PackedVector2Array([Vector2(x-20,y-12),Vector2(x+20,y-12),Vector2(x,y-3)]),GOLD)

func refresh() -> void:
	if not is_instance_valid(area): return
	var row := sim.cloth.size()
	var ready := sim.finished()
	brief.text = '← → sau A/D: alegi firul. ↑ / W: deasupra. ↓ / S: dedesubt. Sau clic pe Față/Dos. E: bați rândul.'
	heading.text = 'Războiul de la prag · %s' % ('Pânza ține' if ready else Loom.TITLES[row])
	note.text = Loom.WORDS[row] if not ready else ('Fata trece un deget prin cheotoare și prinde pânza pe cui.' if row>Loom.MAIN else 'Fata își trece unghia peste ultima bătaie. „Nu mai fuge de sub degete.”')
	rule.text = 'Rând %d/%d · pornești din %s.\nPrinde semnele Față/Dos. „Legare” cere partea opusă rândului de sus. Nu lăsa trei ochiuri la rând pe aceeași parte.' % [row+1,Loom.MAIN,'stânga' if row % 2 == 0 else 'dreapta'] if not ready and row<Loom.MAIN else ('Cheotoare · opțional\nLeagă capetele pe dos față de rândul de sus. Mijlocul e al tău.' if not ready else 'Pecetluirea îți deschide drumul spre războiul fetei. Poate să-și încerce acum slovele pe pânză.')
	if sim.rows_needed!=Loom.MAIN:
		heading.text='Pânza de la ușă · %d/%d'%[row,sim.rows_needed]
		note.text='Tivurile trebuie să stea unul peste altul, nu să se strângă după prima zăpadă.' if not ready else 'Trage de capete. Dacă ține, du-o la fântână, la Mărioara.'
		rule.text='Lucrează pe rând. La „Legare”, ține firul pe dos față de rândul de sus.' if not ready else 'Pecetluiește ca să o poți lua.'
	for i in Loom.WIDTH:
		for j in 2:
			var tab := tabs[i*2+j]
			var side := 1 if j == 0 else -1
			var marked := ''
			if not ready:
				if sim.patterns[row][i] == 'x' and j == 0: marked = 'Legare'
				elif sim.patterns[row][i] != 'x' and sim.required(i) == side: marked = 'Semn'
			tab.visible = not ready
			tab.text = ('Față' if side>0 else 'Dos') + (' ✓' if sim.pick[i]==side else '')
			if not ready and sim.patterns[row][i] == 'x' and help_on and sim.required(i)==side: tab.text += ' +'
			if not marked.is_empty(): tab.text += '\n'+marked
			tab.tooltip_text = 'Firul %d · %s' % [i+1,tab.text.replace('\n',' · ')]
			if not ready and sim.patterns[row][i] == 'x':
				tab.tooltip_text += ' · Rândul de sus: '+('față' if sim.cloth[row-1][i]>0 else 'dos')
			tab.add_theme_color_override('font_color',GOLD if i==sim.cursor or not marked.is_empty() else BONE)
	extra.visible = sim.rows_needed==Loom.MAIN and row==Loom.MAIN
	extra.text = 'F · Fă și cheotoarea' if ready else 'F · Lasă cheotoarea pentru ea'
	undo_pick.disabled = ready or sim.undo_stack.is_empty()
	utilities[0].disabled = ready
	action.text = ('E · Lasă pânza fetei' if sim.rows_needed==Loom.MAIN else 'E · Ia pânza') if ready else 'E · Bate rândul'
	notice.text = sim.message
	if help_on and not ready:
		var advice := 'Întâi treci prin ochiurile marcate. Umple apoi golurile fără să repeți aceeași parte de trei ori.'
		if row >= 2: advice = 'La „Legare”, firul care acoperă bătătura de sus stă pe dos. Semnul + arată partea de prins acum.'
		if used_lamp and row==0: advice = 'La lampa bolniței ai văzut la fel: privește unde firul deschis trece peste culoare. Acolo e dosul.'
		notice.text = advice if notice.text.is_empty() else notice.text + '\n' + advice
	area.queue_redraw()

func stitch(column: int, side: int) -> void:
	sim.stitch(column,side)
	refresh()

func undo() -> void:
	sim.undo()
	refresh()

func extra_pick() -> void:
	if sim.finished(): sim.start_extra()
	else: sim.skip_extra()
	refresh()

func act() -> void:
	if sim.finished(): resolve(0)
	else:
		sim.beat()
		refresh()

func reset_current() -> void:
	if not sim.finished(): sim.reset_pick()
	refresh()

func key_action(key: Key) -> bool:
	match key:
		KEY_A,KEY_LEFT: if not sim.finished(): sim.shift(-1)
		KEY_D,KEY_RIGHT: if not sim.finished(): sim.shift(1)
		KEY_W,KEY_UP: stitch(sim.cursor,1)
		KEY_S,KEY_DOWN: stitch(sim.cursor,-1)
		KEY_E: act()
		KEY_U: undo()
		KEY_F: extra_pick()
		_: return false
	refresh()
	return true
