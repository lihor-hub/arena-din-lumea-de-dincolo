extends 'res://journey.gd'

const L = preload('res://ride/layout.gd')
var mount_state: Callable

static func valley_anchor(q: Vector2) -> Vector3:
	return Vector3(0,0,12.75) if q.x < 13 else Vector3(26,0,12.75)

func country_position() -> Variant:
	var row: Variant = data.get('calare_position')
	if not row is Array or row.size()!=2: return null
	for value in row:
		if not (value is float or value is int) or not is_finite(value): return null
	var q := Vector2(row[0],row[1])
	var anchor := valley_anchor(q)
	if not L.LAND.has_point(q) or not is_equal_approx(float(data.x),anchor.x) or not is_equal_approx(float(data.z),anchor.z): return null
	return row

func save(p: Vector3, slot := SLOT) -> bool:
	var previous := data.duplicate()
	if data.bells.region == 'valley':
		if L.LAND.has_point(L.flat(p)):
			data.calare_position = [p.x,p.z]
			# The original campaign can still open this slot at a known valley entrance.
			p = valley_anchor(L.flat(p))
		else:
			data.erase('calare_position')
	if mount_state.is_valid():
		var stored: Array = mount_state.call()
		if stored.is_empty(): data.erase('calare_horse')
		else: data.calare_horse = stored
	if super.save(p,slot): return true
	data.assign(previous)
	return false
