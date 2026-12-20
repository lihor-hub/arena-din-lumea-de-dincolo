extends SceneTree
## Se copiază într-un proiect privat cu rolul Ana asamblat.
## Fără argumente: probe logice. După `--`: mod (`inițial`, `montat`, `gest`, `distanță`) și calea PNG.
const Folk = preload("res://folk.gd")
const Tailor = preload("res://tailor.gd")
const Layers = preload("res://atelier/cast_house/layers.gd")
const Personal = preload("res://atelier/portraits/encounters.gd")
const Journey = preload("res://journey.gd")
const Stories = preload("res://atelier/portraits/valley.gd")

var failures := 0

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		test()
		if failures == 0: print("Ana: montaj, gest, clipit, voce canonică, două alegeri și două salvări OK")
		quit(int(failures != 0))
	elif args.size() == 2:
		await render(args[0], args[1])
	else:
		quit(2)

func check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failures += 1

func actor(stage: Node3D, id: String, mounted := false) -> Node3D:
	var f := Folk.new()
	stage.add_child(f)
	f.build(id)
	Tailor.fit(f)
	if mounted: Layers.folk(f, "ana", "vale")
	f.set_process(false)
	f.clock = 1.33
	f.next_gesture = 100.
	return f

func test() -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	var ref := actor(stage,"shrine")
	var f := actor(stage,"shrine",true)
	var own: Array = f.get_meta(Layers.TAG,["","",[]])[2]
	var joints: Array = [f.head,f.torso,f.hips,f.arms[0],f.arms[1],f.elbows[0],f.elbows[1]]
	check(own.size()==joints.size() and own.map(func(n): return n.get_parent()).all(func(n): return n in joints),"Cele șapte puncte de montaj")
	Layers.folk(f,"ana","vale")
	check(f.get_meta(Layers.TAG)[2]==own,"Remontarea nu dublează piesele")
	var actor_key := Personal.outdoor_id("shrine","Păstorița Ana")
	check(actor_key=="ana" and Personal.speaker_id("Păstorița Ana")==actor_key,"Identitatea la troiță")
	var blink := false
	var jaw := false
	for puppet in [f,ref]:
		puppet.react(true)
		puppet.listen_to(Vector3(.7,1.52,2.4))
		puppet.speak(true)
		puppet.speech_open = .72
	for tick in 280:
		for puppet in [f,ref]: puppet._process(.016)
		blink = blink or f.eyelids.get_blend_shape_value(0)>.8
		jaw = jaw or f.opening.scale.y>.008
		check(f.prop.global_transform.is_equal_approx(ref.prop.global_transform),"Priza și toiagul canonic")
		check(f.eyes[0].scale.is_equal_approx(ref.eyes[0].scale),"Clipitul păstrat")
		check(f.pupils[0].position.is_equal_approx(ref.pupils[0].position),"Privirea păstrată")
		check(f.opening.scale.is_equal_approx(ref.opening.scale),"Mișcarea gurii păstrată")
	check(blink and jaw,"Motoarele feței au fost exercitate")
	check(f.face_skin.get_surface_override_material(0)==ref.face_skin.get_surface_override_material(0),"Materialul nuanțat e canonic")
	stage.queue_free()

	var row := Personal.entry("ana")
	check(row==Stories.STORIES.ana,"Titlul, întrebarea, opțiunile și răspunsurile rămân canonice")
	var voice: Array[String] = []
	Personal.collect_voice_lines(func(speaker, words):
		if speaker==row[0]: voice.append(words))
	check(voice==[row[2],row[3][1],row[4][1]],"Doar cele trei texte canonice sunt pe traseul vocii")
	for answer in 2:
		var save_name := "user://proba-ana-%d.json" % answer
		var j := Journey.new()
		check(j.save(Journey.START,save_name),"Scrie o salvare fără întâlniri")
		var resumed := Journey.new()
		check(resumed.resume(save_name) and Personal.answer(resumed.data,"ana")==-1,"Încarcă salvarea veche")
		var previous := resumed.data.duplicate(true)
		check(Personal.observation("ana",-1).is_empty(),"Nicio observație înaintea alegerii")
		check(Personal.record(resumed.data,"ana",answer),"Prima alegere se scrie")
		check(not Personal.record(resumed.data,"ana",1-answer),"A doua alegere nu suprascrie prima")
		resumed.data.erase(Personal.STATE)
		check(resumed.data==previous,"Nu se schimbă progresul, questul sau deciziile existente")
		Personal.record(resumed.data,"ana",answer)
		check(resumed.save(Journey.START,save_name) and j.resume(save_name),"Salvează și reîncarcă alegerea")
		var picked := Personal.answer(j.data,actor_key)
		check(picked==answer and Personal.follow_up(j.data,"ana",picked)==[row[3+answer][1]],"Replica canonică după reîncărcare")
		var text := Personal.observation("ana",picked)
		check(not text.is_empty() and text!=Personal.observation("ana",1-answer) and not text in voice,"Consecința mută a ramurii")
		DirAccess.remove_absolute(save_name)
	var stale := {Personal.STATE: "date opționale invalide"}
	check(Personal.answer(stale,"ana")==-1 and Personal.record(stale,"ana",1),"Date opționale invalide")

func render(mode: String, file: String) -> void:
	var far_view := mode=="distanță"
	var stage := Node3D.new()
	root.add_child(stage)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1260,620)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("32363a")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("f4efe5")
	env.environment.ambient_light_energy = .66
	stage.add_child(env)
	var light := DirectionalLight3D.new()
	stage.add_child(light)
	light.rotation_degrees = Vector3(-29,-26,0)
	light.light_energy = .95
	var cam := Camera3D.new()
	stage.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 3.75 if far_view else 1.37
	cam.position = Vector3(0,1.03 if far_view else 1.18,5)
	cam.current = true
	for i in 3:
		var id := "sheep" if far_view and i==2 else "shrine"
		var f := actor(stage,id,mode!="inițial" and id=="shrine" and (not far_view or i==1))
		f.position.x = (i-1)*(2. if far_view else .85)
		f.rotation.y = -.45 if far_view else float([0.,-.65,-PI*.5][i])
		if mode=="gest":
			f.react(true)
			f.greet = .51
			f.listen_to(f.to_global(Vector3(.34,1.43,3.2)))
			f.speak(true)
			f.speech_open = .48
			for tick in 17: f._process(.016)
		else:
			f._process(.016)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	quit(int(root.get_texture().get_image().save_png(file)!=OK))
