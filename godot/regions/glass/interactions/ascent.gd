extends RefCounted
## A move, a knot or a breath advances the same visible gust cycle. No real-time penalty.

const START := Vector2i(3,5)
const HOSPICE := Vector2i(1,3)
const JOIN := Vector2i(3,3)
const UPPER_RING := Vector2i(3,1)
const HIGH := Vector2i(3,0)
const LEE := Vector2i(5,1)
const WIND := [0,1,2,1,2,0,1,2]
const WEATHER := ['Acalmie', 'Vânt pieziș', 'Rafală']
const FOOTING := [0,1,2,0] # shelf, ledge, glazed ice, ring
const FLAGS := ['Adăpost', 'Muchie', 'Gheață', 'Inel']
const TILES := {
	START: [0,'Pragul de jos'],
	Vector2i(3,4): [2,'Scara udă'],
	Vector2i(2,5): [1,'Ocolul căruței'],
	Vector2i(1,5): [3,'Inelul de vamă'],
	Vector2i(1,4): [2,'Jgheabul căzut'],
	HOSPICE: [0,'Firida bolniței'],
	Vector2i(2,3): [1,'Cerdacul rupt'],
	JOIN: [3,'Piatra cu două cuie'],
	Vector2i(3,2): [2,'Spinarea lustruită'],
	UPPER_RING: [3,'Inelul de sub corn'],
	HIGH: [1,'Cornul de sus'],
	Vector2i(4,3): [1,'La dos de stâncă'],
	Vector2i(5,3): [3,'Troliul ocnei'],
	Vector2i(5,2): [2,'Gura ocnei'],
	LEE: [0,'Ieșirea prin ocnă'],
}
const MAX_GRIP := 4
const ROPE_REACH := 2
const TRACES := ['Praf de făină pe mânecă','Cenușă de cuptor pe sprânceană','Cerneală pe degetele Ilincăi']
const THREADS := [
	'Podul, piața, fierăria. Mâna ta mai știe pe unde ai trecut: la moară ți-ai șters-o pe haină.',
	'Cel pe care îl cauți râdea cu jumătate de gură. Ce urmă de la lucru îl deosebea de ceilalți?',
	'Aseară i-ai încredințat Ilincăi ce vă leagă. Caută mâna care a scris, printre cele trei urme.',
]

var hospice_lit: bool
var guided: bool
var short_rope: bool
var keepsake: int
var fixed_hook: bool
var at := START
var rest := START
var anchor := START
var reach := 0
var grip := MAX_GRIP
var beat := 0
var slips := 0
var saw_niche := false
var tied_high := false
var found_trace := false
var guide_knot := false
var message := ''

func _init(lit := false, guide := false, short := false, memory := -1, hook := false) -> void:
	fixed_hook=hook
	hospice_lit=lit
	guided=guide
	short_rope=short
	keepsake=memory

func reset() -> void:
	at=START
	rest=START
	anchor=START
	reach=0
	grip=MAX_GRIP
	beat=0
	slips=0
	saw_niche=false
	tied_high=false
	found_trace=false
	guide_knot=false
	message=''

func wind(ahead := 0) -> int:
	return WIND[(beat+ahead)%WIND.size()]

func sheltered(cell: Vector2i) -> bool:
	return TILES[cell][0]==0 or (hospice_lit and cell==Vector2i(2,3)) or (guided and cell==Vector2i(4,3))

func stress(cell: Vector2i) -> int:
	if sheltered(cell): return 0
	var exposure := maxi(0,wind()-int(cell.x>=4))
	return maxi(0,FOOTING[TILES[cell][0]]+exposure-(rope_hold() if reach>0 else 0))

func rope_hold() -> int:
	return 3 if short_rope or fixed_hook else 2

func in_fog() -> bool:
	return at==JOIN and keepsake>=0 and not found_trace

func recognize(trace: int) -> void:
	if not in_fog() or trace<0 or trace>=TRACES.size(): return
	if trace==keepsake:
		found_trace=true
		message='Îți amintești ce ți-a spus Ilinca. Din pâclă ies iar cele două poteci.'
	else:
		message='Urma asta aparține altei amintiri. Recitește ce ai încredințat Ilincăi.'

func verdict(cell: Vector2i) -> String:
	if cell==HIGH and not tied_high: return 'Cere nod la inelul de sub corn'
	if owes_knot(cell): return 'Cere nod la piatra cu două cuie'
	if sheltered(cell): return 'Adăpost · suflu întreg'
	var loss:=stress(cell)
	return '%d suflu · %s'%[loss,'aluneci' if loss>grip else 'priză bună']

func step(cell: Vector2i) -> void:
	if in_fog(): return
	var delta:=cell-at
	if not TILES.has(cell) or absi(delta.x)+absi(delta.y)!=1: return
	if owes_knot(cell):
		message='Prețul Ruxandrei: leagă funia aici pentru cei care urcă după tine.'
		return
	if cell==HIGH and not tied_high:
		message='Cornul e bun numai dacă lași o funie pentru cei din urmă. Leag-o la inelul de sub el.'
		return
	var loss:=stress(cell)
	beat+=1
	if loss>grip:
		at=rest
		grip=MAX_GRIP
		reach=0
		slips+=1
		message='Priza a cedat. Te-ai tras înapoi la ultimul loc sigur.'
		return
	at=cell
	grip-=loss
	reach=maxi(0,reach-1)
	message=''
	if sheltered(cell):
		grip=MAX_GRIP
		rest=cell
	if cell==HOSPICE and not saw_niche:
		saw_niche=true
		message='Pe prag scrie: „La viscol nu strigi. Înnădești funia.” Mai jos, altă mână: „Și tragi de probă, meștere.”'
	elif cell==Vector2i(5,3):
		message='Troliul a rămas prins în stâncă. În dosul lui aerul trage spre ieșire; vântul apucă mai puțin.'

func owes_knot(cell: Vector2i) -> bool:
	return at==JOIN and guided and not guide_knot and cell-at in [Vector2i.UP,Vector2i.RIGHT]

func brace() -> void:
	if in_fog(): return
	if TILES[at][0]==3:
		anchor=at
		rest=at
		reach=1 if short_rope else ROPE_REACH
		grip=MAX_GRIP
		if at==UPPER_RING: tied_high=true
		if at==JOIN and guided: guide_knot=true
		message='Funia scurtă a Vetei ține strâns la pasul următor.' if short_rope else 'Tragi de nod. Ține. Funia te sprijină la următorii doi pași.'
	elif sheltered(at):
		grip=MAX_GRIP
		message='Te lipești de perete și lași vântul să treacă.'
	else:
		grip=mini(MAX_GRIP,grip+1)
		message='Te lași spre piatră, îți găsești iar răsuflarea și urmărești următoarea rafală.'
	beat+=1

func result() -> int:
	if at==HIGH: return 0
	if at==LEE: return 1
	return -1
