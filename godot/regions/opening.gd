extends RefCounted

const TITLE := 'A treia bătaie'
const EVENTS := {
	'valley.wreath': {'at':'square','title':'Culege cununa de lângă clopot'},
	'valley.toader': {'at':'toader','title':'Arată-i cununa judelui','needs':['valley.wreath']},
	'valley.loom': {'at':'hamlet','title':'Cercetează războiul de țesut','needs':['valley.toader']},
	'valley.luca': {'at':'forge','title':'Vorbește cu Luca la fierărie','needs':['valley.toader']},
	'valley.slate': {'at':'square','title':'Pune urmele cap la cap cu Ilinca','needs':['valley.loom','valley.luca']},
}

static func page(id: String, data: Dictionary) -> Dictionary:
	match id:
		'valley.wreath':
			var place := 'În cununa de la poalele clopotului a rămas prinsă o floare de anul trecut.'
			if data.vow==0: place='Cununa veche a alunecat de pe acoperișul judelui. Peste ea, cineva a prins flori proaspete.'
			if data.vow==1: place='Sub clopot găsești cununa Mărioarei. Recunoști firul roșu cu care ai înnodat-o anul trecut.'
			var ringer := 'Luca a tras de funie, iar bătaia s-a auzit abia când și-a luat mâna de pe ea.'
			if data.choices.get('17')==1:
				ringer='Luca a ținut scara. Judele Toader a tras de funie, dar bătaia s-a auzit abia când a lăsat-o.'
			return {'speaker':'Clopotul satului','words':'La Sânzienele următoare, clopotele de la conac și din cetate bat la vreme. '+ringer+' În cunună e prins un solz de aramă. Când îl strângi în palmă, îți vine în minte cine a împletit-o: Mărioara. '+place}
		'valley.toader':
			return {'speaker':'Judele Toader','words':'Cine-i Mărioara? Avem trei Mării și nicio Mărioară. La cât mă ceartă toate trei, aș ține minte o a patra. Du cununa la război, în cătun. Femeia care a ales firul ăsta a lăsat o urmă în pânză.'}
		'valley.loom':
			return {'speaker':'Războiul de țesut','words':'După o dungă galbenă vin trei fire albastre. La margine, cineva a cusut strâmb un M. Îți amintești cum Mărioara zicea că semnează strâmb ca să nu poată da lucrul drept al mamei ei.'}
		'valley.luca':
			return {'speaker':'Luca','words':'Dimineață am pus două străchini, ca de obicei. Manea m-a întrebat pe cine aștept. N-am știut ce să-i spun. Dar când mi-ai pus solzul în mână mi-am amintit: Mărioara îmi lăsa mereu mie coaja. Păstrează-l tu. Eu pot să bat numele ei în fier, până mai știu cum.'}
		_:
			var greeting := 'Ține tăblița aici, lângă lumină.'
			if data.choices.get('19')==0: greeting='Am adus tăblița de acasă. O știi, e cea pe care îmi lași socotelile de pâine.'
			return {'speaker':'Ilinca','words':greeting+' De ieri scrisul s-a șters, dar crestăturile au rămas: MĂRIO… Sub ele, tata a pus data celei de-a treia bătăi. Eu plec la târg să văd ce a închis în arhivă. Ne întâlnim acolo.'}
