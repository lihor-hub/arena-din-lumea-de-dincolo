extends RefCounted
## Continuity reference, story stations and stateful staging for the forgotten village.
## The world lane owns the floor; SITES lists the stations this chapter needs (existing ids keep
## the world lane's positions; new ids are proposed on open, walkable ground of its layout).
## cast(data) is the story's staging: merge it over People.cast(data) with overwrite, as Glass does.

const F = preload('res://regions/beyond/story/facts.gd')
const Home = preload('res://regions/return_home.gd')

## Display name -> [who, where, what they want]. Speakers in scenes.gd use these names.
const CAST := {
	'Clopotarul': ['Ignat, clopotarul satului, luat acum patruzeci și nouă de ani de bătaia pe care a tras-o el însuși', 'beyond.threshold; la clopotniță de la stăvilar până la funie', 'Să țină funia liniștită. Nu vrea înapoi. Vrea să-și afle singur numele.'],
	'Mărioara': ['fiica Sandei, plata de la Sânziene', 'beyond.name; însoțitoare dacă o iei cu tine', 'Acasă, dar nu înainte să-și țină promisiunea față de Sânziana.'],
	'Sânziana': ['fiica lui Dinu și a Vochiței, luată la trei zile după botez, acum de șapte ani', 'beyond.sanziana; sub clopotniță la funie', 'Să o strige mama cu gura ei. Altfel rămâne în casa ei și așteaptă.'],
	'Paznicul stăvilarului': ['Lazăr, străjer luat la post acum patruzeci și doi de ani', 'beyond.sluice', 'Să nu-și piardă iar locul. Crede că clopotul îl ia pe cine pleacă de la post.'],
	'Floarea': ['torcătoare, semnul fusului, luată acum douăzeci și opt de ani; sora Tudosiei din Târg', 'beyond.spindle', 'Să toarcă pentru o iarnă care nu vine. Zice „noi”, ca soră-sa.'],
	'Toma': ['fierarul din Târg, semnul ciocanului, luat acum douăzeci și unu de ani', 'beyond.pages, apoi la nicovala lui Iovan', 'Altă plată, ca să-și cumpere numele înapoi. Își amintește doar cum bătea tatăl lui la ușă.'],
	'Șoimu': ['nepotul Zmeului cel Bătrân, străjer cu sabie scurtă', 'beyond.pages, apoi lângă bunicul lui', 'Să-l vadă bunicul om de încredere. Crede că numele sunt socoteală.'],
	'Smaranda': ['olarița, semnul ulciorului, mama lui Costea, luată acum treizeci și cinci de ani', 'beyond.smaranda; la clopotniță pentru filă', 'Ca ai ei să nu fie o datorie a altora. Costea să răspundă cu gura lui.'],
	'Iovan': ['turnătorul Clopotului Morții, cel dintâi plătit', 'beyond.iovan; la clopotniță pentru filă și funie', 'Limba să cheme oameni, nu să ia. Numele să se audă.'],
	'Zmeul cel Bătrân': ['stăpânul vechii ocne; a ținut funia celor doisprezece', 'beyond.pages (străjile lui), apoi beyond.belfry, apoi beyond.parley', 'Mâini, nu nume. Să nu mai fie el cel care alege. Nu știe cum se lasă o funie.'],
	'Fârtatul': ['a bătut cuiul Învoielii și cuiele stăvilarului', 'beyond.fartatul; la clopotniță pentru prag', 'Satele întregi peste iarnă. Pragul închis. Se teme de dorul celor vii.'],
	'Nefârtatul': ['a ținut cuiul și a tăcut; a scris numele pe scândură', 'beyond.nefartatul; la scândură', 'Să se vadă cine lipsește. Pragul deschis o noapte pe an.'],
	'Costea': ['vătaful lui Radu, la priveghi cu mama lui', 'beyond.vigil', 'Să răspundă celor de care s-a folosit. Să nu-și lase mama singură.'],
	'Petru, vânătorul': ['tatăl lui Mihai, venit de la vad', 'beyond.home', 'Să găsească drumul de întoarcere. Nu pune numele fiului său pe lista de strajă.'],
}

## Story stations. Positions of existing ids follow the world lane's village layout.
const SITES := {
	'beyond.entry': ['Muchia de sticlă',Vector3(0,0,19.35),'Sosirea din Munți.'],
	'beyond.threshold': ['Vatra clopotarului',Vector3(-16.63,0,10.25),'Ignat; mai târziu rândul lui.'],
	'beyond.well': ['Fântâna întoarsă',Vector3(-7.72,0,12.27),'Planșa: satul citit în oglindă.'],
	'beyond.spindle': ['Prispa torcătoarei',Vector3(-4.83,0,6.53),'Floarea; cine e paznicul stăvilarului.'],
	'beyond.table': ['Masa de la război',Vector3(8.35,0,-9.22),'Planșa războiului (interacțiuni); Mărioara apare.'],
	'beyond.name': ['Războiul Mărioarei',Vector3(10.27,0,-11.76),'Numele și promisiunea.'],
	'beyond.sluice': ['Stăvilarul uscat',Vector3(-21.86,0,1.66),'Lazăr și cuiele Fârtatului (luptă sluice).'],
	'beyond.pages': ['Ușile străjii',Vector3(6.45,0,-6.11),'Toma și Șoimu cu cele două file (luptă ledger).'],
	'beyond.belfry': ['Clopotnița întoarsă',Vector3(0,0,7.29),'Clopotul Vieții, al Morții și funia Învoielii (luptă zmeu).'],
	'beyond.wall': ['Scândura cu nume',Vector3(7.43,0,6.42),'Planșa: pomelnicul de dincolo.'],
	'beyond.sanziana': ['Prispa Sânzianei',Vector3(-9.02,0,6.17),'Sânziana și cele trei pietre.'],
	'beyond.smaranda': ['Roata Smarandei',Vector3(-17.4,0,-9.65),'Smaranda.'],
	'beyond.iovan': ['Piatra turnătorului',Vector3(20.0,0,-11.42),'Iovan; Toma la nicovală.'],
	'beyond.vigil': ['Priveghiul lui Costea',Vector3(-9.13,0,-15.86),'Zorii și hotărârea lui Costea.'],
	'beyond.parley': ['Masa celor două hotare',Vector3(0,0,-15.43),'Învoiala Zmeului (planșa interacțiunilor).'],
	'beyond.fartatul': ['Scaunul de stejar',Vector3(-3.9,0,2.77),'Fârtatul sau foaia lui.'],
	'beyond.nefartatul': ['Scaunul de arin',Vector3(3.9,0,2.77),'Nefârtatul sau foaia lui.'],
	'beyond.home': ['Poteca spre sat',Vector3(0,0,-21.55),'Pragul spre piață după priveghi.'],
}

## Ground-level dressing that shows what changed. RegionSpace prop rows
## [centre, size, colour, event, answer?]; all stay under .28 m so they never block a path.
const PROPS := [
	[Vector3(9.75,.04,-1.05),Vector3(.34,.04,.07),'5d5a58','beyond.sluice'],         # Fârtatul's two nails on the bank
	[Vector3(-3.55,.03,-10.45),Vector3(.32,.02,.42),'efe6d2','beyond.pages'],         # the two pages, one written backwards
	[Vector3(4.35,.03,9.05),Vector3(.5,.02,.2),'e9e4d6','beyond.wall'],               # chalk dust under the board, years added
	[Vector3(.85,.03,19.6),Vector3(.08,.2,.08),'f3c683','beyond.life',1],             # the Sânziene candle at the entry
	[Vector3(-18.25,.03,-9.15),Vector3(.32,.02,.42),'efe6d2','beyond.death',1],       # the Tărâm page under Smaranda's wheel
	[Vector3(.0,.04,6.55),Vector3(.62,.04,.3),'c8875a','beyond.death',2],             # bronze shavings from the names band
	[Vector3(.95,.04,6.95),Vector3(.32,.04,.06),'5d5a58','beyond.bell'],              # the bent covenant nail, drawn
	[Vector3(-.95,.05,6.95),Vector3(.42,.06,.42),'b49a6a','beyond.bell',2],           # the rope coiled by Ignat
]

## Facts established here. Later chapters may build on them, not rewrite them.
const FACTS := [
	'Satul uitat e o oglindă a văii: ce acasă e la stânga, aici e la dreapta, iar scrisul celor de aici se citește de la dreapta la stânga. Fântâna întoarsă arată satul drept.',
	'Uitații își amintesc de cei vii. Cei vii au uitat. Floarea zice „noi” ca soră-sa Tudosia din Târg; Toma își amintește cum bătea tatăl lui la ușă.',
	'Gârla săpată de Nefârtatul aduce înapoi ce a luat clopotul. Fârtatul a bătut două cuie în stăvilar ca să nu plece nimeni, de teamă că acasă clopotul va cere alții în locul lor.',
	'Șirul plăților la șapte ani, de la cea mai veche: Ignat clopotarul (49), Lazăr străjerul (42), Smaranda (35, ulciorul), Floarea (28, fusul), Toma (21, ciocanul), Veta (14, cheia), Sânziana (7, anul fără nume), Mărioara (la Sânziene). Maica și Iovan au fost cei dintâi, înainte de șir.',
	'Zmeul cel Bătrân i-a ținut pe cei doisprezece de o funie pe care n-a putut nici s-o tragă, nici s-o lase. Prin străjile lui a strâns cele două file ca să aibă cu ce se tocmi la masă. Șoimu e nepotul lui.',
	'Omul uitat trebuie să-și recunoască singur numele. Cine e strigat cu gura celor dragi poate trece pragul; clopotul nu ia același om de două ori.',
	'Ilinca și Luca au coborât în vale după Munți (copia la jude, fierăria). În Tărâm nu sunt de față până la jurământ, afară de Luca dacă Moartea l-a luat.',
]

const SANZIANA_HOME := 'beyond.sanziana'
## Where Mărioara stands at a station when she walks with the hero. Each keeps the station's
## approaches open (the pages strip between the house and the channel is one person wide).
const COMPANION := {'beyond.pages':Vector3(2.75,0,.94)}

## Story staging. Rows follow People.cast: name -> [Folk id, site, offset]. An empty site
## hides a lane-staged person whose story places them elsewhere (RegionSpace skips unknown sites).
static func cast(data: Dictionary) -> Dictionary:
	var r := F.events(data)
	if F.legacy(r) or not r.has('glass.brothers'): return {}
	var out := {}
	var at_bells := (r.has('beyond.sluice') or r.has('beyond.wall')) and not r.has('beyond.vigil')
	out['Clopotarul']=['villager','beyond.belfry' if at_bells else 'beyond.threshold',Vector3(-1.05,0,.35) if at_bells else Vector3(.88,0,.10)]
	if not r.has('beyond.sluice'): out['Paznicul stăvilarului']=['watch','beyond.sluice',Vector3(.85,0,-.5)]
	else: out['Lazăr']=['watch','beyond.sluice',Vector3(-1.35,0,-.55)]
	out['Floarea']=['mill','beyond.spindle',Vector3(-.85,0,.1)]
	if not r.has('beyond.pages'):
		out['Toma']=['forge','beyond.pages',Vector3(-.84,0,-.48)]
		out['Șoimu']=['bells_zmeu','beyond.pages',Vector3(1.40,0,.79)]
	else:
		out['Toma']=['forge','beyond.iovan',Vector3(.9,0,.5)]
		out['Șoimu']=['bells_zmeu','beyond.belfry' if not r.has('beyond.bell') else 'beyond.parley',Vector3(1.3,0,-.6)]
	if r.has('beyond.pages') and not r.has('beyond.bell'):
		out['Zmeul cel Bătrân']=['bells_zmeu','beyond.belfry',Vector3(0,0,-.95)]
	# Mărioara keeps to her loom until she has told her promise, whatever the name answer was.
	if r.has('beyond.name') and not r.has('beyond.promise'): out['Mărioara']=['child','beyond.name',Vector3(1.23,0,-.62)]
	# Then she walks with the hero to the next required station, or keeps to her loom.
	if r.has('beyond.promise') and not r.has('beyond.vigil') and not r.has('valley.reunion'):
		var next := _next_station(data)
		if r.has('beyond.life') and r.has('beyond.death') and not r.has('beyond.bell') and not F.companion(r):
			out['Mărioara']=['child','beyond.belfry',Vector3(1.65,0,-1.2)]
		elif F.companion(r) and not next.is_empty(): out['Mărioara']=['child',next,COMPANION.get(next,Vector3(1.15,0,.55))]
		else: out['Mărioara']=['child','beyond.name',Vector3(1.23,0,-.62)]
	if (r.has('beyond.death') and r.has('beyond.life') and not r.has('beyond.bell')) or (r.has('beyond.sluice') and not r.has('beyond.life') and F.sanziana_ready(r)):
		out['Sânziana']=['bells_sanziana','beyond.belfry',Vector3(-.5,0,-1.25)]
	elif F.life(r)=='sanziana' and r.has('beyond.vigil'):
		out['Sânziana']=['bells_sanziana','',Vector3.ZERO]
	if r.has('beyond.bell') and not r.has('beyond.vigil'):
		out['Smaranda']=['mill','beyond.vigil',Vector3(1.13,0,-.61)]
	if r.has('beyond.bell') and not r.has('beyond.vigil'):
		out['Petru, vânătorul']=['lodge','beyond.vigil',Vector3(-1.13,0,.61)]
	elif not r.has('beyond.vigil') and (r.has('copper.petru') or r.has('glass.petru')) and r.has('beyond.threshold'):
		out['Petru, vânătorul']=['lodge','beyond.home',Vector3(-1.92,0,.50)]
	if r.has('beyond.wall') and not r.has('beyond.death'):
		out['Smaranda']=['mill','beyond.belfry',Vector3(1.05,0,.35)]
		if r.has('beyond.iovan'): out['Iovan']=['watch','beyond.belfry',Vector3(-.2,0,1.1)]
	if r.has('beyond.death') and not r.has('beyond.bell') and r.has('beyond.iovan'):
		out['Iovan']=['watch','beyond.belfry',Vector3(-.2,0,1.1)]
	if F.brothers_here(r) and r.has('beyond.sluice') and not r.has('beyond.life'):
		out['Fârtatul']=['bells_fartat','beyond.belfry',Vector3(-1.0,0,-.6)]
		out['Nefârtatul']=['bells_nefartat','beyond.belfry',Vector3(1.0,0,-.6)]
	if r.has('valley.after'):
		out['Nefârtatul']=['bells_nefartat','beyond.nefartatul',Vector3(.94,0,.08)]
		# After the oath both brothers come to see what came of it, even if they sent sheets before.
		if F.zmeu(r)=='let_go': out['Fârtatul']=['bells_fartat','',Vector3.ZERO]
		else: out['Fârtatul']=['bells_fartat','beyond.fartatul',Vector3(-.94,0,.08)]
	# Continuity with Glass: Ilinca took the copy to the judge and Luca returned to the forge.
	out['Ilinca']=['ilinca','',Vector3.ZERO]
	if not Home.luca_taken(data): out['Luca']=['luca','',Vector3.ZERO]
	return out

## Site of the first required story event still open, for Mărioara's company.
static func _next_station(data: Dictionary) -> String:
	var Story: Script = load('res://regions/beyond/story.gd')
	for id in Story.EVENTS:
		var step: Dictionary = Story.EVENTS[id]
		if step.get('optional',false): continue
		if Story.ready(data,id): return step.at
	return ''
