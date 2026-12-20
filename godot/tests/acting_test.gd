extends SceneTree

const Game = preload('res://campaign.gd')
const Journey = preload('res://journey.gd')
const Personal = preload('res://atelier/portraits/encounters.gd')
const Folk = preload('res://folk.gd')
const Chapter = preload('res://mountain_tale.gd')

var game := Game.new()
var world := game.valley
var failures := 0
var checks := 0
var capture_dir := ""
var capture_audio := AudioEffectCapture.new()

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, label: String) -> void:
	checks += 1
	if condition: return
	failures += 1
	push_error(label)

func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout

func _capture(label: String) -> void:
	if capture_dir.is_empty(): return
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	_check(frame.get_size()==Vector2i(1280,720) and frame.save_png(capture_dir.path_join(label+".png"))==OK,
		"Rendered "+label)

func _place(person: Folk, offset: Vector3) -> void:
	world.hero.global_position = person.global_position+offset
	if world.region: world.hero.position.y = world.region.height(world.hero.position)
	elif not world.room: world.hero.position = world.ground.surface(world.hero.position)
	world.hero.rotation.y = atan2(offset.z,-offset.x)
	world.hero.walk(Vector3.ZERO,0.0)
	world._update_camera(1.0)

func _framing(person: Folk, label: String) -> void:
	_check(world.conversation.actor==person and not world.conversation._shot.is_empty(),label+" has the intended close-up")
	var pixel := world.lens.unproject_position(person.eye_position())/root.get_visible_rect().size
	print(label," y=",person.global_position.y," lens=",world.lens.global_position," eyes=",pixel)
	_check(pixel.x>.30 and pixel.x<.74 and pixel.y>.10 and pixel.y<.39,label+" leaves eyes above the subtitle panel")
	var space: Node3D = world.room if world.room else world.region if world.region else world.ground
	_check(space.clear_view(space.to_local(world.lens.global_position)),label+" camera is in clear space")

func _voiced_motion(person: Folk, label: String) -> void:
	var peak := 0.0
	var actual_peak := 0.0
	var compared := 0
	var error := 0.0
	var start := Time.get_ticks_msec()
	capture_audio.clear_buffer()
	while Time.get_ticks_msec()-start < 2200:
		await process_frame
		peak = maxf(peak,person.face_skin.get_blend_shape_value(0))
		if person.speech_open>=0 and game.voice.get_playback_position()>.10:
			compared += 1
			error += absf(person.speech_open-person.face_skin.get_blend_shape_value(0))
		for sample in capture_audio.get_buffer(mini(capture_audio.get_frames_available(),4096)):
			actual_peak = maxf(actual_peak,sample.length())
		if actual_peak>.01 and peak>.30 and compared>12: break
	print(label," Ogg peak=",actual_peak," jaw=",peak," envelope mean error=",error/maxi(compared,1))
	_check(game.voice.playing and game.voice.get_playback_position()>.10 and actual_peak>.01,
		label+" advances and mixes the real Ogg stream")
	_check(peak>.25 and compared>12 and error/maxi(compared,1)<.27,label+" jaw follows playback envelope")

func _run() -> void:
	if not OS.get_cmdline_user_args().is_empty(): capture_dir = OS.get_cmdline_user_args()[0]
	game.slot = "user://acting-test-%d.json"%OS.get_process_id()
	root.add_child(game)
	game.story.data.eve = Journey.Midsummer.STEPS.size()
	game._begin()
	await process_frame
	await process_frame
	game._walk()
	game.muted = false
	game._apply_mute()
	AudioServer.add_bus()
	var bus := AudioServer.bus_count-1
	AudioServer.set_bus_name(bus,"ActingTestVoice")
	AudioServer.add_bus_effect(bus,capture_audio)
	game.voice.bus = "ActingTestVoice"

	var girl: Folk = world.villagers.child
	_place(girl,Vector3(0,0,1.44))
	var child_line: Dictionary = Journey.Midsummer.STEPS[0]
	_check(child_line.speaker=="Mărioara","Uses the existing Mărioara recording")
	game._dialogue(child_line,false)
	_framing(girl,"child")
	await _voiced_motion(girl,"child")
	await _capture("01-child")
	var hero := world.hero.global_transform
	var feet := [girl.soles[0].global_position,girl.soles[1].global_position]
	var lens := world.lens.global_transform
	var clock := girl.clock
	var jaw := girl.face_skin.get_blend_shape_value(0)
	var audio_position := game.voice.get_playback_position()
	paused = true
	await _wait(.14)
	_check(girl.clock==clock and girl.face_skin.get_blend_shape_value(0)==jaw,"Pause freezes face and acting clock")
	_check(world.lens.global_transform.is_equal_approx(lens) and world.hero.global_transform.is_equal_approx(hero),"Pause freezes both camera and player")
	_check(absf(game.voice.get_playback_position()-audio_position)<.10,"Pause freezes stream playhead")
	paused = false
	game._toggle_sound()
	_check(not game.voice.playing and not girl.speaking and girl.face_skin.get_blend_shape_value(0)==0.0,
		"Muting interrupts playback and closes the jaw immediately")
	await _wait(.12)
	_check(girl.soles[0].global_position.distance_to(feet[0])<.002
		and girl.soles[1].global_position.distance_to(feet[1])<.002,"Child plants both feet through the scene")
	game._toggle_sound()
	await _voiced_motion(girl,"replay")
	game._walk()
	_check(not game.voice.playing and game.voice.actor==null and not girl.listening and world.active,
		"Leaving mid-clip restores walking and releases the cast")
	_check(world.hero.global_transform.is_equal_approx(hero),"Dialogue never displaces the hero")

	var adult: Folk = world.villagers.toader
	_place(adult,Vector3(0,0,1.56))
	world.marker.hide()
	world.hero.body.hide()
	lens = world.lens.global_transform
	var yaw := adult.rotation.y
	world.conversation.begin_actor(world,adult)
	var hero_performance := world.conversation._hero
	var head_rest := hero_performance.saved_head
	var torso_yaw := adult.rotation.y
	await _wait(.76)
	_framing(adult,"adult")
	_check(not adult.speaking and not hero_performance.speaking and not game.voice.playing,
		"Listening creates no voice playback")
	_check(absf(adult.rotation.y-torso_yaw)<.001 and absf(adult.gaze.y)>.03,
		"Head and eyes follow an elevated eyeline without rotating the root during the take")
	_check(not world.hero.body.head.rotation.is_equal_approx(head_rest),"Hero turns his head while listening")
	game.ui.hide()
	await _capture("02-adult-listening")
	game.ui.show()
	world.conversation.finish(world)
	_check(not world.marker.visible and not world.hero.body.visible and world.active,"Restore hidden marker and body plus prior active state")
	_check(world.lens.global_transform.is_equal_approx(lens) and is_equal_approx(adult.rotation.y,yaw)
		and world.hero.body.head.rotation.is_equal_approx(head_rest),"Restore exact camera and prior facing")

	# The adapter deliberately uses a known test clip. Campaign content never calls begin_hero automatically.
	game._screen('dialogue')
	world.hero.body.show()
	world.conversation.begin_hero(world,adult)
	hero_performance = world.conversation._hero
	_check(world.conversation.actor==hero_performance and not game.voice.playing,"Hero shot alone starts no audio")
	game.voice.prepare(child_line.speaker,child_line.words,world.conversation.actor,false)
	var hero_peak := 0.0
	for frame in 100:
		await process_frame
		hero_peak = maxf(hero_peak,hero_performance.face.speech.x)
		if hero_peak>.14: break
	_check(game.voice.playing and hero_peak>.14 and not adult.speaking,"Explicit voice drives only the hero face")
	await _capture("06-hero-explicit-line")
	game.voice.silence()
	await _wait(.18)
	_check(hero_performance.face.speech.x==0.0,"Hero mouth closes on interruption")
	world.conversation.finish(world)
	game._walk()

	var highland: Folk = world.villagers.abbey
	_place(highland,Vector3(0,0,1.36))
	game._dialogue(Chapter.STEPS[5],false)
	_framing(highland,"upland")
	_check(highland.position.y>1.0,"Upland take samples elevated terrain")
	await _capture("03-upland")
	game._walk()

	world.enter('toader')
	game._room()
	var host: Folk = world.residents['Judele Toader']
	_place(host,Vector3(0,0,1.44))
	world.nearby = 'lada'
	game._inspect()
	_framing(host,"indoor")
	await _capture("04-interior")
	game._room()
	lens = world.lens.global_transform
	world.room.solids.append(AABB(Vector3(-10,0,-10),Vector3(20,5,20)))
	world.nearby = 'lada'
	game._inspect()
	_check(world.conversation.actor==host and world.conversation._shot.is_empty() and game.voice.actor==host,
		"A blocked close-up retains the speaker and voice")
	_check(world.lens.global_transform.is_equal_approx(lens),"Blocked shot preserves the old camera")
	world.room.solids.pop_back()
	game._room()
	world.leave(game.story)

	game.story.data.bells.merge({'active':true,'tracking':true,'region':'copper','floor':'foundry','anchor':'copper.entry'},true)
	world.load_floor(game.story,'copper.entry')
	world.goal = 'copper.entry'
	var speaker := 'Rada, păstrătoarea răbojurilor'
	var regional: Folk = world.region.people[speaker]
	_place(regional,Vector3(0,0,1.55))
	var page: Dictionary = Journey.Bells.REGIONS.copper.people.ambient_page('copper.toll',game.story.data)
	game._dialogue(page,false,'',Callable(),'copper.toll')
	_framing(regional,"copper")
	await _capture("05-copper")
	game._screen('dialogue')
	var orphan_check: Node3D = regional
	world.conversation.begin_actor(world,regional)
	world.unload_floor()
	_check(not is_instance_valid(orphan_check),"Regional cast removed during a take")
	world.conversation.finish(world)
	_check(world.conversation.actor==null and world.conversation._hero==null,"Cleanup tolerates retired cast")

	game.story.data.forest = Journey.ForestTale.STEPS.size()
	world.legend.restore(game.story)
	var mihai := world.legend.mihai
	_place(mihai,Vector3(0,0,1.5))
	var page_mihai := Personal.scene('mihai','',mihai)
	world.conversation.begin_actor(world,page_mihai.actor)
	_framing(mihai,"Mihai")
	var mihai_words: String = Personal.entry('mihai')[2]
	if game.voice.index.has(game.voice.clip_key('Mihai',mihai_words)):
		game.voice.prepare('Mihai',mihai_words,world.conversation.actor,false)
		await _voiced_motion(mihai,"Mihai")
	else:
		print("Mihai: installed voice bank predates this encounter")
	await _wait(.23)
	await _capture("07-Mihai")
	game.voice.clear()
	world.conversation.finish(world)
	var slot := game.slot
	game.queue_free()
	await _wait(.15)
	AudioServer.remove_bus(bus)
	DirAccess.remove_absolute(slot)
	print("Acting checks ",checks,", failures ",failures)
	quit(int(failures>0))
