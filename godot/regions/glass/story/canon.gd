extends RefCounted
## Continuity reference and stateful dressing for the ridge. Runtime staging lives in people.gd.

## Display name -> [role, where they stand, what they want]. Speakers in scenes.gd use these names.
const CAST := {
	'Ruxandra': ['călăuza de la Șaua Spartă, semnalizează cu o oglindă', 'glass.shelter, apoi glass.reflection; pe corn la glass.ledge și glass.signal', 'Să rămână pasul deschis pentru cine vrea să-și vadă uitații. Vinde întoarcerea, nu urcușul. Urcă după Gavril chiar dacă n-o iei.'],
	'Dobra': ['ține Bolnița Sfântului Ilie de patruzeci de ani', 'glass.hearth', 'Să nu mai urce nimeni în pâclă. Pune șapte străchini pentru șase oameni. Scrie numele întâi și ziua după.'],
	'Ilinca': ['fiica lui Mircea, martora cu copiile; ține minte ce uită eroul', 'glass.ledger, apoi lângă pasul următor', 'Să vadă unde se duc numele uitate. Scrie singură ce vede și nu primește porunci despre ce scrie.'],
	'Nistor': ['ocnaș, fiul unui om din schimbul pierdut', 'glass.mine, apoi glass.mine_exit', 'Ocna redeschisă, cu plată și cu cineva care numără la ieșire. Nu crede în clopote.'],
	'Gavril': ['negustor din Târg, blocat de frică pe poliță', 'glass.ledge, apoi glass.hearth', 'Să-și vadă în oglindă fratele, Sima, pe care l-a găsit doar ca nume lângă socotelile prăvăliei.'],
	'Costea': ['vătaful de odinioară al lui Radu, urcă spre mama lui', 'glass.luca, apoi glass.beyond', 'Să lase în oglindă amintirea lanțului de la pod, ca să n-o ducă la Smaranda. Sticla nu ia ce ține minte și altcineva.'],
	'Luca': ['ucenicul fierarului, prins în oglindă', 'glass.luca, apoi glass.brothers', 'Să iasă singur, după ce își recunoaște greșeala de la cuptor. Să n-o uite iar pe Mărioara.'],
	'Fârtatul': ['a bătut cuiul de fier al Învoielii', 'glass.brothers', 'Satele întregi peste iarnă. Pune pâcla ca să urce puțini.'],
	'Nefârtatul': ['a ținut cuiul cu cealaltă mână și a tăcut', 'glass.brothers', 'Să se vadă pe cine au pierdut ambele lumi. Trimite vântul care rupe pâcla.'],
	'Petru, vânătorul': ['tatăl lui Mihai, opțional', 'glass.cloister', 'Să arate pietrele de întoarcere. Datoria lui e față de Mihai.'],
	'Paznicul din cioburi': ['urma străjerului de la ușa bolniței', 'glass.signal (lupta guardian)', 'Să audă numele pe care nu l-a auzit în noaptea când a luat-o clopotul pe Veta.'],
	'Zmeul cel Bătrân': ['glasul din sticla răsuflătorii', 'glass.mine_exit', 'Să se știe că a cerut mâini, nu nume, și că a ținut doisprezece oameni pe care nu-i ceruse.'],
}

## Story stations. Ids and positions follow the world lane's ridge layout; notes say what happens there.
const SITES := {
	'glass.entry': ['Coborârea la turnătorie',Vector3(0,0,20.2),'Sosirea din Câmpie.'],
	'glass.shelter': ['Bolnița Sfântului Ilie',Vector3(-12.3,0,12.5),'Pâcla și lumina Ruxandrei.'],
	'glass.ledger': ['Masa de la intrare',Vector3(-9.8,0,12.7),'Ilinca; planșa Condica bolniței.'],
	'glass.infirmary': ['Paturile de lângă fereastră',Vector3(-9.85,0,8.5),'Lampa de veghe (planșa culoarului de interacțiuni).'],
	'glass.hearth': ['Vatra bolniței',Vector3(-14.65,0,11.0),'Dobra, Veta, noaptea cu Ilinca, Gavril, întoarcerea.'],
	'glass.cloister': ['Ieșirea de sub streașină',Vector3(-12.3,0,5.9),'Petru, opțional.'],
	'glass.bridge': ['Podul cu șipci roșii',Vector3(9.05,0,3.0),'Urcușul: planșa culoarului de interacțiuni alege corn sau ocnă.'],
	'glass.reflection': ['Luciul stâncii',Vector3(12.5,0,5.8),'Mărioara și Luca în sticlă; frații vorbesc din pâclă și vânt.'],
	'glass.ledge': ['Poteca muchiei',Vector3(17.6,0,3.15),'Gavril pe poliță (lupta pass).'],
	'glass.cairn': ['Momâia din vânt',Vector3(17.55,0,-7.65),'Banul lui Costea; semnele lui Petru.'],
	'glass.signal': ['Oglinda de peste spintecătură',Vector3(9.25,0,-9.25),'Paznicul din cioburi (lupta guardian); oglinda de semn.'],
	'glass.mine': ['Gura ocnei',Vector3(-11.7,0,2.77),'Nistor.'],
	'glass.winch': ['Troliul de sub munte',Vector3(-11.55,0,-3.2),'Troliul (lupta mine).'],
	'glass.mine_exit': ['Răsuflătoarea ocnei',Vector3(-11.65,0,-8.45),'Planșa Tabla schimburilor; glasul Zmeului.'],
	'glass.luca': ['Oglinda lui Luca',Vector3(-5.65,0,-13.65),'Luca iese; Costea și amintirea lui.'],
	'glass.brothers': ['Piatra celor doi',Vector3(5.5,0,-16.6),'Frații își spun partea.'],
	'glass.beyond': ['Sub muchia de sticlă',Vector3(4,0,-22.2),'Pragul spre Tărâmul Celălalt.'],
}

## Ground-level dressing that shows what changed. RegionSpace prop rows
## [centre, size, colour, event, answer?]; all stay under .28 m so they never block a path.
const PROPS := [
	[Vector3(-14.25,.05,10.35),Vector3(.28,.08,.28),'b9a27c','glass.veta'],      # seventh bowl at the hearth
	[Vector3(17.95,.06,-7.25),Vector3(.12,.04,.12),'c8875a','glass.cairn'],       # Costea's coin on the cairn's foot
	[Vector3(16.9,.04,3.75),Vector3(1.1,.06,.12),'b49a6a','glass.pass_guard'],   # rope run to the ring
	[Vector3(-12.0,.04,-2.75),Vector3(.24,.05,.12),'8f6b45','glass.mine_guard',1],# the bronze wedge laid on the sleeper
	[Vector3(9.7,.05,-8.8),Vector3(.62,.05,.08),'cfe0ea','glass.signal'],         # the reset signal mirror's frame
	[Vector3(-5.2,.03,-13.1),Vector3(.3,.03,.22),'efe6d2','glass.costea',2],      # Costea's written page, weighed with a stone
]

## Facts established here. Later chapters may build on them, not rewrite them.
const FACTS := [
	'Munții de Sticlă iau din mintea celor care urcă ce n-au scris sau ce nu ține minte altcineva. Sticla nu poate lua o amintire pe care o mai poartă un om viu; numai clopotul șterge din toate.',
	'Ocna de pe dosul muntelui a fost a Zmeului cel Bătrân. Vama veche cerea mâini, iar mâinile se întorceau seara. În iarna foametei, un schimb de doisprezece oameni n-a mai ieșit, printre ei tatăl lui Nistor. Zmeul i-a ținut fără să-i fi cerut.',
	'După schimbul pierdut, satele n-au mai dat mâini. Fârtatul a bătut cuiul de fier al Clopotului Învoielii: un nume la șapte ani în locul a doisprezece oameni într-o dimineață. Nefârtatul a ținut cuiul și a tăcut.',
	'Veta a ținut Bolnița Sfântului Ilie cu Dobra până la sorocul de acum paisprezece ani, cel cu cheia în pomelnicul Târgului. Și-a scris numele întors, sub ultimul rând din condică. Dobra pune în continuare a șaptea strachină.',
	'Costea l-a pus pe Luca în lanț la pod ca să tacă clopotele o noapte, crezând că așa își aduce mama înapoi. Pe munte încearcă să lase amintirea în sticlă, dar o duce mai departe la Smaranda.',
	'Gavril din Târg și-a găsit fratele, Sima, doar ca nume scris de mâna lui pe o copie a pomelnicului.',
	'Fârtatul pune pâcla ca să urce mai puțini; Nefârtatul trimite vântul ca să se vadă cine lipsește. Niciunul nu-i cere voie celuilalt.',
]
