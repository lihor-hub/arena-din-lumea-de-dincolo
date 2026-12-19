extends 'res://regions/copper/story/steps.gd'
## Răbojul întreg: joining Rada's half and the stranger's half of a split tally.
## Step two is a slider: 1 and 2 move the stranger's half, 3 squeezes the halves.

const RANGE := 3
const TARGET := 1
const START := -2
const LETTERS := 'ACHIM'

var offset := START

func _init() -> void:
	title='Răbojul întreg'
	brief='Îmbină cele două jumătăți. Alege cu 1–3 sau cu clic. R reia, H dă un indiciu.'
	steps=[
		['Pe o jumătate e coaja, pe cealaltă despicătura cu slovele arse. Cum le pui una peste alta?',
			['Despicătură peste despicătură','Coaja lui peste slovele Radei','Cap la cap, ca două bețe'], 0,
			'Rada clatină din cap. „Slovele sunt tăiate pe din două. Ca să le citești, trebuie să se privească.”',
			'Slovele arse sunt pe despicături. Două despicături se citesc numai față în față.'],
		['Despicăturile se privesc. Trage jumătatea lui spre jugul mic sau împinge-o spre capăt, apoi strânge-le.',
			['◀ Spre jugul mic','Spre capăt ▶','Strânge jumătățile'], -1, '',
			'Numără de la jugul mic. Crestăturile trebuie să treacă dintr-o jumătate în alta fără treaptă.'],
		['Răbojul s-a închis. Pe partea lui e o adâncitură roasă de un deget mare. Cine a ținut capătul celălalt?',
			['Rada, cu mâna ei','Sandu, de la frână','Omul fără nume, de la car'], 2,
			'Adâncitura e roasă de o mână cu inelarul scurt. Ai mai văzut palma asta, apăsată în aramă.',
			'Gândește-te la palma din placa de clopot și la toarta canei Oanei.'],
	]
	ending='Pe despicătură se citesc întregi slovele arse: ACHIM. Duce răbojul la vatra Oanei, să-l vadă omul cu ochii lui.'
	action='E · Du răbojul la vatra Oanei'

func reset() -> void:
	super.reset()
	offset=START

func sliding() -> bool:
	return phase==1

func choose(index: int) -> bool:
	if not sliding(): return super.choose(index)
	if index<0 or index>2: return false
	tries+=1
	warning=''
	if index==0: offset=maxi(-RANGE,offset-1)
	elif index==1: offset=mini(RANGE,offset+1)
	elif offset==TARGET:
		phase+=1
		return true
	else: warning=_slide_hint()
	return false

func solution() -> Array:
	var keys: Array = [0]
	for i in TARGET-START: keys.append(1)
	keys.append(2)
	keys.append(2)
	return keys

func _slide_hint() -> String:
	var gap:=TARGET-offset
	var marks:='un semn' if absi(gap)==1 else '%d semne'%absi(gap)
	if gap>0: return 'Crestăturile lui stau cu %s mai spre jug decât ale Radei. Împinge-o spre capăt.'%marks
	return 'Crestăturile lui stau cu %s mai spre capăt decât ale Radei. Trage-o spre jugul mic.'%marks

func aligned() -> bool:
	return offset==TARGET or phase>1

func draw(canvas: Control, view: Control) -> void:
	canvas.draw_rect(Rect2(0,0,998,168),view.BACK)
	var wood:=Color('8a6a48')
	var face:=Color('c79c6c')
	var shift: float = 0.0 if phase==0 else float(offset-TARGET)*54.0
	canvas.draw_rect(Rect2(60,18,880,58),wood)
	canvas.draw_rect(Rect2(60,68,880,8),face)
	var lower:=Rect2(60+shift,92,880,58)
	canvas.draw_rect(lower,wood)
	if phase>0: canvas.draw_rect(Rect2(lower.position.x,92,880,8),face)
	# The small yoke at the left end of Rada's half.
	canvas.draw_arc(Vector2(96,40),14,PI,TAU,12,view.GOLD,3,true)
	canvas.draw_line(Vector2(82,40),Vector2(82,58),view.GOLD,3,true)
	canvas.draw_line(Vector2(110,40),Vector2(110,58),view.GOLD,3,true)
	for i in 12:
		var x:=150.0+i*62.0
		canvas.draw_line(Vector2(x,18),Vector2(x,62),view.BONE,3,true)
		if i<11: canvas.draw_line(Vector2(x+14,18),Vector2(x+14,44),view.BONE,2,true)
		var lx:=x+shift
		if lx>lower.position.x and lx<lower.end.x:
			canvas.draw_line(Vector2(lx,106),Vector2(lx,150),view.ASH,3,true)
			if i<11: canvas.draw_line(Vector2(lx+14,124),Vector2(lx+14,150),view.ASH,2,true)
	for i in LETTERS.length():
		var x:=380.0+i*52.0
		if phase>0 and aligned():
			canvas.draw_string(view.Folio.Title,Vector2(x,98),LETTERS[i],HORIZONTAL_ALIGNMENT_LEFT,-1,40,view.RUST)
		else:
			canvas.draw_rect(Rect2(x,66,30,10),view.RUST)
			if phase>0: canvas.draw_rect(Rect2(x+shift,92,30,10),view.RUST.darkened(.25))
	if phase>=2: canvas.draw_circle(Vector2(lower.end.x-70,128),11,view.AQUA)
