extends Control
## Board for Semnele pomelnicului on the campaign's 1280×720 folio.
## Keys: 1–5 or click a person, Z X C V B or click a sign, E checks, H hints, R clears, Esc leaves.

const Signs = preload('res://regions/court/story/signs.gd')
const Folio = preload('res://folio.gd')
## Signs are shown in this order so position gives nothing away.
const DISPLAY := [3,0,4,2,1]
const SIGN_KEYS := [KEY_Z,KEY_X,KEY_C,KEY_V,KEY_B]
const GOLD := Color('f0bd71')
const BONE := Color('fff1d2')
const AQUA := Color('9bdfd2')
const RUST := Color('ffb98e')
const ASH := Color('cec0a8')

var board := Signs.new()
var ui: CanvasLayer
var solved_cb: Callable
var closed_cb: Callable
var selected := 0
var hints := false
var people: Array[Button] = []
var signs: Array[Button] = []
var habit_labels: Array[Label] = []
var notice: Label
var check_button: Button
var iana_button: Button

func build(folio: CanvasLayer, solved: Callable, closed: Callable) -> void:
	ui=folio
	solved_cb=solved
	closed_cb=closed
	ui.put(self,0,0,1280,720)
	var dim:=ColorRect.new()
	dim.color=Color('15111edd')
	dim.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_place(dim,0,0,1280,720)
	var frame:=Panel.new()
	frame.add_theme_stylebox_override('panel',ui.frame(Color('171421f5'),Color('996a47'),2))
	frame.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_place(frame,28,21,1224,678)
	_label('TÂRGUL CU ZIDURI  /  BOLNIȚA',56,36,900,24,16,GOLD)
	_label('Semnele pomelnicului',56,60,1168,44,36,BONE,true)
	_label('Mircea a lăsat pe marginea pomelnicului câte un semn lângă fiecare nume răzuit. Bolnavii Ianei fac din obișnuință ce făcea cel pe care l-au pierdut. Alege un om, apoi semnul care i se potrivește.',56,104,1168,52,18,ASH)
	for i in Signs.PEOPLE.size():
		var row: Array=Signs.PEOPLE[i]
		people.append(_button('%d · %s'%[i+1,row[0]],56,166+i*82,300,40,select.bind(i)))
		habit_labels.append(_label(row[1],368,160+i*82,470,54,17,BONE))
	for slot in DISPLAY.size():
		var sign: int=DISPLAY[slot]
		var key: String=OS.get_keycode_string(SIGN_KEYS[slot])
		var b:=_button('%s · %s'%[key,Signs.SIGNS[sign][0]],866,166+slot*82,330,40,place.bind(sign))
		b.tooltip_text=Signs.SIGNS[sign][1]
		signs.append(b)
		_label(Signs.SIGNS[sign][1],866,208+slot*82,330,32,15,ASH)
	notice=_label('',56,580,1168,46,18,AQUA)
	_button('Esc · Înapoi',56,638,150,42,leave)
	_button('R · Golește',216,638,150,42,clear_pins)
	_button('H · Indiciu',376,638,150,42,toggle_hints)
	iana_button=_button('Las-o pe Iana să-ți spună',536,638,300,42,ask_iana)
	check_button=_button('E · Verifică semnele',846,638,350,42,check,true)
	refresh()

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo: return
	var viewport:=get_viewport()
	if key(event.keycode): viewport.set_input_as_handled()

## Keyboard entry used by play and tests. Returns true when the key belongs to the board.
func key(code: Key) -> bool:
	if code>=KEY_1 and code<=KEY_5: select(code-KEY_1)
	elif code in SIGN_KEYS: place(DISPLAY[SIGN_KEYS.find(code)])
	elif code in [KEY_E,KEY_ENTER,KEY_KP_ENTER]: check()
	elif code==KEY_H: toggle_hints()
	elif code==KEY_R: clear_pins()
	elif code==KEY_ESCAPE: leave()
	else: return false
	return true

func select(person: int) -> void:
	selected=person
	refresh()

func place(sign: int) -> void:
	board.pin(selected,sign)
	if selected<Signs.PEOPLE.size()-1 and board.pins[selected+1]<0: selected+=1
	notice.text=''
	refresh()

func check() -> void:
	if board.solved:
		finish()
		return
	if not board.complete():
		notice.text='Mai ai oameni fără semn. Fiecare semn merge la un singur om.'
		return
	var right:=board.check()
	if board.solved:
		finish()
		return
	notice.text='%d din %d semne stau la locul lor.'%[right,Signs.PEOPLE.size()]
	if board.marks_wrong(): notice.text+=' Iana a încruntat sprânceana la cele greșite.'
	if board.can_ask_iana(): notice.text+=' Poți s-o rogi pe Iana să-ți spună.'
	refresh()

func ask_iana() -> void:
	board.ask_iana()
	if board.solved: finish()

func toggle_hints() -> void:
	hints=not hints
	refresh()

func clear_pins() -> void:
	board.reset()
	selected=0
	notice.text=''
	refresh()

func leave() -> void:
	queue_free()
	closed_cb.call()

func finish() -> void:
	notice.text='Fiecare dor își are anul. Lângă ulcior nu stă nimeni din bolniță: e dorul lui Costea.'
	queue_free()
	solved_cb.call()

func refresh() -> void:
	for i in people.size():
		var pinned: int=board.pins[i]
		var name: String=Signs.PEOPLE[i][0]
		people[i].text='%d · %s'%[i+1,name]+('  →  '+Signs.SIGNS[pinned][0] if pinned>=0 else '')
		people[i].modulate=AQUA if i==selected else (RUST if board.marks_wrong() and board.wrong(i) else Color.WHITE)
		habit_labels[i].text=Signs.PEOPLE[i][1]+('  '+Signs.PEOPLE[i][2] if hints else '')
	for slot in signs.size():
		signs[slot].modulate=GOLD if board.pins.has(DISPLAY[slot]) else Color.WHITE
	iana_button.visible=board.can_ask_iana()
	check_button.disabled=not board.complete()

func _place(node: Control, x: float, y: float, w: float, h: float) -> void:
	node.position=Vector2(x,y)
	node.size=Vector2(w,h)
	add_child(node)

func _label(value: String, x: float, y: float, w: float, h: float, size := 18, color := BONE, serif := false) -> Label:
	var l:=Label.new()
	l.text=value
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override('font_size',size)
	l.add_theme_color_override('font_color',color)
	if serif: l.add_theme_font_override('font',Folio.Title)
	_place(l,x,y,w,h)
	return l

func _button(value: String, x: float, y: float, w: float, h: float, pressed: Callable, primary := false) -> Button:
	var b:=Button.new()
	b.text=value
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override('font_size',17)
	b.add_theme_color_override('font_color',BONE)
	b.add_theme_stylebox_override('normal',ui.frame(Color('793630') if primary else Color('201a22'),Color('967156')))
	b.add_theme_stylebox_override('hover',ui.frame(Color('563c3b'),GOLD,2))
	b.add_theme_stylebox_override('pressed',ui.frame(Color('633832'),GOLD,2))
	b.add_theme_stylebox_override('focus',ui.frame(Color.TRANSPARENT,AQUA,2))
	b.pressed.connect(pressed)
	_place(b,x,y,w,h)
	return b
