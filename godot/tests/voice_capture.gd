extends Node
## Real campaign/personal speech, captured from a dedicated mixer bus (no music).
## Launch with tests/voice_capture.tscn -- /absolute/output-dir in a private Godot data home.
## Pass -- reload instead to read the saved answer without replacing the fixture save.

const Game = preload('res://campaign.gd')
const SLOT := 'user://test-voice-capture.json'
const BUS := 'Voice capture'
var game: Game
var mixer := AudioEffectCapture.new()
var errors := 0
var output := ''
var web_started := false

func check(ok: bool, label: String) -> void:
	print('VOICE QA ', 'OK ' if ok else 'FAIL ', label)
	if not ok: errors+=1

func site(id: String) -> void:
	game._walk()
	var world := game.valley
	world.hero.position=world.ground.surface(game.Journey.SITES[id])
	world._navigate(false)
	check(world.nearby==id,'approach '+id)

# Jump the fixture between real quest checkpoints with a loadable campaign state.
func progress(q: int, arc := 0) -> void:
	var data := game.story.data
	data.q=q
	data.arc=arc
	data.gold=0
	data.choices={}
	for previous in q:
		var step: Dictionary=game.Journey.Tale.STEPS[previous]
		if step.has('choices'): data.choices[str(previous)]=0
		if step.has('boss'): data.gold+=25

func r_key() -> void:
	var key := InputEventKey.new()
	key.pressed=true
	key.keycode=KEY_R
	game._unhandled_key_input(key)

func record(label: String) -> void:
	var voice := game.voice
	if not voice.stream:
		check(false,label+' has no Ogg')
		return
	check(voice.playing,label+' plays')
	var remaining := voice.stream.get_length()+.18
	if output.is_empty():
		# Discard the previous line's buffered tail before probing the new voice.
		await get_tree().create_timer(.2).timeout
		mixer.clear_buffer()
		var deadline := Time.get_ticks_msec()+5000
		var peak := 0.0
		while Time.get_ticks_msec()<deadline and peak<=.005:
			await get_tree().process_frame
			peak=maxf(peak,bus_peak())
		check(peak>.005,label+' reaches the voice mixer bus (peak %.3f)'%peak)
		check(game.audio.duck_db<0,label+' ducks background audio')
		return
	mixer.clear_buffer()
	r_key()
	var pcm := PackedByteArray()
	while remaining>0.0:
		await get_tree().process_frame
		remaining-=get_process_delta_time()
		var available := mixer.get_frames_available()
		if available:
			var offset := pcm.size()
			pcm.resize(offset+2*available)
			for sample in mixer.get_buffer(available):
				pcm.encode_s16(offset,roundi(clampf(sample.x,-1,1)*32767))
				offset+=2
	var wav := AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=int(AudioServer.get_mix_rate())
	wav.data=pcm
	check(pcm.size()>wav.mix_rate and wav.save_to_wav(output.path_join(label+'.wav'))==OK,label+' mixer WAV')

func bus_peak() -> float:
	var available := mixer.get_frames_available()
	var peak := 0.0
	if available:
		for sample in mixer.get_buffer(available): peak=maxf(peak,absf(sample.x))
	return peak

func personal(id: String) -> Dictionary:
	for page in game.PersonalEncounters.nearby(game.valley,game.story):
		if page.id==id:
			game._personal_scene(page)
			return page
	check(false,'nearby personal page '+id)
	return {}

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode==KEY_F8:
		web_started=true

func _ready() -> void:
	await get_tree().process_frame
	run()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var web := OS.has_feature('web')
	var reload_page := 'reload' in args
	if not reload_page and not args.is_empty(): output=args[0]
	if not reload_page and not web: DirAccess.remove_absolute(SLOT)
	AudioServer.add_bus()
	var bus := AudioServer.bus_count-1
	AudioServer.set_bus_name(bus,BUS)
	mixer.buffer_length=2.0
	AudioServer.add_bus_effect(bus,mixer)
	game=Game.new()
	game.slot=SLOT
	game.voice.bus=BUS
	add_child(game)
	await get_tree().process_frame
	if web:
		# The real title also waits for player input; don't race AudioContext startup.
		print('VOICE QA READY: press F8')
		var deadline := Time.get_ticks_msec()+20000
		while Time.get_ticks_msec()<deadline and not web_started:
			await get_tree().process_frame
		check(web_started,'browser gesture reached Godot')
		if not web_started:
			print('VOICE QA DONE ',errors)
			return
		await get_tree().create_timer(.4).timeout
	if game.muted: game._toggle_sound()
	if reload_page:
		check(game.has_save and game.PersonalEncounters.answer(game.story.data,'ana')==1,'reload restored Ana’s answer')
		check(not game.voice.playing and game.voice.stream==null,'reload has no stale voice')
		game._begin()
		site('shrine')
		personal('ana')
		await record('Ana-shrine-saved-reply')
		print('VOICE QA DONE ',errors)
		if not web: get_tree().quit(int(errors>0))
		return
	game._create()
	game._begin()
	game.story.data.eve=game.Journey.Midsummer.STEPS.size()
	progress(11)
	site('shrine')
	game._interact()
	check(game.voice.stream!=null and game.voice.actor==null,'shrine observation is narration, not Ana speaking')
	await record('Narrator-shrine-observation')
	progress(10)
	site('shrine')
	game._interact()
	check(game.voice.actor==game.valley.villagers.shrine,'Ana quest uses Ana actor')
	await record('Ana-shrine-campaign-Troita')
	game.story.data.arc=3
	site('shrine')
	game._interact()
	await record('Ana-shrine-campaign-letter-choice')
	var page := personal('ana')
	await record('Ana-shrine-personal-intro')
	if not page.is_empty():
		game._choose_personal(page,1)
		await record('Ana-shrine-personal-answer-2')
		var reply := game.voice.stream
		r_key()
		await get_tree().create_timer(.35).timeout
		check(game.voice.playing,'reply is mid-line before mute')
		game._toggle_sound()
		r_key()
		check(not game.voice.playing and game.voice.stream==reply,'mute cuts speech and blocks R')
		await get_tree().create_timer(.15).timeout
		mixer.clear_buffer()
		await get_tree().create_timer(.25).timeout
		check(bus_peak()<.001,'voice mixer is silent after interruption')
		game._toggle_sound()
		r_key()
		check(game.voice.playing and game.voice.stream==reply,'R restarts the same spoken reply')
		game._close_personal()
		check(not game.voice.playing and game.voice.stream==null,'exit interrupts and discards the reply')
		game._title()
		check(game.has_save and game.PersonalEncounters.answer(game.story.data,'ana')==1,'title reloads the same saved answer')
		game._begin()
	progress(10,4)
	game.story.data.decisions['10']=1
	site('ilinca')
	game._interact()
	await record('Ilinca-homestead-campaign-letter-alt')
	progress(13)
	site('nest')
	game._interact()
	await record('Ilinca-nest-campaign-bronze')
	progress(19)
	site('square')
	game._interact()
	await record('Ilinca-square-campaign-after-festival')
	personal('ilinca')
	await record('Ilinca-square-personal-intro')
	game._walk()
	check(not game.voice.playing and game.voice.stream==null,'leaving clears the mixer source')
	check(game._save(),'save after dialogue')
	print('VOICE QA DONE ',errors)
	if not web: get_tree().quit(int(errors>0))
