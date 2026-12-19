extends RefCounted

const Copper = preload('res://regions/copper/story/facts.gd')
const CopperPeople = preload('res://regions/copper/people.gd')
const Home = preload('res://regions/return_home.gd')
const Glass = preload('res://regions/glass/story.gd')

const Canon = preload('res://regions/beyond/story/canon.gd')
const Actor = preload('res://regions/beyond/people/actor.gd')
const Profiles = preload('res://regions/beyond/people/profiles.gd')
const Voices = preload('res://regions/beyond/people/voices.gd')

static func cast(data: Dictionary) -> Dictionary:
	var record := _record(data)
	var people := {
		'Clopotarul':['villager','beyond.threshold',Vector3(.88,0,.10)],
		'Costea':['costea','beyond.vigil',Vector3(0,0,-.96)],
		'Sânziana':['bells_sanziana','beyond.sanziana',Vector3(.42,0,-.89)],
		Profiles.TECLA:['sheep','beyond.sanziana',Vector3(-.25,0,1.22)],
		'Smaranda':['mill','beyond.smaranda',Vector3(.39,0,-.96)],
		'Iovan':['watch','beyond.iovan',Vector3(-.41,0,-.94)],
		'Zmeul cel Bătrân':['bells_zmeu','beyond.parley',Vector3(0,0,-.96)],
	}
	if record.get('glass.brothers',-1)==1:
		people['Fârtatul']=['bells_fartat','beyond.fartatul',Vector3(-.94,0,.08)]
		people['Nefârtatul']=['bells_nefartat','beyond.nefartatul',Vector3(.94,0,.08)]
	if record.has('beyond.table') and not record.has('valley.reunion'):
		var at := 'beyond.home' if record.get('beyond.name')==1 else 'beyond.name'
		var offset := Vector3(1.70,0,-.88) if at=='beyond.home' else Vector3(1.23,0,-.62)
		people['Mărioara']=['child',at,offset]
	if record.has('glass.luca') and not record.has('beyond.vigil'):
		var at := 'beyond.name' if record.has('beyond.table') else 'beyond.table'
		people['Luca']=['luca',at,Vector3(-.90,0,.44)]
	if record.has('valley.oath') and Home.luca_taken(data):
		people['Luca']=['luca','beyond.table',Vector3(-.93,0,.16)]
	if record.has('court.watch') and not record.has('beyond.vigil'):
		people['Ilinca']=['ilinca','beyond.table',Vector3(.75,0,.92)]
	if record.has('copper.petru') and not record.has('beyond.vigil'):
		var at := 'beyond.home' if record.has('beyond.table') else 'beyond.threshold'
		var offset := Vector3(-1.92,0,.50) if at=='beyond.home' else Vector3(-.60,0,1.08)
		people[Profiles.PETRU]=['lodge',at,offset]
	if record.has('copper.sheet') and Copper.echoes(data).get('achim_taken',false):
		people['Achim']=['villager','beyond.achim',Vector3(.88,0,-.55)]
	if record.has('glass.ledger'):
		people['Veta']=['mill','beyond.veta',Vector3(-.69,0,-.54)]
	if record.has('glass.gavril'):
		people['Sima']=['villager','beyond.sima',Vector3(.91,0,.14)]
	if record.has('beyond.smaranda') and not record.has('beyond.vigil'):
		people['Smaranda']=['mill','beyond.vigil',Vector3(1.13,0,-.61)]
	if record.get('beyond.vigil',-1)==1:
		people['Costea']=['costea','beyond.smaranda',Vector3(-.08,0,.95)]
	elif record.has('valley.oath') and record.get('beyond.vigil',-1)==0:
		people.erase('Costea')
	if record.has('beyond.parley'):
		people['Iovan']=['watch','beyond.iovan',Vector3(-.96,0,.08)]
	if record.has('valley.oath'):
		people[Profiles.TECLA]=['sheep','beyond.threshold',Vector3(-.07,0,1.38)]
	return people

static func create_actor(speaker: String, data: Dictionary) -> Node3D:
	if speaker=='Achim': return CopperPeople.create_actor(speaker,data)
	if speaker=='Paznicul stăvilarului': speaker='Lazăr'
	if not Profiles.CAST.has(speaker): return null
	var actor := Actor.new()
	actor.dress(speaker,_record(data))
	return actor

static func staged_cast(data: Dictionary) -> Dictionary:
	return cast(data).merged(Canon.cast(data),true)

static func ambient_page(site: String, data: Dictionary, present: Dictionary = {}) -> Dictionary:
	if present.is_empty(): present=staged_cast(data)
	var greeting := Voices.ambient(site,data,present)
	if present.get(greeting.get('speaker',''),['',''])[1]!=site: return {}
	return greeting

static func _record(data: Dictionary) -> Dictionary:
	return data.get('bells',{}).get('events',{})

static func page(id: String, data: Dictionary) -> Dictionary:
	var record := _record(data)
	var copper := Copper.echoes(data) if record.has('copper.sheet') else {}
	match id:
		'beyond.threshold':
			var echo := 'Frații sunt la masă. N-au căzut de acord nici în ce parte se pune pâinea.'
			if record.get('glass.brothers',0)==0: echo='Frații au trimis fiecare câte o foaie. Le-am pus pe scaune, să le vadă toată ulița.'
			return {'speaker':'Clopotarul','words':'Am fost clopotar înainte să se nască judele vostru. Acum mai știu doar cât de tare se trage funia. Când m-am pomenit pe ulița asta, abia pusesem sâmburii sub prispă. Uită-te la peri. '+echo,
				'lead_in':Voices.threshold(data)}
		'beyond.lucaafter':
			var child := 'I-am făcut Sânzianei un cerc de butoi, să-l alerge pe uliță.'
			if record.get('beyond.life')==2: child='Mi-a arătat clopotarul trei pietre pe prispă. Acolo a așteptat-o Sânziana pe mama ei. Acum le pune în cerc când îi vine cineva în vizită.'
			return {'speaker':'Luca','words':'Te-am auzit strigându-mă și m-am ridicat din pat. Credeam că a venit Manea să mă întrebe de clește. '+child+' Când mai vii, spune-mi cum se aude roata morii dimineața.'}
		'beyond.achim':
			var memory := 'Îmi zice Achim un lemn de la brâu. După atâtea zile cu el în palmă, a început să-mi vină să răspund.'
			if copper.get('achim_named_self',false): memory='Mă cheamă Achim. Am trecut cu numele sub limbă, cum treci cu un sâmbure până găsești unde să-l pui.'
			return {'speaker':'Achim','words':memory+' Clopotarul mi-a dat o roată de îndreptat. N-am bou s-o trag, dar învăț copiii să strige „Hăis” și „Cea”, să mă ajute la spițe. Dacă mai treci pe la mama, spune-i că aici mă trezesc înainte să scârțâie ceva.'}
		'beyond.veta':
			var words := 'Îmi știe iar numele? Bine. Scrie-i că țin și aici o strachină sub picur. Când nu plouă, mănânc din ea. O să zică iar că n-am rânduială.'
			if record.get('glass.veta',-1)<0:
				words='Dacă Dobra întreabă de mine, spune-i că mai pun o strachină sub picur și aici. Mă știe după asta, dacă mă mai știe.'
			if record.get('glass.veta')==2:
				words='Lasă-i strachina cum e. Dacă-ți cere să deschizi condica, ai să-i spui că m-ai găsit, nu până atunci.'
			var lead := 'Cheia am zgâriat-o pe pat ca să știu care e al meu și când se stinge lampa. Când m-a chemat clopotul, pe dosul filei am scris cât a încăput.'
			if record.get('glass.guardian')==2: lead+=' L-am auzit pe omul de la ușă. Tot mă strigă prea tare.'
			return {'speaker':'Veta','words':words,'lead_in':[{'speaker':'Veta','words':lead}]}
		'beyond.sima':
			var found := 'Spune-i că a pus iar în coloana de dat ce-a pus în cea de luat. Și spune-i că de aici se vede semnul lui Ruxandra. Poate vine într-o zi, dacă are chef de socoteli.'
			if not record.has('glass.signal'): found='Spune-i că a pus iar în coloana de dat ce-a pus în cea de luat. Dacă mai urcă după mine, să nu-și lase perele la soare. Pe alea i le iau sigur.'
			return {'speaker':'Sima','words':'Covrigii ăștia sunt cifrele mele. El a adunat, eu am greșit și el a îndreptat. '+found}
		'beyond.sanziana':
			var gift := 'Să vadă cum m-am făcut mare? Întâi să-i arăt eu cum se scuipă sâmburii de pară până la șanț.'
			if record.has('court.godchild'): gift='Spune-i nașei că plăcinta ei a ajuns. Las o bucată pentru mama, dacă vine.'
			if record.has('court.pie'): gift+=' Pe dosul cruciuliței sunt trei zgârieturi. Am făcut și eu trei pe prag, să le număr când mi-e dor.'
			return {'speaker':'Sânziana','words':'Aici mă cheamă Sânziana fiindcă m-am numit eu, după florile din scutec. Dinu și Vochița așa au zis și ei? Atunci pot să-i întâlnesc la prag. Eu nu plec din casa mea până nu mă strigă ei cu gura lor. '+gift,
				'lead_in':Voices.sanziana(record)}
		'beyond.smaranda':
			var word := 'Băiatul s-a așezat lângă roată. N-a îndrăznit să pună mâna până nu i-am spus să învârtă mai rar. Așa făcea și când avea cinci ani.'
			if record.get('beyond.vigil',-1)==0 and record.has('valley.oath'): word='Costea s-a dus la adunare. Când se întoarce, i-am zis să aducă lut, că n-am să-i fac strachină din vorbe.'
			return {'speaker':'Smaranda','words':word+' La mine se întoarce când vrea. Celor de care s-a folosit trebuie să le răspundă cu gura lui.'}
		'beyond.iovan':
			var bell := 'M-ai lăsat să citesc ce scrie pe buză. Iovan. Încă mă mir că slovele au încăput.'
			match record.get('court.belfry',-1):
				0: bell='Urma loviturii o mai am. Numele mi l-am citit singur după ce ați coborât.'
				2: bell='Ilinca mi-a lăsat opaițul la treaptă. La lumina lui mi-am găsit numele.'
				-1: bell='Mi-am găsit numele pe buza clopotului când am spălat-o de funingine.'
			var work := 'Pot să-i scot cuiul. Dacă fac asta, la hotar trebuie să stea oameni în carne și oase.'
			if copper.get('watch_tongue',false): work='La luncă au turnat fără cui, după desenul lui Luca. La limba asta veche putem face la fel: oamenii să vină la schimb fiindcă și-au dat cuvântul.'
			elif copper.get('border_paid',false): work='Am auzit plata dinspre poartă. Cuiul de aici îl putem scoate. Omul de la luncă nu se întoarce odată cu el.'
			return {'speaker':'Iovan','words':bell+' Am turnat limba să cheme straja. Cineva a pus-o să cheme un om pe care nu l-a întrebat. '+work}
		'beyond.fartatul':
			var watch := 'Pot să stau la strajă o noapte. N-am dreptul să jur și pentru copiii ei.'
			if copper.get('brothers_read',false): watch='Am ridicat digul din luncă pentru case. Lina mi-a cerut să țin un schimb lângă gârlă, unde n-am vrut să sap. Mă duc eu cel dintâi.'
			return {'speaker':'Fârtatul','words':_testament(record,'Am pus satele în taler. Credeam că o iarnă fără morți valorează o viață fără nume. Acum Sânziana mă întreabă când îi vine mama. '+watch)}
		'beyond.nefartatul':
			var names := 'Pun numele noastre la vedere, sub ale lor. Dacă suntem datori, de la noi să înceapă socoteala.'
			if copper.get('achim_taken',false): names='La capătul gârlei am găsit un om cu un lemn la brâu. M-a rugat să-i fac loc pentru o roată. I-am dat locul meu de la poartă. Acolo mă găsești și pe mine diseară, la lucru.'
			return {'speaker':'Nefârtatul','words':_testament(record,'Când frate-meu a dat din cap, am tăcut. Aici tăcerea se aude de la o casă la alta. '+names)}
	if id != 'beyond.vigil': return {}
	var arrival := 'Am auzit numele mamei la Sfat și am plecat după Luca.'
	if not record.has('court.verdict'): arrival='Am auzit numele mamei când Ilinca a scos pomelnicul la lumină. Am venit pe urmele lui Luca.'
	elif record.has('court.farewell'): arrival='Am găsit masa despre care ți-am zis.'
	var costea := 'Pun mâna la roată, dacă mă lasă, și mă întorc să dau socoteală.'
	if record.has('beyond.smaranda'): costea='Ai văzut-o la roată. Numai ea știe să-mi spună cât de tare s-o învârt, fără să se uite.'
	if copper.get('border_paid',false): costea='Am întâlnit un căruțaș aici. Ține un răboj la brâu și întreabă de o cană. Când i-am auzit glasul, am știut ce trebuie să duc înapoi la luncă, dacă mă întorc.'
	elif copper.get('watch_tongue',false): costea='I-am adus mamei un ban cu dintele lipsă. Zmeul mă plătea să țin poarta închisă. Dacă mă întorc la adunare, pun banul pe masă când se scrie leafa oamenilor de schimb.'
	var glass := Glass.echoes(data) if record.has('glass.brothers') else {}
	if not glass.get('legacy',true):
		match glass.get('costea',''):
			'kept': arrival='Luca mi-a zis să duc amintirea cu el o bucată de drum. Mai greu a fost când am rămas singur.'
			'refused': arrival='N-a luat oglinda nimic. Acum mă bucur: altfel aș fi venit la mama cu jumătate de adevăr.'
			'written': arrival='Fila Ilincăi am citit-o cu glas tare. Mama a stat până la capăt. N-a îndreptat nicio slovă.'
		if copper.get('watch_tongue',false):
			var coin := 'Pe muchie am lăsat banul Zmeului.' if glass.route=='horn' else 'Am pus banul Zmeului pe masa mamei.'
			costea=coin+' Știu ce-i aia să fii plătit ca să nu deschizi ușa. Asta spun la adunare.'
	return {'speaker':'Costea','words':arrival+' Smaranda mi-a scos sâmburii dintr-o pară, cum făcea când eram prea mic să-i scuip. M-a luat de mână abia după ce i-am spus ce i-am făcut lui Luca. '+costea+' Ține-mi locul la adunare dacă mă vor acolo. Altminteri du-le vestea că mai stau cu mama.',
		'lead_in':Voices.vigil(data)}

static func _testament(record: Dictionary, words: String) -> String:
	return 'Citești foaia lăsată pe scaun: „'+words+'”' if record.get('glass.brothers',0)==0 else words
