extends RefCounted

const Layout = preload('res://regions/glass/world/layout.gd')

const FLOORS := {'ridge': {
	'name':'Muchia oglinzilor', 'bounds':Layout.BOUNDS, 'ground':'536968', 'sky':'9cabb8', 'wall':'333f4d',
	'scene':'res://regions/glass/world/ridge.tscn',
	'sites': {
		'glass.entry':['Coborârea la turnătorie',Vector3(0,0,20.2)],
		'glass.shelter':['Bolnița Sfântului Ilie',Vector3(-12.3,0,12.5)],
		'glass.hearth':['Vatra bolniței',Vector3(-14.65,0,11.0)],
		'glass.infirmary':['Paturile de lângă fereastră',Vector3(-9.85,0,8.5)],
		'glass.ledger':['Masa de la intrare',Vector3(-9.8,0,12.7)],
		'glass.cloister':['Ieșirea de sub streașină',Vector3(-12.3,0,5.9)],
		'glass.mine':['Gura ocnei',Vector3(-11.7,0,2.77)],
		'glass.winch':['Troliul de sub munte',Vector3(-11.55,0,-3.2)],
		'glass.mine_exit':['Răsuflătoarea ocnei',Vector3(-11.65,0,-8.45)],
		'glass.reflection':['Luciul stâncii',Vector3(12.5,0,5.8)],
		'glass.bridge':['Podul cu șipci roșii',Vector3(9.05,0,3.0)],
		'glass.ledge':['Poteca muchiei',Vector3(17.6,0,3.15)],
		'glass.cairn':['Momâia din vânt',Vector3(17.55,0,-7.65)],
		'glass.signal':['Oglinda de peste spintecătură',Vector3(9.25,0,-9.25)],
		'glass.luca':['Oglinda lui Luca',Vector3(-5.65,0,-13.65)],
		'glass.brothers':['Piatra celor doi',Vector3(5.5,0,-16.6)],
		'glass.beyond':['Sub muchia de sticlă',Vector3(4,0,-22.2)],
	},
	'landmarks':['glass.entry','glass.shelter','glass.reflection','glass.mine','glass.bridge','glass.cairn','glass.luca','glass.brothers','glass.beyond'],
	'props':[
		[Vector3(-7.12,1.58,8.05),Vector3(.16,.18,.17),'977451','glass.hospice'], # Lamp wick pot.
		[Vector3(17.65,.093,-8.56),Vector3(.32,.17,.22),'846a50','glass.ascent',0], # Rope peg.
		[Vector3(-13.94,.035,-9.6),Vector3(.41,.069,.17),'9b9d91','glass.ascent',1], # Chalkstone.
		[Vector3(-5.65,.045,-14.91),Vector3(.46,.09,.13),'a57f4d','glass.luca'], # Freed shuttle.
	],
	'collision':Layout.DROPS+Layout.CRAGS+Layout.WALLS+Layout.FURNITURE+Layout.RAILS,
	'map_water_count':4, # Draw the icy cut; omit roofs from the shared floor plan.
}}
