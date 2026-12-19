extends RefCounted
## The shared walk datum is y=0. Only the banks and outside silhouette change elevation.

const BOUNDS := Rect2(-27,-23,54,46)
const BANK := Vector2(-4.8,-1.6)
const SPANS := [Vector2(-19.1,-15.5),Vector2(-2.2,2.2),Vector2(15.05,18.55)]
# First in COLLISION: the map draws these four flooded reaches, with gaps at the bridges.
const CHANNEL := [
	[Vector3(-23.05,-.8,-3.2),Vector3(7.9,2,3.2)],
	[Vector3(-8.85,-.8,-3.2),Vector3(13.3,2,3.2)],
	[Vector3(8.625,-.8,-3.2),Vector3(12.85,2,3.2)],
	[Vector3(22.775,-.8,-3.2),Vector3(8.45,2,3.2)],
]
# Center x,z / breadth and depth / eaves / roof rise / clay / roof / front and rear door offsets.
const HOUSES := {
	'bell': [Vector2(-16.4,10.8),Vector2(8.8,6.6),2.85,2.52,'bca582','41575a',-.7,.45],
	'sanziana': [Vector2(-9.45,2.15),Vector2(7.8,5.5),2.64,1.68,'99a79b','364d60',.4,-.9],
	'potter': [Vector2(-17.25,-9.6),Vector2(8.6,6.3),2.85,1.9,'b98060','634d50',.4,-.7],
	'vigil': [Vector2(-9.2,-16.3),Vector2(8.0,6.2),2.89,2.4,'8b849b','514357',.2,-.4],
	'weaver': [Vector2(9.1,-11.2),Vector2(10.8,8.0),3.12,2.5,'b1a99a','385a58',-.45,1.05],
	'forge': [Vector2(20.8,-11.85),Vector2(8.3,6.9),3.24,2.0,'777066','52474c',-.8,-.4],
}
# Porch posts and canopy, opposite the widest walking gap.
const PORCHES := {
	'bell': [Vector2(-16.4,14.95),Vector2(7.5,2.38),2.42],
	'sanziana': [Vector2(-9.45,5.6),Vector2(6.7,1.58),2.31],
	'forge': [Vector2(20.8,-7.76),Vector2(7.8,1.39),2.72],
}
const STALL_POSTS := [Vector3(9.54,0,11.06),Vector3(13.18,0,11.06),Vector3(9.54,0,12.42),Vector3(13.18,0,12.42)]
const HOME_POSTS := [Vector3(-2.33,0,-22.55), Vector3(2.33,0,-22.55)]
const DOOR := 2.45
const DOOR_HEIGHT := 2.38
const WALL := .27
# Solid furnishings (renderers below the same named fittings).
const FIT := {
	'hearth': [Vector3(-19.05,.72,10.25),Vector3(1.43,1.44,1.8)],
	'chest': [Vector3(-18.9,.38,12.25),Vector3(1.68,.76,.82)],
	'bed': [Vector3(-13.55,.37,11.67),Vector3(1.25,.74,2.25)],
	'drip_bench': [Vector3(-13.8,.29,14.05),Vector3(2.24,.58,.47)],
	'child_bed': [Vector3(-6.64,.38,2.38),Vector3(1.07,.76,1.94)],
	'bride_chest': [Vector3(-12.2,.36,1.0),Vector3(1.25,.72,.72)],
	'wheel': [Vector3(-19.54,.48,-10.28),Vector3(1.12,.96,1.18)],
	'potter_bench': [Vector3(-14.18,.44,-10.9),Vector3(1.14,.88,2.34)],
	'kiln': [Vector3(-22.8,.91,-9.8),Vector3(1.8,1.82,1.94)],
	'wake_table': [Vector3(-11.0,.37,-17.35),Vector3(.92,.74,2.35)],
	'wake_bench': [Vector3(-6.16,.29,-15.8),Vector3(.49,.58,2.55)],
	'table': [Vector3(6.11,.46,-9.24),Vector3(1.62,.92,1.55)],
	'loom': [Vector3(11.57,1.08,-13.7),Vector3(2.68,2.16,1.18)],
	'winding_bench': [Vector3(13.47,.36,-9.48),Vector3(.55,.72,2.7)],
	'anvil': [Vector3(22.16,.46,-11.61),Vector3(1.4,.92,.78)],
	'furnace': [Vector3(23.45,1.11,-13.91),Vector3(1.6,2.22,1.42)],
	'bell_form': [Vector3(17.91,.73,-13.92),Vector3(1.62,1.46,1.53)],
	'pears': [Vector3(11.36,.63,11.75),Vector3(2.52,1.26,.91)],
	'cart': [Vector3(21.3,.55,2.82),Vector3(3.12,1.1,1.86)],
	'oak_seat': [Vector3(-5.3,.47,1.55),Vector3(.86,.94,.84)],
	'alder_seat': [Vector3(5.3,.47,1.55),Vector3(.86,.94,.84)],
	'parley': [Vector3(0,.43,-17.6),Vector3(3.65,.86,1.34)],
	'parley_seat': [Vector3(0,.34,-19.05),Vector3(3.18,.68,.44)],
	'well': [Vector3(-7.72,.47,10.48),Vector3(1.81,.94,1.81)],
	'spinning': [Vector3(-4.82,.45,4.76),Vector3(1.45,.90,.63)],
	'pages': [Vector3(4.79,.38,-6.20),Vector3(.92,.76,1.44)],
	'wall': [Vector3(5.85,1.33,6.43),Vector3(.28,2.66,2.32)],
	'sluice': [Vector3(-21.86,1.32,-.69),Vector3(3.65,2.64,.69)],
	'woodpile': [Vector3(-21.21,.36,13.07),Vector3(.88,.72,1.46)],
	'cart_bench': [Vector3(24.67,.43,4.35),Vector3(.76,.86,1.75)],
	'pot_shelf': [Vector3(-20.67,1.14,-8.32),Vector3(.41,.70,2.1)],
	'clay_shelf': [Vector3(-14.53,.61,-6.53),Vector3(1.43,1.22,.47)],
	'rogue_wheel': [Vector3(22.65,.53,5.95),Vector3(1.14,1.06,.40)],
}
const PEARS := [Vector3(-23.3,0,15.2),Vector3(-16.5,0,17.4),Vector3(-11,0,11.7),
	Vector3(-24.4,0,5.8),Vector3(10,0,16.9),Vector3(15.8,0,13.3),Vector3(19.2,0,14.7),
	Vector3(22.8,0,11.45),Vector3(24.4,0,7.8),Vector3(6.55,0,-18.95),Vector3(-4.9,0,-18.2)]
const GATE := [Vector3(-2.49,0,19.5), Vector3(2.49,0,19.5)]
const BELL_FRAME := [Vector3(-2.15,0,5.6),Vector3(2.15,0,5.6)]
# The ground shader colours these routes by distance to their center lines.
const LANES := [
	[1.65,[Vector2(0,22.9),Vector2(-.21,17),Vector2(.6,11.5),Vector2(0,6.2),Vector2(0,-5.7),Vector2(-.3,-9.7),Vector2(0,-15),Vector2(2.9,-17.4),Vector2(2.55,-19.65),Vector2(0,-21.5),Vector2(0,-22.95)]],
	[1.05,[Vector2(0,16.6),Vector2(-4.65,14.75),Vector2(-11.6,14.95),Vector2(-17.1,14.3),Vector2(-17.1,10.4),Vector2(-15.95,7.4),Vector2(-14.25,4.2),Vector2(-17.3,.3),Vector2(-17.3,-6.2),Vector2(-16.84,-9.1),Vector2(-17.92,-13.1),Vector2(-13.6,-14.5),Vector2(-9,-12.1),Vector2(-7.3,-11.35),Vector2(-1,-10.1)]],
	[.82,[Vector2(-14.3,4.3),Vector2(-10,6.1),Vector2(-5.6,4.7),Vector2(0,5.9)]],
	[1.1,[Vector2(-.1,16.5),Vector2(5.6,13.6),Vector2(11.5,13.2),Vector2(16.7,10.6),Vector2(19.55,5.9),Vector2(16.8,.4),Vector2(16.8,-6.15),Vector2(19.78,-7.95),Vector2(20,-12.5),Vector2(20.45,-16),Vector2(17,-17.4),Vector2(10.15,-15.2)]],
	[1.1,[Vector2(16.75,-6),Vector2(12.7,-6.05),Vector2(8.6,-6.05),Vector2(8.65,-9),Vector2(8.85,-11.15),Vector2(10.15,-15.5),Vector2(5.1,-16.2),Vector2(0,-15.4)]],
	[.85,[Vector2(-9,-13.2),Vector2(-9.1,-16),Vector2(-9.65,-19.55),Vector2(-6.55,-21.1),Vector2(0,-21.5)]],
]

static func walls(h: Array) -> Array:
	var p: Vector2=h[0]
	var s: Vector2=h[1]
	var y: float=h[2]
	var result := []
	for sign_z in [-1,1]:
		var z: float=p.y+sign_z*s.y*.5
		var d: float=p.x+h[6 if sign_z==1 else 7]
		var door_left:=d-DOOR*.5
		var door_right:=d+DOOR*.5
		var x0:=p.x-s.x*.5
		var x1:=p.x+s.x*.5
		result.append([Vector3((x0+door_left)*.5,y*.5,z),Vector3(door_left-x0,y,WALL)])
		result.append([Vector3((door_right+x1)*.5,y*.5,z),Vector3(x1-door_right,y,WALL)])
		result.append([Vector3(d,(DOOR_HEIGHT+y)*.5,z),Vector3(DOOR,y-DOOR_HEIGHT,WALL)])
	for side in [-1,1]:
		result.append([Vector3(p.x+s.x*.5*side,y*.5,p.y),Vector3(WALL,y,s.y)])
	return result

static func collision() -> Array:
	var result := CHANNEL.duplicate()
	for h in HOUSES.values():
		result.append_array(walls(h))
		var p: Vector2=h[0]
		var s: Vector2=h[1]
		# Side slopes are separated so the camera stays outside them without blocking the tall doorways.
		for i in range(-2,3):
			var slice: float=(s.x+1.12)/5.0
			var y: float=h[2]-.26
			var top: float=h[2]+h[3]*maxf(.14,1.0-(abs(i)-.5)*.4)
			result.append([Vector3(p.x+i*slice,(y+top)*.5,p.y),Vector3(slice,top-y,s.y+1.12)])
	for porch in PORCHES.values():
		var p: Vector2=porch[0]
		var s: Vector2=porch[1]
		var y: float=porch[2]
		for k in [-1,1]:
			result.append([Vector3(p.x+s.x*.46*k,y*.5,p.y+s.y*.43),Vector3(.28,y,.28)])
		result.append([Vector3(p.x,y+.15,p.y),Vector3(s.x+.12,.33,s.y+.14)])
	result.append_array(FIT.values())
	for p: Vector3 in STALL_POSTS+HOME_POSTS:
		result.append([p+Vector3.UP*1.27,Vector3(.25,2.54,.25)])
	result.append([Vector3(11.36,2.52,11.74),Vector3(4.10,.31,1.82)])
	result.append([Vector3(0,3.24,5.6),Vector3(4.95,.28,.48)])
	result.append([Vector3(0,2.49,5.6),Vector3(1.34,.83,1.34)])
	for x in [-5.47,-4.18]:
		result.append([Vector3(x,1.07,5.55),Vector3(.19,2.14,.19)])
	result.append([Vector3(-4.82,2.18,5.0),Vector3(1.79,.32,1.76)])
	result.append([Vector3(0,3.8,5.6),Vector3(5.58,.78,1.84)])
	for p in PEARS:
		result.append([p+Vector3.UP*.9,Vector3(.53,1.8,.53)])
	for p in GATE+BELL_FRAME:
		result.append([p+Vector3.UP*1.6,Vector3(.66,3.2,.66)])
	for gap in SPANS:
		for x in [gap.x,gap.y]:
			result.append([Vector3(x,.41,-3.2),Vector3(.23,.82,4.4)])
	return result

static func wear(p: Vector2) -> float:
	var worn:=0.0
	for lane in LANES:
		var points: Array=lane[1]
		for i in points.size()-1:
			var d:=Geometry2D.get_closest_point_to_segment(p,points[i],points[i+1]).distance_to(p)
			worn=maxf(worn,1.-smoothstep(lane[0]*.53,lane[0]+.28,d))
	return worn
