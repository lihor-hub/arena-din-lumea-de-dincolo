extends RefCounted
## Romanian scene text for Tărâmul Celălalt. page(id, data) -> {speaker, words}.
## Person pages are speech only. Inspect and encounter pages may narrate.
## lead_in pages come before a choice or board, reaction pages after the answer is saved.
## Every state read here goes through facts.gd. tests/story_test.gd enumerates the variants for the bank.
## One page holds at most four dialogue lines (about 360 characters); longer scenes are split.

const F = preload('res://regions/beyond/story/facts.gd')

const IGNAT := 'Clopotarul'
const MARIOARA := 'Mărioara'
const SANZIANA := 'Sânziana'
const LAZAR := 'Lazăr'
const WARDEN := 'Paznicul stăvilarului'
const FLOAREA := 'Floarea'
const TOMA := 'Toma'
const SOIMU := 'Șoimu'
const SMARANDA := 'Smaranda'
const IOVAN := 'Iovan'
const COSTEA := 'Costea'
const FARTAT := 'Fârtatul'
const NEFARTAT := 'Nefârtatul'
const ZMEU := 'Zmeul cel Bătrân'

static func _say(speaker: String, words: String) -> Dictionary:
	return {'speaker':speaker,'words':words}

static func page(id: String, data: Dictionary) -> Dictionary:
	var r := F.events(data)
	match id:
		'beyond.threshold': return _say(IGNAT,_threshold(data))
		'beyond.well': return _say('Fântâna întoarsă','Ghizdurile sunt ude, deși pe ulița asta n-a plouat niciodată. În apă satul stă drept, cum îl știi de acasă, iar perii își țin crengile în jos. Pe piatra de la margine cineva a zgâriat: „Ce vezi în apă e acasă. Ce vezi pe uliță e aici.”')
		'beyond.promise': return _say(MARIOARA,'I-am promis Sânzianei că nu plec fără ea. Ea zice că nu pleacă până n-o strigă mama ei cu gura ei. Și aseară un om înalt a bătut cuie în stăvilar, iar doi de-ai Zmeului au luat filele clopotarului. Fără apă și fără file nu mai pleacă nimeni de aici. Mă iei cu tine să vedem?')
		'beyond.sluice': return _say(WARDEN,'Stai! Cine-i acolo? Fârtatul mi-a lăsat cuiele astea în pază. Zice că, dacă trece apa, cei de aici vor să plece înapoi, iar clopotul o să ceară pe alții în locul lor. Eu am stat de strajă toată viața. Nu las postul'+(', nici pentru tine, nici pentru fata asta.' if F.companion(r) else ' pentru un drumeț.'))
		'beyond.life': return _say(IGNAT,'Limba Vieții se mișcă de una singură, cât să-i dai o direcție. Fata Sandei și-a recunoscut numele. Dacă vrea, poate trece pragul. Rămâne de spus ce se întâmplă cu pragul după ea. Spune tu, că eu am tras destul.')
		'beyond.pages': return _say(SOIMU,'Bunicul a zis să nu iasă nicio filă fără el. Pe filele astea se face socoteala la masă: câți ați dat voi, câți am ținut noi. Moșul de colo păzește cealaltă ușă și nu vorbește. Tu de care parte stai?')
		'beyond.wall': return _say('Scândura cu nume','Lângă clopotniță, pe o scândură văruită, Nefârtatul a scris cu cretă numele de pe fila Tărâmului: fără ani, fără semne, înghesuite ca să încapă. Lângă ele ai pus fila. Sus de tot, un rând e ros, ca de o funie trasă de multe ori peste el.')
		'beyond.death': return _say(IGNAT,_death_page(r))
		'beyond.bell': return _say(ZMEU,'Am ținut și la ocnă o funie. Doisprezece erau la capătul ei. N-am lăsat-o și n-am putut s-o trag. Acum țin iar. Ia-mi-o, dacă poți. Sau spune-mi ce să fac cu ea, că eu n-am știut niciodată.')
		'beyond.vigil': return _say(COSTEA,_vigil(data))
		'beyond.petru':
			var words := 'Mihai mi-a spus să nu trec nicio piatră pe care n-o pot trece la întoarcere. I-am zis să nu mă aștepte treaz. Uite că-l ascult eu primul.'
			if data.get('answers',[]).size()>0 and data.answers[0]==1:
				words='La lac, Ileana mi-a ținut numele cât să-mi găsesc băiatul. Am rugat-o eu. Dacă mi l-ar fi luat fără să mă întrebe, ce-aș fi avut să-i spun lui Mihai la întoarcere?'
			return _say('Petru, vânătorul',words+' Pun pietrele pe muchie, să vezi drumul când vine apa. La adunare să le spui că eu ies la schimb. Pe băiat nu-l treci în catastif; se trece singur, dacă vrea.')
		'beyond.spindle': return _say(FLOAREA,_spindle(r))
		'beyond.cradle': return _say(SANZIANA,'Tu ai fost la ei. Cum sună mama? Nu cum arată, cum sună. Ca să știu dacă e ea când strigă. Pe tata îl recunosc eu: Mărioara zice că numără copiii pe degete la poartă.')
		'beyond.toma': return _say(TOMA,'Iovan mi-a dat nicovala lui. Bat de dimineață și nu-mi iese decât un ritm: de două ori rar și o dată repede. Așa bătea tata în ușa fierăriei când întârziam la masă. Nu-mi mai aduc aminte cum îl chema. Doar cum bătea.')
		'beyond.ignat': return _say(IGNAT,'Ai văzut rândul de sus? Nu mi-l spune încă. Funia asta am tras-o o viață și îi știu fiecare nod. Poate că pe ea scrie și numele meu, dacă știi unde să cauți.')
		'beyond.fartatul': return _say(FARTAT,_testament(r,_fartat(r)))
		'beyond.nefartatul': return _say(NEFARTAT,_testament(r,_nefartat(r)))
		'beyond.dawn': return _say(IGNAT,_dawn(data))
		'beyond.brothers': return _say(NEFARTAT,_brothers_after(data))
	return {}

## Earned answers. Combat opens on 0; the bout itself records the approach.
static func prompts(id: String, data: Dictionary) -> Dictionary:
	var r := F.events(data)
	match id:
		'beyond.sluice':
			var out := {0:'Coboară la stăvilar'}
			if F.lazar_known(r): out[2]='Spune-i lui Lazăr unde l-a luat clopotul'
			return out
		'beyond.pages':
			var out := {0:'Intră între cele două uși'}
			if F.read_mirrored(r): out[2]='Citește-i străjerului rândul cu ciocanul'
			return out
		'beyond.bell':
			var out := {0:'Urcă la funie'}
			if F.allows_answer(r,'beyond.bell',2): out[2]='Numără-i cu el pe cei doisprezece'
			return out
		'beyond.cradle':
			var out := {}
			for i in 3:
				if F.allows_answer(r,id,i): out[i]=['Cântă-i ca Vochița','Spune-i de judecată','Spune-i că n-ai auzit-o'][i]
			return out
		'beyond.life':
			var out := {0:'Închide pragul',1:'Pragul, la Sânziene'}
			if F.sanziana_ready(r): out[2]='Sânziana vine acasă'
			return out
		'beyond.death':
			var out := {0:'Ambele file la obște',1:'Fila Tărâmului rămâne'}
			if r.has('beyond.iovan'): out[2]='Bate numele în clopot'
			return out
		'beyond.toma':
			return {0:'Spune-i de bătrânul de la ușa zidită',1:'Lasă-l să bată singur'} if F.signs_known(r) else {1:'Lasă-l să bată singur'}
	return {}

static func lead_in(id: String, data: Dictionary) -> Array:
	var r := F.events(data)
	match id:
		'beyond.threshold':
			return [_say(IGNAT,'Șterge-ți tălpile. Nu de noroi, aici nu e noroi. De drum. Cine coboară de pe muchie aduce pe tălpi ce n-a apucat să uite, și pe urmă se trezesc perii mei înflorind în iulie.')]
		'beyond.promise':
			return [_say(MARIOARA,'Când am venit, n-aveam nume. Sânziana m-a luat de mână și m-a dus la ea pe prispă. Mi-a dat o pară și jumătate de pernă. Jumătatea bună.')]
		'beyond.sluice':
			var lead := [_say('Stăvilarul uscat','Albia gârlei e seacă de un stat de om. Pe pietre zac pești de sticlă, cu gura deschisă. Două cuie de fier țin închise porțile stăvilarului. Lângă ele, un străjer bătrân ține o suliță fără vârf, cu fața spre nimeni.')]
			if F.companion(r): lead.append(_say(MARIOARA,'Ăsta strigă „Cine-i acolo?” și la pisici. Nu-l lua în nume de rău. Pisicile nu-i răspund niciodată.'))
			return lead
		'beyond.pages':
			var lead := [_say('Ușile străjii','Casa are două uși: una spre vale, una spre Tărâm. În fiecare stă câte un străjer cu o filă sub braț. Pe una sunt scrise drept numele din vale. Pe cealaltă, întors, ca în oglindă, numele celor de aici.')]
			lead.append(_say(TOMA,'Lasă băiatul. Eu stau aici fiindcă mi s-a promis ceva. Altă plată. Zmeul zice că un nume se poate cumpăra înapoi, dacă știi cui să-l plătești.'))
			return lead
		'beyond.life':
			var lead := [_say('Clopotnița întoarsă','În cadrul de lemn atârnă trei clopote cu gura în sus, ca niște străchini. Cel mai mic, al Vieții, are buza udă. De când curge gârla, picură din el pe scânduri.')]
			lead.append(_sheet(r,FARTAT,'Închide pragul după fată. Dacă află satul că dincolo de muchie îi trăiesc uitații, nu mai stă nimeni de strajă, toți urcă. Iarna vine și peste cei care se uită în urmă.'))
			lead.append(_sheet(r,NEFARTAT,'Deschide-l o noapte pe an, la Sânziene. Cine vrea să vină, vine. Cine vrea să rămână, rămâne. Nu-i treaba noastră să ținem pe fiecare în partea lui.'))
			lead.append(_sheet(r,FARTAT,'Tu lași pragul deschis și vii când te cheamă dorul. Eu rămân să-i scot din apă pe cei care vin după tine. Scrie și numele tău la schimb, frate.'))
			lead.append(_sheet(r,NEFARTAT,'Îl scriu. Și când vine un om la prag, îl întreb ce vrea înainte să-l ridic pe brațe. Noi doi n-am întrebat pe nimeni când am bătut cuiele.'))
			if F.companion(r): lead.append(_say(MARIOARA,'Pe mine m-a numărat vreunul din voi? Când ați zis „un nume la șapte ani”, v-ați uitat la mine?' if F.brothers_here(r) else 'Pe mine m-a numărat vreunul din ei? Pe foaie scrie „un nume”. Eu sunt un nume?'))
			if F.sanziana_ready(r):
				var call := 'Mi-ai cântat cântecul ei. Dacă o aud la prag, am să știu că-i mama.'
				if F.answer(r,'beyond.cradle')==1: call='Mama m-a strigat la judecată. Dacă mă mai strigă o dată, la prag, vreau să vin.'
				lead.append(_say(SANZIANA,call+' Pietrele le las aici, să aibă pe ce sta cine vine după mine.'))
			else:
				lead.append(_say(IGNAT,'Sânziana stă la prispa cu trei pietre și așteaptă glasul mamei. Poți merge s-o asculți. Dacă hotărăști acum, pentru ea pragul rămâne cum îl lași.'))
			return lead
		'beyond.death':
			var lead := [_say('Clopotul Morții','Clopotul Morții e cel mai greu dintre cele trei. Pe buză, Iovan a lăsat un loc gol de o palmă, ca pentru o inscripție. Ții amândouă filele: numele din vale, scrise drept, și pe cele de aici, scrise întors.')]
			lead.append(_say(SMARANDA,'Fila noastră rămâne aici. Nu suntem o datorie pe care s-o plătească obștea voastră. Cine vrea să ne știe, să vină și să întrebe.'))
			if r.has('beyond.iovan'): lead.append(_say(IOVAN,'Dă-mi filele o noapte. Bat numele în buza clopotului. Când bate la o îngropăciune, să se audă și cei de aici, nu numai cel din groapă.'))
			else: lead.append(_say(IGNAT,'Iovan ar zice să le bați în aramă. Dar nu l-ai întrebat, iar el nu se bagă unde n-a fost chemat.'))
			return lead
		'beyond.bell':
			var under := 'Sânzianei și ai Mărioarei' if not F.companion(r) else 'Sânzianei'
			var lead := [_say('Sub clopotniță','Scândurile scârțâie. Printre ele se văd ochii '+under+', care s-au ascuns acolo când au auzit gârla. Zmeul cel Bătrân a prins funia Clopotului Învoielii cu amândouă mâinile. Cuiul Fârtatului s-a îndoit, iar funia trage singură.')]
			lead.append(_say(ZMEU,'Stai acolo. Dacă dau drumul, a treia bătaie cade de dincoace, peste cine e mai aproape. Dacă țin, hotărăsc eu. Du-le vorba celor de jos: mâini, nu nume. Altfel dau drumul.'))
			if F.companion(r): lead.append(_say(MARIOARA,'Minte. Mâinile îi tremură de-un ceas. Nu dă drumul. Nu știe cum.'))
			return lead
		'beyond.vigil':
			return _vigil_lead(data)
		'beyond.cradle':
			return [_say(SANZIANA,'Le-am pus trei pietre: una pentru mama, una pentru tata și una pentru mine. Zic unii că-s strâmbe. Pietrele nu-s strâmbe. Pământul e strâmb.')]
		'beyond.spindle':
			return [_say(FLOAREA,'Ține-mi capătul. Așa. Nu-l strânge, că nu fuge. Torc pentru iarnă, deși aici nu vine iarna. Obiceiul vine.')]
		'beyond.ignat':
			return []
		'beyond.parley':
			match F.zmeu(r):
				'disarmed': return [_say(ZMEU,'Am venit la masă cu mâinile goale, cum m-ai lăsat. Nu-mi place. Ascult.')]
				'unburdened': return [_say(ZMEU,'Mi-au rămas mâinile libere. Le pun pe masă, să le vadă toată lumea. Nu țin nimic în ele.')]
				'let_go': return [_say(ZMEU,'I-am numărat. Acum să număr și leafa. Cu voce tare, să poată îndrepta oricine socoteala.')]
	return []

static func reaction(id: String, answer: int, data: Dictionary) -> Array:
	var r := F.events(data)
	match id:
		'beyond.threshold':
			var first := [_say(IGNAT,'Uită-te întâi în fântână, până nu te pierzi pe ulițe. Toți care vin de sus se pierd o zi. Eu m-am pierdut un an. Pe urmă mi-am pus perii.')]
			if F.oak_blood(data): first.append(_say(IGNAT,'Stai. Perii foșnesc după tine, deși nu bate vântul. Cine și-a dat sângele unui stejar aude copacii și aici. Ascultă-i, dacă poți. Ei îmi știu numele. Eu nu.'))
			return first
		'beyond.well':
			return [_say(IGNAT,'Ține minte casa cu firul albastru. Pilonii nu se mută în apă, numai malurile și ulițele își schimbă mâna.')]
		'beyond.table':
			return [_say(MARIOARA,'Ai bătut bine. Nu foarte bine. Bine. Acum stai jos, că-ți spun ceva și să nu râzi.')]
		'beyond.name':
			var named := [_say(MARIOARA,'Mâna știe litera înaintea mea. M, cu un picior mai scurt. Mama îmi zicea să-l las așa: un M strâmb se vede de departe. Mă… Mărioara. Da, ăsta-i al meu. Mai ține-mi firul cât îl scriu.') if answer==0
				else _say(MARIOARA,'Lasă pânza pe genunchii mei. Stai aici o clipă. Așa stătea mama când mă aștepta să spun ce-am spart. „Mărioară, aud și dacă șoptești.” Mărioara. Îl mai spun o dată. De cusut îl cos eu când sunt gata.')]
			# The forgotten remember the living: she knows the prologue wreath the hero no longer can.
			match F.wreath(data):
				'roof': named.append(_say(MARIOARA,'Și încă ceva. Cununa de pe acoperișul judelui am împletit-o eu, pentru tine. Ai aruncat-o sus să-ți găsești perechea și n-a căzut. Tu nu-ți amintești. Eu da. Noi, cei uitați, ținem minte tot.'))
				'given': named.append(_say(MARIOARA,'Și încă ceva. Pe a mea a luat-o râul, iar tu mi-ai dat-o pe a ta. Am adormit cu ea în brațe. Tu nu-ți amintești. Eu da. Noi, cei uitați, ținem minte tot.'))
			return named
		'beyond.promise':
			if answer==0: return [_say(MARIOARA,'Bine. Eu știu toate scurtăturile. Tu știi să te bați, sper. Dacă nu, fugim. Fugitul îl știu și eu.')]
			return [_say(MARIOARA,'Bine. Termin pânza și vă aștept. Dacă dai de Sânziana, spune-i că i-am lăsat loc pe tiv, lângă mine. Loc pentru o mână.')]
		'beyond.sluice':
			var first: Dictionary
			match answer:
				0: first=_say(LAZAR,'M-ai culcat ca pe un recrut. Bine. Am stat patruzeci și doi de ani de strajă la nimic. Ia cuiele. Nu le mai vreau. Lazăr mă cheamă, dacă tot întrebi.')
				1: first=_say(LAZAR,'Apa le-a scos singură. Eu n-am tras de ele. Să-i spui Fârtatului că n-am tras. Și să-i spui că mă cheamă Lazăr. Mi-a adus aminte apa.')
				_: first=_say(LAZAR,'La post. Da. La poarta de jos, cu sulița în mână. Am strigat „Cine-i acolo?” și nu mi-a răspuns nimeni. Clopotul nu ia de două ori. Lazăr mă cheamă. Lazăr.')
			var lines := [first,_say('Gârla','Porțile se dau în lături. Apa vine întâi cu un fir, apoi cu tot malul. Peștii de sticlă se fac pești. Pe valul dintâi plutesc sâmburi de pară și o cunună de sânziene, uscată, care nu e a nimănui de aici.')]
			if F.brothers_here(r): lines.append(_say(NEFARTAT,'Gârla curge. Frate-meu s-a dus la clopotnița întoarsă. Vrea să închidă pragul înainte să-i vină apa la picioare. Eu vreau altceva. Vino să ne auzi pe amândoi.'))
			else: lines.append(_say(LAZAR,'Fârtatul a venit noaptea, singur, și a bătut cuiele fără să zică o vorbă. Foaia lui stă pe scaun. Clopotarul a dus-o la clopotniță, s-o citească tare.'))
			return lines
		'beyond.pages':
			match answer:
				0: return [
					_say(SOIMU,'Bunicul o să zică că am pierdut. Am pierdut. Spune-i tu, că pe mine nu mă ascultă. Mă cheamă Șoimu, dacă îi spui.'),
					_say(TOMA,'Toma mă cheamă. Pe fila noastră sunt al treilea de jos. N-am crezut că o să-l citesc eu. Bunicul băiatului e la clopotniță. A zis că, dacă vin filele fără el, ține el funia.'),
				]
				1: return [
					_say(SOIMU,'Le-ai luat pe amândouă pe sub nasul meu. Bunicul zice că așa se fură de la zmei, cu amândouă mâinile. Mă cheamă Șoimu. Să nu-i spui că ți-am zis.'),
					_say(TOMA,'Toma, fierarul din Târg. Al treilea de jos, pe fila de aici. Du-le. Eu mă întorc la nicovală. Zmeul e la clopotniță și a zis că, dacă ies filele fără el, ține el funia.'),
				]
			return [
				_say('Fila Tărâmului','Ții palma peste rândurile de sus. La semnul ciocanului întorci fila spre străjer și citești de la dreapta la stânga: Toma. Bate cu două degete în tocul ușii și lasă paloșul jos.'),
				_say(TOMA,'Toma. Fierarul din Târg. Altă plată n-o să-mi dea nimeni pentru numele ăsta. Mi l-ai dat de pomană.'),
				_say(SOIMU,'Bunicul n-a zis că au nume. A zis că sunt socoteală. E la clopotniță. A zis că, dacă ies filele fără el, ține el funia.'),
			]
		'beyond.wall':
			var wall := [_say(NEFARTAT,'Patruzeci și nouă de ani. Funia a ros rândul fiindcă el a tras-o: a sunat chiar bătaia care l-a luat. Eu am scris numele fără ani, fiindcă anii i-a ținut frate-meu.') if F.brothers_here(r)
				else _say('Scândura cu nume','Sub praful de funie se citește rândul de sus, cu cei patruzeci și nouă de ani lângă el. Omul acesta a sunat chiar bătaia care l-a luat. Clopotarul n-a fost aici să-l vadă.')]
			if F.companion(r): wall.append(_say(MARIOARA,'Pe mine nu m-a scris nimeni. Bine. Mă scriu eu, cu M-ul meu. Clopotarului nu-i spune tu. Arată-i.'))
			return wall
		'beyond.life':
			var here := F.brothers_here(r)
			match answer:
				0: return [
					_say(FARTAT,'Bine. Mai ținem o vreme rânduiala. Nu-mi mulțumi, nu-mi place cum sună.') if here else _say(IGNAT,'Închis, deci. Foaia Fârtatului a câștigat, și el nici n-a venit s-o vadă. Pun foile la loc pe scaune.'),
					_say(NEFARTAT,'Atunci du-le măcar numele. Ușa o închizi tu. Gura n-o închide nimeni.') if here else _say(IGNAT,'Du-le măcar numele. Ușa am închis-o noi. Gura n-o închide nimeni.'),
				]
				1: return [
					_say(NEFARTAT,'La Sânziene, deci. Pun lumânare la prag, de-o parte și de alta. Să nu se lovească nimeni de ușă pe întuneric.') if here else _say(IGNAT,'La Sânziene, deci. Pun lumânare la prag, de-o parte și de alta. Nefârtatul o să afle din foaia lui, că-i scriu pe margine.'),
					_say(FARTAT,'Și eu pun strajă la prag. Nu de-ai noștri mă tem. Mă tem de dorul celor de jos, care nu știe să numere.') if here else _say(IGNAT,'Fârtatul o să vină noaptea și o să se uite la prag. Lasă-l. Să vadă că nu s-a dărâmat nimic.'),
				]
			return [
				_say(SANZIANA,'Mă duc să-mi iau pernuța. Jumătate din ea e a Mărioarei. Pe a ei o duc eu, că ea uită lucruri.'),
				_say(FARTAT,'Un copil întors. Unul. Bine. Pe ăsta îl pot socoti și eu, fără să-mi tremure mâna.') if here else _say(IGNAT,'Un copil întors. Pe foaia Fârtatului nu scrie nimic despre asta. Scriu eu pe margine.'),
			]
		'beyond.death':
			match answer:
				0: return [
					_say(SMARANDA,'Du-le. Și spune-le că am stat la roată treizeci și cinci de ani fără să-mi ceară nimeni iertare. Să nu înceapă acum cu iertatul. Să înceapă cu ascultatul.'),
					_say(IGNAT,'Ilinca o să le citească pe amândouă. Spune-i să le citească rar. Pe ale noastre, de la dreapta la stânga.'),
				]
				1: return [
					_say(SMARANDA,'Bine. O pun sub roată. Cine o vrea, știe unde mă găsește. Fila voastră duceți-o voi. Voi aveți nevoie de hârtie ca să vă știți.'),
					_say(IGNAT,'Noi ne știm. De-asta stăm unul lângă altul pe ulița asta strâmtă.'),
				]
			return [
				_say(IOVAN,'Până dimineață, numele stau în buză. Le-am bătut întoarse pe dinăuntru și drepte pe dinafară. Le poate citi oricine, din oricare parte.'),
				_say(SMARANDA,'Măcar n-o să ne mai uite clopotul. Pe ceilalți îi mai vedem.'),
			]
		'beyond.bell':
			var lines: Array = []
			match answer:
				0: lines=[
					_say(ZMEU,'M-ai silit. Așa am fost silit și eu, de foame și de frați. N-o să zic că-i drept. O să zic că s-a terminat. Copiii pot ieși.'),
					_say(IOVAN,'Am pus pana. Funia ține singură. Cuiul strâmb îl scoate cine l-a bătut.'),
				]
				1: lines=[
					_say(ZMEU,'Mâinile mi-s goale. Nu știu ce să fac cu ele. La ocnă le țineam pe funie. Aici le țin pe genunchi, ca un moș la poartă.'),
					_say(SANZIANA,'Moșule, ne lași să ieșim? Mi-a amorțit piciorul și pe al Mărioarei nu-l mai simte nimeni.' if not F.companion(r) else 'Moșule, mă lași să ies? Mi-a amorțit piciorul.'),
				]
				_: lines=[
					_say(ZMEU,'Unu, Ilie Chiorul, cu ciocanul lui. Doi, tatăl lui Nistor, care cânta în galerie... Doisprezece. Nu mi-a cerut nimeni să-i număr. Mi-au cerut funia.'),
					_say(IGNAT,'Dă-mi-o mie. Funia e a mea. Am tras-o o viață. O țin eu cât îți lași mâinile jos.'),
				]
			lines.append(_say(ZMEU,'La ocnă am lăsat cheia la gura de sus. Știam că cei de jos n-au cu ce deschide. Nu mi-a legat nimeni mâna când am pus zăvorul. La masa lor las cheia și spun asta cu gura mea. După aceea pot să-mi ceară să plec.'))
			var nail := _fartat_nail(r)
			if not F.brothers_here(r):
				lines.append(_say('Clopotarul','Foaia de pe scaunul de stejar a rămas prinsă sub cui. O desfac. Scrie: „'+nail+'”'))
			else: lines.append(_say(FARTAT,nail))
			return lines
		'beyond.vigil':
			if answer==0: return [_say(COSTEA,'Atunci vin. Mama zice să aduc lut de la voi, că ăsta de aici nu ține la foc. Ține-mi locul. Nu-l încălzi.'),_say(MARIOARA,'Poteca spre sat e deschisă. Eu merg întâi și mă uit în urmă abia la pod. Tu să nu te uiți deloc, că te superi.')]
			return [_say(COSTEA,'Rămân. Spune-i lui Luca să nu mă ierte în lipsă. Să mă aștepte, dacă vrea, și să mă ierte în față, dacă poate.'),_say(MARIOARA,'Poteca spre sat e deschisă. Eu merg întâi și mă uit în urmă abia la pod. Tu să nu te uiți deloc, că te superi.')]
		'beyond.spindle':
			return [_say(FLOAREA,'Ia firul ăsta. E de trei ierni. Dă-i-l fetei de la război pentru tiv. Iar dacă treci prin Târg, pune-i Tudosiei mâna pe el. N-o să știe al cui e. O să știe că-i bine tors.')]
		'beyond.cradle':
			match answer:
				0:
					var heard := [_say(SANZIANA,'Așa? Mai rar. Mai rar. Așa cântă și pietrele dacă le bați una de alta. Bine. O s-o recunosc. Acum du-te, că vreau să exersez singură.')]
					match F.song(data):
						'given': heard.append(_say(SANZIANA,'Nu cânți cu glasul tău. Cânți ca unul care și-a dat cântecul și acum îl ține pe al altora cu grijă, să nu-l scape. Bine. Așa îl ținea și mama.'))
						'returned': heard.append(_say(SANZIANA,'Cânți puțin strâmb. Ca un cântec care s-a întors de departe și încă nu și-a scos opincile. Nu-i nimic. Și eu m-am întors strâmbă.'))
					return heard
				1: return [_say(SANZIANA,'Cu gura ei. În fața tuturor. Atunci vin, dacă mă mai strigă o dată, la prag. Să nu creadă că a fost o întâmplare.')]
			return [_say(SANZIANA,'Nici eu n-am auzit-o. Atunci aștept. Am răbdare. Am șapte ani de exercițiu.')]
		'beyond.toma':
			if answer==0: return [_say(TOMA,'Bate încă. La ușa zidită. În fiecare seară. Atunci îi răspund de aici, de două ori rar și o dată repede. Dacă se aude ceva în Târg, spune-i că-i Toma.')]
			return [_say(TOMA,'Bat singur, atunci. Poate că-mi aduc aminte de ce bătea el așa. Dacă trec iar pe la Iovan, îi las și lui un ritm.')]
		'beyond.ignat':
			if answer==0: return [_say(IGNAT,'Ignat. Sună a om care taie porcul în ajun și-l cheamă tot satul la pomană. Bine. Mi-l dai, mi-l iau. Îl leg de funie, să știe și ea.')]
			return [_say(IGNAT,'Aici. Nodul de lângă mână. I, G, N, A, T. L-am legat eu, că știam că o să-l uit. Am uitat și că l-am legat. Ignat. Ce nume caraghios pentru un clopotar.')]
		'beyond.parley':
			match answer:
				0: return [_say(ZMEU,'Aramă și leafă, la vedere. Dacă lipsește vreun ban, să-l strige cine l-a pierdut, nu cine l-a găsit.')]
				_: return [
					_say(ZMEU,'Strajă și zăvor. Șoimule, pentru primul schimb am nevoie de cineva care știe să stea fără să țină pe nimeni.'),
					_say(SOIMU,'Vin eu. Treci-mi ceasul pe răboj, bunicule. Și când vine omul de după mine, eu plec acasă.'),
				]
	return []

# --- Pieces -------------------------------------------------------------------

## A brother speaks in person, or the bell-ringer reads his sheet aloud at the belfry.
static func _sheet(r: Dictionary, brother: String, words: String) -> Dictionary:
	if F.brothers_here(r): return _say(brother,words)
	return _say(IGNAT,'Am adus de pe scaun foaia '+('Fârtatului' if brother==FARTAT else 'Nefârtatului')+'. Scrie: „'+words+'”')

static func _testament(r: Dictionary, words: String) -> String:
	return words if F.brothers_here(r) else 'Citești foaia lăsată pe scaun: „'+words+'”'

static func _threshold(data: Dictionary) -> String:
	var r := F.events(data)
	var toll := 'Funia e încă întinsă. A treia bătaie n-a căzut întreagă, și o simt în palme.'
	if F.toll_paid(data): toll='Funia s-a lăsat în luncă. Bătaia s-a plătit acolo, dar funia tot nu stă liniștită.'
	var brothers := 'Frații sunt aici, nu cad de acord nici unde se pune pâinea.' if F.brothers_here(r) else 'Frații au trimis câte o foaie. Le-am pus pe scaune, să le vadă toată ulița.'
	return 'Am fost clopotar înainte să se nască judele vostru. '+toll+' '+brothers+' Și de aseară gârla nu mai curge, iar doi de-ai Zmeului păzesc ce nu-i al lor.'

static func _death_page(r: Dictionary) -> String:
	var who := 'Smaranda le vrea aici. Iovan le vrea în aramă.' if r.has('beyond.iovan') else 'Smaranda le vrea aici. Iovan n-a fost întrebat.'
	return 'Ilinca le-ar citi pe toate la obște, cu glas tare. '+who+' Tu le ții în mână. Spune ce rămâne în clopot și ce pleacă de la noi.'

static func _vigil(data: Dictionary) -> String:
	var r := F.events(data)
	var g := F.glass(data)
	var arrival := 'Am stat toată noaptea la masa mamei. Am auzit clopotnița și n-am ieșit, că nu eram chemat.'
	match g.get('costea',''):
		'kept': arrival='Luca mi-a zis să duc amintirea o bucată de drum. Am dus-o toată noaptea. Mama a lăsat-o pe masă, între noi.'
		'refused': arrival='Oglinda n-a luat nimic. Bine că n-a luat. I-am spus mamei tot, cu gura mea, de la lanț până la ban.'
		'written': arrival='Fila Ilincăi am citit-o mamei cu glas tare. N-a îndreptat nicio slovă. La urmă a zis că am citit rar.'
	var answer := 'S-a luminat. Ține-mi locul la adunare, dacă mă vor acolo. Altminteri du-le vestea că mai stau cu mama.'
	if r.get('beyond.death',-1)==0: answer='S-a luminat. Duci filele la obște. Ține-mi un loc lângă ele, dacă mă vor acolo. Altminteri spune-le că mai stau cu mama.'
	return arrival+' '+answer

static func _vigil_lead(data: Dictionary) -> Array:
	var r := F.events(data)
	var copper := F.copper(data)
	var lines: Array = [_petru_at_vigil(data)]
	lines.append_array(vigil_testaments(r))
	if r.has('beyond.smaranda'):
		var words := 'Când te ridici, băiete, ține scaunul de spătar. De când ți-am auzit pasul pe uliță tot încerc să-mi aduc aminte unde l-am pus pe al tău.'
		if F.answer(r,'glass.costea')==2: words='Am pus foaia sub strachină să nu mi-o ia vântul. Se uită la ea de câte ori ia o gură de apă.'
		lines.append(_say(SMARANDA,words))
	else:
		lines.append(_say(SMARANDA,'Stă cu mâinile în lut și nu face nimic din el. Întreabă-l ce vrea, că pe mine nu mă mai întreabă.'))
	var court := 'Am auzit numele mamei când Ilinca a scos pomelnicul la lumină.'
	if r.has('court.verdict'): court='Am auzit numele mamei la Sfat. După asta am putut pleca.'
	if r.has('court.farewell'): court+=' Am găsit masa despre care ți-am zis. Stătea lângă ea.'
	lines.append(_say(COSTEA,court+' Mi-a scos sâmburii dintr-o pară. M-a luat de mână abia după ce i-am spus ce i-am făcut lui Luca.'))
	if copper.get('border_paid',false):
		lines.append(_say(COSTEA,'Am întâlnit un căruțaș cu un răboj la brâu. M-a întrebat de o cană. Dacă mă întorc la luncă, am să i-o caut.'))
	elif copper.get('watch_tongue',false):
		var coin := 'Banul Zmeului l-am pus pe masa mamei.'
		if F.glass(data).get('route','')=='horn': coin='Banul Zmeului l-am lăsat pe muchie.'
		lines.append(_say(COSTEA,coin+' Mă plătea să țin poarta închisă. Dacă vin la adunare, am să spun și cât primeam.'))
	return lines

static func vigil_testaments(r: Dictionary) -> Array:
	return [
		_sheet(r,FARTAT,'Când a căzut piatra, eu am luat cheia. Socoteam câți mor la iarnă dacă las hotarul deschis. Pe cei din ocnă i-am numărat de parcă muriseră deja. Scrie și asta, Ilinca. Nu-i treaba fratelui meu să mi-o spună.'),
		_sheet(r,NEFARTAT,'Eu le-am scris numele în dosul scândurii. I-am lăsat cheia în mână și am zis că scrisul ajunge. Azi las scândura pe masă cu fața în sus. Dacă iar mă apucă frica, nu mă lăsați s-o întorc.'),
	]

static func _petru_at_vigil(data: Dictionary) -> Dictionary:
	if data.get('forest',0)>=11:
		match F.Tale.memory(data).song:
			'petru': return _say('Petru, vânătorul','Mihai bate cu lingura în geam când ies. Ileana mă strigă la lună plină și răspund. Dar de data asta îi spun eu băiatului unde mă duc. La strajă vin în altă noapte. Nu vă treceți datoria pe mâna lui Mihai.')
			'given': return _say('Petru, vânătorul','Când îl aud pe Mihai cu cântecul tău, îmi vine să-l opresc la jumătate. La lac am crezut că el îmi datorează întoarcerea. Acum las cântecul să se termine. La schimb scrie Petru, nu „casa vânătorului”.')
			'returned': return _say('Petru, vânătorul','Când ți-a dat lacul cântecul înapoi, Mihai a zis că-i rămâne ritmul. Îl bate când mi se încurcă mâna la curea. Tura asta e a mea; bate-i și tu în geam când mă întorc, să știe că nu trebuie să stea treaz.')
		return _say('Petru, vânătorul','Mi-ați adus băiatul acasă. Tot ies cu opincile în mână când îl aud în somn. Îmi trec schimbul la hotar, dar nu pot în fiecare noapte. Scrieți Petru, nu „casa vânătorului”. Mihai nu-mi datorează schimbul.')
	if data.get('forest',0)==10:
		return _say('Petru, vânătorul','Mi-ai zis că l-ai trezit la lac. Te aștept cu el în prag, cu o pătură mare. La strajă vin după ce-l văd cu ochii mei acasă. Nu scrie băiatul în locul meu.')
	return _say('Petru, vânătorul','Îl caut pe Mihai pe la vâlcele. Când dau de cai, îl întreb pe căruțaș; când dau de oameni, îl întreb pe om, nu clopotul. Puneți-mi numele la strajă numai cât e lumină. Când se lasă seara, îmi caut băiatul.')

static func _spindle(r: Dictionary) -> String:
	var words := 'Eu și soră-mea, Tudosia, torceam pentru iarnă câte patruzeci de sculuri. Ea toarce acum singură și zice „noi”. Știu. Și eu zic „noi”.'
	if F.signs_known(r): words='Ai văzut-o pe Tudosia în Târg? Desface tot același fir? Eu și ea torceam pentru iarnă câte patruzeci de sculuri. Acum ea zice „noi”. Și eu zic „noi”.'
	return words+' Pe Lazăr de la stăvilar îl știu: stătea de strajă la noi pe uliță. Clopotul l-a luat la post, cu sulița în mână. Spune-i asta. Nu ia de două ori.'

static func _fartat(r: Dictionary) -> String:
	if r.has('beyond.sluice'): return 'Gârla curge. Cuiele mele stau pe mal. N-am să le mai bat. Nu din cumințenie, ci fiindcă n-am pe cine pune să le păzească.'
	return 'Eu am bătut cuiele în stăvilar. Dacă apa curge, cei de aici vor acasă, iar acasă clopotul cere alții în locul lor. Am văzut o iarnă cu doisprezece morți. N-o mai vreau.'

static func _nefartat(r: Dictionary) -> String:
	var words := 'Am scris numele pe scândura de lângă clopotniță, fără ani. Anii nu-i știu. Eu știu numai cine lipsește, nu de când.'
	if r.has('beyond.wall'): words='Ai pus anii lângă nume. Eu n-am putut. Știam doar că lipsesc. Acum se vede și cât au lipsit, și cine i-a numărat.'
	return words+' Zmeul a zis odată că ne lipsesc doisprezece, și frate-meu a zis că ne-ar lipsi mai mulți. Atunci am tăcut. Nu mai tac.'

static func _fartat_nail(r: Dictionary) -> String:
	match F.zmeu(r):
		'disarmed': return 'Cuiul meu stă strâmb. Îl scot eu. E al meu. Am crezut că, dacă-l bat bine, n-o să mai fie nevoie de mine.'
		'unburdened': return 'Am scos cuiul cât ținea pana. Ține-l tu. Mâna îmi tremură de cincizeci de ani. N-am știut că de la cui.'
	return 'Doisprezece la ocnă. Eu am socotit numai câți puteau muri într-o iarnă. N-am întrebat pe cine am lăsat sub piatră. Scot cuiul. Mă duc jos la strajă, ca un om, cu schimb și cu ceas.'

static func _dawn(data: Dictionary) -> String:
	var r := F.events(data)
	var lines := ''
	match F.life(r):
		'yearly': lines='Am pus o lumânare la prag, pentru Sânzienele de la anul. Smaranda zice că până atunci învață să nu se uite pe drum.'
		'sanziana': lines='Pietrele Sânzianei stau aici, la prispa ei goală. Câte un copil se suie pe ele și strigă spre muchie. N-a răspuns nimeni. E bine și așa.'
		_: lines='Pragul s-a închis după fata Sandei. Perii au înflorit totuși, a doua oară anul ăsta. Nu știu ce-a mai rămas de la voi pe tălpile ei.'
	var rope := ' Funia stă liniștită.' if F.zmeu(r)=='let_go' else ' Funia o țin eu, în fiecare seară.'
	if r.has('beyond.ignat'): rope+=' Ignat îmi zic acum, și mi se pare că mă strigă cineva.'
	return lines+rope

static func _brothers_after(data: Dictionary) -> String:
	var r := F.events(data)
	var oath := int(r.get('valley.oath',-1))
	var fart := 'Frate-meu stă la strajă în vale, cu schimb și cu ceas. Îmi trimite vorbă că n-a dormit.' if F.zmeu(r)=='let_go' else 'Frate-meu stă pe scaunul de stejar și socotește iar. Acum numără case și oameni, nu nume.'
	if not F.brothers_here(r): fart='De data asta n-am mai trimis foi. Am venit noi. '+fart
	match oath:
		0: return fart+' Clopotul vostru nu mai bate a treia oară. Aici se aude liniștea de la o casă la alta. Mi-e de-ajuns.'
		1: return fart+' Clopotul a bătut iar a treia oară. Am scris numele pe scândură, cu anul lângă el. Pe ăsta l-am știut de la început.'
	match F.answer(r,'beyond.parley'):
		0: return fart+' Zmeul ține socoteala leafelor cu Rada. I-a adus răbojul înainte să-i ceară al doilea schimb.'
		1: return fart+' Șoimu a venit la schimb. Băiatul s-a uitat la prag toată noaptea și n-a ținut pe nimeni.'
	return fart+' Limba din luncă se aude până aici. Omul de schimb își spune numele din auzul lui. Nimeni nu-l trece pe răboj înainte să vină.'
