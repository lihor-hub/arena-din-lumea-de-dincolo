extends RefCounted
## The cursor is the one trolley both workers have. It moves only along neighboring rails.

const START := Vector2i(1,1)
const JET := Vector2i(0,1)
const SHEET := Vector2i(2,1)
const CRUCIBLE := Vector2i(3,1)
const SLAG := Vector2i(4,1)
const RACK := Vector2i(0,0)
const FIRST_NOTCH := Vector2i(1,0)
const DIE := Vector2i(4,0)
const FRAME := Vector2i(0,2)
const BRIDGE := Vector2i(1,2)
const PRESS := Vector2i(2,2)
const BRACE := Vector2i(4,2)
const MIN_POUR := 3
const TITLES := [
	['Greutate','Cuiul I','Cuiul II','Cuiul III','Tipar'],
	['Jgheab','Dublură de șină','Foaia cu nume','Creuzet','Zgură'],
	['Ramă','Podeț','Presă uscată','Scăldătoare','Troliu'],
]
const NOTES := [
	['Pe greutatea de două ocale stă urma a sute de degete. Cineva a bătut sub ea un „R” strâmb, cât o unghie.',
	'Cuiul I e la un deget de ax. Patru ocale la un deget trag mai tare decât două la un deget.',
	'Cuiul II e la două degete de ax. Brațul lung poate ține greutatea pe care o ținea înainte mâna lui Luca.',
	'Cuiul III e la trei degete de ax. Cu greutatea aici, brațul se răstoarnă spre cel care trage.',
	'Șerban a făcut tiparul mai mic decât comandase târgul. „Cât să ajungă sunetul la celălalt mal. Nu să trezească și mortul.”'],
	['Sub jgheab sunt două perechi de opinci, puse la uscat. Nu lăsa arama să curgă pe capătul ăsta.',
	'Urmele roților se despart aici. Șerban bate șina cu unghia, să vadă dacă s-a fisurat. Una sună ca o cană de lut.',
	'Pe spatele foii scrie Rada. Pe față sunt șase nume, toate din schimbul ei. La margine, loviturile dălții nu mai fac nicio slovă.',
	'Pe lingoul lui Luca sunt trei urme de clește. Pe a treia a pus firul de la gât ca să nu uite cui îi datora o întoarcere.',
	'Zgura atârnă peste turnare. Când cade în tipar, lasă goluri. Șerban îți întinde o vergea uscată.'],
	['În ramă sunt două găuri de copil, nu de cui. În zilele de leafă un băiat își agăța aici săculețul până ieșea mama lui din schimb.',
	'Când apa alege gârla veche, șina joasă ia apă pe sub scânduri. Cârligul prinde podețul de șina de sus.',
	'Despre un nume răzuit mai poți afla ceva: pui foaia în presă și ridici urma lăsată în dos de daltă. Un nume nu e tot omul; cineva trebuie să-l țină minte.',
	'Piatra păstrează răceala și stropește. Foaia fierbinte s-ar strâmba aici, iar arama topită ar sări din creuzet.',
	'Pe lemnul troliului e o crestătură: până aici a alunecat odată frânghia. Șerban bate în frână cu două degete. Pe restul le ține departe.'],
]

var wet: bool
var current: Dictionary
var history: Array[Dictionary] = []
var notice := ''

func _init(wet_reeds: bool=false) -> void:
	wet=wet_reeds
	reset()

func reset() -> void:
	current={'at':START,'cargo':'','notch':0,'closed':false,'clear':false,'brace':false,'bridged':false,'flat':false,'heat':0,'result':-1}
	history.clear()
	notice=''

func remember() -> void:
	history.append(current.duplicate())
	notice=''

func undo() -> void:
	if not history.is_empty(): current=history.pop_back()
	notice=''

func contains(tile: Vector2i) -> bool:
	return tile.x>=0 and tile.x<5 and tile.y>=0 and tile.y<3

func balanced() -> bool:
	return current.notch==2

func move(tile: Vector2i) -> bool:
	if current.result>=0: return false
	var delta: Vector2i=tile-current.at
	if not contains(tile) or absi(delta.x)+absi(delta.y)!=1: return stop('Cârligul apucă doar șina vecină. Nu poate sări între bancuri.')
	if tile==BRIDGE and wet and not current.bridged and current.cargo in ['sheet','cast']:
		return stop('Șina joasă e udă. Lasă încărcătura deasupra apei; agață podețul sau ocolește.')
	if tile==Vector2i(3,2) and current.cargo in ['sheet','cast']: return stop('Scăldătoarea ar scuipa apă în sus. Alege o șină uscată.')
	if current.cargo=='sheet' and (tile.y==0 or tile in [CRUCIBLE,SHEET,SLAG]): return stop('Arama subțire se îndoaie în dogoare. Treci cu foaia pe șina dinspre presă.')
	if current.cargo=='cast':
		if tile==SLAG or tile.y==2: return stop('Creuzetul nu încape pe sub grătar. Ține-l sus, spre tipar.')
	remember()
	current.at=tile
	if current.cargo=='cast': current.heat=maxi(0,current.heat-1)
	return true

func stop(text: String) -> bool:
	notice=text
	return false

func tool() -> String:
	var at: Vector2i=current.at
	match current.cargo:
		'weight': return 'Fixează contragreutatea' if at.y==0 and at.x in [1,2,3] else ''
		'sheet':
			if at==PRESS: return 'Întinde și citește urma'
			return 'Pune foaia în ramă' if at==FRAME else ''
		'cast':
			if at==CRUCIBLE: return 'Încinge din nou creuzetul'
			return 'Toarnă în tipar' if at==DIE else ''
	match at:
		JET: return 'Închide jgheabul' if not current.closed else ''
		RACK: return 'Ridică greutatea de două ocale'
		SHEET: return 'Prinde foaia cu nume'
		SLAG: return 'Desfundă cu vergeaua uscată'
		CRUCIBLE: return 'Ridică creuzetul'
		BRACE: return 'Prinde frâna troliului'
		BRIDGE:
			if wet and not current.bridged: return 'Agață podețul peste apă'
	if at.y==0 and at.x in [1,2,3]: return 'Fixează / scoate contragreutatea'
	return ''

func inspect() -> void:
	var at: Vector2i=current.at
	notice=NOTES[at.y][at.x]

func work() -> bool:
	if current.result>=0: return false
	var at: Vector2i=current.at
	var load: String=current.cargo
	if load=='weight':
		if at.y!=0 or at.x not in [1,2,3]: return stop('Du greutatea la unul dintre cele trei cuie.')
		remember()
		current.notch=at.x
		current.cargo=''
		notice='Cumpăna stă dreaptă.' if balanced() else 'Brațul trage într-o parte. Poți ridica iar greutatea de pe cui.'
		return true
	if load=='sheet':
		if at==PRESS:
			remember()
			current.flat=true
			notice='La dosul foii: șapte crestături de leafă. Rada le socotește din nou. „Șase. Mereu am fost șase. Dar crestătura asta am făcut-o eu.”'
			return true
		if at==FRAME and current.flat: return finish(0)
		return stop('Îndreaptă întâi foaia în presa uscată. Apoi rămâne în ramă.')
	if load=='cast':
		if at==DIE:
			if current.heat<MIN_POUR: return stop('Arama s-a închegat pe margini. Du creuzetul înapoi la foc sau întoarce pasul.')
			return finish(1)
		if at!=CRUCIBLE: return stop('Adu arama în tipar ori înapoi la foc.')
		remember()
		current.heat=5
		return true
	if at.y==0 and at.x in [1,2,3]:
		if current.notch!=at.x: return stop('Cuiul e gol. Adu greutatea din capătul șinei.')
		remember()
		current.notch=0
		current.cargo='weight'
		return true
	match at:
		RACK:
			if current.notch!=0: return stop('Greutatea e deja pe un cui, nu mai e în rastel.')
			remember()
			current.cargo='weight'
		JET:
			if current.closed: return stop('Jgheabul e închis. Opincile sunt la uscat, nu la foc.')
			remember()
			current.closed=true
		SLAG:
			if current.clear: return stop('Canalul e curat. Lasă vergeaua lângă vatră.')
			remember()
			current.clear=true
		BRACE:
			if current.brace: return stop('Frâna e prinsă. Oamenii pot lăsa frânghia.')
			remember()
			current.brace=true
		BRIDGE:
			if not wet or current.bridged: return stop('Șina joasă e liberă.')
			remember()
			current.bridged=true
		SHEET,CRUCIBLE:
			if not current.closed or not balanced(): return stop('Închide jgheabul și cumpănește brațul. Acum ar trage de mâinile oamenilor.')
			if at==CRUCIBLE and (not current.clear or not current.brace): return stop('Pentru turnare scoate zgura din canal și prinde mai întâi frâna troliului.')
			remember()
			current.cargo='sheet' if at==SHEET else 'cast'
			current.heat=5 if at==CRUCIBLE else 0
			notice='Cu foaia la presă și apoi în ramă. Ferește șina încinsă.' if at==SHEET else 'Tiparul cere căldură cel puțin 3. Mergi pe șina de sus; la creuzet o poți încinge din nou.'
		_: return stop('Cârligul e gol. Mută-l la o unealtă sau la vatră.')
	return true

func finish(answer: int) -> bool:
	remember()
	current.result=answer
	return true

func hint() -> String:
	match current.cargo:
		'weight': return 'Patru ocale la un deget fac cât două ocale la două degete.'
		'sheet': return 'Presa e imediat la sudul vetrei. De acolo mergi la vest, pe sub sau pe lângă podeț.'
		'cast': return 'Din creuzet mergi la nord, apoi la est. Cu două mutări pierzi exact două trepte de căldură.'
	if not current.closed: return 'Începe la jgheabul de lângă locul de manevră. Închide-l ca să nu verși peste oameni.'
	if not balanced(): return 'Greutatea din colțul de sus cântărește două ocale. Dă-i braț cât să țină patru ocale la un deget.'
	return 'Cârligul ține o singură piesă. Pentru limbă pregătește zgura și troliul dinspre răsărit; pentru foaie găsește presa și rama.'
