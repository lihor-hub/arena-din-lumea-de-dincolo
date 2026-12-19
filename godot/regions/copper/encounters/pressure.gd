extends RefCounted
## Each marked channel and each moving front share the same width and endpoints.

const Form = preload('res://form.gd')
const Duel = preload('res://duel.gd')
const HALF := preload('res://regions/copper/encounters/stage.gd').HALF
const WIDTH := 2.0
const HEIGHT := .92
const START := -HALF.y-.28
const END := HALF.y+.28
const SPEED := 7.4
const WINDUP := 1.55
const STAGGER := 1.24
var markings: Array[MeshInstance3D] = []
var fronts: Array[MeshInstance3D] = []
var delays := [-1., -1., -1.]
var charged: Array[bool] = [false, false, false]
var vent := 0.
var active := false
var took_hit := false
var age := 0.
var strength := 1

func build(root: Node3D) -> void:
	for i in 3:
		var x := (i-1)*WIDTH*2.
		markings.append(Form.box(root, Vector3(x,.027,0), Vector3(WIDTH*2.,.018,HALF.y*2.), '96523c', true))
		fronts.append(Form.box(root, Vector3(x,HEIGHT,START), Vector3(WIDTH*2.,.18,.18), 'b8fbf2', true))
		for y in [.12,.51]:
			Form.box(fronts[i], Vector3(0,y-HEIGHT,0), Vector3(WIDTH*2.,.055,.16), '70bcb9', true)
		markings[i].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fronts[i].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	reset()

func start(at: float, phase: int, turn: int) -> void:
	reset()
	strength = phase
	var lane := clampi(floori((at+HALF.x)/(WIDTH*2.)),0,2)
	delays[lane] = WINDUP
	if phase >= 2:
		# Never put both initial bursts between an outside player and the safe lane.
		var paired := (0 if turn%2 == 0 else 2) if lane == 1 else 2-lane
		delays[paired] = WINDUP
		if phase == 3: delays[3-lane-paired] = WINDUP+STAGGER
	active = true
	for i in 3: markings[i].visible = delays[i] == WINDUP

func tick(dt: float, hero: Node3D) -> Dictionary:
	vent = maxf(0.,vent-dt)
	if not active: return {}
	age += dt
	var hit := {}
	var pending := false
	for i in 3:
		if delays[i] < 0: continue
		var clock: float = age-delays[i]
		var z := minf(END, START+maxf(clock,0.)*SPEED)
		var front := fronts[i]
		if clock < 0.:
			markings[i].visible = clock >= -WINDUP
			pending = true
			continue
		if z >= END and not front.visible and charged[i]: continue
		var old := front.position
		front.position.z = z
		markings[i].hide()
		front.visible = z < END
		charged[i] = true
		pending = pending or front.visible
		if took_hit or absf(hero.position.x-front.position.x) > WIDTH+.46: continue
		if hero.position.z < old.z-.48 or hero.position.z > z+.48: continue
		var across := Vector3.RIGHT*WIDTH
		hit = Duel._sweep([old-across,old+across],[front.position-across,front.position+across],hero.rig,.085)
		if hit: took_hit = true
	if not pending:
		active = false
		vent = 2.55
	return hit

func reset() -> void:
	active = false
	took_hit = false
	age = 0.
	vent = 0.
	for i in fronts.size():
		delays[i] = -1.
		charged[i] = false
		fronts[i].position.z = START
		fronts[i].hide()
		markings[i].hide()
