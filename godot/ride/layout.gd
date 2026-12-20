extends RefCounted

const LAND := Rect2(-78, 14, 188, 142)
const GATES := [Vector2(0, 14), Vector2(26, 14)]
const HORSE_HOME := Vector3(3.2, 0, 25.8)
const STABLE := Vector2(8, 32)
const RING := [
	Vector2(4, 25), Vector2(-13, 32), Vector2(-38, 53), Vector2(-56, 81),
	Vector2(-63, 111), Vector2(-44, 132), Vector2(-14, 141), Vector2(15, 130),
	Vector2(49, 118), Vector2(77, 96), Vector2(96, 68), Vector2(83, 40),
	Vector2(55, 29), Vector2(28, 24),
]
const SPURS := [
	[Vector2(0, 13), Vector2(0, 18), RING[0]],
	[Vector2(26, 13), Vector2(26, 18), RING[13]],
	[RING[0], Vector2(7.7, 27.8), Vector2(7.7, 32)],
	[Vector2(0, 18), Vector2(7.7, 27.8)],
	[RING[9], Vector2(82.5, 96), Vector2(87.2, 96)],
]
const STOPS := {
	'calare_grajd': [Vector2(8.9, 32.8), 'Grigore, grăjdarul', 'Murgul e obișnuit cu drumul de fân. La izvor, lasă-l lângă jgheab și treci pe jos între pietre. Apa iese chiar de sub fag.'],
	'calare_faneata': [Vector2(-38, 53), 'Fâneața cu căpițe', 'Iarba e întoarsă la uscat în brazde. Urmele înguste urcă spre coasta făgarului.'],
	'calare_coasta': [Vector2(-44, 132), 'Coasta Făgarului', 'De aici se văd acoperișul grajdului și liziera. Drumul de sub coastă coboară către izvor.'],
	'calare_cuptor': [Vector2(15, 130), 'Cuptorul cărbunarilor', 'Vatra e rece. Pe lespede au rămas așchii, făclii stinse și o dungă de funingine.'],
	'calare_izvor': [Vector2(87.2, 96), 'Izvorul de sub fag', 'Apa rece curge din crăpătura lespezii. Pe dosul jgheabului cineva a crestat două săgeți: la stânga, prin fâneață, și la dreapta, pe lângă grajd.'],
}

static func flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)

static func point(p: Vector2, y := 0.0) -> Vector3:
	return Vector3(p.x, y, p.y)

static func blend_height(q: Vector2) -> float:
	var rolling := 1.65 + 1.5 * sin(q.x * .043 + q.y * .022) * sin(q.y * .053)
	rolling += 7.5 * exp(-q.distance_squared_to(Vector2(-37, 132)) / 1240.0)
	rolling += 3.2 * exp(-q.distance_squared_to(Vector2(27, 119)) / 1300.0)
	rolling += 2.45 * exp(-q.distance_squared_to(Vector2(87, 67)) / 780.0)
	var pad := 1.0 - smoothstep(5.5, 13.0, q.distance_to(STABLE))
	rolling = lerpf(rolling, 1.7, pad)
	var edge := minf(q.x - LAND.position.x, minf(LAND.end.x - q.x, LAND.end.y - q.y))
	rolling += 5.0 * (1.0 - smoothstep(0.0, 8.0, edge))
	return rolling * smoothstep(14.0, 36.0, q.y)

static func trail_distance(q: Vector2) -> float:
	var result := INF
	for i in RING.size():
		var a: Vector2 = RING[i]
		var b: Vector2 = RING[(i + 1) % RING.size()]
		result = minf(result, q.distance_squared_to(Geometry2D.get_closest_point_to_segment(q, a, b)))
	for branch in SPURS:
		for i in range(1, branch.size()):
			var near := Geometry2D.get_closest_point_to_segment(q, branch[i - 1], branch[i])
			result = minf(result, q.distance_squared_to(near))
	return sqrt(result)
