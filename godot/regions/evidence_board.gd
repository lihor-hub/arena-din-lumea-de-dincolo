extends 'res://regions/court/interactions/table.gd'
## The tools model a local object. Confirming returns to testimony; only the ruling is saved.

const BOARDS := {
	'wheel':['Vadul de lemn','Repornește roata fără să iei tot pârâul. Două măsuri o învârt; una trebuie să treacă la vale.',
		['Întoarce stavila de sus','Ridică poarta roții','Schimbă scurgerea spre luncă']],
	'fire':['Focul fără sfadă','Du o lumină albă până la poartă, fără să lași vreun fum galben deasupra râpei.',
		['Întoarce paravanul din turn','Mută felinarul de pe șa','Schimbă vatra din râpă']],
	'court.selvedge':['Cele două tivuri','Potrivește pânza scoasă de sub icoană cu tivul pe care ți l-a arătat femeia cu fusul. Nu tăia pânza.',
		['Întoarce pânza pe față / pe dos','Schimbă capătul din care citești','Mută bara la următoarea gaură']],
	'copper.flour':['Proba cu apă la dig','Toarnă trei măsuri pe machetă. Ține uscat drumul grâului, dar lasă două măsuri să treacă pe la roată.',
		['Mută pana șanțului','Schimbă gura de sub palete','Alege locul unde torni apa']],
	'glass.rime':['Flacăra lângă geam','Mișcă opaițul între cele două guri. Cercetează de unde intră vântul și pe unde poate ieși fumul.',
		['Mută opaițul sus / jos','Schimbă zăvorul de jos','Schimbă deschiderea de sus']],
	'beyond.post':['Nodul Floarei','Ai o mostră de la Floarea. Refă-i nodul pe cuiul care rămâne la prag, fără să legi scrisoarea nimănui cu sila.',
		['Alege capătul firului','Treci firul pe altă față a cuiului','Mai treci capătul o dată prin ochi']],
}

var id: String
var settings := [0,0,0]
var tested := 0
var proof := false
var feedback := ''
var readout: Label
var tools: Array[Button]=[]

func build(folio: CanvasLayer, resolved: Callable, closed: Callable, kicker: String) -> void:
	super.build(folio,resolved,closed,kicker)
	open(_lay_out)

func _lay_out() -> void:
	clear_surface()
	var info: Array=BOARDS[id]
	for i in 3:
		tools.append(button(surface,'%d · %s'%[i+1,info[2][i]],21+379*i,36,352,67,_change.bind(i)))
	readout=label(surface,'',21,128,1110,184,26,BONE,true)
	label(surface,'1–3 sau clic · lucrează     E · probează     R · reia     Esc · ieși fără să pecetluiești',21,320,1110,60,20,AQUA)
	refresh()

func _change(index: int) -> void:
	if proof: return
	var count:=3 if (id=='court.selvedge' and index==2) or (id=='fire' and index==1) or (id=='beyond.post' and index!=1) else 2
	settings[index]=(settings[index]+1)%count
	feedback=''
	refresh()

func _wheel() -> Vector2i:
	var brook: int = 3 if settings[0]==0 or settings[1]==0 else settings[2]
	return Vector2i(3-brook,brook)

func _flour() -> Vector2i:
	var wheel: int=2*settings[1] if settings[2]==1 else settings[1]
	var road: int=3-wheel if settings[0]==0 else 0
	return Vector2i(wheel,road)

func refresh() -> void:
	if tools.is_empty(): return
	var info: Array=BOARDS[id]
	heading.text=info[0]
	brief.text=info[1]
	for item in tools: item.disabled=proof
	match id:
		'wheel':
			var flow:=_wheel()
			readout.text='Spre roată: %d / 2     Spre luncă: %d / 1\nStavila: %s     Roata: %s     Scurgerea: %s'%[flow.x,flow.y,
				['ocolire','spre moară'][settings[0]],['închisă','ridicată'][settings[1]],['închisă','spre luncă'][settings[2]]]
		'fire':
			readout.text='Turn: paravanul lasă lumina %s.\nȘa: felinarul stă %s.\nRâpă: %s.'%[['către pădure','către creastă'][settings[0]],
				['jos, sub peretele de piatră','sus, către poartă','în dosul culmii'][settings[1]],['fum galben din focul lui Costea','jar acoperit'][settings[2]]]
		'court.selvedge':
			var first: String='× × ×   │   × ×' if settings[1]==1 else '× ×   │   × × ×'
			var stitch: String=first if settings[0]==1 else '— —   │   — — —'
			readout.text='Tivul Litiei:      × × ×   │   × ×       gaura din mijloc\nTivul probei:    %s       %s'%[stitch,['prima gaură','gaura din mijloc','ultima gaură'][settings[2]]]
		'copper.flour':
			readout.text='Torni la %s. Pana trimite ce rămâne %s.\nGura roții este %s. Pârâul nu urcă niciodată spre dig.'%[
				['cotul drumului','gura din amonte'][settings[2]],['peste drum','în stuf'][settings[0]],['închisă','deschisă'][settings[1]]]
		'glass.rime':
			readout.text='Opaițul e %s. Jos: %s. Sus: %s.\nAi văzut suflul de jos: %s. Ai văzut ieșirea de sus: %s.'%[
				['sus','jos'][settings[0]],['deschis','zăvorât'][settings[1]],['închis','întredeschis'][settings[2]],'da' if (tested&1)!=0 else 'nu','da' if (tested&2)!=0 else 'nu']
		'beyond.post':
			readout.text='Mostra Floarei: lângă capătul scurt · pe dos · două treceri.\nFirul tău: %s · %s · %d treceri prin ochi.'%[['la mijloc','lângă capătul scurt','lângă capătul lung'][settings[0]],['pe față','pe dos'][settings[1]],settings[2]]
	notice.text=feedback if not feedback.is_empty() else ('Poți proba de mai multe ori. Urma rămâne acolo.' if help_on else '')
	action.text='E · Continuă' if proof else 'E · Probează'

func act() -> void:
	if proof:
		resolve(0)
		return
	match id:
		'wheel':
			proof=_wheel()==Vector2i(2,1)
			feedback='Roata prinde apă. Se aude pârâul și după stavilă.' if proof else 'Două măsuri la roată și una în albia veche.'
		'fire':
			proof=settings==[1,1,1]
			if settings[2]==0: feedback='Straja de la poartă încă vede fumul galben.'
			elif settings[0]==0 or settings[1]!=1: feedback='La poartă nu se vede semnalul din turn. Caută o trecere peste șa.'
			else: feedback='De la poartă răspunde un singur foc alb. Straja a văzut.'
		'court.selvedge':
			proof=settings==[1,1,1]
			feedback='Crucea de la îmbinare cade peste aceeași gaură de ac.' if proof else 'Crestătura din mijloc și numărul crucilor trebuie să cadă la fel.'
		'copper.flour':
			var result:=_flour()
			proof=result==Vector2i(2,0)
			feedback='Pe drum: %d. Pe la roată: %d. În stuf: %d.'%[result.y,result.x,3-result.x-result.y]
		'glass.rime':
			if settings[0]==1 and settings[1]==0:
				tested|=1
				feedback='Flacăra se culcă spre paturi. Vântul intră pe jos.'
			elif settings[0]==0 and settings[1]==1 and settings[2]==1:
				tested|=2
				feedback='Firul de fum trece pe sus fără să sufle în paturi.'
			else: feedback='Aici flacăra stă pe loc. Schimbă gura de aer sau mută opaițul.'
			proof=tested==3
		'beyond.post':
			proof=settings==[1,1,2]
			feedback='Nodul se ține când tragi firul; se desface dacă tragi capătul scurt.' if proof else 'Nu se așază ca mostra. Ai luat firul din același capăt?'
	refresh()

func reset_current() -> void:
	settings=[0,0,0]
	tested=0
	proof=false
	feedback=''
	refresh()

func key_action(key: Key) -> bool:
	if key>=KEY_1 and key<=KEY_3: _change(key-KEY_1)
	elif key==KEY_E: act()
	else: return false
	return true
