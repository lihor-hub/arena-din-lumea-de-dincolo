extends SceneTree
## Headless Godot 4.5.1 regression suite for godot/score/.
## Usage (from godot/ root or private mktemp copy):
##   godot --headless -s score/tests/score_test.gd

const ScoreCatalog = preload('res://score/catalog.gd')
const RegionScore = preload('res://score/region_score.gd')
const BellsCatalog = preload('res://regions/catalog.gd')

var failures := 0
var checks := 0


class MockCampaign extends Node:
	signal floor_entered(region_id: String, floor_id: String, landing: String)
	signal bell_resolved(id: String, answer: int)
	var story := {'data': {'bells': {'events': {}}}}


func check(cond: bool, label: String) -> bool:
	checks += 1
	if not cond:
		failures += 1
		push_error('FAIL: ' + label)
	return cond


func _wav_stats(path: String) -> Dictionary:
	var raw := AudioStreamWAV.load_from_file(path)
	if raw == null or raw.data.is_empty():
		return {'ok': false}
	var bytes: PackedByteArray = raw.data
	var frames := int(bytes.size() / 2)
	if frames <= 0:
		return {'ok': false}
	var peak := 0.0
	var sq_sum := 0.0
	var first := 0.0
	var last := 0.0
	for i in frames:
		var s := float(bytes.decode_s16(i * 2)) / 32768.0
		var a := absf(s)
		if a > peak:
			peak = a
		sq_sum += s * s
		if i == 0:
			first = s
		if i == frames - 1:
			last = s
	var rms := sqrt(sq_sum / float(frames))
	var rms_db := 20.0 * log(rms) / log(10.0) if rms > 1e-6 else -120.0
	var fa := FileAccess.open(path, FileAccess.READ)
	var file_bytes := fa.get_length() if fa != null else 0
	return {
		'ok': true,
		'mix_rate': raw.mix_rate,
		'stereo': raw.stereo,
		'frames': frames,
		'seconds': raw.get_length(),
		'peak': peak,
		'rms_db': rms_db,
		'seam': absf(first - last),
		'file_bytes': file_bytes,
	}


func _step(score: Node, seconds: float, dt: float = 0.05) -> void:
	var remaining := seconds
	while remaining > 0.0:
		var slice := minf(dt, remaining)
		score.advance(slice)
		remaining -= slice


func _init() -> void:
	call_deferred('_run')


func _run() -> void:
	_test_assets_and_catalog()
	_test_lifecycle_and_transitions()
	_test_dialogue_ducking()
	_test_mute_and_resume()
	_test_cues_and_campaign_binding()
	await process_frame
	print('score_test: %d checks, %d failures' % [checks, failures])
	quit(1 if failures > 0 else 0)


func _test_assets_and_catalog() -> void:
	var total_bytes := 0
	check(ScoreCatalog.STREAMS.size() == 12, '12 regional music/ambience/combat streams declared')
	check(ScoreCatalog.CUES.size() == 12, '12 gameplay feedback cues declared')

	for id in ScoreCatalog.STREAMS:
		var info: Dictionary = ScoreCatalog.STREAMS[id]
		var path := ScoreCatalog.stream_path(id)
		check(FileAccess.file_exists(path), 'stream file exists: ' + path)
		var imported := ResourceLoader.load(path) as AudioStreamWAV
		check(imported != null and imported.get_length() > 1.0, 'ResourceLoader imports stream: ' + id)
		var st := _wav_stats(path)
		check(bool(st.get('ok', false)), 'raw WAV readable: ' + id)
		if bool(st.get('ok', false)):
			total_bytes += int(st.file_bytes)
			check(int(st.mix_rate) == 22050 and not bool(st.stereo), '22.05kHz mono WAV: ' + id)
			check(absf(float(st.seconds) - float(info.seconds)) < 0.03, 'expected duration for ' + id)
			check(float(st.peak) >= 0.30 and float(st.peak) <= 0.995, 'healthy peak for ' + id)
			check(float(st.rms_db) >= -26.0 and float(st.rms_db) <= -10.0, 'healthy RMS for ' + id)
			check(float(st.seam) <= 0.015, 'seamless loop boundary for ' + id + ' (%.4f)' % float(st.seam))
			check(int(st.file_bytes) < 700 * 1024, 'compact stream size <700KiB: ' + id)

	for id in ScoreCatalog.CUES:
		var path := ScoreCatalog.cue_path(id)
		check(FileAccess.file_exists(path), 'cue file exists: ' + path)
		var imported := ResourceLoader.load(path) as AudioStreamWAV
		check(imported != null and imported.get_length() > 0.1, 'ResourceLoader imports cue: ' + id)
		var st := _wav_stats(path)
		check(bool(st.get('ok', false)), 'raw WAV readable: ' + id)
		if bool(st.get('ok', false)):
			total_bytes += int(st.file_bytes)
			check(int(st.mix_rate) == 22050 and not bool(st.stereo), '22.05kHz mono cue: ' + id)
			check(float(st.seconds) >= 0.15 and float(st.seconds) <= 2.5, 'compact cue duration: ' + id)
			check(float(st.peak) >= 0.45 and float(st.peak) <= 0.995, 'healthy cue peak: ' + id)
			check(float(st.rms_db) >= -25.0 and float(st.rms_db) <= -10.0, 'healthy cue RMS: ' + id)
			check(int(st.file_bytes) < 120 * 1024, 'compact cue size <120KiB: ' + id)

	check(total_bytes > 0 and total_bytes < 6 * 1024 * 1024, 'total score asset footprint < 6 MiB (%.2f MiB)' % (float(total_bytes) / (1024.0 * 1024.0)))

	# Cross-check every stillness & resolution event ID against the real Bells catalog
	for id in ScoreCatalog.STILLNESS_EVENTS:
		check(not BellsCatalog.event(id).is_empty(), 'stillness event exists in Bells catalog: ' + id)
	for id in ScoreCatalog.RESOLUTION_CUES:
		check(not BellsCatalog.event(id).is_empty(), 'resolution event exists in Bells catalog: ' + id)


func _test_lifecycle_and_transitions() -> void:
	var score := RegionScore.new()
	root.add_child(score)

	# Must never autoplay
	_step(score, 0.5)
	var snap := score.snapshot()
	check(not bool(snap.owns_music), 'inactive on mount (no autoplay)')
	check(int(snap.loaded_streams) == 12 and int(snap.loaded_cues) == 12, 'all 24 streams & cues loaded')
	check(not snap.music_playing[0] and not snap.music_playing[1], 'no music player playing before activation')
	check(not snap.amb_playing[0] and not snap.amb_playing[1], 'no ambience player playing before activation')

	# Loop configuration on loaded streams
	for id in ScoreCatalog.STREAMS:
		var s: AudioStreamWAV = score._streams.get(id)
		check(s != null and s.loop_mode == AudioStreamWAV.LOOP_FORWARD and s.loop_end > 0, 'loop configured on ' + id)

	# Title screen must stay inactive even if save points at a region
	check(not score.sync_state('copper', 'title', '', false, false), 'title screen stays inactive')
	check(not score.owns_music(), 'does not own music on title screen')

	# Enter court exploration
	check(score.sync_state('court', 'walk', '', false, false), 'court walk owned by RegionScore')
	_step(score, 1.5)
	snap = score.snapshot()
	check(snap.music_asset == 'court_music' and snap.ambience_asset == 'court_ambience', 'court exploration plays court_music + court_ambience')
	var court_slot := score._music_slot
	check(score._music_players[court_slot].playing and score._amb_players[score._amb_slot].playing, 'court music & ambience playing')
	var explore_gain: float = snap.music_gains[court_slot]
	check(absf(explore_gain - float(ScoreCatalog.REGION_MIX.court.explore)) < 0.01, 'court explore gain settled')

	# Puzzle board ('activity') and map ('menu') keep same music slot without restart
	check(score.sync_state('court', 'court_story', '', false, false), 'court activity owned')
	_step(score, 1.5)
	check(score._music_slot == court_slot, 'activity keeps same music slot (no restart)')
	check(score._music_gains[court_slot] < explore_gain, 'activity tucks music volume gently')

	check(score.sync_state('court', 'map', '', false, false), 'court map menu owned')
	_step(score, 1.5)
	check(score._music_slot == court_slot, 'menu keeps same music slot (no restart)')

	# Combat crossfade: switches to alternate slot & fades out old slot cleanly
	check(score.sync_state('court', 'court_combat', '', false, false), 'court combat owned')
	var clash_slot := score._music_slot
	check(clash_slot != court_slot, 'combat crossfades on alternate music slot')
	_step(score, 0.15)
	check(score._music_gains[court_slot] > 0.0 and score._music_gains[clash_slot] > 0.0, 'mid-crossfade both slots overlap smoothly')
	_step(score, 1.0)
	snap = score.snapshot()
	check(snap.music_asset == 'court_clash', 'combat settled on court_clash')
	check(not score._music_players[court_slot].playing, 'previous explore slot stopped cleanly after crossfade')
	check(score._music_players[clash_slot].playing, 'combat slot playing cleanly')

	# Cycle through all remaining regions (copper, glass, beyond) + their combat loops
	for r in ['copper', 'glass', 'beyond']:
		check(score.sync_state(r, 'walk', '', false, false), r + ' walk owned')
		_step(score, 1.8)
		snap = score.snapshot()
		check(snap.music_asset == r + '_music' and snap.ambience_asset == r + '_ambience', r + ' plays distinct music & ambience')
		check(score.sync_state(r, 'court_combat', '', false, false), r + ' combat owned')
		_step(score, 1.0)
		snap = score.snapshot()
		check(snap.music_asset == r + '_clash', r + ' plays distinct combat loop')

	# Eerie stillness event fades music out while preserving hushed ambience
	check(score.sync_state('beyond', 'walk', '', false, false), 'return to beyond walk')
	_step(score, 1.6)
	check(score.sync_state('beyond', 'dialogue', 'beyond.vigil', false, false), 'beyond.vigil stillness owned')
	_step(score, 2.0)
	snap = score.snapshot()
	check(snap.state == 'stillness' and snap.music_asset == '', 'stillness clears music target')
	check(not snap.music_playing[0] and not snap.music_playing[1], 'stillness stops music players cleanly')
	check(snap.ambience_asset == 'beyond_ambience' and score._amb_players[score._amb_slot].playing, 'stillness preserves hushed regional ambience')

	# Return to valley: releases music cleanly
	check(not score.sync_state('valley', 'walk', '', false, false), 'valley releases ownership')
	_step(score, 2.0)
	snap = score.snapshot()
	check(not bool(snap.owns_music), 'inactive in valley')
	check(not snap.music_playing[0] and not snap.music_playing[1], 'music stopped in valley')
	check(not snap.amb_playing[0] and not snap.amb_playing[1], 'ambience stopped in valley')

	score.queue_free()


func _test_dialogue_ducking() -> void:
	var score := RegionScore.new()
	root.add_child(score)
	score.sync_state('copper', 'walk', '', false, false)
	_step(score, 1.5)
	var base_db: float = score._music_players[score._music_slot].volume_db
	var base_amb_db: float = score._amb_players[score._amb_slot].volume_db

	# Subtitled regional dialogue ducks music by -5.5 dB and ambience by -2.0 dB
	score.sync_state('copper', 'dialogue', 'copper.serban', false, false)
	_step(score, 0.5)
	var sub_db: float = score._music_players[score._music_slot].volume_db
	var sub_amb_db: float = score._amb_players[score._amb_slot].volume_db
	check(absf((sub_db - base_db) - RegionScore.DUCK_SUBTITLE_DB) < 0.25, 'subtitled dialogue ducks music by ~-5.5 dB')
	check(absf((sub_amb_db - base_amb_db) - RegionScore.DUCK_AMB_SUBTITLE_DB) < 0.25, 'subtitled dialogue ducks ambience by ~-2.0 dB')

	# Voiced line ducks deeper (-11.0 dB music, -4.5 dB ambience)
	score.sync_state('copper', 'dialogue', 'copper.serban', false, true)
	_step(score, 0.5)
	var voice_db: float = score._music_players[score._music_slot].volume_db
	check(absf((voice_db - base_db) - RegionScore.DUCK_VOICE_DB) < 0.25, 'voiced dialogue ducks music by ~-11.0 dB')

	# Leaving dialogue recovers smoothly back to baseline
	score.sync_state('copper', 'walk', '', false, false)
	_step(score, 1.0)
	var rec_db: float = score._music_players[score._music_slot].volume_db
	check(absf(rec_db - base_db) < 0.25, 'music volume recovers cleanly after dialogue')

	# Manual duck override clamps properly
	score.set_duck(-8.0)
	_step(score, 0.5)
	check(absf(score.snapshot().music_duck_db - (-8.0)) < 0.1, 'manual duck override applies cleanly')
	score.set_duck(0.0)
	_step(score, 0.8)
	check(absf(score.snapshot().music_duck_db) < 0.1, 'manual duck clears cleanly')

	score.queue_free()


func _test_mute_and_resume() -> void:
	var score := RegionScore.new()
	root.add_child(score)
	score.sync_state('glass', 'walk', '', false, false)
	_step(score, 1.5)
	check(score.cue('glass_chime'), 'cue plays before mute')

	var m_slot := score._music_slot
	var a_slot := score._amb_slot
	check(score._music_players[m_slot].volume_db > -30.0, 'glass music audible before mute')

	# Mute immediately silences, pauses looping streams, stops cues, blocks new cues
	score.mute(true)
	check(score.is_muted(), 'mute(true) sets muted flag')
	check(score._music_players[m_slot].volume_db == RegionScore.SILENT_DB, 'music silenced immediately on mute')
	check(score._amb_players[a_slot].volume_db == RegionScore.SILENT_DB, 'ambience silenced immediately on mute')
	check(score._music_players[m_slot].stream_paused, 'music stream paused (preserves playback position)')
	check(score._amb_players[a_slot].stream_paused, 'ambience stream paused (preserves playback position)')
	var any_cue_playing := false
	for p in score._cue_players:
		if p.playing:
			any_cue_playing = true
	check(not any_cue_playing, 'active cue players stopped on mute')
	check(not score.cue('seal_stamp'), 'new cues blocked while muted')

	# Unmute during dialogue resumes smoothly and respects dialogue ducking
	score.set_dialogue(true, false)
	_step(score, 0.5)
	score.mute(false)
	check(not score.is_muted(), 'mute(false) clears muted flag')
	check(not score._music_players[m_slot].stream_paused, 'music unpaused on resume')
	check(not score._amb_players[a_slot].stream_paused, 'ambience unpaused on resume')
	_step(score, 0.45)
	var expected_db := linear_to_db(float(ScoreCatalog.REGION_MIX.glass.explore)) + RegionScore.DUCK_SUBTITLE_DB
	check(absf(score._music_players[m_slot].volume_db - expected_db) < 0.5, 'unmute fades back smoothly into ducked dialogue level')
	check(score.cue('seal_stamp'), 'cues re-enabled after unmute')

	score.queue_free()


func _test_cues_and_campaign_binding() -> void:
	var score := RegionScore.new()
	var host := MockCampaign.new()
	root.add_child(host)
	root.add_child(score)
	score.bind(host)

	# All 12 cues trigger cleanly
	for id in ScoreCatalog.CUES:
		check(score.cue(id), 'cue triggers: ' + id)
	# Debounce blocks immediate repeat of same cue
	check(not score.cue('board_step'), 'debounce blocks rapid duplicate cue')
	# Unknown cue fails gracefully
	check(not score.cue('nonexistent_cue'), 'unknown cue returns false safely')

	# Semantic aliases resolve properly
	for alias in ScoreCatalog.FEEDBACK_ALIASES:
		check(ScoreCatalog.resolve_cue_alias(alias) != '', 'alias resolves: ' + alias)

	# Campaign signal binding: floor_entered switches region & triggers portal cue
	score._last_cue_ms.clear()
	host.floor_entered.emit('court', 'market', 'court.entry')
	_step(score, 1.5)
	check(score.snapshot().region == 'court' and score.snapshot().state == 'explore', 'floor_entered enters court score')

	# Bell resolution mapping for key narrative milestones
	check(ScoreCatalog.cue_for_resolution('valley.oath', 0) == 'bell_absent', 'Life oath maps to bell_absent (third toll halted)')
	check(ScoreCatalog.cue_for_resolution('valley.oath', 1) == 'bell_death', 'Death oath maps to bell_death')
	check(ScoreCatalog.cue_for_resolution('valley.oath', 2) == 'bell_covenant', 'Covenant oath maps to bell_covenant')
	check(ScoreCatalog.cue_for_resolution('beyond.life', 0) == 'bell_life', 'beyond.life maps to bell_life')
	check(ScoreCatalog.cue_for_resolution('beyond.death', 0) == 'bell_death', 'beyond.death maps to bell_death')
	for vote in 3:
		var state := {'bells': {'events': {'copper.obste': vote}}}
		check(ScoreCatalog.cue_for_resolution('copper.cast',0,state)==['bell_death','copper_forge','bell_covenant'][vote], 'cast cue reflects the vote %d'%vote)
	check(ScoreCatalog.cue_for_resolution('glass.luca', 0) == 'glass_chime', 'glass.luca maps to glass_chime')
	check(ScoreCatalog.cue_for_resolution('beyond.table', 0) == 'loom_shuttle', 'beyond.table maps to loom_shuttle')

	score._last_cue_ms.clear()
	host.story.data.bells.events['copper.obste'] = 2
	host.bell_resolved.emit('copper.cast', 0)
	check(score._last_cue_ms.has('bell_covenant'), 'bound bell_resolved signal plays narrative cue')

	# Exit floor back to valley
	host.floor_entered.emit('valley', 'exterior', 'market')
	_step(score, 1.8)
	check(not score.owns_music(), 'returning to valley via floor_entered releases score')

	score.queue_free()
	host.queue_free()
