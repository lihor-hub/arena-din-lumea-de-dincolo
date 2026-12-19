extends RefCounted
## Survey the two banks from the same bridge. The water and street views share landmarks.

const TITLE := 'Fântâna întoarsă'
const BLUE := Color('75b5d8')
const CENTRES := [-224.,105.,241.]
var title := TITLE
var brief := 'Privește în apă, apoi caută casa pe planul uliței. E pune semnul. R reia, H dă un indiciu.'
var selected := 0
var reflection := true
var warning := ''

func reset() -> void:
	selected=0
	reflection=true
	warning=''

func options() -> Array:
	return ['Spre stânga','Uită-te spre uliță' if reflection else 'Uită-te în apă','Spre dreapta']

func choose(index: int) -> void:
	match index:
		0: selected=clampi(selected+(1 if reflection else -1),0,CENTRES.size()-1)
		1: reflection=not reflection
		2: selected=clampi(selected+(-1 if reflection else 1),0,CENTRES.size()-1)
	warning=''

func prompt() -> String:
	if reflection: return 'ÎN APĂ    ·    La una dintre case vezi un fir albastru legat de ușor.'
	return 'PE ULIȚĂ    ·    Pune semnul pe casa cu firul albastru. Podul din mijloc îți arată de unde privești.'

func help() -> String:
	return 'Ține podul din mijloc drept reper. În apă se schimbă mâna, dar casele rămân pe același mal.'

func action_visible() -> bool:
	return true

func action_label() -> String:
	return 'E · Însemnează casa'

func finished() -> bool:
	return not reflection and selected==1

func commit() -> bool:
	if reflection: warning='Însemnează drumul pe uliță. Pe apă, creta nu ține.'
	elif not finished(): warning='Semnul a căzut la altă casă. Mai caută firul albastru față de pod.'
	return finished()

func solution() -> Array:
	return [1,2]

func draw(canvas: Control, _view: Control) -> void:
	var size := canvas.size
	var middle := size.x*.5
	var side := -1. if reflection else 1.
	var soil := Color('304952') if reflection else Color('393632')
	canvas.draw_rect(Rect2(0,0,size.x,size.y),soil)
	canvas.draw_rect(Rect2(0,90,size.x,31),Color('537e8b') if reflection else Color('746758'))
	for bridge in [-278.,0.,278.]:
		canvas.draw_rect(Rect2(middle+bridge-10,85,20,42),Color('c4ac87'))
	for i in CENTRES.size():
		var at := Vector2(middle+side*CENTRES[i],53)
		var house := Rect2(at-Vector2(35,21),Vector2(70,42))
		canvas.draw_rect(house,Color('aa9174'))
		canvas.draw_rect(Rect2(at+Vector2(-6,4),Vector2(12,17)),soil)
		if reflection and i==1:
			canvas.draw_line(at+Vector2(-9,6),at+Vector2(-15,28),BLUE,5)
		if i==selected:
			canvas.draw_rect(house.grow(6),Color('f3c683'),false,3)
	canvas.draw_line(Vector2(middle,153),Vector2(middle,129),Color('f3c683'),3)
	canvas.draw_polyline(PackedVector2Array([Vector2(middle-5,136),Vector2(middle,129),Vector2(middle+5,136)]),Color('f3c683'),3)
