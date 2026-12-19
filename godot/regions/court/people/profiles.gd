extends RefCounted

# A profile uses tailoring and headwear from the base role. Face scale is
# independent of stature, so short adults retain adult proportions.
const PROFILES := {
	'Voievodul Mircea': {
		'base':'fort', 'look':{'hat':'boyar','hat_color':'332932','shirt':'cabda6','vest':'353d55',
			'cloak':'6b2434','trim':'af8a59','coat':true,'prop':'seal'},
		'face':Vector3.ONE, 'beat':[11.0,1.3,1.15], 'mood':-.24, 'yaw':.14},
	'Costea': {
		'base':'costea', 'look':{'prop':'coin','cloak':'454653','stoop':.07},
		'face':Vector3.ONE, 'beat':[7.6,2.1,1.35], 'mood':-.38, 'yaw':.35},
	'Ilinca': {
		'base':'ilinca', 'look':{'hat':'none','shirt':'e7decb','stitch':'a84437','vest':'34364f',
			'cloak':'54666f','trim':'bd8b51','prop':'folio'},
		'face':Vector3.ONE, 'beat':[8.8,.4,1.75], 'mood':.17, 'yaw':-.17},
	'Jupâneasa Stanca': {
		'base':'steward', 'look':{'height':1.69,'bulk':1.06,'skin':'b78666','hair':'54413a','iris':'695b48',
			'beard':'none','hat':'marama','hat_color':'cfb284','skirt':true,'apron':'394c4c',
			'skirt_color':'4d272d','shirt':'e3ceaa','vest':'683141','trim':'c2a277','prop':'tablet'},
		'face':Vector3(1.03,1.07,.98), 'beat':[10.2,2.6,1.48], 'mood':-.46, 'yaw':.31},
	'Străjerul Dinu': {
		'base':'watch', 'look':{'hat_color':'3f444c','vest':'424a4c','trim':'9c825d',
			'shirt':'a29e8d','stitch':'844637','stitch2':'344c52','prop':'keys'},
		'face':Vector3.ONE, 'beat':[12.8,5.1,1.58], 'mood':-.43, 'yaw':-.38},
	'Iana, de la bolniță': {
		'base':'sheep', 'look':{'height':1.59,'bulk':1.04,'skin':'ca946f','hair':'b5a196','iris':'5f6552',
			'hat_color':'61585f','vest':'5f6352','apron':'7a7064','skirt_color':'584d47',
			'shirt':'c0b49a','stitch':'894e3a','stitch2':'526465','prop':'dressings','stoop':.10},
		'face':Vector3(1.03,.96,1.10), 'beat':[9.4,6.3,1.65], 'mood':.26, 'yaw':.12},
	'Dascălul Sava': {
		'base':'hermit', 'look':{'height':1.76,'bulk':.90,'skin':'ad7c60','hair':'d0c8b3','iris':'5d645e',
			'hat':'caciula','hat_color':'534748','vest':'505059','cloak':'454958',
			'trim':'aa967e','apron':'605850','prop':'tally','stoop':.14},
		'face':Vector3(.89,1.12,1.07), 'beat':[11.9,8.0,1.52], 'mood':-.06, 'yaw':-.22},
	'Anica, brutăreasa': {
		'base':'mill', 'look':{'height':1.65,'bulk':1.20,'skin':'a96c4b','hair':'3f2a22','iris':'493326',
			'hat_color':'cfac77','vest':'725045','skirt_color':'5f3d37','apron':'4b5c5a',
			'shirt':'e2caaa','stitch':'9a5a43','prop':'loaves','stoop':.035},
		'face':Vector3(1.11,.94,1.02), 'beat':[9.1,3.8,1.61], 'mood':.28, 'yaw':.23},
	'Ilie, cizmarul': {
		'base':'spring', 'look':{'height':1.71,'bulk':.96,'skin':'b58b6a','hair':'ada68f','iris':'6d6c5a',
			'hat':'palarie','hat_color':'35332b','beard':'mustache','vest':'575d48','cloak':'4c5444',
			'shirt':'bcb397','apron':'704e3a','prop':'awl','stoop':.16},
		'face':Vector3(.91,1.04,.98), 'beat':[7.8,4.2,1.08], 'mood':-.14, 'yaw':-.46},
	'Marin, băiatul de poartă': {
		'base':'ionut', 'look':{'height':1.51,'bulk':.84,'skin':'c78c66','hair':'7a5837','iris':'697457',
			'vest':'676047','shirt':'d6bc96','stitch':'4e6673','trim':'c6a066','prop':'tally'},
		'face':Vector3(1.02,.92,.89), 'beat':[7.0,5.2,1.04], 'mood':.36, 'yaw':.39},
	'Banul Stroe': {
		"sculpt":"court_stroe",
		'base':'fort', 'look':{'height':1.87,'bulk':1.13,'skin':'aa775a','hair':'4c3933','iris':'776842',
			'beard':'mustache','hat':'strajer','hat_color':'5d4034','shirt':'beac92','vest':'5d4540',
			'cloak':'4e292d','trim':'d5a467','prop':'seal'},
		'face':Vector3(1.09,.94,1.04), 'beat':[9.8,2.1,1.12], 'mood':-.42, 'yaw':.24},
	'Vochița': {
		'base':'hamlet', 'look':{'height':1.64,'bulk':.90,'skin':'b98567','hair':'684c44','iris':'716657',
			'hat':'kerchief','hat_color':'84777a','vest':'4f5462','apron':'786b62','skirt_color':'464555',
			'shirt':'c4b8a5','stitch':'92573b','prop':'dressings','stoop':.13},
		'face':Vector3(.89,1.01,1.05), 'beat':[12.3,1.7,1.71], 'mood':-.31, 'yaw':-.24},
	'Nae, temnicerul': {
		"sculpt":"court_nae",
		'base':'watch', 'look':{'height':1.72,'bulk':1.22,'skin':'b68460','hair':'403028','iris':'534735',
			'beard':'mustache','hat':'none','shirt':'aa9979','vest':'5a4b41','trim':'6d6551','prop':'keys'},
		'face':Vector3(1.13,.91,1.08), 'beat':[7.4,1.4,1.31], 'mood':-.15, 'yaw':.27},
	'Iovan': {
		"sculpt":"court_iovan",
		'base':'watch', 'look':{'height':1.89,'bulk':1.10,'hat':'none','shirt':'80614b','vest':'634936',
			'cloak':'342532','trim':'ad8055','prop':'tally','stoop':.09},
		'face':Vector3(.92,1.11,1.06), 'beat':[15.0,6.1,1.45], 'mood':0.0, 'yaw':.42},
	'Femeia cu fusul': {
		"sculpt":"court_spinner",
		'base':'hamlet', 'look':{'height':1.72,'bulk':.94,'skin':'d2a27d','hair':'47362c','iris':'495d51',
			'hat':'kerchief','hat_color':'7c626d','vest':'66626b','apron':'6a6875','skirt_color':'5f555b',
			'shirt':'bdb2a4','trim':'9d9281','stitch':'817485','prop':'spindle','stoop':.08},
		'face':Vector3(.95,1.05,.93), 'beat':[12.7,1.0,1.7], 'mood':-.33, 'yaw':-.40},
}
