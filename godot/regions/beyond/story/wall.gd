extends RefCounted
## Reorder a whole register against its independent witnesses. The rope-worn entry stays covered.

const SLIPS := ['Sub funie','Lazăr','Smaranda','Floarea','Toma','Veta','Sânziana']
const MARKS := ['rândul ros','strajă','ulcior','fus','ciocan','cheie','anul fără nume']
const YEARS := [49,42,35,28,21,14,7]
const START := [0,5,4,3,6,2,1]
const ORDER := [0,1,2,3,4,5,6]
var title := 'Pomelnicul de dincolo'
var brief := 'Cu 1 și 3 mergi pe șir. Cu 2 ridici o filă și o schimbi cu alta. E probează și pecetluiește. R reia, H dă un indiciu.'
var slips := START.duplicate()
var cursor := 1
var lifted := -1
var warning := ''
var court_signs: bool

func _init(signs_known: bool = false) -> void:
	court_signs=signs_known

func reset() -> void:
	slips=START.duplicate()
	cursor=1
	lifted=-1
	warning=''

func options() -> Array:
	return ['Fila din stânga','Ridică fila' if lifted<0 else 'Așază fila aici','Fila din dreapta']

func choose(index: int) -> void:
	match index:
		0: cursor=maxi(1,cursor-1)
		1:
			if lifted<0: lifted=cursor
			else:
				var previous: int=slips[cursor]
				slips[cursor]=slips[lifted]
				slips[lifted]=previous
				lifted=-1
		2: cursor=mini(slips.size()-1,cursor+1)
	warning=''

func prompt() -> String:
	return 'Lazăr a ținut straja acum 42 de ani. Fusul vine la plata de după ulcior. Toma e al treilea de la capătul cel mai nou. Cheia vine după ciocan, iar Sânziana a fost luată ultima.'

func help() -> String:
	if court_signs: return 'În Târg ai potrivit semnele cu oamenii. Uită-te la semnele lor de pe file și la anii săpați în lemn.'
	return 'Scândura are câte o crestătură pentru șapte ani. Rândul de sub funie rămâne acoperit.'

func action_visible() -> bool:
	return true

func action_label() -> String:
	return 'E · Pecetluiește pomelnicul'

func finished() -> bool:
	return lifted<0 and slips==ORDER

func commit() -> bool:
	if lifted>=0: warning='Mai ai o filă în mână. Așaz-o întâi.'
	elif not finished(): warning='Sunt file care nu se potrivesc cu mărturiile. Poți schimba orice filă ridicată.'
	return finished()

func solution() -> Array:
	return [2, 2, 2, 2, 2, 1, 0, 0, 0, 0, 0, 1, 2, 2, 2, 2, 1, 0, 0, 0, 1, 2, 2, 2, 1, 0, 1, 2, 2, 1, 0, 1]

func draw(canvas: Control, _view: Control) -> void:
	var size := canvas.size
	canvas.draw_rect(Rect2(Vector2.ZERO,size),Color('302923'))
	var font := ThemeDB.fallback_font
	var width := size.x/7.
	for i in slips.size():
		var x := i*width
		var slip: int = slips[i]
		var paper := Rect2(x+5,31,width-10,105)
		var color := Color('cdc09e') if i!=0 else Color('a29a88')
		if i==lifted: color=Color('8cbdc0')
		canvas.draw_rect(paper,color)
		if i==cursor: canvas.draw_rect(paper,Color('f3c683'),false,3)
		canvas.draw_string(font,Vector2(x+5,21),'%d de ani'%YEARS[i],HORIZONTAL_ALIGNMENT_CENTER,width-10,16,Color('ebdec5'))
		canvas.draw_string(font,Vector2(x+5,72),SLIPS[slip],HORIZONTAL_ALIGNMENT_CENTER,width-10,19,Color('271e1d'))
		canvas.draw_string(font,Vector2(x+5,105),MARKS[slip],HORIZONTAL_ALIGNMENT_CENTER,width-10,15,Color('514032'))
