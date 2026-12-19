extends 'res://regions/court/interactions/table.gd'
## Work at the press or the flood gauge, then carry the result by hand.

const COPPER := 'copper.flume'
const COURT := 'court.press'
const BELL := 'bell_fitting'
const TITLES := {COURT:'Hârtia de sub pecete', COPPER:'Cupa de probă', BELL:'Limba de bronz'}
const WAVES := [4,6,3]
const LIMITS := [Vector3i(2,2,1),Vector3i(2,3,0),Vector3i(2,2,1)]

var id: String
var phase := 0
var measured := 0 # water still at the upstream mark
var moves := Vector3i.ZERO
var note := ''
var gauge: Label
var tools: Array[Button] = []
var needs := [Vector3i(0,1,1), Vector3i(1,2,0)]

func build(folio: CanvasLayer, resolved: Callable, closed: Callable, kicker: String) -> void:
	super.build(folio,resolved,closed,kicker)
	open(_lay_out)

func _lay_out() -> void:
	clear_surface()
	gauge=label(surface,'',35,17,1096,212,27,BONE,true)
	for i in 3: tools.append(button(surface,'',22+379*i,268,365,76,_turn.bind(i)))
	refresh()

func rounds() -> int:
	return 2 if id==COURT else 3

func _turn(i: int) -> void:
	if phase==rounds(): return
	moves[i]=(moves[i]+1)%(4 if id==COPPER else (3 if i==1 else 2))
	note=''
	refresh()

func refresh() -> void:
	if not is_instance_valid(gauge): return
	var finished:=phase==rounds()
	heading.text=TITLES[id]
	brief.text='1–3 sau clic · potrivește     E · încearcă     R · ia lucrul de la capăt'
	for key in tools: key.visible=not finished
	action.text='E · Ia lucrarea' if finished else 'E · Încearcă'
	notice.text=note
	if finished:
		gauge.text={COPPER:'Cupa are trei semne. Ia-o la adăpostul Oanei.',COURT:'Pe tras au rămas atât slovele, cât și pecetea. Sava le poate deosebi acum.',BELL:'Limba se leagănă liber. Mărioara își ia mâna de pe scară.'}[id]
		return
	match id:
		COPPER:
			var crest: Vector3i=LIMITS[phase]
			var channels := ['Vad','Stuf','Șanț']
			for i in 3: tools[i].text='%d · %s  %d / %d'%[i+1,channels[i],moves[i],crest[i]]
			var incoming: int=WAVES[phase]
			gauge.text='Unda %d / 3 · Vin %d măsuri, mai sunt %d.\nDupă deschidere rămân %d sus. Digul ține 2. La sfârșit lasă sus cel mult 1.\nȚine cupa în vad: trebuie să treacă două măsuri la fiecare undă.'%[phase+1,incoming,measured,measured+incoming-moves.x-moves.y-moves.z]
			if help_on and note.is_empty(): notice.text='La vârf, șanțul bate înapoi. Stuful primește mai mult atunci; lasă în amonte loc pentru rest.'
		COURT:
			tools[0].text='1 · Hârtia: '+['cu scrisul sus','cu scrisul jos'][moves.x]
			tools[1].text='2 · Apăsarea: '+['slabă','mijlocie','tare'][moves.y]
			tools[2].text='3 · Unealta: '+['pană','trestie'][moves.z]
			gauge.text=['I · Întinde urma pe dosul foii. Trestia nu taie, dar dacă apeși prea puțin sare peste adâncituri. Dacă apeși tare, hârtia udă se rupe.',
				'II · Întoarce foaia și ridică pecetea. Pana copiază marginea sub apăsare tare; la mijloc repetă doar cutele.'][phase]
		BELL:
			tools[0].text='1 · Funia: '+['întinsă','slăbită'][moves.x]
			tools[1].text='2 · Știft: '+['jos','la mijloc','sus'][moves.y]
			tools[2].text='3 · Pana: '+['scoasă','bătută'][moves.z]
			gauge.text=['I · Funia ține limba pieziș. Luca arată gaura din mijloc: acolo intră știftul. Nu bate pana cu bronzul sub povară.',
				'II · Bate pana cât funia încă e moale. Știftul rămâne la mijloc. Nu încerca încă bătaia.',
				'III · Știftul și pana țin. Întinde funia ca să vezi dacă limba atinge buza, fără să schimbi prinderea.'][phase]

func act() -> void:
	if phase==rounds():
		resolve(0)
		return
	if id==COPPER:
		var limit: Vector3i=LIMITS[phase]
		var rest: int=measured+WAVES[phase]-moves.x-moves.y-moves.z
		if moves.z>limit.z: note='Șanțul bate înapoi. Sub prag s-ar uda făina.'
		elif moves.y>limit.y: note='Stuful nu ține atâta la unda asta.'
		elif moves.x!=2: note='Cupa cere două măsuri în vad: la mai puțin nu se citește, la mai mult o ia apa.'
		elif rest<0: note='Nu vine atâta apă. Citește semnul din amonte.'
		elif rest>2 or (phase==2 and rest>1): note='Rămâne prea multă apă sus. Mai lasă-i o ieșire.'
		else:
			measured=rest
			phase+=1
			note='Semnul a prins. %d măsuri au rămas deasupra.'%measured
	else:
		var pattern := needs if id==COURT else [Vector3i(1,1,0),Vector3i(1,1,1),Vector3i(0,1,1)]
		if moves==pattern[phase]:
			phase+=1
			note='Lucrarea ține. Treci la următorul pas.'
		else: note='Urma nu iese întreagă. Verifică fața, unealta și apăsarea.' if id==COURT else 'Limba atinge buza. Nu sună până nu ții bronzul drept.'
	refresh()

func reset_current() -> void:
	phase=0
	measured=0
	moves=Vector3i.ZERO
	note=''
	refresh()

func key_action(key: Key) -> bool:
	if key>=KEY_1 and key<=KEY_3: _turn(key-KEY_1)
	elif key==KEY_E: act()
	else: return false
	return true
