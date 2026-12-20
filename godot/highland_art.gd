extends RefCounted

const MODELS := {
	'pass': preload('res://art/highland/pass.glb'),
	'sheep': preload('res://art/highland/sheep.glb'),
	'hollow': preload('res://art/highland/hollow.glb'),
	'hermit': preload('res://art/highland/hermit.glb'),
	'crest': preload('res://art/highland/crest.glb'),
	'abbey': preload('res://art/highland/abbey.glb'),
}
# XZ anchors are available before build so an early path-grid bake can query them.
const ANCHORS := {
	'pass': Vector2(-38,-33), 'sheep': Vector2(-49,-21), 'hollow': Vector2(-62,-32),
	'hermit': Vector2(-75,-22), 'crest': Vector2(-76,-48), 'abbey': Vector2(-56,-54),
}
const SOLIDS := {
	'pass': [
		Rect2(-2.79,-4.15,1.61,1.47), Rect2(1.18,-4.12,1.61,1.47),
	],
	'sheep': [
		Rect2(-3.47,-7.37,3.60,3.24), Rect2(-2.98,-4.06,.50,.46),
		Rect2(.17,-7.71,3.82,.22), Rect2(3.75,-7.72,.24,5.14),
		Rect2(1.94,-2.86,2.05,.29), Rect2(.29,-2.83,.23,.24),
		Rect2(1.85,-5.83,1.76,.76),
	],
	'hollow': [Rect2(-1.44,-5.39,2.88,2.54)],
	'hermit': [
		Rect2(-1.78,-6.73,3.56,3.16), Rect2(-.92,-3.59,1.16,.65),
		Rect2(-1.52,-3.14,.26,.26), Rect2(1.27,-3.14,.26,.26),
		Rect2(2.14,-5.28,.68,.87),
	],
	'crest': [Rect2(.22,-6.48,1.38,1.18)],
	'abbey': [
		Rect2(-2.27,-8.16,4.54,5.87), Rect2(-1.13,-2.31,2.26,.37),
		Rect2(-3.89,-7.86,1.79,2.31), Rect2(2.17,-8.02,1.86,2.30),
		Rect2(-2.86,-4.44,.38,.38), Rect2(2.48,-4.44,.38,.38),
	],
}
# The wings straddle the trail downhill of Irina and the old chapel steps.
# The separate side range sits east of the existing chapel and its foundation.
const ABBEY_WING := preload("res://art/horezu/abbey_wing.glb")
const ABBEY_CELLS := preload("res://art/horezu/cells.glb")
const ABBEY_ADDITIONS := [
	Rect2(-57.05, -52.10, .95, .40),
	Rect2(-53.45, -52.10, .95, .40),
	Rect2(-51.88, -61.50, 1.56, 3.00),
]
const ABBEY_ADDITION_HEIGHTS := [1.98, 1.98, 2.70]
const BODY_RADIUS := .38
static var _anchors: Dictionary = ANCHORS


static func build(parent: Node3D, sites: Dictionary, height: Callable) -> void:
	if parent.has_node('HighlandArt'): return
	var landmarks := Node3D.new()
	landmarks.name = 'HighlandArt'
	parent.add_child(landmarks)
	var anchors := {}
	for id in MODELS:
		if not sites.has(id): continue
		var site: Vector3 = sites[id]
		var model := MODELS[id].instantiate() as Node3D
		model.name = id.capitalize()
		model.position = Vector3(site.x,float(height.call(site)),site.z)
		landmarks.add_child(model)
		anchors[id] = Vector2(site.x,site.z)
	if anchors.has("abbey"):
		for i in ABBEY_ADDITIONS.size():
			var center: Vector2 = ABBEY_ADDITIONS[i].get_center()
			var p := Vector3(center.x, 0, center.y)
			var scene := ABBEY_WING if i < 2 else ABBEY_CELLS
			var addition := scene.instantiate() as Node3D
			addition.name = ["AbbeyWestWing", "AbbeyEastWing", "AbbeyCells"][i]
			addition.position = Vector3(p.x, height.call(p), p.z)
			if i == 1: addition.rotation.y = PI
			landmarks.add_child(addition)
	_anchors = anchors


static func blocked(p: Vector3) -> bool:
	var point := Vector2(p.x,p.z)
	return covers_abbey_addition(point) or _blocks_landmark(point)


static func obscures(p: Vector3, height: Callable) -> bool:
	var point := Vector2(p.x,p.z)
	if _anchors.has("abbey"):
		for i in ABBEY_ADDITIONS.size():
			var solid: Rect2 = ABBEY_ADDITIONS[i]
			if not solid.grow(.12).has_point(point): continue
			var center := solid.get_center()
			if p.y <= height.call(Vector3(center.x,0,center.y)) + ABBEY_ADDITION_HEIGHTS[i]:
				return true
	return _blocks_landmark(point)


static func _blocks_landmark(point: Vector2) -> bool:
	for id in _anchors:
		var offset: Vector2 = point - _anchors[id]
		if absf(offset.x) > 5.0 or offset.y > -1.4 or offset.y < -9.4: continue
		for solid: Rect2 in SOLIDS[id]:
			var nearest := offset.clamp(solid.position,solid.end)
			if offset.distance_squared_to(nearest) <= BODY_RADIUS * BODY_RADIUS: return true
		if id == 'crest':
			for i in 17:
				var angle := PI * (.95 + i * 1.10 / 16.0)
				var wall := Vector2(2.55*cos(angle),-5.23+1.45*sin(angle))
				if offset.distance_squared_to(wall) <= (.52 + BODY_RADIUS) ** 2: return true
	return false


static func covers_abbey_addition(point: Vector2) -> bool:
	if not _anchors.has("abbey"): return false
	for solid: Rect2 in ABBEY_ADDITIONS:
		var nearest := point.clamp(solid.position, solid.end)
		if point.distance_squared_to(nearest) <= BODY_RADIUS * BODY_RADIUS: return true
	return false
