extends RefCounted
## The homecoming after the oath: which ending the record reached, the stops the hero can walk to
## in the valley, and the scenery that changed there. Pure functions of the save.
##
## The oath itself (valley.oath 0/1/2) stays in return_home.gd and is never rewritten here.
## The Beyond decisions decide who came back, what the village heard and who keeps the border:
##   ending(data)      -> '' before the oath or on a legacy chapter, else one of ENDINGS.
##   stops(data)       -> [{at, speaker, words, lead_in?}] in suggested walking order (valley sites).
##   stop(site, data)  -> the stop at one valley site, or {}.
##   props(data)       -> [[centre, size, colour]] valley-local dressing for the reached ending.
##   closing(data)     -> one line to append to Home.ending(data) after the oath.
## First-year facts come from Tale.memory: the prologue wreath, Ionuț at the mill and, once the
## forest and the oak are both finished, Petru and Mihai at the lodge. Missing facts add nothing.

const F = preload('res://regions/beyond/story/facts.gd')
const Home = preload('res://regions/return_home.gd')
const Tale = preload('res://tale.gd')

## The hunter's lodge is free once Codrul and Fier și sânge are finished (no quest page waits there).
const LODGE := 'lodge'
## The square keeps the path back to the forgotten village, so the first stop is at the mill.
const MILL := 'mill'
## The market keeps the road to the Court, so Sânziana's parents wait at the crossroads.
const CROSSROADS := 'ruts'
const ENDINGS := {
	'watch': 'Viața · Straja din noapte',
	'table': 'Moartea · Loc la masă',
	'hands': 'Legământul · Mâini la hotar',
	'threshold': 'Pragul de Sânziene',
	'sanziana': 'Sânziana acasă',
}

static func _say(at: String, speaker: String, words: String) -> Dictionary:
	return {'at':at,'speaker':speaker,'words':words}

static func ending(data: Dictionary) -> String:
	var r := F.events(data)
	if not r.has('valley.oath') or F.legacy(r) or not r.has('beyond.bell'): return ''
	match int(r['valley.oath']):
		1: return 'table'
		2: return 'hands'
	match F.life(r):
		'sanziana': return 'sanziana'
		'yearly': return 'threshold'
	return 'watch'

static func stop(site: String, data: Dictionary) -> Dictionary:
	for entry in stops(data):
		if entry.at==site: return entry
	return {}

static func stops(data: Dictionary) -> Array:
	var r := F.events(data)
	var end := ending(data)
	if end.is_empty(): return []
	var out: Array = []
	out.append(_square(end,data))
	out.append(_hamlet(end,r))
	out.append(_forge(end,data))
	out.append(_toader(end,r))
	out.append(_grave(end,r))
	# Who came back and how the threshold was left show in every ending, Death included.
	if F.life(r)=='sanziana': out.append(_crossroads(r))
	if F.life(r)=='yearly': out.append(_manor(r))
	if F.answer(r,'beyond.vigil')==0: out.append(_bridge(data))
	var lodge := _lodge(data)
	if not lodge.is_empty(): out.append(lodge)
	return out

static func closing(data: Dictionary) -> String:
	match ending(data):
		'watch': return 'La a treia bătaie nu mai răspunde nimeni. Ascultăm liniștea până la zid, cu rândul de strajă scris pe ușa judelui.'
		'table': return 'La pomenire, numele se citesc cu anul lângă ele. Cine a dat, cine a fost luat și cine a ținut lumina.'
		'hands':
			return 'În piață atârnă răbojul de leafă.' if _paid_work(F.events(data)) else 'În piață atârnă rândul celor care au cerut să țină straja.'
		'threshold': return 'În piață stă un prag de piatră întors spre muchie. La Sânziene se aprinde de ambele părți.'
		'sanziana': return 'Dinu numără acum cinci copii. Pe al cincilea îl numără de două ori, ca să fie sigur.'
	return ''

static func _paid_work(r: Dictionary) -> bool:
	return F.answer(r,'beyond.parley')==0

# --- Stops -------------------------------------------------------------------

static func _square(end: String, data: Dictionary) -> Dictionary:
	var r := F.events(data)
	match end:
		'watch':
			var who := 'Toader a ieșit la prima strajă cu o pătură pe umeri.'
			if F.zmeu(r)=='let_go': who='La prima strajă a ieșit un om înalt, fără nume de pus pe listă. Toader l-a scris „Frate”, și omul n-a zis nimic.'
			return _say(MILL,'Mărioara',who+' De la moară se vede clopotul. Stă tot sus. Când bate, bate de două ori și pe urmă tace, iar tăcerea aia o ascultăm toți, cu lingurile în mână.'+_wreath(data))
		'table':
			var back := 'Pe dos scrie și Ignat, și Lazăr, și toți cei de pe fila de dincolo.' if F.death(r)=='both' else 'Pe dos am scris anul, să-l citim la soroc.'
			if Home.luca_taken(data):
				return _say(MILL,'Morărița Safta','A treia bătaie a căzut. Mărioara a pus două străchini și m-a întrebat pentru cine-i a doua. Ilinca mi-a arătat foaia: Luca. Am pus-o sub piatra de la ușă, să n-o ude stropii de la roată. '+back+_ionut(data))
			return _say(MILL,'Morărița Safta','Oana a pus cana la ușă și n-a mai mutat-o. Clopotul ține până la soroc. Ilinca mi-a lăsat foaia cu ACHIM s-o citească oamenii când vin la moară. De câte ori mătur, o ridic și mă uit. '+back+_ionut(data))
		'hands':
			var man := 'Luca a adus limba de strajă după tiparul din luncă. Omul de la celălalt capăt a răspuns cu ciocanul, ca la fierărie.'
			match F.answer(r,'beyond.parley'):
				0: man='Zmeul a pus primul ban pe răboj. M-a întrebat unde stă omul de schimb când plouă. I-am arătat acoperișul și s-a apucat să-l repare.'
				1: man='Șoimu s-a trecut singur la primul schimb. N-a ținut pe nimeni. Zice că nu știe ce să facă cu mâinile, așa că le ține la spate.'
			var board := 'Răbojul de leafă' if _paid_work(r) else 'Rândul străjii'
			return _say(MILL,'Mărioara',man+' '+board+' atârnă la stâlpul clopotului. Cine vine la schimb își pune singur crestătura.'+_wreath(data))
		'threshold':
			return _say(MILL,'Mărioara','Am pus pragul de piatră în piață, cu fața spre muchie. Luca a zis că-i strâmb. Eu am zis că-i întors, că așa e acolo. La Sânziene aprindem lumânarea și vedem cine vine. Sânziana zice că vine. Smaranda zice că se gândește.'+_wreath(data))
	return _say(MILL,'Sânziana','Ăla de colo e clopotul care m-a luat? E mai mic decât credeam. Mărioara zice să nu-l scuip. Nu-l scuip, că nu ajung de aici. Îi arăt numai sâmburii.')

## The prologue wreath, remembered by the one who plaited it. Old saves without a vow add nothing.
static func _wreath(data: Dictionary) -> String:
	match Tale.memory(data).wreath:
		'given': return ' Pe clopot am pus o cunună nouă. Pe cea veche, a ta, o țin în ladă.'
		'roof': return ' Cununa ta tot pe acoperișul judelui stă. Toader zice că n-o dă jos până nu-i spun a cui e.'
	return ''

## Ionuț, the mill boy Costea paid, after Safta kept him (0) or Toader set him to the sacks (1).
static func _ionut(data: Dictionary) -> String:
	match Tale.memory(data).ionut:
		'safta': return ' Ionuț a scris numele și cu făină, pe ușă.'
		'toader': return ' Ionuț o citește tare la fiecare sac.'
	return ''

static func _hamlet(end: String, r: Dictionary) -> Dictionary:
	var cloth := 'Mărioara și-a cusut M-ul strâmb pe tivul șorțului. Eu n-o las să-l descoasă.'
	if F.answer(r,'beyond.promise')==1: cloth='Mărioara a adus pânza terminată. Pe tiv sunt litere de la oameni pe care nu-i știu. Le-am numărat: șapte. A lăsat loc pentru o mână.'
	if r.has('beyond.spindle'): cloth+=' Firul de la tiv e tors altfel decât al nostru, mai strâns. Zice că i l-a dat o femeie pe nume Floarea.'
	match end:
		'sanziana': return _say('hamlet','Sanda',cloth+' Azi am pus trei străchini: una pentru ea, una pentru mine și una pentru fata lui Dinu, care vine la noi la tors. Le învăț pe amândouă. Se ceartă pe suveică.')
		'threshold': return _say('hamlet','Sanda',cloth+' La Sânziene vrea să urce la prag să-i ducă Sânzianei o pară. I-am zis că urc și eu. Nu de dor. Așa, să văd unde a stat.')
		'table': return _say('hamlet','Sanda',cloth+' Când a bătut clopotul a treia oară, m-a ținut de mână. Ea pe mine. Ca să nu uit eu, zicea.')
	return _say('hamlet','Sanda',cloth+' Seara stă în prag și se uită spre muchie. Nu-i dor. Zice că așa se uita clopotarul la peri, să știe dacă au înflorit.')

static func _forge(end: String, data: Dictionary) -> Dictionary:
	var r := F.events(data)
	if end=='table' and Home.luca_taken(data):
		var words := 'Ucenicia stă deschisă. Pe nicovală am lăsat cleștele cum îl ținea el, cu degetul mare îndoit.'
		if F.death(r) in ['both','cast']: words+=' Ilinca a citit numele clopotarului: Ignat. Dacă-l vezi, întreabă-l dacă Luca are cu cine sta la masă.'
		elif r.has('beyond.ignat'): words+=' Tu i-ai aflat numele clopotarului, așa am auzit. Când mai treci pe-acolo, întreabă-l dacă Luca are cu cine sta la masă.'
		else: words+=' Dacă duci cleștele peste prag, poate găsești o mână care-l ține la fel.'
		return _say('forge','Manea',words)
	var echo := 'Bat zăvorul pentru clopot: o singură manetă, de amândouă părțile.'
	if F.death(r)=='cast': echo='Iovan mi-a trimis un desen: numele bătute în buza clopotului, întoarse pe dinăuntru. Am stat o seară cu el pe genunchi și n-am zis nimic.'
	if r.get('beyond.toma',-1)==0: echo+=' Seara bat de două ori rar și o dată repede. E un salut pentru un fierar din Târg, pe care nu l-am cunoscut.'
	return _say('forge','Luca',echo+' Mărioara vine în fiecare dimineață să-mi spună cum se aude roata morii. Ca să nu uit iar. N-o să uit.')

static func _toader(end: String, r: Dictionary) -> Dictionary:
	var watch := 'Am scris rândul de strajă pe ușă: Toader, Manea, Luca, Sanda și cine mai vine. Nu mai cerem clopotului să ne păzească.'
	match end:
		'table': watch='Clopotul ne mai ține șapte ani. Am scris pe ușă cât a mai rămas și am pus lângă fiecare an un om care să caute altă plată. Primul sunt eu.'
		'hands':
			watch='Am pus în dreptul fiecărui ceas câte două locuri, unul pentru fiecare mal. Achim mi-a arătat cum se lasă loc la urmă, dacă vrea cineva să se treacă singur.'
			match F.answer(r,'beyond.parley'):
				0: watch='Am scris pe ușă leafa și ceasul. Zmeul a semnat cu un solz. Dacă lipsește cineva la ieșire, se oprește lucrul. Nimeni nu rămâne acolo pentru încă un ban.'
				1: watch='Am scris pe ușă ceasul fiecărui schimb. Nu încui până nu răspunde omul de pe celălalt mal. Șoimu a cerut să vină primul. I-am zis să aducă o haină, nu paloșul.'
		'threshold': watch='Am scris pe ușă rândul de strajă și, dedesubt, o noapte pe an fără strajă: Sânzienele. Fârtatul a zis că-i nebunie. Nefârtatul a zis că-i socoteală.'
		'sanziana': watch='Am scris pe ușă rândul de strajă. Dinu a cerut să facă el schimbul din noaptea de Sânziene. Zice că a stat șapte ani treaz degeaba. Acum să stea cu folos.'
	if F.zmeu(r)=='let_go' and end!='watch': watch+=' Fârtatul stă și el de strajă, cu schimb și cu ceas. Doarme prost.'
	return _say('toader','Toader',watch)

static func _grave(end: String, r: Dictionary) -> Dictionary:
	match F.death(r):
		'both': return _say('grave','Ilinca','Am citit amândouă filele la pomenire. Pe cea de dincolo, de la dreapta la stânga. Femeia cu fusul din Târg a plâns la Floarea. Bătrânul de la ușa zidită a bătut cu toiagul la Toma. Nimeni nu și-a amintit. Toți au ascultat.')
		'kept': return _say('grave','Ilinca','Am citit fila din vale. Pe cea de dincolo n-am avut-o: Smaranda a pus-o sub roată. Am lăsat după fiecare nume o clipă de tăcere. Pentru ceilalți am lăsat tăcerea întreagă.')
	var tail := ' Dincolo, zice Iovan, se aud la fel, întoarse.'
	if end=='table': tail=' Când a bătut a treia oară, numele s-au auzit înaintea celui nou.'
	return _say('grave','Ilinca','La pomenire, Clopotul Morții a bătut și numele din buza lui s-au auzit pe rând: Ignat, Lazăr, Smaranda, Floarea, Toma, Veta, Sânziana.'+tail)

static func _crossroads(r: Dictionary) -> Dictionary:
	var call := 'Vochița a strigat-o de la răscruce, cum a strigat-o la judecată.' if F.answer(r,'beyond.cradle')==1 else 'Vochița a cântat cum legăna lada, mai rar, și fata a recunoscut-o.'
	return _say(CROSSROADS,'Dinu',call+' Sânziana s-a oprit, a scuipat un sâmbure de pară până la șanț și abia pe urmă a venit la noi. Anica zice că-i leită ea. Nu-mi amintesc de ea. O număr. Cinci.')

static func _manor(_r: Dictionary) -> Dictionary:
	return _say('manor','Boierul Radu','Clopotul de aici a sunat azi singur, o dată. Am zis că s-a desprins limba. Femeia care ține cheia zice că a auzit pragul. La Sânziene i-am zis să-l bată ea, cu mâna. Să știe cei de dincolo că-i așteptăm, nu că-i chemăm.')

static func _bridge(data: Dictionary) -> Dictionary:
	var words := 'Aici l-am pus pe Luca în lanț. Îl mai văd cum își trăgea mâneca peste fier.'
	if Home.luca_taken(data):
		words='Țin minte cum am închis lanțul. Nu mai știu chipul celui prins. Ilinca mi-a întors strachina cu numele în sus: Luca. De acolo îl știu, nu din amintire. Mâna care a tras de lanț era a mea.'
	words+=' Din lutul mamei am pus o strachină pe parapet, pentru bănuții celor rămași în drum. Nu pentru mine.'
	if F.death(F.events(data))=='both': words+=' La obște, Ilinca a citit și numele mamei. N-a plâns nimeni. Eu m-am uitat la mâinile mele.'
	return _say('bridge','Costea',words)

## Petru and Mihai after both forest stories. The lake answer decides whose song Mihai keeps or
## whose name the Iele call; going out to the ridge watch is Petru's own offer from the Tărâm.
static func _lodge(data: Dictionary) -> Dictionary:
	var year := Tale.memory(data)
	if not year.forest_done or not year.oath_done: return {}
	var r := F.events(data)
	var home := ''
	match year.song:
		'given': home='Mihai fredonează cântecul tău când despică lemne. L-am oprit o dată să-i spun că nu-i al lui. M-a întrebat al cui e și n-am știut ce să-i zic.'
		'returned': home='Mihai zice că acum cânți altfel. Eu zic că bine că mai cânți.'
		_: home='Mihai mă strigă pe nume de trei ori pe zi. Zice că, dacă ielele mi-l țin la lună plină, el mi-l ține ziua.'
	var watch := ' Toader a scris „casa vânătorului” la schimb. Mihai s-a oferit. Am șters cu mâneca și m-am scris pe mine, numai la tura de zi. Băiatul a păstrat creta.'
	if year.song=='petru': watch=' La luna plină, Mihai îmi lasă opincile la ușă. Nu vine după mine la lac. Am scris ziua de schimb cu mâna mea, să nu iasă nimeni de la strajă să mă caute.'
	if r.has('beyond.petru'): watch+=' Când m-am întors de pe muchie, băiatul mi-a numărat degetele. Îi lasă acum pe toți să intre întâi la căldură; îi numără după.'
	return _say(LODGE,'Vânătorul Petru',home+watch)

# --- Dressing ------------------------------------------------------------------

## [centre, size, colour] in valley coordinates. Low rows, clear of every approach (sites stay walkable).
static func props(data: Dictionary) -> Array:
	var r := F.events(data)
	var rows: Array = []
	match ending(data):
		'watch': rows.append([Vector3(-7.6,.12,3.4),Vector3(.9,.24,.9),'6e5a45'])          # watch-fire stones by Toader's door
		'table': rows.append([Vector3(8.4,.05,3.3),Vector3(.3,.08,.3),'b9a27c'])            # the second bowl at the forge
		'hands': rows.append([Vector3(1.6,.6,7.6),Vector3(.12,1.2,.5),'8a6a48'])            # the wage tally on the bell post
	if F.life(r)=='yearly': rows.append([Vector3(0,.06,8.2),Vector3(1.6,.12,.5),'8f8f86'])         # stone threshold facing the ridge
	if F.life(r)=='sanziana': rows.append([Vector3(-24.6,.12,2.4),Vector3(.5,.24,.5),'7d7155'])       # three stones at Sanda's, for the girls
	if F.death(r)=='both': rows.append([Vector3(-10.6,.05,-12.8),Vector3(.6,.04,.4),'efe6d2'])  # both pages at the graves
	if r.get('beyond.vigil',-1)==0: rows.append([Vector3(1.4,.05,-6.2),Vector3(.28,.08,.28),'9f674e'])  # Costea's bowl on the bridge
	return rows
