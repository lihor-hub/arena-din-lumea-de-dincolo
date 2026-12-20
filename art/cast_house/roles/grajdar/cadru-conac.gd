extends SceneTree

const Game = preload("res://campaign.gd")
const Personal = Game.PersonalEncounters
const Journey = Game.Journey

class CaptureGame extends Game:
	func _sync_mouse(_click := false, _release := false) -> void:
		pass

func _initialize() -> void:
	call_deferred("run")

func frame_to(path: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var error := root.get_texture().get_image().save_jpg(path,.90)
	if error != OK: push_error("Cadru nesalvat: " + path)

func run() -> void:
	var folder := OS.get_cmdline_user_args()[0]
	var game := CaptureGame.new()
	game.slot = "user://captura-grajdar.json"
	root.add_child(game)
	game.muted = true
	game._apply_mute()
	game._begin()
	var valley := game.valley
	game.story.data.eve = Journey.Midsummer.STEPS.size()
	game.story.data.q = 6
	game.story.data.arc = 1
	game._walk()
	valley.set_physics_process(false)
	var actor = valley.villagers.villager
	valley.hero.position = valley.ground.surface(actor.position + Vector3(1.23,0,1.29))
	valley.yaw = -.12
	valley.pitch = .17
	valley.zoom = 3.8
	valley._update_camera(1)
	var page := Personal.scene("grajdar", "", actor, "villager")
	await frame_to(folder + "/la-conac.jpg")
	game._personal_scene(page)
	actor.speak(true)
	actor._process(.20)
	actor._process(.13)
	await frame_to(folder + "/dialog-la-conac.jpg")
	game._close_personal()
	game.story.data.q = 7
	game.story.data.arc = 0
	game._walk()
	var trace := valley.ground.get_node("CastHouseTraces/grajdar") as Node3D
	valley.hero.hide()
	game.ui.hide()
	var focus := trace.global_position + Vector3(.265,.04,.135)
	var insert := Camera3D.new()
	valley.add_child(insert)
	insert.global_position = focus + Vector3(.39,.55,.72)
	insert.look_at(focus)
	insert.current = true
	await frame_to(folder + "/urma-la-conac.jpg")
	DirAccess.remove_absolute(game.slot)
	game.free()
	quit()
