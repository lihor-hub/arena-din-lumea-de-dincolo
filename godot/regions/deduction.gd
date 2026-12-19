extends 'res://regions/court/interactions/table.gd'
## First establish a fact, then test what follows. A ruling is still a separate decision.

# [Question, candidates, correct index, counterexample]. The observations remain the authority.
const TESTS := {
	'court.measure': [
		['Ce măsura lemnul cu crestături?', ['Lumina de veghe', 'Greutatea bolnavului', 'Lungimea cheilor'], 0, 'Seul de sus arde; sângele de jos arată cine a stat lângă măsură.'],
		['Cheia a rămas în yală. Ce poți pune în registru fără să inventezi un furt?', ['Nae a luat seul', 'Simion avea schimbul', 'Bolnavul a stins candela'], 1, 'Nae îl vedea pe Simion deschizând ușile. Cheia nu spune unde s-a dus seul.']],
	'court.bread': [
		['Ce a lăsat urma mică, la același capăt de masă?', ['Un sac de făină', 'Pecetea strânsă', 'Blidul unui copil'], 2, 'Arsura e rotundă și cât un căuc, nu cât fundul celorlalte străchini.'],
		['Pune alături masa și panglica. Ce nu numără Sfatul?', ['Gura cu nod neterminat', 'Oaspeții de la cuptor', 'Un blid în plus la fiecare nod'], 0, 'Sunt șase locuri folosite, dar șnurul trece prin numai cinci noduri.']],
	'copper.wage': [
		['Așază sub cui bucățile din osie. Câte sferturi refac greutatea unui ban?', ['Trei', 'Două', 'Patru'], 2, 'Fiecare bucată cântărește cât ce lipsește banului de pe taler.'],
		['Dacă scoți bucățile și dai arama înapoi vameșului, ce pierzi?', ['Pana stăvilarului', 'Sprijinul de la osie', 'Dovada că s-a plătit vama'], 1, 'Între cui și osie rămâne joc. Banul nu mai ține carul pe drum.']],
	'copper.threadline': [
		['Potrivește cânepa pe cele două urme. Care măsoară viitura?', ['Nodul de pe par', 'Firul din toartă', 'Semnul peste nod'], 0, 'Nodul stă la dunga apei; semnul de mai sus arată dincolo de par.'],
		['Unde ajungi dacă urmezi semnul de mai sus, fără să strigi?', ['Sub gura roții', 'În mijlocul apei', 'La ușa lăsată înadins'], 2, 'Semnul e spre prag; firul din toartă ține ușa întredeschisă.']],
	'glass.rope': [
		['Unde se pierde palma de funie, deși sus ies nodurile la număr?', ['La colacul de probă', 'Sub scândură, la inel', 'La mâneca celui de schimb'], 1, 'În luciu se vede un nod prins sub podină, nu pe partea pe care calci.'],
		['Ce dezlegi ca să verifici fără să lași omul de pe pod fără sprijin?', ['Colacul de pe cui', 'Nodul de sub scândură', 'Funia de la mijlocul podului'], 0, 'Colacul de pe prispă e mostra. De funia de lucru încă se ține cineva.']],
	'glass.breathe': [
		['Pe strachină sunt semne de trebuință. Ce până la urmă NU poți citi pe ea?', ['Câtă apă s-a adus', 'Câte linguri trebuie', 'Numele de la pat'], 2, 'Liniuțele sunt socoteala lucrurilor, nu slove din numele bolnavului.'],
		['Pe tablă scrie „auzit”, nu „adus”. Ce poți nota pentru omul de la pat?', ['Numele călăuzei', 'Că cineva i-a auzit glasul', 'Un nume luat de la alt pat'], 1, 'Un martor poate spune că a auzit omul; nu poate da nume în locul lui.']],
	'beyond.flats': [
		['Dă drumul unui pumn de cenușă. Pe unde vine gârla în case înainte să urce peste pod?', ['Pe sub temelii', 'Peste acoperiș', 'Prin gura cuptorului'], 0, 'Dâra din fântână intră pe sub case. Dosul vetrei e spălat de apă.'],
		['La ce semn trebuie să verifici că se scurge jgheabul, cât încă poți deschide ușa?', ['După ce se udă ivărul', 'Când gârla trece peste pod', 'Înainte să ude a doua cărămidă'], 2, 'Tăietura din cărămidă avertizează înainte să ajungă apa la ivăr.']],
	'beyond.bellrope': [
		['Care urmă îți spune dacă lucrarea s-a putut opri de jos?', ['Anul pecetluirii', 'Locurile mâinilor pe lemn', 'Rândul celor coborâți'], 1, 'Scândura cu ani nu e un desen de lucru. Pe lemn se văd palme pe ambele fețe.'],
		['Scoaba ascundea tăietura. Ce rămâne de întrebat, nu de scris drept fapt?', ['Cine a tăiat și când', 'Dacă există o tăietură', 'Dacă s-au scris două date'], 0, 'Urma e acolo, dar cele două date nu spun când a ajuns cuțitul la funie.']],
}

var id: String
var phase := 0
var selected := -1
var feedback := ''
var choices: Array[Button] = []
var question: Label

func build(folio: CanvasLayer, resolved: Callable, closed: Callable, kicker: String) -> void:
	super.build(folio,resolved,closed,kicker)
	open(_lay_out)

func _lay_out() -> void:
	clear_surface()
	question=label(surface,'',35,24,1090,118,29,BONE,true)
	for i in 3:
		var option:=button(surface,'',30,152+65*i,1090,58,_select.bind(i))
		option.toggle_mode=true
		choices.append(option)
	refresh()

func _select(i: int) -> void:
	if phase>=TESTS[id].size(): return
	selected=i
	feedback=''
	refresh()

func refresh() -> void:
	if not is_instance_valid(question): return
	var finished: bool=phase==TESTS[id].size()
	var row: Array=[] if finished else TESTS[id][phase]
	heading.text='Leagă urmele'
	brief.text='1–3 sau clic · alege ce poți dovedi     E · probează     R · reia'
	question.text='Urmele se potrivesc. Ce faceți cu ce ai aflat?' if finished else '%d / %d · %s'%[phase+1,TESTS[id].size(),row[0]]
	for i in choices.size():
		choices[i].visible=not finished
		if not finished: choices[i].text='%d · %s'%[i+1,row[1][i]]
		choices[i].set_pressed_no_signal(i==selected)
	notice.text=row[3] if help_on and feedback.is_empty() and not finished else feedback
	action.text='E · Ascultă martorul' if finished else 'E · Probează'
	action.disabled=not finished and selected<0

func act() -> void:
	if phase==TESTS[id].size():
		resolve(0)
		return
	if selected<0: return
	var row: Array=TESTS[id][phase]
	if selected==row[2]:
		phase+=1
		selected=-1
		feedback=''
	else: feedback=row[3]
	refresh()

func reset_current() -> void:
	phase=0
	selected=-1
	feedback=''
	refresh()

func key_action(key: Key) -> bool:
	if key>=KEY_1 and key<=KEY_3: _select(key-KEY_1)
	elif key==KEY_E: act()
	else: return false
	return true
