extends RefCounted
## All positions are in metres at the RegionSpace walk datum. Long cuts cradle three overland crossings.

const BOUNDS := Rect2(-24,-25,48,50)
# Top reaches the walking collision band. The actual faces drop below datum.
const DROPS := [
	[Vector3(-19.625,-1.7,-1.5),Vector3(8.75,4.0,7.0)],
	[Vector3(-0.55,-1.7,-1.5),Vector3(15.60,4.0,7.0)],
	[Vector3(13.325,-1.7,-1.5),Vector3(4.85,4.0,7.0)],
	[Vector3(21.825,-1.7,-1.5),Vector3(4.35,4.0,7.0)],
]
# Four large volumes: split gneiss needle, west elbow and the mine's cut walls.
const CRAGS := [
	[Vector3(-1.0,3.8,2.4),Vector3(11.9,8.0,10.6)],
	[Vector3(-1.9,3.0,-6.8),Vector3(9.8,6.4,8.9)],
	[Vector3(-17.05,2.6,-4),Vector3(4.6,5.6,6.2)],
	[Vector3(-7.65,2.1,-3.1),Vector3(3.2,4.6,10.6)],
	[Vector3(-19.45,3.0,10.7),Vector3(2.5,6.4,10.1)],
	[Vector3(20.8,2.2,-11.9),Vector3(4.6,4.8,8.4)],
	[Vector3(-21.0,3.4,-12.9),Vector3(5.2,7.2,9.3)],
	[Vector3(-11.4,3.3,-22.3),Vector3(12.4,7,5.0)],
	[Vector3(13.65,2.2,-22.0),Vector3(7.5,4.8,5.6)],
]
const WALLS := [
	# Bolnița: two doors through the nave; east wing and the stove wing are accessible from the nave.
	[Vector3(-15.53,1.49,15.8),Vector3(4.54,3.0,.48)], [Vector3(-9.07,1.49,15.8),Vector3(4.54,3.0,.48)],
	[Vector3(-15.53,1.49,5.2),Vector3(4.54,3.0,.48)], [Vector3(-9.07,1.49,5.2),Vector3(4.54,3.0,.48)],
	[Vector3(-12.3,2.74,15.8),Vector3(2.12,.62,.48)], [Vector3(-12.3,2.74,5.2),Vector3(2.12,.62,.48)],
	[Vector3(-17.8,1.49,10.5),Vector3(.48,3.0,10.60)], [Vector3(-6.8,1.49,10.5),Vector3(.48,3.0,10.60)],
	[Vector3(-15.65,1.25,8.58),Vector3(3.6,2.5,.20)], [Vector3(-9.15,1.25,10.82),Vector3(4.15,2.5,.20)],
	[Vector3(-12.3,4.27,10.5),Vector3(11.93,2.52,11.43)], # Conservative soffit/roof volume.
	# The adit is open at both ends, with a bright shaft between the timbered sections.
	[Vector3(-11.55,3.48,-1.19),Vector3(6.6,1.36,5.4)], [Vector3(-11.55,3.48,-7.42),Vector3(6.6,1.36,3.87)],
	[Vector3(-14.55,1.35,-1.18),Vector3(1.0,2.7,5.42)], [Vector3(-8.98,1.35,-1.18),Vector3(.70,2.7,5.42)],
	[Vector3(-14.30,1.35,-7.56),Vector3(1.0,2.7,3.58)], [Vector3(-8.85,1.35,-7.56),Vector3(.70,2.7,3.58)],
	[Vector3(2.72,1.59,-23.4),Vector3(.70,3.18,1.22)], [Vector3(5.28,1.59,-23.4),Vector3(.70,3.18,1.22)],
	[Vector3(4.0,3.10,-23.4),Vector3(2.42,1.0,1.22)], [Vector3(4.0,1.45,-24.60),Vector3(3.80,2.90,.32)],
	[Vector3(-14.38,1.10,17.35),Vector3(.32,2.2,.35)], [Vector3(-10.22,1.10,17.35),Vector3(.32,2.2,.35)],
	[Vector3(-12.3,2.59,16.75),Vector3(4.65,.78,1.8)],
]
const FURNITURE := [
	[Vector3(-16.42,.97,9.32),Vector3(1.87,1.94,1.24)], # Stove.
	[Vector3(-15.9,.45,12.67),Vector3(2.03,.90,1.02)],
	[Vector3(-9.40,.53,14.01),Vector3(2.48,1.06,1.17)],
	[Vector3(-10.52,.40,6.34),Vector3(.81,.8,1.77)], [Vector3(-9.52,.40,6.34),Vector3(.81,.8,1.77)],
	[Vector3(-8.52,.40,6.34),Vector3(.81,.8,1.77)], [Vector3(-10.29,.40,9.81),Vector3(.81,.8,1.77)],
	[Vector3(-9.29,.40,9.81),Vector3(.81,.8,1.77)], [Vector3(-8.29,.40,9.81),Vector3(.81,.8,1.77)],
	[Vector3(-7.33,.40,8.05),Vector3(.81,.8,1.77)],
	[Vector3(-16.92,.52,6.72),Vector3(1.15,1.04,1.52)],
	[Vector3(-13.0,.60,-3.83),Vector3(1.48,1.20,1.43)], # Mine hoist.
	[Vector3(-9.34,.34,-6.82),Vector3(.96,.68,1.04)],
	[Vector3(-13.10,1.52,-9.17),Vector3(1.40,.73,.11)],
	[Vector3(12.62,1.64,4.18),Vector3(3.14,3.28,.70)],
	[Vector3(9.25,1.20,-10.65),Vector3(1.64,2.40,.74)],
	[Vector3(-5.65,1.86,-15.4),Vector3(4.54,3.72,.88)],
	[Vector3(17.5,.64,-9.0),Vector3(1.16,1.28,1.12)],
	[Vector3(5.5,.32,-18.04),Vector3(2.12,.64,.98)],
	[Vector3(3.40,.26,-18.5),Vector3(1.62,.52,.62)], [Vector3(7.59,.26,-18.5),Vector3(1.62,.52,.62)],
	[Vector3(-13.84,.99,3.54),Vector3(.32,1.98,.32)],
	[Vector3(10.49,.99,3.88),Vector3(.32,1.98,.32)],
	[Vector3(18.86,.99,-8.19),Vector3(.32,1.98,.32)],
]
const RAILS := [
	# Low lip rails guard each precipice without screening landmarks or the camera.
	[Vector3(-20.0,.37,2.0),Vector3(7.54,.76,.19)], [Vector3(-20.0,.37,-5.0),Vector3(7.54,.76,.19)],
	[Vector3(-7.85,.37,-1.5),Vector3(.19,.76,7.0)],
	[Vector3(7.28,.37,-1.5),Vector3(.19,.76,7.05)], [Vector3(10.9,.37,-1.5),Vector3(.19,.76,7.05)],
	[Vector3(13.32,.37,2.0),Vector3(4.54,.76,.19)], [Vector3(13.32,.37,-5.0),Vector3(4.54,.76,.19)],
	[Vector3(15.86,.37,-1.5),Vector3(.19,.76,7.05)], [Vector3(19.62,.37,-1.5),Vector3(.19,.76,7.05)],
	[Vector3(21.85,.37,2.0),Vector3(4.04,.76,.19)], [Vector3(21.85,.37,-5.0),Vector3(4.04,.76,.19)],
]
# The warm tread splits beside the needle. The west route stays behind stone;
# the east route follows cairns; the red bridge is shorter but visibly exposed.
const PATHS := [
	[1.8,[Vector2(0,24),Vector2(0,19),Vector2(-3,17),Vector2(-8,17.4),Vector2(-12.3,16),Vector2(-12.3,6.4),Vector2(-11.65,2),Vector2(-11.65,-9),Vector2(-10,-12.8),Vector2(-5.65,-13.6)]],
	[1.8,[Vector2(0,19),Vector2(4,17),Vector2(7.7,12.8),Vector2(9.1,7.6),Vector2(12.5,5.8),Vector2(14.55,6.4),Vector2(17.6,3),Vector2(17.6,-7.8),Vector2(13.3,-11.4),Vector2(9.3,-12.1),Vector2(-5.65,-13.6)]],
	[1.52,[Vector2(12.0,6.3),Vector2(9.05,3),Vector2(9.05,-6.4),Vector2(9.25,-9.35),Vector2(8.75,-11.95)]],
	[1.56,[Vector2(-5.65,-13.65),Vector2(-1,-13),Vector2(4.5,-14.5),Vector2(5.5,-16.55),Vector2(3.8,-19.2),Vector2(4,-23.3)]],
]

static func footprint(row: Array) -> Rect2:
	var p: Vector3 = row[0]
	var s: Vector3 = row[1]
	return Rect2(Vector2(p.x-s.x*.5,p.z-s.z*.5),Vector2(s.x,s.z))

static func tread(p: Vector2) -> float:
	var worn := 0.0
	for route in PATHS:
		var points: Array = route[1]
		for i in points.size()-1:
			var d := Geometry2D.get_closest_point_to_segment(p,points[i],points[i+1]).distance_to(p)
			worn=maxf(worn,1.0-smoothstep(route[0]*.63,route[0]+.38,d))
	return worn
