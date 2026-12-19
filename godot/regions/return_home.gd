extends RefCounted

const Copper = preload('res://regions/copper/story/facts.gd')
const Beyond = preload('res://regions/beyond/story/facts.gd')
const TITLE := 'Jurământul celor Trei Clopote'
const ENDS := ['Viața · Straja din noapte', 'Moartea · Loc la masă', 'Legământul · Mâini la hotar']
const EVENTS := {
	'valley.reunion': {'at':'square','title':'Întâmpin-o pe Mărioara lângă clopot','needs':['beyond.vigil']},
	'valley.sanda': {'at':'hamlet','title':'Vorbește cu Sanda despre fiica ei','needs':['valley.reunion'],'optional':true},
	'valley.lucahome': {'at':'forge','title':'Caută-l pe Luca la fierărie','needs':['valley.reunion']},
	'valley.oath': {'at':'toader','title':'Hotărăște cu obștea ce se va cere de la clopote','needs':['valley.lucahome'],
		'choices':['Viața · Oprește a treia bătaie','Moartea · Sună cu numele lui Luca','Legământul · Primește învoiala']},
	'valley.after': {'at':'square','title':'Ascultă ce s-a schimbat după jurământ','needs':['valley.oath']},
}

static func can_covenant(data: Dictionary) -> bool:
	return data.bells.events.has('beyond.parley') or Copper.echoes(data).get('watch_tongue',false)

## Gate new choices only. An oath already recorded by an older build keeps its outcome.
static func allows_oath(data: Dictionary, answer: int) -> bool:
	match answer:
		1: return not Copper.echoes(data).get('watch_tongue',false)
		2: return can_covenant(data)
	return answer==0

static func luca_taken(data: Dictionary) -> bool:
	return data.bells.events.get('valley.oath',-1)==1 and not data.bells.get('kept_achim_payment',false)

static func page(id: String, data: Dictionary) -> Dictionary:
	var record: Dictionary = data.bells.events
	var copper := Copper.echoes(data)
	match id:
		'valley.reunion':
			var memory := 'Când i-am strigat „Mamă!”, s-a uitat întâi în urma mea. Apoi mi-a îndreptat nodul de la șorț, cum face de când mă știu.'
			if record['beyond.name']==0:
				memory='I-am întins mamei pânza pe care mi-am scris numele. L-a citit încet. La M a râs și m-a strâns de mână.'
			return {'speaker':'Mărioara','words':memory+' Am pus cununa la uscat. Luca m-a văzut din piață și s-a dus drept la fierărie. Îi duc cina acolo. Vii? Nu știu cu ce să încep.'}
		'valley.sanda':
			var cloth := 'Când Ilinca mi-a pus fila în palmă, nu mi-am adus aminte de Mărioara. Am citit numele și m-am dus să caut ghergheful mic, fiindcă altceva nu-mi mai trecea prin cap.'
			if record['court.watch']==0: cloth='Am citit numele de pe tabla din piață. O vecină a făcut cruce. I-am zis să înceteze, că pe fata mea n-am îngropat-o.'
			return {'speaker':'Sanda','words':cloth+' Azi mă uit cum își coase tivul. Își urăște M-ul, zice că-i strâmb. N-o las să-l descoasă.'}
		'valley.lucahome':
			var meeting := [
				{'speaker':'Mărioara','words':'Ți-am adus cina. La Sânziene mi-ai zis să ies de sub clopot. Mai ții minte?'},
				{'speaker':'Luca','words':'Țin minte că am tras de funie. Și că dimineața aveam două străchini în față. Am spălat-o pe cea curată. Am crezut că așa se face când nu știi ce-ai uitat.'},
				{'speaker':'Mărioara','words':'Eu știu ce-ai făcut. Mă mai gândesc ce am să-ți spun despre asta. Azi mănânc cu tine, dacă pui apă în cană.'},
			]
			if data.choices.get('17')==1:
				meeting[1].words='Țin minte scara. Eu o țineam când a tras judele de funie. Și dimineața aveam două străchini în față. Am spălat-o pe cea curată. Am crezut că așa se face când nu știi ce-ai uitat.'
				meeting[2].words='Cu judele mai am de vorbit. Cu tine vreau să mănânc. Pune apă în cană, că pe drum am băut numai cât mi-a picat de pe streașină.'
			if record.get('beyond.vigil')==0:
				meeting.append({'speaker':'Costea','words':'La pod te-am pus în lanț. La masa mamei am spus asta. M-am întors s-o spun și aici. Mă duc la jude și încep de la capăt.'})
				meeting.append({'speaker':'Luca','words':'Spune și cât ai luat pentru lanț. Vin să te ascult. De iertat, te iert eu când pot.'})
			if copper.get('border_paid',false):
				return {'speaker':'Luca','lead_in':meeting,'words':'Pe răbojul din luncă scrie ACHIM. Rada mi-a arătat și scândura pe care a ținut-o în mână. Am numărat crestăturile cu ea. Un om a plătit deja și clopotul ține până la soroc. Eu vin cu tine la jude. Vreau să aud pe cine se bizuie satul când se termină sorocul.'}
			if copper.get('watch_tongue',false):
				var draft := 'Șerban mi-a adus desenul înapoi cu urme de clește.'
				if copper.get('luca_design_seen',false): draft='Ții minte desenul din șorț? Șerban l-a prins deasupra vetrei.'
				return {'speaker':'Luca','lead_in':meeting,'words':draft+' Mi-a zis că limba a bătut și Achim a rămas lângă Oana. Am crezut că o să mă întrebe cât am greșit la tipar. M-a întrebat dacă vin la schimb. Dacă vreți straja asta și aici, vreau să-mi știe Manea ora la care ies din fierărie.'}
			var work := 'Am lăsat foaia minerilor la Rada. I-am promis că noi doi o s-o citim până la capăt, cu oamenii de față.'
			if record['copper.forge']==1: work='Am lucrat turnătura de la Șerban. Îi fac un zăvor din ea: o singură manetă, din amândouă părțile.'
			return {'speaker':'Luca','lead_in':meeting,'words':work+' Dacă satul mai are nevoie de un nume, îl dau pe al meu. Mărioara a dat fără s-o întrebe nimeni. Eu cer să fiu ascultat. Dacă tragi funia pentru mine, spune-i lui Manea să țină ucenicia deschisă.'}
		'valley.oath':
			var has_oath := can_covenant(data)
			var prompts := {0:'Viața · Punem strajă',1:'Moartea · Numele lui Luca'}
			if has_oath: prompts[2]='Legământul · Învoiala'
			var alternative := ' Pentru altă învoială, ascultă-i pe Sânziana și Iovan, apoi vorbește cu Zmeul la masa de hotar; drumul din piață e deschis.'
			if record.has('beyond.parley'): alternative=' Zmeul și-a dat cuvântul. Obștea poate primi învoiala, cu muncă de ambele părți și cu dreptul fiecăruia de a spune nu.'
			elif has_oath: alternative=' La luncă solzul a primit straja lui Achim. Putem ține aceeași învoială la amândouă malurile. Oamenii din luncă au cerut să-și aleagă singuri schimbul.'
			var choice := 'Cu numele lui Luca păstrăm paza încă șapte ani. Fără a treia bătaie rămânem cu straja noastră și cu iarna la zid.'
			if copper.get('border_paid',false):
				prompts[0]='Viața · Oprește bătaia'
				prompts[1]='Moartea · Păstrează plata'
				choice='Plata pentru bătaia de la Sânziene s-a luat în luncă. Dacă o păstrăm, arama ne ține până la soroc și tot va cere un nume. Putem lăsa clopotul jos și pune pază chiar de azi. Omul luat rămâne dincolo.'
			elif not allows_oath(data,1):
				prompts.erase(1)
				choice='Luca și-a dat cuvântul pentru un schimb la hotar. Pentru bătaie, niciun om de aici nu și-a dat numele. Putem coborî clopotul ori ține straja cu limba din luncă.'
			var result := {'speaker':'Ilinca','words':choice+alternative,'prompts':prompts}
			if not Beyond.legacy(record):
				var threshold := 'La prag nu chemăm pe nimeni. Fata Sandei a trecut pe poteca pe care o știi tu.'
				match Beyond.life(record):
					'yearly': threshold='La prag aprindem lumină la Sânziene. Pe acolo vin cei care vor să vină, nu cei pe care îi chemăm noi cu arama.'
					'sanziana': threshold='Vochița și-a strigat fata la prag. Dinu a numărat-o cu glas tare lângă ceilalți patru.'
				result.lead_in=[{'speaker':'Ilinca','words':threshold+' Asta a hotărât Clopotul Vieții. Acum hotărâm cine ține paza.'}]
				match data.choices.get('19',-1):
					0: result.lead_in.append({'speaker':'Ilinca','words':'La masa noastră ai lăsat cana mea lângă a ta. Așa mă întrebi dacă vreau să mai stau. Mi-ar plăcea să învețe și obștea să întrebe înainte să hotărască pentru cineva.'})
					1: result.lead_in.append({'speaker':'Ilinca','words':'În vale m-ai ascultat până la capăt, chiar când drumurile noastre s-au despărțit. La masă, azi, vreau să lăsăm același răgaz fiecăruia.'})
			return result
		_:
			return {'speaker':'Ilinca','words':ending(data)}

static func ending(data: Dictionary) -> String:
	var record: Dictionary = data.bells.events
	var copper := Copper.echoes(data)
	match record['valley.oath']:
		1:
			if not luca_taken(data):
				var name := 'Am citit ACHIM de pe foaia Radei.'
				if copper.get('ilinca_copied',false): name='Am citit ACHIM de pe copia mea. Cerneala nu s-a șters odată cu glasul.'
				return name+' Luca mi-a ținut lumina cât am bătut numele la pomenire. Oana a ascultat cu cana în poală. Paza ține până la soroc. În fiecare an punem câte o crestătură, ca să știm cât a mai rămas.'
			return 'Clopotul a răspuns. Am scris „Luca” pe dosul unei străchini, cât încă-l citesc de pe solz. Mărioara a ținut strachina nemișcată cât am scris. La pomenire îl citim și pe al lui, cu toate numele din pomelnic. La fierărie, Manea ține ucenicia deschisă. Avem șapte ani să găsim o plată pe care n-o întindem altcuiva.'
		0:
			if copper.get('border_paid',false):
				return 'Luca a coborât clopotul Învoielii cu frânghia lui Manea. La luncă, Oana a întrebat dacă omul de pe foaie vine acasă. Ilinca i-a ținut scrisoarea deschisă până a terminat de spus ce își amintește: o cană la ușă, nimic mai mult. La zid, Toader a luat schimbul de seară.'
			return 'Clopotul Vieții a sunat. Al Morții i-a răspuns. La al treilea am ascultat până s-a răcit cina. Hotarul nu mai stă în aramă: Toader a ieșit la prima strajă, cu o pătură pe umeri. Mărioara i-a pus o strachină în mână, iar Luca i-a adus încă una pentru omul de schimb.'
	var last := 'Rada a deschis socoteala aramei și Zmeul a pus primul ban pentru ziua de muncă.'
	if record.get('beyond.parley',1)==1: last='Luca și Iovan au ridicat zăvorul de probă. Zmeul și Toader au rămas la prima strajă, fiecare pe partea lui.'
	if not record.has('beyond.parley'):
		last='Luca a venit la luncă să audă limba pe care a desenat-o. Achim a bătut o dată și i-a arătat locul unde se scrie ora schimbului.'
	if copper.get('border_paid',false):
		last+=' Oana duce cana la pragul dintre sate. Paza de azi nu îi aduce fiul înapoi; a cerut voie să-l caute.'
	var border := ' Poarta cea veche stă zidită. Au bătut în lemn, de-o parte și de alta a pietrei.'
	if data.choices.get('17')==0: border=' La vad, omul de schimb a cerut apei voie să treacă.'
	return last+border+' Clopotul din piață cheamă oamenii la schimb, cât sunt încă oameni care vor să vină.'
