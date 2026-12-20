extends SceneTree
## Copie privată asamblată: --script res://tests/muma_duel.gd -- director-imagini
const Duel = preload("res://duel.gd")
const Fighter = preload("res://fighter.gd")
var folder: String
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	folder = OS.get_cmdline_user_args()[0]
	root.size = Vector2i(1280,720)
	var duel := Duel.new()
	duel.campaign = {"boss": 2, "style": 0}
	root.add_child(duel)
	duel.set_process(false)
	duel.set_physics_process(false)
	var foe := duel.foe
	var face := foe.head.get_node("CastHouseOverlay") as Node3D
	var coat := foe.chest.get_node("CastHouseOverlay") as Node3D
	face.hide()
	coat.hide()
	await _capture("arena-inainte")
	face.show()
	coat.show()
	await _capture("arena-dupa")

	for layer in duel.get_children():
		if layer is CanvasLayer: layer.hide()
	var close := Camera3D.new()
	close.fov = 36.0
	duel.add_child(close)
	close.current = true
	var to_face := (foe.head.global_transform.basis * Vector3(sin(.78),0,cos(.78))).normalized()
	var to_side := to_face.rotated(Vector3.UP, -1.32)
	var target := foe.head.global_position + Vector3.DOWN * .16
	for angles in [["fata",to_face],["profil",to_side],["trei-sferturi",Vector3.BACK]]:
		close.position = target + angles[1]*1.81 + Vector3.UP*.17
		close.look_at(target)
		face.hide()
		coat.hide()
		await _capture(angles[0]+"-inainte")
		face.show()
		coat.show()
		await _capture(angles[0]+"-dupa")

	foe.begin("guard")
	foe.guard_lift = 1.0
	foe.pose(0.0)
	duel.camera.current = true
	await _capture("garda")
	foe.guard_lift = 0.0
	foe.strike(Fighter.HIGH)
	foe.clock = foe.timing().x*.88
	foe.pose(0.0)
	await _capture("taietura")
	duel.free()
	print("muma_duel: %d erori de captură" % failures)
	quit(1 if failures else 0)

func _capture(name: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_jpg(folder.path_join(name+".jpg"), .88) != OK:
		failures += 1
		push_error("Nu s-a scris captura " + name)
