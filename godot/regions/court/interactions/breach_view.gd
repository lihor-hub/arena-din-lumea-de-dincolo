extends 'res://regions/court/interactions/table.gd'

const Breach = preload('res://regions/court/interactions/breach.gd')
const MARKS := {'L':'Z', '?':'?', '!':'P', '*':'C', '>':'→', '+':'×'}
const ARROWS := {Vector2i.LEFT:'←',Vector2i.UP:'↑',Vector2i.RIGHT:'→',Vector2i.DOWN:'↓'}
const CELL := Vector2(59,42)

var room := 0
var proof_at_entry := false
var state := Breach.initial(0,false)
var tiles: Dictionary = {}
var palette: Dictionary = {}
var pocket: Label
var report := ''
var home := false
var surrender: Button

func build(folio: CanvasLayer, resolved: Callable, closed: Callable, kicker := 'Târgul cu ziduri  /  Pe sub ferestre') -> void:
	super.build(folio,resolved,closed,kicker)
	for pair in [
		['wall','2c2533','392d39'], ['road','3f3433','665147'], ['shade','253b40','699a94'],
		['object','533e37','cf9861'], ['danger','713b25','efad6b'], ['guard','581f2b','e2927e'],
		['hero','285767','a1e2d6'], ['caught','7a3541','ffd0a5'],
	]: palette[pair[0]]=ui.frame(Color(pair[1]),Color(pair[2]),2)
	surrender=button(self,'C · Mergi la vedere',533,638,165,42,submit_to_guard)
	surrender.hide()
	open(func(): lay_grid(); refresh())

func lay_grid() -> void:
	clear_surface()
	tiles.clear()
	var rows: Array = Breach.ROOMS[room].map
	for y in rows.size():
		for x in rows[y].length():
			var pos:=Vector2i(x,y)
			var cell:=Breach.tile(room,pos)
			if cell=='#':
				var stone:=Panel.new()
				stone.mouse_filter=Control.MOUSE_FILTER_IGNORE
				stone.add_theme_stylebox_override('panel',palette.wall)
				place(surface,stone,x*CELL.x,y*CELL.y,CELL.x-3,CELL.y-3)
				continue
			var square:=button(surface,'',x*CELL.x,y*CELL.y,CELL.x-3,CELL.y-3,click_tile.bind(pos))
			square.focus_mode=Control.FOCUS_NONE
			tiles[pos]=square
	var legend:=Panel.new()
	legend.add_theme_stylebox_override('panel',ui.frame(Color('2b2229'),Color('886650')))
	place(surface,legend,733,0,435,375)
	label(legend,'Cum treci',21,10,395,35,27,GOLD,true)
	label(legend,'WASD / săgeți sau clic pe locul alăturat.\nE / clic sub tălpi: folosește ce găsești.',21,53,393,56)
	label(legend,'● Tu     S Strajă     ! Dâra următoare\n↑ Următorul pas al străjii     ▪ Firidă',21,117,393,61,19,AQUA)
	label(legend,'Z Zăvor    ? Cerere    P Pâslă    C Cheie\n→ Prag    × Trecere încuiată',21,181,393,62,18,ASH)
	label(legend,'Straja se mișcă odată cu tine. Dâra sare firida, nu și omul străjii.',21,245,393,65,18,BONE)
	pocket=label(legend,'',21,311,393,45,17,GOLD)

func refresh() -> void:
	if tiles.is_empty() or home: return
	var danger:=Breach.guards(room,state,state.beat+1)
	var present:=Breach.guards(room,state,state.beat)
	heading.text='%d / %d    %s'%[room+1,Breach.ROOMS.size(),Breach.ROOMS[room].name]
	brief.text=Breach.ROOMS[room].brief
	pocket.text='În sân: '+('cererea' if state.proof else 'nicio cerere')+('  ·  cheia temniței' if state.page else '')
	for pos in tiles:
		var square: Button=tiles[pos]
		var cell:=Breach.tile(room,pos)
		var shade:=cell==','
		var mark: String = MARKS.get(cell,'▪' if shade else '')
		if cell=='+' and state.latched: mark=''
		if (cell=='L' and state.latched) or (cell=='?' and state.proof) or (cell=='!' and state.felt) or (cell=='*' and state.page): mark='✓'
		var role: String = 'object' if MARKS.has(cell) else ('shade' if shade else 'road')
		if pos in danger.beams:
			role='danger'
			mark='!'+mark
		if pos in danger.sentries:
			role='guard'
			var index: int = danger.sentries.find(pos)
			mark=ARROWS[pos-present.sentries[index]]+mark
		if pos in present.sentries:
			role='guard'
			mark='S'+mark
		if pos==state.at:
			role='caught' if state.caught else 'hero'
			mark='●'+mark
		square.text=mark
		square.tooltip_text=Breach.OBJECTS.get(cell,'Firidă' if shade else 'Drum')
		square.add_theme_stylebox_override('normal',palette[role])
		square.add_theme_stylebox_override('disabled',palette[role])
		square.disabled=state.caught
	notice.text='Indiciu: '+Breach.ROOMS[room].hint if help_on else report
	if notice.text.is_empty(): notice.text='Esc: la drum. Dacă pleci, planșa se reia de la prima uliță.'
	notice.modulate=Color.WHITE if not state.caught else RUST
	surrender.visible=state.caught or (room==0 and state.beat==0)
	action.text='R · Ia-o din ascunzătoare' if state.caught else ('E · '+Breach.object_at(room,state.at,state))
	action.disabled=not state.caught and not Breach.OBJECTS.has(Breach.tile(room,state.at)) and Breach.tile(room,state.at)!=','

func click_tile(pos: Vector2i) -> void:
	if home: return
	turn(pos,pos==state.at)

func turn(pos: Vector2i, work: bool) -> void:
	var next:=Breach.step(room,state,pos,work)
	if next==state:
		report='Nu poți folosi nimic aici. Verifică semnul locului.' if work else 'Mută-te cu un loc alăturat, fără să treci prin om sau prin zid.'
		refresh()
		return
	state=next
	report='Straja te-a prins în lumină ori în cale. Te poți întoarce la intrarea în curte.' if state.caught else ''
	if state.out:
		if room==Breach.ROOMS.size()-1:
			show_receipt()
			return
		proof_at_entry=state.proof
		room+=1
		state=Breach.initial(room,proof_at_entry)
		lay_grid()
	refresh()

func show_receipt() -> void:
	home=true
	surrender.hide()
	clear_surface()
	heading.text='Ușa de sub scară'
	brief.text='Dincolo de clanță, Costea bate din deget o măsură pe care n-o auzi până la capăt.'
	label(surface,'CONDICA DE CHEI',80,35,1008,45,26,GOLD,true)
	label(surface,'În dreptul cheii e o încăpere, dar nu și un nume. Însemni numărul pe dosul tăbliței înainte să lași cheia în broască.',80,98,1008,115,26,BONE,true)
	label(surface,'Cererea lui Costea se isprăvește cu o întrebare: „Dacă vine omul acasă, cu ce cheie intră?”' if state.proof else 'Din curte se aude scândura spălătoresei lovind piatra. Straja nu te-a văzut.',80,254,1008,102,22,AQUA)
	notice.text='Deschide ușa ca să se păstreze intrarea în salvare.'
	action.disabled=false
	action.text='E · Deschide fără zgomot'

func submit_to_guard() -> void:
	if surrender.visible: resolve(1)

func act() -> void:
	if home: resolve(0)
	elif state.caught: reset_current()
	else: turn(state.at,true)

func reset_current() -> void:
	home=false
	state=Breach.initial(room,proof_at_entry)
	report='Ai luat-o din nou de la intrarea în acest loc.'
	lay_grid()
	refresh()

func key_action(key: Key) -> bool:
	match key:
		KEY_E,KEY_SPACE: act()
		KEY_C: submit_to_guard()
		KEY_W,KEY_UP: if not home and not state.caught: turn(state.at+Vector2i.UP,false)
		KEY_A,KEY_LEFT: if not home and not state.caught: turn(state.at+Vector2i.LEFT,false)
		KEY_S,KEY_DOWN: if not home and not state.caught: turn(state.at+Vector2i.DOWN,false)
		KEY_D,KEY_RIGHT: if not home and not state.caught: turn(state.at+Vector2i.RIGHT,false)
		_: return false
	return true
