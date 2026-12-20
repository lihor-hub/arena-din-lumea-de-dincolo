extends RefCounted

# World metres. Vector2 stores X/Z for road and footprint data.
const LIMIT := Rect2(-32,-32,23.65,21.5)
const POTTERY := Vector3(-28,0,-20.5)
const WELL := Vector3(-25.5,0,-27)
const ROAD := [
	Vector2(-8.8,-12.1), Vector2(-12,-12.2), Vector2(-15.5,-11.8),
	Vector2(-19,-11.8), Vector2(-22.5,-13.5), Vector2(-26,-16.5),
	Vector2(POTTERY.x,POTTERY.z), Vector2(-28,-24), Vector2(WELL.x,WELL.z),
	Vector2(-23,-29.4), Vector2(-19,-31),
]
const COURT := [
	Vector2(-26,-16.5), Vector2(-22,-17.5), Vector2(-20,-18.5), Vector2(-17.2,-18.5),
]
const GRAVES := [Vector2(-12,-14), Vector2(-13.8,-14), Vector2(-14.65,-15.65)]
