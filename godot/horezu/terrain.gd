extends RefCounted

const WEST_EDGE := -33.0
const EDGE_HALF_WIDTH := 4.0
const MEADOW_TINTS := ['68744c','707b57','637756','778154']

const ORCHARD := [
	Vector3(-22.8,0,-23), Vector3(-20.9,0,-22.6),
	Vector3(-22,0,-25.1), Vector3(-20.2,0,-24.8), Vector3(-21.0,0,-27),
]
const HAY := [Vector3(-30.8,0,-26.4), Vector3(-30.0,0,-28.3)]

static func keep_regional_tuft(p: Vector3, index: int) -> bool:
	if p.z >= -10.0 or p.z < -62.0: return true
	var distance := absf(p.x-WEST_EDGE)
	if distance >= EDGE_HALF_WIDTH: return true
	# A stable threshold keeps the legacy scatter's RNG sequence intact.
	return float((index*283+79)%997)/997.0 < smoothstep(0.0,EDGE_HALF_WIDTH,distance)

static func dress_meadow_edge(ground) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20391
	for i in 430:
		var x := rng.randf_range(WEST_EDGE-EDGE_HALF_WIDTH,WEST_EDGE+EDGE_HALF_WIDTH)
		var p := Vector3(x,0,rng.randf_range(-61.8,-10.25))
		var density := 1.0-smoothstep(0.0,EDGE_HALF_WIDTH,absf(x-WEST_EDGE))
		if rng.randf() >= density or not ground.can_stand(p): continue
		if ground._near_site(p,2.62) or ground._on_road(p,.12): continue
		if x < WEST_EDGE and ground.Uplands._path_distance(Vector2(x,p.z)) < 1.03: continue
		p.y = ground.height(p)+(0.018 if x < WEST_EDGE else 0.0)
		var size := rng.randf_range(.27,.53)
		ground._put('grass',p,Vector3(size,size*.82,size),MEADOW_TINTS[i%4],rng.randf()*TAU)

static func dress(ground) -> void:
	for i in ORCHARD.size():
		var p: Vector3 = ORCHARD[i]
		var height := 1.77+float(i%3)*.17
		ground._timber(p,p+Vector3.UP*height,.17,'6b5942',true)
		for j in range(3):
			var a := i*2.79+j*TAU/3.0
			var branch := p+Vector3(.48*cos(a),height+.27,.48*sin(a))
			ground._timber(p+Vector3.UP*(height-.48),branch,.079,'685540',true)
			ground._put('rock',branch+Vector3.UP*.15,Vector3(1.42,1.18,1.31),
				['63744c','707d4f','798754'][(i+j)%3],a,0,true)
		ground._solid(p,.28,.28)
	for i in HAY.size():
		var p: Vector3 = HAY[i]
		ground._put('rock',p+Vector3.UP*.44,Vector3(1.44,.99,1.12),'ab9564',i*.66,0,true)
		ground._solid(p,1.22,.95)
