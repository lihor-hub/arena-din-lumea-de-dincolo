extends RefCounted

const Fighter = preload('res://fighter.gd')
const F = preload('res://form.gd')
const BOLT_GRIP := Vector3(.61,0,.14)

# Boss IDs match the campaign. Timing is wind-up, contact window and recovery.
const MOVES := [
	{'name':'Paloș de jar', 'hint':'Fă un pas iute înapoi.', 'color':'ffad62',
	  'cost':28.0, 'cooldown':6.2, 'timing':Vector3(.66,.23,.69),
	  'cut':Fighter.COMMITTED, 'lunge':3.2, 'reach':2.65, 'damage':31, 'guard':30.0},
	{'name':'Foamea strigoiului', 'hint':'Taie jos și își trage viață.', 'color':'a88cfa',
	  'cost':30.0, 'cooldown':5.4, 'timing':Vector3(.50,.17,.58),
	  'cut':Fighter.LOW, 'lunge':2.9, 'reach':2.37, 'damage':25, 'heal':11},
	{'name':'Rădăcină vie', 'hint':'Întrerupe vraja sau retrage-te.', 'color':'a6eb83',
	  'cost':36.0, 'cooldown':6.2, 'timing':Vector3(.72,.15,.65),
	  'bolt':'root', 'reach':3.04, 'damage':24, 'height':.38, 'range':2.58, 'speed':5.8, 'length':.42, 'radius':.048},
	{'name':'Suflu de foc', 'hint':'Pară focul sau retrage-te.', 'color':'ff784e',
	  'cost':38.0, 'cooldown':6.5, 'timing':Vector3(.77,.17,.73),
	  'bolt':'fire', 'reach':3.3, 'damage':34, 'height':1.32, 'range':3.24, 'speed':6.9, 'length':.48, 'radius':.063},
	{'name':'Pană de vijelie', 'hint':'Se retrage. Urmărește pana.', 'color':'8de9fb',
	  'cost':32.0, 'cooldown':5.7, 'timing':Vector3(.62,.14,.56),
	  'bolt':'feather', 'retreat':2.3, 'reach':2.73, 'damage':26, 'height':1.49, 'range':3.42, 'speed':9.2, 'length':.45, 'radius':.037},
	{'name':'Pecetea de aramă', 'hint':'Ferește-te. Îți ia și suflul.', 'color':'f3a689',
	  'cost':43.0, 'cooldown':6.4, 'timing':Vector3(.63,.20,.64),
	  'cut':Fighter.HIGH, 'lunge':3.4, 'reach':2.60, 'damage':39, 'guard':43.0, 'drain':18.0},
]

static func bolt_origin(caster: Fighter) -> Vector3:
	return caster.to_global(BOLT_GRIP+Vector3.UP*float(caster.power.height))

static func bolt(parent: Node3D, move: Dictionary) -> Node3D:
	var projectile := Node3D.new()
	parent.add_child(projectile)
	var tip := Vector3.ZERO
	var tail := Vector3.LEFT*float(move.length)
	var radius: float = move.radius
	var tint: String = move.color
	F.taper(projectile,tail,tip,radius*.7,0.0,tint,true)
	match String(move.bolt):
		'root':
			F.taper(projectile,tail+Vector3(0,-.035,.035),tip+Vector3(-.06,.02,.018),radius*.46,0.0,'dbefa5',true)
		'fire':
			F.round_part(projectile,Vector3.LEFT*.13,Vector3(.21,radius*1.9,radius*1.9),'ffd07b',true)
		'feather':
			for side in [-1,1]:
				F.taper(projectile,tail+Vector3(0,side*.039,0),tip,radius*.35,0.0,'e9ffff',true)
	projectile.rotation.y = PI
	projectile.hide()
	return projectile
