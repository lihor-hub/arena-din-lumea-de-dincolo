extends SceneTree

const Game=preload('res://campaign.gd')
var errors:=0

func check(ok:bool,label:String) -> void:
	if not ok:
		push_error(label)
		errors+=1

func _initialize() -> void:
	call_deferred('run')

func run() -> void:
	var game:=Game.new()
	game.slot='user://test-voice.json'
	root.add_child(game)
	var voice:=game.voice
	if game.muted: game._toggle_sound()
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty():
		var lines:Array=JSON.parse_string(FileAccess.get_file_as_string(args[0]))
		check(voice.index.size()==lines.size(),'bank and subtitle count')
		for pair in lines:
			voice.prepare(pair[1],null,true)
			check(voice.stream!=null and voice.stream.get_length()>0 and absf(voice.stream.get_length()-voice.envelope.length()/25.0)<.06,'missing clip or envelope: '+pair[1])
	game._create()
	game._begin()
	var world:=game.valley
	world.hero.position=game.Journey.SITES.square
	world._navigate(false)
	game._interact()
	var girl=world.villagers.child
	check(voice.playing and voice.actor==girl and girl.speaking,'E starts Mărioara')
	var mouth_min:=1.0
	var mouth_max:=0.0
	for sample in 20:
		await create_timer(.05).timeout
		var jaw: float=girl.face_skin.get_blend_shape_value(0)
		mouth_min=minf(mouth_min,jaw)
		mouth_max=maxf(mouth_max,jaw)
	check(voice.playing and girl.speech_open>=0 and mouth_max-mouth_min>.15,'recorded voice visibly drives the jaw blend shape')
	game._toggle_sound()
	game._repeat()
	check(game.muted and not voice.playing and not girl.speaking,'mute stops speech and blocks replay')
	await create_timer(.3).timeout
	check(girl.face_skin.get_blend_shape_value(0)<.01,'jaw returns to rest after mute')
	game._toggle_sound()
	check(voice.playing and girl.speaking,'unmute starts current line')
	game._advance()
	check(not voice.playing and not girl.speaking and voice.stream==null,'advance cancels speech')
	world.hero.position=game.Journey.SITES.forge
	world._navigate(false)
	game._interact()
	check(voice.actor==world.villagers.forge and voice.playing,'Manea replaces Mărioara')
	voice.seek(voice.stream.get_length()-.15)
	await create_timer(.65).timeout
	check(not voice.playing and not voice.actor.speaking and game.mode=='dialogue','speech ends without advancing the page')
	game._repeat()
	check(voice.playing and voice.actor.speaking,'replay')
	game._walk()
	check(not voice.playing,'leave dialogue')
	var id:='valley.lucahome'
	var data:=game.story.data.duplicate(true)
	data.bells.events={'copper.forge':0,'beyond.vigil':0}
	var meeting:=game.Bells.Home.page(id,data)
	game._bell_exchange(meeting.lead_in,game._walk,id)
	var first:=voice.stream
	check(first!=null and voice.playing and game.score_page==id and game.bell_page=='','lead-ins speak without arming the choice')
	game.ui.actions[0].pressed.emit()
	check(voice.playing and voice.stream!=first and game.mode=='dialogue','next witness replaces rather than overlaps the first clip')
	game._walk()
	game._screen('bell_activity')
	var bench:=game.Workbench.new()
	bench.intro=meeting
	bench.build(game.ui,func(_answer): pass,game._walk,'Probă')
	check(voice.playing and game.replay_button!=null,'board intro reads its displayed text')
	bench.confirm()
	check(voice.stream==null and not voice.playing and game.replay_button==null,'opening controls cancels board narration and removes replay')
	game._walk()
	game._toggle_sound()
	var prefs:=ConfigFile.new()
	check(prefs.load(game.PREFS)==OK and prefs.get_value('audio','muted') and game.region_score.is_muted(),'mute is global and persisted')
	game._toggle_sound()
	check(not voice.playing and not game.region_score.is_muted(),'unmute on the road does not replay a stale line')
	await create_timer(.3).timeout
	game.queue_free()
	await process_frame
	DirAccess.remove_absolute('user://test-voice.json')
	print('Voice failures: ',errors)
	quit(int(errors>0))
