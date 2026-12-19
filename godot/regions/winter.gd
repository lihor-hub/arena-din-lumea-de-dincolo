extends RefCounted
## The first winter after the oath. It starts by Safta's supply cart, without taking over a homecoming stop.
const Tale = preload('res://tale.gd')

const EVENTS := {
	'valley.winter': {'at':'cart','title':'Prima iarnă · Pregătește tura din vale','needs':['valley.after'],'optional':true,'choices':['Uneltele rămân la vad','Uneltele trec la satul uitat']},
	'beyond.winter': {'at':'beyond.iovan','title':'Prima iarnă · Ține schimbul la cotul gârlei','needs':['valley.winter'],'optional':true,'choices':['Deschide ieșirea spre uliță','Deschide ieșirea pe lângă apă']},
	'valley.winter_done': {'at':'watch','title':'Prima iarnă · Pune lucrarea la socoteala obștii','needs':['beyond.winter'],'optional':true},
	'valley.winter_yard': {'at':'watch','title':'Prima iarnă · Alege adăpostul celui de-al doilea schimb','needs':['valley.winter_done'],'choices':['Ține vatra la moară','Mută vatra sub turn'],'optional':true},
	'valley.winter_witness': {'at':'mill','title':'Prima iarnă · Vezi ce au făcut oamenii în noaptea fără clopot','needs':['valley.winter_yard'],'optional':true},
}
const PROTOCOLS := [
	['Oamenii fac paza, nu clopotul. Pune omul de schimb la adăpost înainte să încerci semnalul: cine aude o singură dată pe vânt poate crede că-l chemi la bătaie.',
		'Proba semnalului de strajă','Pune omul de schimb la adăpost','Încearcă semnalul scurt'],
	['Bătaia cumpărată are soroc. Nu încerca limba clopotului. Citește crestătura dinspre ultima bătaie și pune la vedere când se împlinește anul, nu numele altui om.',
		'Însemnarea sorocului','Numără crestăturile rămase','Însemnează ziua sorocului'],
	['Nicio tură ținută prin poruncă. Citește învoiala cu ambele maluri ascultând; abia după ce au răspuns însemnezi schimbul. O strigare nu ține loc de răspuns.',
		'Rânduiala schimburilor','Citește învoiala la ambele capete','Prinde rândul celor care au răspuns'],
]

static func page(id: String, data: Dictionary) -> Dictionary:
	var record: Dictionary=data.bells.events
	match id:
		'valley.winter':
			var start := 'Prima pojghiță de gheață și s-a umflat deja ușa morii. Am tras carul cu unelte până aici singură, că omul meu scotea apă din făină.'
			match Tale.memory(data).get('ionut',''):
				'safta': start='Ionuț a tras carul cu unelte până aici înainte să-l rog. Mi-a zis că mi-l aduce și înapoi, dar fără să iasă el din schimbul de la moară.'
				'toader': start='Ionuț mi-a dat cheia magaziei. A zis că de când l-a pus judele să numere ce a stricat, nu mai lasă nicio unealtă să ruginească pe dinăuntru.'
			return {'speaker':'Morărița Safta','words':start+' Facem lucrarea de schimb, apoi ori ținem trusa la vad, ori o trecem la Iovan. N-o pot lăsa pe ambele maluri cu vorba.'}
		'beyond.winter':
			if record['valley.winter']==1:
				return {'speaker':'Iovan','words':'Cu sculele tale am prins o bară de fier pe mal. Ulei tot puțin avem, dar dacă ai de ce să te ții, nu mergi orbește. Ia felinarul, treci pe la fereastră și pe la cot. La urmă spune-mi pe unde să scoatem omul de schimb.'}
			return {'speaker':'Iovan','words':'Sculele au rămas la vad. Aici am întins o funie pe mal; n-o găsești pe întuneric dacă stingi felinarul. Treci pe la fereastră și pe la cot. La urmă încearcă o ieșire pentru omul care vine după tine.'}
		'valley.winter_yard':
			return {'speaker':'Toader','words':'La noapte țin limba clopotului legată. O singură vatră avem pentru oamenii de schimb. La moară se încălzesc și cei care vin cu saci. Sub turn pot rămâne cei de la pază, chiar dacă apa taie drumul. Safta își duce singură lemnele. Pe care mal să i le las?'}
		'valley.winter_witness':
			var words := 'La moară am pus vatra sub streașină și banca peste dunga apei. La schimb s-a încălzit și omul cu ultimul sac. Aștepta să bată clopotul; i-am dat o coajă caldă și i-am zis că nu-l cheamă nimeni.'
			if record['valley.winter_yard']==1: words='Am dus lemnele la turn. Omul de schimb mi-a ținut ușa până am lăsat brațul jos. N-am auzit clopotul, dar am auzit pe cel de la pază cum bătea o dată în ceaun. L-a trezit pe Toader, pe care tocmai îl trimisese la culcare.'
			return {'speaker':'Morărița Safta','words':words}
	var exit := 'Iovan a lăsat ușa spre uliță. Când îngheață gârla, nimeni nu trebuie să iasă pe apă.' if record['beyond.winter']==0 else 'Iovan a deschis ieșirea de-a lungul apei. O marcăm din ambele capete; la beznă nu ne bizuim pe primul venit.'
	var oath: String = [
		'La strajă nu trecem o casă întreagă. Fiecare om își prinde schimbul singur.',
		'Am însemnat pe răboj când se împlinește anul. Când n-o să mai țină paza, îi chemăm pe cei care o pot duce, nu numele următor.',
		'Am lăsat o filă fiecărui mal. Schimbul fără răspuns rămâne gol. Mai bine un loc gol pe hârtie decât un om pus cu sila la hotar.',
	][record['valley.oath']]
	return {'speaker':'Toader','words':exit+' '+oath}

static func props(record: Dictionary, sites: Dictionary) -> Array:
	if not record.has('valley.winter_yard'): return []
	var at: Vector3=sites['mill' if record['valley.winter_yard']==0 else 'watch']
	var hearth:=at+Vector3(1.7,.12,-.75)
	return [[hearth,Vector3(.80,.24,.68),'625968'],
		[hearth+Vector3(0,.15,0),Vector3(.36,.09,.38),'c57841'],
		[at+Vector3(1.45,.29,1.08),Vector3(.48,.16,1.05),'9e694a'],
		[at+Vector3(1.45,.12,1.39),Vector3(.38,.25,.13),'6d473a'],
		[at+Vector3(1.45,.12,.76),Vector3(.38,.25,.13),'6d473a']]

static func plan(record: Dictionary) -> Dictionary:
	var oath: Array=PROTOCOLS[record['valley.oath']]
	return {'title':oath[1], 'brief':oath[0],
		'labels':['Scoate trusa din calea apei',oath[2],oath[3], 'Așază trusa la vad','Trimite trusa la Iovan'],
		'needs':[0,0,2,5,5], 'hints':['','','Întâi îndeplinește prima datorie a jurământului.','La urmă: mută trusa din apă și încheie proba.','La urmă: mută trusa din apă și încheie proba.']}
