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
	game._toggle_sound()
	game._repeat()
	check(game.muted and not voice.playing and not girl.speaking,'mute stops speech and blocks replay')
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
	game.revel.feast(false)
	game._toggle_sound()
	await create_timer(.3).timeout
	game.queue_free()
	await process_frame
	DirAccess.remove_absolute('user://test-voice.json')
	print('Voice failures: ',errors)
	quit(int(errors>0))
