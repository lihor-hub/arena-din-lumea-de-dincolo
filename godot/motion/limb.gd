extends RefCounted

static func joint(a: Vector3, b: Vector3, pole: Vector3, upper: float, lower: float) -> Vector3:
	var axis := b-a
	var distance := axis.length()
	var direction := axis/distance if distance > .0001 else Vector3.DOWN
	var length := clampf(distance,absf(upper-lower)+.001,upper+lower-.001)
	var along := (upper*upper-lower*lower+length*length)/(2.0*length)
	var bend := sqrt(maxf(0.0,upper*upper-along*along))
	var outward := pole-direction*direction.dot(pole)
	if outward.length_squared() < .000001:
		var guide := Vector3.RIGHT if absf(direction.x) < .8 else Vector3.UP
		outward = guide-direction*guide.dot(direction)
	return a+direction*along+outward.normalized()*bend

static func segment(end: Vector3, start: Vector3) -> Transform3D:
	var axis := start-end
	var frame := Basis(Quaternion(Vector3.UP,axis.normalized()))
	frame.y *= axis.length()
	return Transform3D(frame,(start+end)*.5)
