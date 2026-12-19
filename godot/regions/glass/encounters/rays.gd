extends RefCounted
## Each marked axis, moving sheet, and swept segment share a source and width.

const Form = preload('res://form.gd')
const Duel = preload('res://duel.gd')
const Places = preload('res://regions/glass/encounters/stage.gd')
const WINDUP := 1.27
const SPEED := 11.5
const HALF_WIDTH := .71
const HEIGHT := .94
const WINDOW := 5.3

var root: Node3D
var paint: MeshInstance3D
var front: MeshInstance3D
var reflected: MeshInstance3D
var flash: Tween
var sources: Array[Vector3] = []
var order: Array[int] = []
var index := 0
var serial := 0
var active := false
var clock := 0.
var open_for := 0.
var exposed := -1
var source := Vector3.ZERO
var axis := Vector3.BACK
var length := 0.
var traveled := 0.
var spent := false

func build(owner: Node3D, stations: Array[Node3D]) -> void:
	root = owner
	for station in stations: sources.append(station.position)
	paint = Form.box(root, Vector3.ZERO, Vector3(HALF_WIDTH*2., .016, 1.), 'db9d6d', true)
	front = Form.box(root, Vector3.ZERO, Vector3(HALF_WIDTH*2., .16, .15), 'e1ffff', true)
	for y in [-.27, -.61]:
		Form.box(front, Vector3(0, y, 0), Vector3(HALF_WIDTH*2., .062, .12), '8eddeb', true)
	reflected = Form.box(root, Vector3.ZERO, Vector3(.11,.15,1.), 'adf9ee', true)
	reflected.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	paint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	front.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	reset()

func reset() -> void:
	serial = 0
	active = false
	close()
	paint.hide()
	front.hide()
	if flash: flash.kill()
	reflected.hide()

func close() -> void:
	open_for = 0.
	exposed = -1

func start(phase: int, target: Vector3) -> void:
	close()
	active = true
	order.clear()
	for i in phase: order.append((serial+i)%sources.size())
	serial += 1
	index = 0
	aim(target)

func aim(target: Vector3) -> void:
	source = sources[order[index]]
	axis = (target-source).normalized()
	if target.distance_squared_to(source) < .20:
		axis = (-source).normalized()
	var exit_x := INF
	var exit_z := INF
	if absf(axis.x) > .001:
		exit_x = (signf(axis.x)*Places.HALF.x-source.x)/axis.x
	if absf(axis.z) > .001:
		exit_z = (signf(axis.z)*Places.HALF.y-source.z)/axis.z
	length = minf(exit_x, exit_z)+.45
	clock = 0.
	traveled = 0.
	spent = false
	var yaw := atan2(axis.x, axis.z)
	paint.rotation.y = yaw
	paint.position = source+axis*(length*.5)+Vector3.UP*.021
	paint.scale.z = length
	paint.show()
	front.rotation.y = yaw
	front.hide()

func redirect(station: int, target: Vector3) -> void:
	if flash: flash.kill()
	var from := sources[station]+Vector3.UP*.90
	var to := target+Vector3.UP*.90
	reflected.position = (from+to)*.5
	if from.is_equal_approx(to): return
	reflected.look_at(to)
	reflected.scale = Vector3(1., 1., from.distance_to(to))
	reflected.show()
	flash = root.create_tween()
	flash.tween_property(reflected, 'scale:x', .08, .27)
	flash.tween_callback(reflected.hide)

func tick(dt: float, hero: Node3D) -> Dictionary:
	open_for = maxf(0., open_for-dt)
	if not active: return {}
	clock += dt
	if clock < WINDUP: return {}
	paint.hide()
	var old := source+axis*traveled
	traveled = minf(length, (clock-WINDUP)*SPEED)
	var at := source+axis*traveled
	front.position = at+Vector3.UP*HEIGHT
	front.show()
	var hit := {}
	if not spent:
		var along := (hero.position-old).dot(axis)
		var across := axis.cross(Vector3.UP)*HALF_WIDTH
		if along >= -.50 and along <= old.distance_to(at)+.50 and absf(across.normalized().dot(hero.position-old)) <= HALF_WIDTH+.50:
			for y in [HEIGHT, HEIGHT-.27, HEIGHT-.61]:
				var level: Vector3 = Vector3.UP*y
				hit = Duel._sweep([old-across+level, old+across+level], [at-across+level, at+across+level], hero.rig, .065)
				if not hit.is_empty():
					spent = true
					break
	if traveled >= length:
		index += 1
		if index < order.size():
			aim(hero.position)
		else:
			active = false
			front.hide()
			open_for = WINDOW
			exposed = order.back()
	return hit
