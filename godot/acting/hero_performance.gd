extends Node3D

# Voice.gd can address this adapter just like an NPC on an explicitly authored hero line.
const Face = preload('res://expression.gd')
var performer: Node3D
var head: Node3D
var face: Face.FaceMotion
var saved_head: Vector3
var saved_gaze := Vector2.ZERO
var saved_speech := Vector3.ZERO
var speech_open := -1.0
var speaking := false
var nod := 1.0

func bind(hero: Node3D) -> void:
	performer = hero
	head = hero.body.head
	face = Face.attach(hero.body)
	saved_head = head.rotation
	if face:
		saved_gaze = Vector2(float(face.gaze_override),face.gaze_target)
		saved_speech = face.speech_target

func speak(on: bool) -> void:
	speaking = on
	speech_open = 0.0 if on else -1.0
	if face: face.set_speech(0.0,0.0,0.0)

func look_toward(target: Vector3, acknowledge: bool, dt: float) -> void:
	if not is_instance_valid(head): return
	nod = move_toward(nod,1.0,dt) if not acknowledge else 0.0
	var local := head.get_parent_node_3d().to_local(target)-head.position
	var yaw := clampf(atan2(-local.z,local.x),-.60,.60)
	var tilt := clampf(atan2(local.y,Vector2(local.x,local.z).length()),-.28,.24)
	var beat := sin(PI*smoothstep(.04,.48,nod))*.115
	head.rotation = head.rotation.lerp(Vector3(saved_head.x,yaw,tilt-beat),1.0-exp(-dt*9.0))
	if not face: return
	var residual := head.to_local(target)
	face.set_gaze(clampf(atan2(residual.z,residual.x)*2.6,-1.0,1.0))
	if speaking:
		var level := clampf(speech_open,0,1)
		face.set_speech(level,.48*smoothstep(.08,.58,level),1.0-smoothstep(0,.14,level))

func restore() -> void:
	if is_instance_valid(head): head.rotation = saved_head
	if is_instance_valid(face):
		if saved_gaze.x > 0.0: face.set_gaze(saved_gaze.y)
		else: face.release_gaze()
		face.set_speech(saved_speech.x,saved_speech.y,saved_speech.z)
