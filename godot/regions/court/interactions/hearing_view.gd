extends 'res://regions/court/interactions/table.gd'

const Hearing = preload('res://regions/court/interactions/hearing.gd')
const ORDER := [[3,6,0,5,7,2,1,4],[5,0,7,2,3,6,4,1],[4,2,7,0,5,1,6,3]]
const HOTKEYS := ['Z','X','C','V']
const ROLES := ['Urma','Legătura','Dovada','Verificarea']

var data: Dictionary
var round_index := 0
var cross := false
var selected := -1
var slots := [-1,-1,-1,-1]
var verdict := -1
var warning := ''
var cards: Array
var card_buttons: Array[Button] = []
var slot_buttons: Array[Button] = []
var terms: Array[Button] = []
var lip: Label
var detail: Label

func build(folio: CanvasLayer, resolved: Callable, closed: Callable, kicker := 'Târgul cu ziduri  /  Masa de judecată') -> void:
	super.build(folio,resolved,closed,kicker)
	open(func(): lay_case(); refresh())

func lay_case() -> void:
	clear_surface()
	card_buttons.clear()
	slot_buttons.clear()
	cards=Hearing.deck(round_index,data)
	card_buttons.resize(cards.size())
	for display_index in cards.size():
		var i: int = ORDER[round_index][display_index]
		var item:=button(surface,'',294*(display_index%4),72*floori(display_index/4.0),286,62,select_card.bind(i))
		item.tooltip_text=cards[i][1]
		item.set_drag_forwarding(drag_card.bind(i),Callable(),Callable())
		card_buttons[i]=item
	var strip:=Panel.new()
	strip.add_theme_stylebox_override('panel',ui.frame(Color('362830'),Color('886650')))
	place(surface,strip,0,146,1168,92)
	detail=label(strip,'',16,6,1136,80,21)
	lip=label(surface,'',0,247,1168,59,18,GOLD)
	for i in slots.size():
		var slot:=button(surface,'',294*i,314,286,72,place_card.bind(i))
		slot.set_drag_forwarding(Callable(),can_drop_card.bind(i),drop_card.bind(i))
		slot_buttons.append(slot)

func drag_card(_at: Vector2, index: int) -> Variant:
	var slip:=Panel.new()
	slip.custom_minimum_size=Vector2(265,45)
	slip.add_theme_stylebox_override('panel',ui.frame(Color('563c3b'),GOLD,2))
	label(slip,cards[index][0],12,1,242,43,18)
	card_buttons[index].set_drag_preview(slip)
	return index

func can_drop_card(_at: Vector2, value: Variant, index: int) -> bool:
	return value is int and value>=0 and value<cards.size() and (cross or index<3)

func drop_card(_at: Vector2, value: Variant, index: int) -> void:
	selected=value
	place_card(index)

func lay_terms() -> void:
	clear_surface()
	terms.clear()
	for i in Hearing.TERMS.size():
		var x:=392*i
		terms.append(button(surface,'%d · %s'%[i+1,Hearing.TERMS[i][0]],x,4,384,58,select_term.bind(i)))
		label(surface,Hearing.TERMS[i][1],x+12,70,360,114,19,ASH)
	var strip:=Panel.new()
	strip.add_theme_stylebox_override('panel',ui.frame(Color('3a2b31'),Color('886650')))
	place(surface,strip,0,206,1168,167)
	detail=label(strip,'',29,12,1110,139,23,BONE,true)

func refresh() -> void:
	if not is_instance_valid(detail): return
	if round_index==Hearing.ROUNDS.size():
		heading.text='Ce pui deasupra?'
		brief.text='Trei lucruri pot deschide judecata: o carte, niște file răzuite și un om viu. Ce pui deasupra va fi auzit întâi. Nu ții locul Sfatului și nu îi alegi acum pe cei care vor scrie numele.'
		for i in terms.size(): terms[i].modulate=AQUA if verdict==i else Color.WHITE
		detail.text='1–3 sau clic: așază deasupra dovada pe care vrei s-o audă întâi Sfatul. Poți întoarce foaia până o înmânezi.' if verdict<0 else Hearing.TERMS[verdict][2]
		notice.text='Alegerea se păstrează la înmânare. Hotărârea Sfatului urmează separat.'
		action.text='E · Dă mărturiile Sfatului'
		action.disabled=verdict<0
		return
	var round_data: Dictionary = Hearing.ROUNDS[round_index]
	heading.text='%d / %d    %s'%[round_index+1,Hearing.ROUNDS.size(),round_data.name]
	brief.text=round_data.brief
	for i in card_buttons.size():
		card_buttons[i].text='%d · %s'%[ORDER[round_index].find(i)+1,cards[i][0]]
		card_buttons[i].modulate=AQUA if i==selected else (ASH if i in slots else Color.WHITE)
	for i in slots.size():
		var enabled:=cross or i<3
		var value := 'Așază aici' if enabled else 'Rezervată împotrivirii'
		if slots[i]>=0: value=cards[slots[i]][0]
		slot_buttons[i].text='%s · %s\n%s'%[HOTKEYS[i],ROLES[i],value]
		slot_buttons[i].disabled=not enabled
	detail.text=cards[selected][1] if selected>=0 else 'Trage foaia în buzunar sau alege cu 1–8 / clic și așază cu Z X C V / clic. Apasă pe un buzunar fără foaie aleasă ca să-l golești.'
	lip.text=round_data.objection if cross else 'Citește fiecare foaie. Așază de la stânga la dreapta urma, legătura și dovada.'
	notice.text='Indiciu: '+round_data.hint if help_on else warning
	if notice.text.is_empty(): notice.text='Esc: la drum. Fără înmânare, cercetarea reîncepe de la prima mărturie.'
	action.text='E · Răspunde împotrivirii' if cross else 'E · Supune legătura judecății'
	action.disabled=false

func select_card(index: int) -> void:
	selected=-1 if selected==index else index
	warning=''
	refresh()

func place_card(index: int) -> void:
	if not cross and index==3: return
	if selected>=0:
		var old:=slots.find(selected)
		if old>=0: slots[old]=-1
	slots[index]=selected
	selected=-1
	warning=''
	refresh()

func select_term(index: int) -> void:
	verdict=index
	refresh()

func act() -> void:
	if round_index==Hearing.ROUNDS.size():
		if verdict>=0: resolve(verdict)
		return
	warning=Hearing.review(slots,cross)
	if warning.is_empty():
		if not cross:
			cross=true
			warning='Primele trei foi au fost primite. Răspunde acum celui care se împotrivește.'
		else:
			round_index+=1
			clear_case()
			if round_index==Hearing.ROUNDS.size(): lay_terms()
			else: lay_case()
	refresh()

func clear_case() -> void:
	cross=false
	selected=-1
	slots.fill(-1)
	warning=''

func reset_current() -> void:
	if round_index==Hearing.ROUNDS.size(): verdict=-1
	else: clear_case()
	refresh()

func key_action(key: Key) -> bool:
	if key==KEY_E:
		act()
		return true
	if round_index==Hearing.ROUNDS.size():
		if key<KEY_1 or key>KEY_3: return false
		select_term(key-KEY_1)
		return true
	if key>=KEY_1 and key<=KEY_8:
		select_card(ORDER[round_index][key-KEY_1])
		return true
	var index: int = [KEY_Z,KEY_X,KEY_C,KEY_V].find(key)
	if index<0: return false
	place_card(index)
	return true
