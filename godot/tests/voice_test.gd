extends SceneTree

const Game=preload('res://campaign.gd')
var errors:=0

func check(ok:bool,label:String) -> void:
	if not ok:
		push_error(label)
		errors+=1

func _initialize() -> void:
	call_deferred('run')

func check_bank(voice:AudioStreamPlayer,path:String) -> void:
	var lines:Variant=JSON.parse_string(FileAccess.get_file_as_string(path))
	if not lines is Array or lines.is_empty():
		check(false,'expected a non-empty voice_lines.gd manifest')
		return
	var seen:={}
	var tried_mixed_shard := false
	var bad_envelope:=RegEx.create_from_string('[^0-9]')
	for pair in lines:
		var speaker: String=pair[0]
		var words: String=pair[1]
		var key: String=voice.clip_key(speaker,words)
		if seen.has(key): continue # Display aliases for the same person share a clip.
		seen[key]=true
		voice.prepare(speaker,words,null,true)
		check(not voice.playing and voice.stream!=null and voice.stream.get_length()>0
			and not voice.envelope.is_empty() and bad_envelope.search(voice.envelope)==null
			and absf(voice.stream.get_length()-voice.envelope.length()/25.0)<.06,
			'missing or invalid muted clip or envelope: '+words)
		if not tried_mixed_shard and voice.index.has(key) and voice.index[key][3]>0:
			var generation: String=voice.bank_id
			voice.bank_id='wrong generation'
			voice.prepare(speaker,words,null,false)
			check(voice.stream==null and not voice.playing,'mixed bank shard fails closed to subtitles')
			voice.bank_id=generation
			tried_mixed_shard=true
	check(tried_mixed_shard,'tested a separate shard')
	check(voice.index.size()==seen.size(),'bank and unique voice+subtitle count')
	check(voice.clip_key('Ana','Bine.')==voice.clip_key('Păstorița Ana','Bine.')
		and voice.clip_key('Ana','Bine.')!=voice.clip_key('Ilinca','Bine.'),'same words: aliases coalesce, different people never do')
	check(voice.clip_key('Clopotarul','Bine.')!=voice.clip_key('Bătrânul clopotar','Bine.')
		and voice.clip_key('Sima','Bine.')!=voice.clip_key('Sima, negustorul','Bine.'),'distinct characters with similar names')
	print('Unique speaker/subtitle pairs checked: ',seen.size())

func check_personal(game:Game) -> void:
	var voice:=game.voice
	var personal:=game.PersonalEncounters
	var mihai:=personal.scene('mihai','',game.valley.legend.mihai)
	game._toggle_sound()
	game._personal_scene(mihai)
	var intro:=voice.stream
	check(game.muted and intro!=null and not voice.playing and is_instance_valid(game.replay_button)
		and game.replay_button.disabled,'muted Mihai intro loads but cannot play')
	game._toggle_sound()
	check(not game.muted and voice.playing,'unmute starts Mihai’s intro')
	game._choose_personal(mihai,1)
	var response:=voice.stream
	check(personal.answer(game.story.data,'mihai')==1 and response!=null and response!=intro
		and voice.playing,'saved answer replaces intro with Mihai’s own response')
	game._toggle_sound()
	game._repeat()
	check(not voice.playing and response==voice.stream,'muting the response blocks replay')
	game._toggle_sound()
	voice.silence()
	game._repeat()
	check(voice.playing and voice.stream==response,'replay restarts the same response')
	game._close_personal()
	check(not voice.playing and voice.stream==null,'leaving clears the response')
	game._personal_scene(personal.scene('petru_taietor'))
	check(voice.playing and voice.stream!=null and voice.actor==null,'Petru, tăietorul speaks at his station')
	game._close_personal()
	check(not voice.playing,'leaving the station stops narration')

func run() -> void:
	var game:=Game.new()
	game.slot='user://test-voice.json'
	DirAccess.remove_absolute(game.slot)
	root.add_child(game)
	var voice:=game.voice
	if game.muted: game._toggle_sound()
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty(): check_bank(voice,args[0])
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
	var replay := InputEventKey.new()
	replay.keycode=KEY_R
	replay.pressed=true
	game._unhandled_key_input(replay)
	check(voice.playing and voice.actor.speaking,'R replays')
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
	check_personal(game)
	await create_timer(.3).timeout
	game.queue_free()
	await process_frame
	DirAccess.remove_absolute('user://test-voice.json')
	print('Voice failures: ',errors)
	quit(int(errors>0))
