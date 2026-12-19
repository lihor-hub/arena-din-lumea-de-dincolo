extends 'res://regions/court/interactions/table.gd'
## The watch advances only when the player moves. An unfinished watch has no save effects.

const SITES := ['Vatra lui Iovan','Fereastra','Pragul','Ulița','Poteca de mal','Cotul gârlei']
# Negative edges are impassable; the exposed banks cost more light than the lane.
const PATHS := [[-1,1,-1,-1,-1,1], [1,-1,1,-1,-1,-1], [-1,1,-1,1,3,-1],
	[-1,-1,1,-1,-1,-1], [-1,-1,3,-1,-1,3], [1,-1,-1,-1,3,-1]]
const DUTIES := [
	['Adăpostește paznicul ud','Răspunde luminii de schimb','Paznicul te vede de la geam, dar rămâne lângă sobă. De la cot trebuie să-i răspundă omul de schimb, nu clopotul.',
		'Omul ud își scoate cizmele. Așteaptă să i le ceară cineva, nu să fie trimis înapoi cu ele ude.', 'Din beznă răspunde un felinar. Cineva a ieșit de bunăvoie la schimb.'],
	['Copiază numele de pe hârtie','Așază copia în felinar','Din vale, cineva strigă că a rămas un loc gol. Îi trimiți numele de pe foaie; clopotul nu are voie să răspundă în locul tău.',
		'Hârtia e umedă. Sprijini degetul pe prima slovă înainte să o treci pe copia uscată.', 'Atârni copia în lumina felinarului. Pe malul celălalt, o mână o ia fără să tragă de altă funie.'],
	['Întreabă omul de la geam','Ascultă răspunsul de peste apă','Niciun mal nu poruncește celuilalt. N-ai de trecut pe nimeni în rândul străjii fără răspunsul lui.',
		'Femeia de la fereastră nu ia schimbul. Îți dă însă ulei și îți arată unde e lumina celui care s-a oferit.', 'Paznicul de dincolo ridică lampa: își ia singur schimbul. Tu îi arăți unde iese ultimul om din tură.'],
]

var oath := 0
var tools := false
var name_on_note := ''
var place_index := 0
var oil := 4
var done := 0
var feedback := ''
var tiles: Array[Button] = []
var work: Button
var status: Label

func build(folio: CanvasLayer, resolved: Callable, closed: Callable, kicker: String) -> void:
	super.build(folio,resolved,closed,kicker)
	open(_lay_out)

func _lay_out() -> void:
	clear_surface()
	for i in SITES.size():
		tiles.append(button(surface,'',21+(i%3)*379,12+(i/3)*91,352,74,_move.bind(i)))
	work=button(surface,'',21,218,730,57,_work,true)
	status=label(surface,'',21,288,1110,92,22,BONE,true)
	refresh()

func _cost(to: int) -> int:
	var edge: int=PATHS[place_index][to]
	return 2 if tools and edge==3 else edge

func refresh() -> void:
	if tiles.is_empty(): return
	var duty: Array=DUTIES[oath]
	heading.text='De veghe la cotul gârlei'
	brief.text=duty[2]
	for i in tiles.size():
		var cost:=_cost(i)
		var marker:= '  ●' if place_index==i else ''
		tiles[i].text='%d · %s%s%s'%[i+1,SITES[i],marker,'  ·  −%d ulei'%cost if cost>0 else '']
		tiles[i].disabled=cost<0
	var verb: String=duty[0] if place_index==1 and not (done&1) else ''
	if place_index==5 and not (done&2): verb=duty[1]
	work.text='C · '+verb if not verb.is_empty() else 'Fereastra și cotul sunt locuri de lucru.'
	work.disabled=verb.is_empty()
	var line: String=feedback if not feedback.is_empty() else ('Ambele datorii sunt împlinite. Probează una dintre ieșiri.' if done==3 else 'Mai ai de lucru la fereastră și la cot înainte să lași o ieșire deschisă.')
	status.text='În felinar: %d / 4 · %s\n%s'%[oil,SITES[place_index],line]
	notice.text='Întoarce-te la vatră pentru ulei. Trusa scurtează trecerea pe mal.' if help_on else '1–6 sau clic · mergi    C · lucrează    E · lasă ieșirea încercată'
	action.text='E · Lasă ieșirea spre uliță' if place_index==3 else ('E · Lasă ieșirea pe lângă apă' if place_index==4 else 'E · Încheie la una dintre ieșiri')
	action.disabled=done!=3 or not place_index in [3,4]

func _move(to: int) -> void:
	var cost:=_cost(to)
	if cost<0: return
	# Don't let the wick go out in the only corridor back to the fire.
	var return_cost: int=[0,1,2,3,3 if tools else 4,1][to]
	if oil<cost or (oil-cost<return_cost and not (done==3 and to in [3,4])):
		feedback='Nu ai ulei pentru dus și întors. Umple felinarul la vatră.'
	else:
		oil-=cost
		place_index=to
		feedback=''
		if to==0:
			oil=4
			feedback='Iovan îți umple felinarul. Locurile semnalate rămân semnalate.'
	refresh()

func _work() -> void:
	var duty: Array=DUTIES[oath]
	if place_index==1 and not (done&1):
		done|=1
		if oath==2: oil=4
		feedback=duty[3] if name_on_note.is_empty() else 'Copiezi «%s» de pe foaia umedă. De dincolo, omul de schimb nu strigă încă.'%name_on_note
	elif place_index==5 and not (done&2):
		if oath==1 and not (done&1): feedback='Ai felinarul, dar nu și numele. Întreabă la fereastră.'
		else:
			done|=2
			feedback=duty[4]
	refresh()

func act() -> void:
	if done==3 and place_index in [3,4]: resolve(int(place_index==4))

func reset_current() -> void:
	place_index=0
	oil=4
	done=0
	feedback=''
	refresh()

func key_action(key: Key) -> bool:
	if key>=KEY_1 and key<=KEY_6: _move(key-KEY_1)
	elif key==KEY_C: _work()
	elif key==KEY_E: act()
	else: return false
	return true
