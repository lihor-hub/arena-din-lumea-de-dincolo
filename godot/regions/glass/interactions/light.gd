extends RefCounted
## The board is an optical circuit: all lanterns are traced from their sources after every move.

const A := 'A'
const B := 'B'
const DELTAS := [Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]
const EXIT := [1,0,3,2] # backslash
const SLASH := [3,2,1,0]
const MIRRORS := ['╱','╲','┼']
const DEVICE := ['m','s']
const ROOMS := [
	{
		'name':'Palma',
		'rows':['.........','Am...m...','.........','...#.....','..a..m...'],
		'voice':'Luca își lasă palma jos, dar își ține ochii pe suveică. „Nu mă vezi? Mi s-a părut că de câte ori iau mâna, nu mai rămâne nimeni.” Du lumina la urma palmei lui.',
		'hint':'Lasă lumina să treacă prin prima ramă, du-o în jos la cot și întoarce-o către palmă.',
		'seal':'Strigă-l pe Luca',
	},
	{
		'name':'Celălalt fir',
		'rows':['.....B...','Am...m.m!','.........','.....m..b','.a.s...m.'],
		'voice':'Luca slăbește singur firul galben, cum a văzut-o pe Mărioara. În urma lui rămân două semne. Dacă le luminezi pe amândouă, poate lăsa suveica unde e.',
		'hint':'La încrucișare lasă rama dreaptă pentru ambele lumini. Pânza din stânga jos e prinsă într-un oblon.',
		'seal':'Arată-i urmele',
	},
	{
		'name':'Loc pentru un om',
		'rows':['...B.....','Am.m..m.!','...s..m..','.b.m..m..','...!..m.a'],
		'voice':'„Nu mai spune că vine”, zice Luca înainte să apuci să vorbești. „Știu cum arată urma ei. Eu vreau să ies.” Luminează urmele tălpilor, fără să aprinzi chipurile din sticlă.',
		'hint':'Lumina rece coboară prin oblon, apoi merge spre stânga. Cea caldă coboară pe lângă chip și cotește abia pe rândul de jos.',
		'seal':'Fă-i loc lui Luca',
	},
]
const HOSPICE := [
	{
		'name':'Lampa de veghe',
		'rows':['A..m.....','.........','..a..m...','...m./...','.........'],
		'voice':'La căpătâiul patului e o lampă de tinichea, afumată numai pe o parte. Oglinda din zid nu se mai mișcă, dar ramele de pe stinghie încă se întorc.',
		'hint':'Bucata din zid trimite raza în sus. Adu lumina la ea dinspre stânga și întoarce raza la pat.',
		'seal':'Citește la căpătâi',
	},
	{
		'name':'Fereastra de sub zăpadă',
		'rows':['....B....','A..m..m.!','....s....','.b..m....','......m.a'],
		'voice':'Pe pat: „Șapte bolnavi, șase străchini.” Mai jos, alt scris: „A șaptea ține ploaia.” Pe tăblie sunt șapte crestături, dar numai șase nume. La fereastră se vede zăvorul oblonului dinspre cerdac.',
		'hint':'Lumina de la fereastră trece spre stânga, după oblon. Lampa cotește în jos în fața chipului din geam.',
		'seal':'Deschide oblonul dinspre cerdac',
	},
]

var rooms: Array
var route: int
var hospice_lit: bool
var phase := 0
var dirs := {}
var tracks: Array[Dictionary] = []
var cabinet := false
var finished := false
var message := ''

func _init(hospice := false, ascent_answer := -1, lit := false) -> void:
	cabinet=hospice
	rooms=HOSPICE if hospice else ROOMS
	route=ascent_answer
	hospice_lit=lit
	reset_room()

func tile(cell: Vector2i) -> String:
	if cell.x<0 or cell.x>=9 or cell.y<0 or cell.y>=5: return ''
	return rooms[phase].rows[cell.y][cell.x]

func reset_room() -> void:
	dirs.clear()
	finished=false
	message=''
	# Reaching Luca from either face exposes one of the couplings before starting this room.
	for y in 5:
		for x in 9:
			var cell:=Vector2i(x,y)
			if tile(cell) in DEVICE: dirs[cell]=0
	if not cabinet and phase==1 and route==0:
		dirs[Vector2i(5,1)]=2
		message='Dinspre corn vezi rama din mijloc pe muchie. O lași din capul locului pe trecere dreaptă.'
	if not cabinet and phase==2:
		if route==1:
			dirs[Vector2i(6,1)]=1
			message='Ai văzut prin răsuflătoarea ocnei unde întoarce lumina oglinda din dreapta.'
		if hospice_lit:
			dirs[Vector2i(3,2)]=1
			if not message.is_empty(): message+='\n'
			message+='Oblonul lăsat deschis la bolniță dă lumină și aici.'
	trace()

func manipulate(cell: Vector2i) -> void:
	if finished or not dirs.has(cell): return
	dirs[cell]=(dirs[cell]+1)%(3 if tile(cell)=='m' else 2)
	message=''
	trace()

func source_at(cell: Vector2i) -> bool:
	return tile(cell) in [A,B]

func trace() -> void:
	tracks.clear()
	for y in 5:
		for x in 9:
			var p:=Vector2i(x,y)
			if source_at(p): tracks.append(cast_ray(p))

func cast_ray(start: Vector2i) -> Dictionary:
	var hue:=tile(start)
	var direction:=0 if hue==A else 1
	var path: Array[Vector2i]=[start]
	var visited: Dictionary={}
	var cell:=start
	var ending: String
	while true:
		cell+=DELTAS[direction]
		var mark:=tile(cell)
		if mark.is_empty():
			ending='edge'
			break
		path.append(cell)
		if mark==hue.to_lower():
			ending='lit'
			break
		if mark in ['a','b','!','#',A,B] or (mark=='s' and dirs[cell]==0):
			ending=mark
			break
		var key:=Vector3i(cell.x,cell.y,direction)
		if visited.has(key):
			ending='loop'
			break
		visited[key]=true
		if mark=='/' or (mark=='m' and dirs[cell]==0): direction=SLASH[direction]
		elif mark=='m' and dirs[cell]==1: direction=EXIT[direction]
	return {'hue':hue,'path':path,'ending':ending}

func lit(hue: String) -> bool:
	for ray in tracks:
		if ray.hue==hue: return ray.ending=='lit'
	return false

func ready() -> bool:
	for ray in tracks:
		if ray.ending!='lit': return false
	return not tracks.is_empty()

func try_light() -> bool:
	if finished: return true
	if not ready():
		for ray in tracks:
			if ray.ending=='lit': continue
			var color := 'Lumina caldă' if ray.hue==A else 'Lumina rece'
			match ray.ending:
				'!': message='Chipul din luciu s-a aprins. Lasă-l în umbră și caută urma de pe piatră.'
				's': message='Raza se oprește în oblon. Ridică-l dacă vrei s-o lași să treacă.'
				'a','b': message=color+' ajunge la semnul greșit.'
				_: message=color+' nu ajunge încă la urmă. Urmărește raza până unde se pierde.'
			break
		return false
	if phase==rooms.size()-1: finished=true
	else:
		phase+=1
		reset_room()
	return false
