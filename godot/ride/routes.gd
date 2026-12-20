extends RefCounted

const L = preload('res://ride/layout.gd')
const ESCAPE_STEP := 1.0
const ESCAPE_LIMIT := 256
const ESCAPE_DIRS := [
	Vector2i(1,0), Vector2i(-1,0), Vector2i(0,1), Vector2i(0,-1),
	Vector2i(1,1), Vector2i(1,-1), Vector2i(-1,1), Vector2i(-1,-1),
]

static func path(start: Vector2, target: Vector2, allowed: Callable, detour: Array[Vector2] = []) -> Array[Vector3]:
	if not allowed.call(target): return []
	if _clear(start,target,allowed): return [L.point(target)]
	var result := _path(start,target,allowed,detour,39.0,false)
	# Open meadow can lie farther than 39 m from every trail node, or behind the pen from the near ones.
	# Only then try every node in clear sight, and if still occluded (woods/margins), a bounded local escape.
	if result.is_empty(): result = _path(start,target,allowed,detour,INF,true)
	return result

static func _path(start: Vector2, target: Vector2, allowed: Callable, detour: Array[Vector2], reach: float, escape: bool) -> Array[Vector3]:
	var graph := AStar2D.new()
	for i in L.RING.size():
		graph.add_point(i,L.RING[i])
	for i in L.RING.size():
		_link(graph,i,(i+1)%L.RING.size(),allowed)
	var anchors := {}
	for i in L.RING.size(): anchors[L.RING[i]] = i
	for branch in L.SPURS:
		var last := -1
		for q: Vector2 in branch:
			if not anchors.has(q):
				var added := graph.get_available_point_id()
				graph.add_point(added,q)
				anchors[q] = added
			var i: int = anchors[q]
			if last != -1: _link(graph,last,i,allowed)
			last = i
	for q in detour:
		if not allowed.call(q): continue
		var connections := graph.get_point_ids()
		var i := graph.get_available_point_id()
		graph.add_point(i,q)
		for j in connections:
			if q.distance_to(graph.get_point_position(j)) <= 25.0: _link(graph,i,j,allowed)
	var nodes := graph.get_point_ids()
	var a := graph.get_available_point_id()
	graph.add_point(a,start)
	var b := graph.get_available_point_id()
	graph.add_point(b,target)
	for i in nodes:
		var q := graph.get_point_position(i)
		if start.distance_to(q) <= reach: _link(graph,a,i,allowed)
		if target.distance_to(q) <= reach: _link(graph,b,i,allowed)
	var result: Array[Vector3] = []
	for q in graph.get_point_path(a,b):
		result.append(L.point(q))
	if not result.is_empty():
		result.pop_front()
		return result
	if not escape: return []
	return _escape(graph,b,start,allowed)

static func _escape(graph: AStar2D, target_id: int, start: Vector2, allowed: Callable) -> Array[Vector3]:
	# Bounded local grid A* from an occluded start until any node in the target's connected component
	# is in clear sight. Every grid edge and smoothed segment is verified by _clear(allowed).
	var seen_id := {target_id: true}
	var goal_ids: Array[int] = [target_id]
	var head := 0
	while head < goal_ids.size():
		var cur := goal_ids[head]
		head += 1
		for nxt in graph.get_point_connections(cur):
			if not seen_id.has(nxt):
				seen_id[nxt] = true
				goal_ids.append(nxt)
	var goal_pos: Array[Vector2] = []
	for id in goal_ids: goal_pos.append(graph.get_point_position(id))
	var g_score := {Vector2i.ZERO: 0.0}
	var parent := {}
	var closed := {}
	var open: Array = [[_nearest(start,goal_pos)*1.25, Vector2i.ZERO]]
	var expanded := 0
	while not open.is_empty() and expanded < ESCAPE_LIMIT:
		var best := 0
		for k in range(1,open.size()):
			if open[k][0] < open[best][0]: best = k
		var cell: Vector2i = open[best][1]
		open[best] = open[open.size()-1]
		open.pop_back()
		if closed.has(cell): continue
		closed[cell] = true
		expanded += 1
		var p := start + Vector2(cell) * ESCAPE_STEP
		if cell != Vector2i.ZERO:
			var join := _visible_goal(p,goal_ids,goal_pos,allowed)
			if join != -1:
				var prefix: Array[Vector2] = []
				var back := cell
				while back != Vector2i.ZERO:
					prefix.append(start + Vector2(back) * ESCAPE_STEP)
					back = parent[back]
				prefix.append(start)
				prefix.reverse()
				var trail: PackedVector2Array = graph.get_point_path(join,target_id)
				prefix.append(trail[0])
				var out := _smooth(prefix,allowed)
				for k in range(1,trail.size()): out.append(L.point(trail[k]))
				return out
		for d: Vector2i in ESCAPE_DIRS:
			var nc := cell + d
			if closed.has(nc): continue
			var np := start + Vector2(nc) * ESCAPE_STEP
			var ng: float = g_score[cell] + p.distance_to(np)
			if g_score.has(nc) and ng >= g_score[nc]: continue
			if not allowed.call(np) or not _clear(p,np,allowed): continue
			g_score[nc] = ng
			parent[nc] = cell
			open.append([ng + _nearest(np,goal_pos)*1.25, nc])
	return []

static func _nearest(q: Vector2, goals: Array[Vector2]) -> float:
	var best := INF
	for g in goals: best = minf(best,q.distance_to(g))
	return best

static func _visible_goal(p: Vector2, goal_ids: Array[int], goal_pos: Array[Vector2], allowed: Callable) -> int:
	# Probe the closest connected nodes (up to 4) first so woods escapes exit on the nearest trail.
	var order: Array = []
	for i in goal_ids.size(): order.append([p.distance_squared_to(goal_pos[i]), i])
	order.sort_custom(func(x, y): return x[0] < y[0])
	var limit := mini(4, order.size())
	for k in limit:
		var idx: int = order[k][1]
		if _clear(p,goal_pos[idx],allowed): return goal_ids[idx]
	return -1

static func _smooth(raw: Array[Vector2], allowed: Callable) -> Array[Vector3]:
	var result: Array[Vector3] = []
	var i := 0
	while i < raw.size() - 1:
		var j := raw.size() - 1
		while j > i + 1 and not _clear(raw[i],raw[j],allowed): j -= 1
		result.append(L.point(raw[j]))
		i = j
	return result

static func _link(graph: AStar2D, a: int, b: int, allowed: Callable) -> void:
	if _clear(graph.get_point_position(a),graph.get_point_position(b),allowed):
		graph.connect_points(a,b)

static func _clear(a: Vector2, b: Vector2, allowed: Callable) -> bool:
	var sections := maxi(1,ceili(a.distance_to(b)/.29))
	# The start can lie at a narrower dismount position than the travel envelope.
	for i in range(1,sections+1):
		if not allowed.call(a.lerp(b,float(i)/sections)): return false
	return true
