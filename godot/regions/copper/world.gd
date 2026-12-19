extends RefCounted

const Layout = preload('res://regions/copper/world/layout.gd')

const FLOORS := {'foundry': {
	'name':'Câmpia de Aramă', 'bounds':Rect2(-27,-23,54,46), 'ground':'857858', 'sky':'c3a78a', 'wall':'746453',
	'scene':'res://regions/copper/world/floodplain.tscn', 'collision':Layout.COLLISION, 'map_water_count':Layout.CHANNEL_SEGMENTS,
	'landmarks':['copper.entry','copper.well','copper.names','copper.convoy','copper.sluice','copper.workers','copper.forge','copper.glass'],
	'sites': {
		'copper.entry':['Drumul călăuzei',Vector3(-22,0,17)],
		'copper.well':['Ieșirea prin fântână',Vector3(21,0,17)],
		'copper.names':['Foile cu nume',Vector3(-16,0,13)],
		'copper.petru':['Numele lăsate la lac',Vector3(18,0,11)],
		'copper.toll':['Răbojul de bir',Vector3(-17,0,-12.1)],
		'copper.forge':['Vatra lui Șerban',Vector3(15,0,-10.65)],
		'copper.trail':['Dalta de pe potecă',Vector3(3.2,0,-15)],
		'copper.glass':['Poteca spre creastă',Vector3(2.2,0,-20)],
		'copper.convoy':['Convoiul de la Digul Rupt',Vector3(-17,0,-5)],
		'copper.sluice':['Stăvilarul cel Nou',Vector3(1.05,0,5.45)],
		'copper.wheel':['Roata de la stăvilar',Vector3(4.2,0,4.4)],
		'copper.workers':['Pridvorul arămarilor',Vector3(19,0,-4.25)],
		'copper.breach':['Ruptura din dig',Vector3(-22.4,0,-4.3)],
		'copper.silt':['Ogoarele înecate',Vector3(9.4,0,12.6)],
		'copper.shelter':['Odaia din stuf',Vector3(-9.45,0,10.05)],
		'copper.cupboard':['Cana de la vatră',Vector3(-8.25,0,8.91)],
		'copper.scale':['Stâlpul cu solzul',Vector3(20.6,0,-5.75)],
		'copper.watch':['Straja vadului',Vector3(-19.1,0,5.35)],
	},
	'props': [
		# Both legacy answers leave different objects on the workbench on reload.
		[Vector3(13.45,1.15,-12.4),Vector3(1.05,.08,.54),'e4ab6f','copper.forge',0],
		[Vector3(13.45,1.15,-12.4),Vector3(.58,.14,.42),'d18754','copper.forge',1],
		# Visible fittings also tell the authored scene which layout to reconstruct.
		[Vector3(-23.19,.43,-6.8),Vector3(.68,.15,.44),'d38d54','copper.convoy',0],
		[Vector3(-24.13,.14,-2.14),Vector3(.65,.17,.69),'b88352','copper.convoy',1],
		[Vector3(3.13,1.41,3.83),Vector3(.38,.19,.3),'d99b60','copper.sluice',0],
		[Vector3(4.26,1.59,2.52),Vector3(.31,.18,.44),'ac694b','copper.sluice',1],
		[Vector3(21.86,1.03,-5.90),Vector3(.83,.095,.46),'c89160','copper.obste',0],
		[Vector3(21.81,1.01,-5.91),Vector3(.79,.12,.19),'ac7749','copper.obste',1],
		[Vector3(21.85,1.01,-5.92),Vector3(.24,.14,.72),'709486','copper.obste',2],
		[Vector3(-16.18,1.14,11.19),Vector3(.35,.07,.63),'d6ab72','copper.sheet'],
	],
}}
