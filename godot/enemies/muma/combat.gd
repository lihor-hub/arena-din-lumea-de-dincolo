extends Node3D

const Fighter = preload('res://fighter.gd')
const Form = preload('res://form.gd')
const Contact = preload('res://physics/steel_contact.gd')

const ROOT := 12
const RAKE := 13
const ROOT_TIME := Vector3(.80,.22,.85)
const RAKE_TIME := Vector3(.46,.20,.72)
const ROOT_HALF_WIDTH := .23
const ROOT_RADIUS := .095
const ROOT_LOW := .06
const ROOT_RISE := .20
const RAKE_LENGTH := .35
const RAKE_RADIUS := .085

var foe: Fighter
var hero: Fighter
var action := 0
var clock := 0.0
var pause := .38
var spent := false
var root_at := Vector3.ZERO
var hit_window := Vector2(-1,-1)
var crack: Node3D
var roots: Node3D
var root_crown: Node3D
var root_stems: Node3D
var fingers: Node3D
var last_rake: Array[Vector3] = []
var rake: Array[Vector3] = []

func setup(owner_rig: Fighter, target: Fighter) -> void:
	foe = owner_rig
	hero = target
	foe.sword.hide()
	foe.attacks_enabled = false
	foe.pose_override = pose_targets
	crack = Node3D.new()
	add_child(crack)
	for i in 5:
		var x := -.26+i*.13
		var kink := Vector3(x+.03,0,.13 if i % 2 == 0 else .19)
		Form.taper(crack,Vector3(x-.035,0,-.13),kink,.015,.022,'e6b365',true)
		Form.taper(crack,kink,Vector3(x-.07,0,.29),.022,.008,'e6b365',true)
	roots = Node3D.new()
	add_child(roots)
	root_crown = Node3D.new()
	root_stems = Node3D.new()
	roots.add_child(root_crown)
	roots.add_child(root_stems)
	Form.taper(root_crown,Vector3(-ROOT_HALF_WIDTH,0,0),Vector3(ROOT_HALF_WIDTH,0,0),ROOT_RADIUS,ROOT_RADIUS,'ca8b51')
	for i in 3:
		var x := (i-1)*.16
		Form.taper(root_crown,Vector3(x,0,0),Vector3(x-.08,.085,.12),.068,.011,'b98552')
		Form.taper(root_crown,Vector3(x,.02,0),Vector3(x+.09,-.07,-.12),.059,.02,'594026')
		var bend := Vector3(x+.055,.52,.085)
		Form.taper(root_stems,Vector3(x-.055,0,.17),bend,.075,.065,'594026')
		Form.taper(root_stems,bend,Vector3(x,1,0),.065,.044,'8f5933')
	fingers = Node3D.new()
	add_child(fingers)
	for i in 3:
		var z := (i-1)*.055
		Form.taper(fingers,Vector3(0,0,z),Vector3(0,RAKE_LENGTH-absf(z)*.5,z*.6),.046,.016,'ad8150')
	reset()

func reset() -> void:
	cancel()
	root_at = Vector3.ZERO
	pause = .38

func cancel() -> void:
	action = 0
	clock = 0.0
	spent = false
	hit_window = Vector2(-1,-1)
	crack.hide()
	roots.hide()
	fingers.hide()

# The bridge is a single lane. Leave room to evade toward Muma at its left edge.
func opponent(dt: float) -> Vector3i:
	if action != 0 or foe.state != 'ready': return Vector3i.ZERO
	pause = maxf(0,pause-dt)
	if pause > 0.0: return Vector3i.ZERO
	var gap := foe.position.x-hero.position.x
	if hero.position.x < -Fighter.ARENA_EDGE+.79 and gap < 2.12 and foe.position.x < Fighter.ARENA_EDGE-.05:
		return Vector3i(1,0,0)
	if gap < 1.53: return Vector3i(0,RAKE,0)
	if gap <= 3.18: return Vector3i(0,ROOT,0)
	return Vector3i(-1,0,0)

func advance(dt: float, command: int) -> void:
	hit_window = Vector2(-1,-1)
	if action != 0:
		var t := timing()
		if clock >= t.x+t.y+t.z or foe.state != 'ready':
			cancel()
			return
		var before := clock
		clock += dt
		if not spent and before < t.x+t.y and clock >= t.x:
			hit_window = Vector2(clampf((t.x-before)/dt,0,1),clampf((t.x+t.y-before)/dt,0,1))
		return
	if command not in [ROOT,RAKE] or foe.state != 'ready': return
	var gap := foe.position.x-hero.position.x
	if (command == ROOT and gap > 3.3) or (command == RAKE and gap > 1.65): return
	action = command
	root_at = Vector3(clampf(hero.global_position.x,-Fighter.ARENA_EDGE+.12,Fighter.ARENA_EDGE-.12),.025,hero.global_position.z)
	pause = .38

func timing() -> Vector3:
	return ROOT_TIME if action == ROOT else RAKE_TIME

func status() -> String:
	var t := timing()
	if clock >= t.x+t.y: return 'Își desprinde mâna' if action == ROOT else 'Își adună brațul'
	return 'Rădăcină vie · Ferește-te!' if action == ROOT else 'Gheare de scoarță · Fă loc!'

# Blend local pose targets before the shared arm and leg IK runs.
func pose_targets(hand: Vector3, lean: float, dip: float, shift: float) -> Array:
	var rest := Vector3(.27,1.05,.20)
	if foe.state != 'ready':
		return [rest.lerp(hand,1.0 if foe.state != 'won' else .2),lean,dip,shift]
	if action == 0: return [rest,lean+.11,dip+.045,shift]
	var t := timing()
	var wind := smoothstep(0.0,t.x,clock)
	var drive := smoothstep(t.x,t.x+t.y*.64,clock)
	var recover := smoothstep(t.x+t.y+.12,t.x+t.y+t.z,clock)
	if action == ROOT:
		var plant := smoothstep(t.x-.17,t.x+.035,clock)
		var palm := rest.lerp(Vector3(.24,1.59,.23),wind).lerp(Vector3(.62,.44,.10),plant)
		return [palm.lerp(rest,recover),lean+.58*plant*(1.0-recover),dip+.33*plant*(1.0-recover),shift+.08*plant*(1.0-recover)]
	var palm := rest.lerp(Vector3(.14,1.53,.39),wind).lerp(Vector3(1.05,1.04,.02),drive)
	return [palm.lerp(rest,recover),lean+(.57*drive-.16*wind)*(1.0-recover),dip,shift+.17*drive*(1.0-recover)]

func _root_height(at: float) -> float:
	var rise := smoothstep(ROOT_TIME.x,ROOT_TIME.x+ROOT_TIME.y*.65,at)
	var sink := smoothstep(ROOT_TIME.x+ROOT_TIME.y+.15,ROOT_TIME.x+ROOT_TIME.y+ROOT_TIME.z,at)
	var surface := smoothstep(ROOT_TIME.x-.10,ROOT_TIME.x,at)
	return ROOT_LOW+(ROOT_RISE*surface+.17*rise)*(1.0-sink)

# Sample the same endpoints used by the visible bark and talons after both poses.
func contact(dt: float) -> Dictionary:
	crack.visible = action == ROOT
	roots.visible = action == ROOT and clock >= ROOT_TIME.x-.10
	fingers.visible = action == RAKE
	if action == 0: return {}
	var start: Array[Vector3]
	var end: Array[Vector3]
	var radius: float
	if action == ROOT:
		crack.global_position = root_at
		roots.global_position = root_at
		root_crown.position.y = _root_height(clock)
		root_stems.scale.y = root_crown.position.y
		var before := clock-dt
		var span := Vector3.RIGHT*ROOT_HALF_WIDTH
		var first := root_at+Vector3.UP*_root_height(before+dt*hit_window.x)
		var last := root_at+Vector3.UP*_root_height(before+dt*hit_window.y)
		start = [first-span,first+span]
		end = [last-span,last+span]
		radius = ROOT_RADIUS
	else:
		var palm := foe.arms[2].global_position
		var elbow := foe.arms[1].to_global(Vector3.UP*.5)
		var forward := (palm-elbow).normalized()
		fingers.global_position = palm
		fingers.quaternion = Quaternion(Vector3.UP,forward)
		last_rake = rake
		rake = [palm,palm+forward*RAKE_LENGTH]
		if last_rake.is_empty() or clock == 0.0: last_rake = rake
		start = _rake_at(hit_window.x)
		end = _rake_at(hit_window.y)
		radius = RAKE_RADIUS
	if hit_window.x < 0: return {}
	var hit := Contact.flight(start,end,hero,radius,.034,hit_window,action == RAKE)
	if hit:
		spent = true
		hit.damage = 25 if action == ROOT else 19
	return hit

func _rake_at(fraction: float) -> Array[Vector3]:
	return [last_rake[0].lerp(rake[0],fraction),last_rake[1].lerp(rake[1],fraction)]
