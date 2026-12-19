extends RefCounted

const RADA := 'Rada, păstrătoarea răbojurilor'
const SERBAN := 'Șerban, turnătorul'
const LINA := 'Lina de la stăvilar'
const SANDU := 'Sandu, păzitorul convoiului'
const TUDORA := 'Tudora, luntrașa'
const OANA := 'Oana din stuf'
const PETRU := 'Petru, vânătorul'

# The lantern-light palette distinguishes work from rank: boiled wool, marked
# leather, dyed linen. Head dimensions are independent of shoulder width.
const ALL := {
	RADA: {
		'base':'steward', 'tool':'tally', 'face':Vector3(.92,1.10,1.08),
		'look':{'height':1.58,'bulk':.90,'stoop':.15,'skin':'b88e74','hair':'bead99',
			'iris':'657060','beard':'none','hat':'kerchief','hat_color':'62574b','coat':false,
			'skirt':true,'apron':'4b5354','skirt_color':'503d48','belt':'675955','vest':'5d4552',
			'shirt':'c0b59b','trim':'af9a74','stitch':'7d4d55','stitch2':'6b7663'},
		'period':10.4,'phase':1.4,'yaw':.27,'mood':-.23,
	},
	SERBAN: {
		'base':'forge', 'tool':'tongs', 'face':Vector3(1.13,.91,1.06),
		'look':{'height':1.92,'bulk':1.28,'stoop':.08,'skin':'a97253','hair':'513b32',
			'iris':'6f5641','beard':'mustache','shirt':'b4a189','vest':'493936','apron':'49302a',
			'belt':'483d36','trim':'aa7b59','stitch':'644239','stitch2':'6a5a52'},
		'period':8.9,'phase':4.2,'yaw':-.46,'mood':-.40,
	},
	LINA: {
		'base':'scribe', 'tool':'gauge', 'face':Vector3(.94,1.08,.97),
		'look':{'height':1.79,'bulk':.95,'shoulders':1.09,'skin':'ca9669','hair':'5b3928',
			'iris':'78856d','hat':'none','braid':true,'shirt':'d8cbb1','vest':'2f5754',
			'legs':'4d5148','trim':'bb9363','stitch':'47736c','stitch2':'a96844'},
		'period':8.1,'phase':2.2,'yaw':1.12,'mood':-.10,
	},
	SANDU: {
		'base':'market', 'tool':'hook', 'face':Vector3(.99,1.06,1.16),
		'look':{'height':1.85,'bulk':1.10,'stoop':.06,'skin':'975e47','hair':'302923',
			'iris':'5d4334','beard':'goatee','hat':'palarie','hat_color':'584e3d','coat':true,
			'cloak':'4e554f','shirt':'c1b19b','vest':'556253','legs':'55423a','trim':'9d8260',
			'stitch':'8d6048','stitch2':'555e66'},
		'period':9.3,'phase':5.4,'yaw':.68,'mood':-.22,
	},
	TUDORA: {
		'base':'hamlet', 'tool':'shuttle', 'face':Vector3(1.12,.97,.99),
		'look':{'height':1.66,'bulk':1.21,'skin':'b1785d','hair':'664839',
			'iris':'4b6058','hat':'none','braid':true,'apron':'73866b','skirt_color':'494d40',
			'shirt':'dbbd83','vest':'5c342d','trim':'b8a074','stitch':'976247','stitch2':'716647'},
		'period':8.5,'phase':3.3,'yaw':-.85,'mood':.22,
	},
	OANA: {
		'base':'sheep', 'tool':'cup', 'face':Vector3(.99,1.00,1.12),
		'look':{'height':1.69,'bulk':.92,'stoop':.11,'skin':'dca981','hair':'b5a69c',
			'iris':'625967','hat':'marama','hat_color':'b8b2a1','cloak':'615a6b',
			'shirt':'bdc1b0','vest':'5c5b6b','apron':'656d6a','skirt_color':'534451',
			'trim':'a9a791','stitch':'5a7470','stitch2':'7c6876'},
		'period':13.5,'phase':7.4,'yaw':.41,'mood':.05,
	},
	PETRU: {
		'base':'lodge','tool':'bow','face':Vector3.ONE,'look':{},
		'period':10.7,'phase':4.8,'yaw':-.26,'mood':-.11,
	},
	'Ilinca': {
		'base':'ilinca','tool':'papers','face':Vector3.ONE,
		'look':{'hat':'none','cloak':'54666f','trim':'bd8b51'},
		'period':12.5,'phase':2.7,'yaw':-.24,'mood':.14,
	},
	'Costea': {
		'base':'costea','tool':'coin','face':Vector3.ONE,
		'look':{'hat':'none','shirt':'a59882','vest':'575350'},
		'period':11.3,'phase':3.9,'yaw':1.03,'mood':-.26,
	},
}

const ACHIM := {
	'base':'villager','tool':'hook','face':Vector3(.88,1.08,.97),
	'look':{'height':1.74,'stoop':.1,'hat':'none','hair':'43322a','shirt':'b1a089','vest':'605641','belt':'785938'},
	'period':14.2,'phase':7.2,'yaw':.57,'mood':-.28,
}
const WITNESSES := {
	'Omul fără nume': ACHIM,
	'Achim': ACHIM,
	'Maica de Aramă': {
		'base':'shrine','tool':'none','face':Vector3(1.02,1.10,.91),
		'look':{'height':1.94,'skin':'b78666','iris':'51716b','shirt':'ae8056','vest':'477668',
			'hat':'marama','hat_color':'8f7d61','skirt_color':'445753','trim':'dea36c'},
		'period':14.8,'phase':6.2,'yaw':-.29,'mood':-.38,
	},
	'Pavel, omul vămii': {
		'base':'fort','tool':'coin','face':Vector3(1.17,.92,1.03),
		'look':{'height':1.81,'bulk':1.19,'hair':'5f493e','hat':'palarie','hat_color':'665049','coat':true,
			'cloak':'59464b','vest':'77564e','shirt':'b2a08a','beard':'mustache'},
		'period':9.2,'phase':3.7,'yaw':-.48,'mood':-.29,
	},
}
