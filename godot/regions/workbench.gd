extends 'res://regions/court/interactions/table.gd'
## Hands-on mirror sequence. Until the last confirmation, nothing is saved.

const STEPS := [
	['Luca ridică palma și Mărioara o ridică după el. Cât timp Luca ține mâna pe sticlă, suveica sare mereu la capăt.',
		'Ține-i palma pe luciu', 'Spune-i să-și lase palma', 'Bate în sticlă',
		1, 'În oglindă se întoarce același gest. Luca trebuie să lase mâna jos ca să vezi ce ascunde palma.'],
	['Se vede nodul: firul albastru a intrat sub cel galben și stă întins. Mărioara lovește cu palma în suveică, dar o scoate abia după ce slăbește firul.',
		'Slăbește firul galben', 'Trage de firul albastru', 'Lovește din nou suveica',
		0, 'Nodul se strânge. Uită-te care fir îl ține apăsat pe celălalt.'],
	['Nodul s-a desfăcut. Muchia de sticlă se deschide lângă Luca, dar se închide când el întinde mâna spre Mărioara.',
		'Întinde-i cununa', 'Cheam-o pe Mărioara din luciu', 'Întinde-i mâna lui Luca',
		2, 'Luca trebuie să aleagă să iasă. În luciu a rămas urma Mărioarei; fata e în altă parte.'],
]

var phase := 0
var warning := ''
var buttons: Array[Button] = []
var status: Label
var diagram: Control

func build(folio: CanvasLayer, resolved: Callable, closed: Callable, kicker: String) -> void:
	super.build(folio,resolved,closed,kicker)
	open(lay_bench)

func lay_bench() -> void:
	clear_surface()
	buttons.clear()
	status=label(surface,'',35,12,1098,103,23,BONE,true)
	diagram=Control.new()
	diagram.mouse_filter=Control.MOUSE_FILTER_IGNORE
	place(surface,diagram,125,133,918,141)
	diagram.draw.connect(draw_bench)
	for i in 3:
		buttons.append(button(surface,'',20+382*i,293,366,68,choose.bind(i)))
	refresh()

func refresh() -> void:
	if not is_instance_valid(status): return
	var finished:=phase==STEPS.size()
	heading.text='Suveica din oglindă'
	brief.text='Lucrează pe rând. Alege cu 1–3 sau cu clic. Poți încerca din nou la fiecare pas.'
	notice.text='Citește ce ține firul și palma în loc înainte să alegi.' if help_on and warning.is_empty() else warning
	status.text='Luca îți prinde mâna și iese. „Merg după tine. De data asta nu mai iau urma din sticlă.”' if finished else STEPS[phase][0]
	for i in buttons.size():
		buttons[i].visible=not finished
		if not finished: buttons[i].text='%d · %s'%[i+1,STEPS[phase][i+1]]
	action.visible=finished
	action.text='E · Întoarce-te cu Luca'
	diagram.queue_redraw()

func draw_bench() -> void:
	diagram.draw_rect(Rect2(0,0,918,141),BACK)
	var center:=Vector2(459,70)
	diagram.draw_rect(Rect2(center-Vector2(120,51),Vector2(240,102)),Color('526477'))
	diagram.draw_line(Vector2(128,70),Vector2(790,70),Color('85adc6'),5,true)
	if phase<2:
		diagram.draw_line(center-Vector2(0,35),center+Vector2(0,36),GOLD,5,true)
		diagram.draw_arc(center,24,0,TAU,24,Color('b6d2e6'),3,true)
	else:
		diagram.draw_line(center+Vector2(26,-35),center+Vector2(26,36),GOLD,5,true)
		diagram.draw_circle(center-Vector2(12,0),5,AQUA)

func choose(index: int) -> void:
	if phase==STEPS.size(): return
	if index!=STEPS[phase][4]: warning=STEPS[phase][5]
	else:
		phase+=1
		warning=''
	refresh()

func act() -> void:
	if phase==STEPS.size(): resolve(0)

func reset_current() -> void:
	phase=0
	warning=''
	refresh()

func key_action(key: Key) -> bool:
	if key==KEY_E:
		act()
		return true
	if key<KEY_1 or key>KEY_3: return false
	choose(key-KEY_1)
	return true
