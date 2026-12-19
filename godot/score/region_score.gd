extends Node
## Self-contained offline regional music, ambience, and gameplay feedback controller
## for "Jurământul celor Trei Clopote" (Court, Copper, Glass, Beyond + Three Bells cues).
##
## Web Compatibility safe: plays pre-synthesized 22.05 kHz 16-bit mono AudioStreamWAV
## assets from res://score/assets/ with zero runtime DSP and zero external dependencies.
## Never autoplays before explicit set_region() or sync_state().

const Catalog = preload('res://score/catalog.gd')

const SILENT_DB := -80.0
const STOP_EPS := 0.0005
const CUE_POOL := 8

const MUSIC_NOMINAL := 0.36
const AMB_NOMINAL := 0.18

const DUCK_SUBTITLE_DB := -5.5
const DUCK_VOICE_DB := -11.0
const DUCK_AMB_SUBTITLE_DB := -2.0
const DUCK_AMB_VOICE_DB := -4.5
const DUCK_DOWN_RATE := 34.0
const DUCK_UP_RATE := 18.0

var _initialized := false
var _muted := false
var _rng := RandomNumberGenerator.new()

var _region := 'valley'
var _state := 'inactive'
var _dialogue := false
var _voiced := false
var _manual_duck_db := 0.0
var _music_duck_db := 0.0
var _music_duck_target := 0.0
var _amb_duck_db := 0.0
var _amb_duck_target := 0.0

var _streams: Dictionary = {}
var _cues: Dictionary = {}

var _music_players: Array[AudioStreamPlayer] = []
var _music_slot := 0
var _music_asset_ids: Array[String] = ['', '']
var _music_gains: Array[float] = [0.0, 0.0]
var _music_targets: Array[float] = [0.0, 0.0]
var _music_fade_rate := MUSIC_NOMINAL / 1.15

var _amb_players: Array[AudioStreamPlayer] = []
var _amb_slot := 0
var _amb_asset_ids: Array[String] = ['', '']
var _amb_gains: Array[float] = [0.0, 0.0]
var _amb_targets: Array[float] = [0.0, 0.0]
var _amb_fade_rate := AMB_NOMINAL / 1.25

var _cue_players: Array[AudioStreamPlayer] = []
var _cue_cursor := 0
var _last_cue_ms: Dictionary = {}

var _bound_campaign: WeakRef = null


func _ready() -> void:
	_ensure_setup()
	_apply_state(true)


func _exit_tree() -> void:
	stop_all()


func _ensure_setup() -> void:
	if _initialized:
		return
	_initialized = true
	_rng.randomize()

	for id in Catalog.STREAMS:
		var info: Dictionary = Catalog.STREAMS[id]
		_streams[id] = _load_wav(Catalog.stream_path(id), bool(info.loop))
	for id in Catalog.CUES:
		_cues[id] = _load_wav(Catalog.cue_path(id), false)

	for i in 2:
		var mp := AudioStreamPlayer.new()
		mp.name = 'RegionMusic_%d' % i
		mp.volume_db = SILENT_DB
		add_child(mp)
		_music_players.append(mp)

	for i in 2:
		var ap := AudioStreamPlayer.new()
		ap.name = 'RegionAmbience_%d' % i
		ap.volume_db = SILENT_DB
		add_child(ap)
		_amb_players.append(ap)

	for i in CUE_POOL:
		var cp := AudioStreamPlayer.new()
		cp.name = 'RegionCue_%d' % i
		cp.volume_db = SILENT_DB
		add_child(cp)
		_cue_players.append(cp)


func _load_wav(path: String, should_loop: bool) -> AudioStreamWAV:
	var stream: AudioStreamWAV = null
	if ResourceLoader.exists(path):
		stream = ResourceLoader.load(path) as AudioStreamWAV
	if stream == null and FileAccess.file_exists(path):
		stream = AudioStreamWAV.load_from_file(path)
	if stream != null:
		stream = stream.duplicate() as AudioStreamWAV
		if should_loop:
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_begin = 0
			if stream.loop_end <= 0:
				stream.loop_end = _frame_count(stream)
		else:
			stream.loop_mode = AudioStreamWAV.LOOP_DISABLED
	return stream


static func _frame_count(stream: AudioStreamWAV) -> int:
	var channels := 2 if stream.stereo else 1
	if stream.format == AudioStreamWAV.FORMAT_16_BITS:
		return int(stream.data.size() / (2 * channels))
	if stream.format == AudioStreamWAV.FORMAT_8_BITS:
		return int(stream.data.size() / channels)
	return maxi(0, int(round(stream.get_length() * float(stream.mix_rate))))


## Safely connects Campaign's floor_entered and bell_resolved signals for automatic
## threshold and resolution gameplay feedback. Safe to call repeatedly.
func bind(campaign: Node) -> void:
	if campaign == null:
		return
	_bound_campaign = weakref(campaign)
	if campaign.has_signal('floor_entered') and not campaign.floor_entered.is_connected(on_floor_entered):
		campaign.floor_entered.connect(on_floor_entered)
	if campaign.has_signal('bell_resolved') and not campaign.bell_resolved.is_connected(_on_campaign_bell_resolved):
		campaign.bell_resolved.connect(_on_campaign_bell_resolved)


func _on_campaign_bell_resolved(id: String, answer: int) -> void:
	var data: Dictionary = {}
	if _bound_campaign != null:
		var host: Object = _bound_campaign.get_ref()
		if host != null and host.get('story') != null and host.story.get('data') is Dictionary:
			data = host.story.data
	on_bell_resolved(id, answer, data)


## High-level per-frame sync designed for a 1-call integration in Campaign._process().
## Returns true when RegionScore owns the active music (court/copper/glass/beyond),
## signalling Campaign to keep its legacy valley Soundscape silent.
func sync_state(
	region_id: String,
	mode: String,
	bell_page: String = '',
	is_muted: bool = false,
	voice_playing: bool = false
) -> bool:
	if is_muted != _muted:
		mute(is_muted)

	var clean_region := region_id.strip_edges().to_lower()
	var clean_mode := mode.strip_edges().to_lower()
	var active_region := clean_region in Catalog.REGIONS and not Catalog.INACTIVE_MODES.has(clean_mode)

	if not active_region:
		set_dialogue(clean_mode in ['dialogue', 'inspect'], voice_playing)
		set_region('valley', 'inactive')
		return false

	var next_state := 'explore'
	if clean_mode == 'court_combat':
		next_state = 'combat'
	elif (clean_mode=='dialogue' or Catalog.ACTIVITY_MODES.has(clean_mode)) and Catalog.STILLNESS_EVENTS.has(bell_page):
		next_state = 'stillness'
	elif Catalog.ACTIVITY_MODES.has(clean_mode):
		next_state = 'activity'
	elif Catalog.MENU_MODES.has(clean_mode):
		next_state = 'menu'

	set_dialogue(clean_mode in ['dialogue', 'inspect'], voice_playing)
	set_region(clean_region, next_state)
	return true


## Imperatively switches region and musical state ('explore', 'activity', 'menu',
## 'combat', 'stillness', 'inactive'). Idempotent when unchanged.
func set_region(region_id: String, state: String = 'explore') -> void:
	var next_region := region_id.strip_edges().to_lower()
	var next_state := state.strip_edges().to_lower()
	if next_region not in Catalog.REGIONS:
		next_region = 'valley'
		next_state = 'inactive'
	elif next_state not in Catalog.STATES:
		next_state = 'explore'

	if _initialized and next_region == _region and next_state == _state:
		if is_inside_tree() and not _muted:
			_ensure_playing()
		return

	_region = next_region
	_state = next_state
	if not is_inside_tree():
		return
	_ensure_setup()
	_apply_state(false)


func set_dialogue(active: bool, voiced: bool = false) -> void:
	_dialogue = active
	_voiced = voiced
	_recompute_duck_targets()


## Optional manual ducking attenuation in dB (clamped to [-60, 0]).
func set_duck(db: float) -> void:
	_manual_duck_db = clampf(db, -60.0, 0.0)
	_recompute_duck_targets()


func _recompute_duck_targets() -> void:
	var dlg_music := 0.0
	var dlg_amb := 0.0
	if _voiced:
		dlg_music = DUCK_VOICE_DB
		dlg_amb = DUCK_AMB_VOICE_DB
	elif _dialogue:
		dlg_music = DUCK_SUBTITLE_DB
		dlg_amb = DUCK_AMB_SUBTITLE_DB
	_music_duck_target = minf(dlg_music, _manual_duck_db)
	_amb_duck_target = minf(dlg_amb, _manual_duck_db * 0.4)


func mute(off: bool) -> void:
	if _muted == off:
		return
	_muted = off
	if not _initialized or not is_inside_tree():
		return
	if _muted:
		for p in _cue_players:
			if p.playing:
				p.stop()
		for i in 2:
			_music_gains[i] = 0.0
			_music_players[i].volume_db = SILENT_DB
			if _music_players[i].playing:
				_music_players[i].stream_paused = true
			_amb_gains[i] = 0.0
			_amb_players[i].volume_db = SILENT_DB
			if _amb_players[i].playing:
				_amb_players[i].stream_paused = true
	else:
		_apply_state(true, 0.35)


## Plays a one-shot gameplay feedback cue by exact ID or semantic alias.
## Returns true if the cue was triggered (false when muted, unknown, or debounced).
func cue(event: String, pitch_shift: float = 0.0) -> bool:
	var key := Catalog.resolve_cue_alias(event)
	if _muted or key.is_empty() or not is_inside_tree():
		return false
	_ensure_setup()
	var stream: AudioStreamWAV = _cues.get(key)
	if stream == null:
		return false
	var cfg: Array = Catalog.CUES[key]
	var now := Time.get_ticks_msec()
	var prev := int(_last_cue_ms.get(key, -100000))
	if now - prev < int(round(float(cfg[3]) * 1000.0)):
		return false
	_last_cue_ms[key] = now

	var player := _pick_cue_player()
	var jitter := float(cfg[2])
	player.stream = stream
	var base_pitch := clampf(1.0 + pitch_shift, 0.5, 2.0)
	if jitter > 0.0:
		player.volume_db = float(cfg[1]) + _rng.randf_range(-0.5, 0.4)
		player.pitch_scale = clampf(base_pitch + _rng.randf_range(-jitter, jitter), 0.5, 2.0)
	else:
		player.volume_db = float(cfg[1])
		player.pitch_scale = base_pitch
	player.stream_paused = false
	player.play()
	return true


## Semantic alias for cue() — accepts 'clue', 'seal', 'step', 'warn', 'portal',
## 'forge', 'mirror', 'loom', 'life', 'death', 'covenant', 'absent', 'counterplay'.
func feedback(kind: String, pitch_shift: float = 0.0) -> bool:
	return cue(kind, pitch_shift)


## Handler for Campaign.floor_entered(region_id, floor_id, landing).
func on_floor_entered(region_id: String, _floor_id: String = '', _landing: String = '') -> void:
	cue('portal_step')
	if region_id in Catalog.REGIONS:
		set_region(region_id, 'explore')
	else:
		set_region('valley', 'inactive')


## Handler for Campaign.bell_resolved(id, answer). Plays and returns the selected cue ID.
func on_bell_resolved(id: String, answer: int, data: Dictionary = {}) -> String:
	var cue_id := Catalog.cue_for_resolution(id, answer, data)
	cue(cue_id)
	return cue_id


func owns_music() -> bool:
	return _region in Catalog.REGIONS and _state != 'inactive'


func is_muted() -> bool:
	return _muted


func stop_all() -> void:
	for i in 2:
		_music_gains[i] = 0.0
		_music_targets[i] = 0.0
		_music_asset_ids[i] = ''
		if i < _music_players.size() and is_instance_valid(_music_players[i]):
			_music_players[i].volume_db = SILENT_DB
			_music_players[i].stop()
			_music_players[i].stream_paused = false
		_amb_gains[i] = 0.0
		_amb_targets[i] = 0.0
		_amb_asset_ids[i] = ''
		if i < _amb_players.size() and is_instance_valid(_amb_players[i]):
			_amb_players[i].volume_db = SILENT_DB
			_amb_players[i].stop()
			_amb_players[i].stream_paused = false
	for p in _cue_players:
		if is_instance_valid(p):
			p.volume_db = SILENT_DB
			p.stop()
			p.stream_paused = false


func _apply_state(immediate_swap: bool, fade_seconds_override: float = -1.0) -> void:
	if fade_seconds_override > 0.0:
		_music_fade_rate = MUSIC_NOMINAL / fade_seconds_override
		_amb_fade_rate = AMB_NOMINAL / fade_seconds_override
	elif _state == 'combat':
		_music_fade_rate = MUSIC_NOMINAL / 0.42
		_amb_fade_rate = AMB_NOMINAL / 0.55
	elif _state in ['stillness', 'inactive']:
		_music_fade_rate = MUSIC_NOMINAL / 1.30
		_amb_fade_rate = AMB_NOMINAL / 1.25
	else:
		_music_fade_rate = MUSIC_NOMINAL / 1.15
		_amb_fade_rate = AMB_NOMINAL / 1.25

	var mix: Dictionary = Catalog.REGION_MIX.get(_region, {})
	var scale: Dictionary = Catalog.STATE_SCALE.get(_state, {'music': 0.0, 'ambience': 0.0})

	var music_id := Catalog.music_asset(_region, _state)
	var music_target := 0.0
	if not music_id.is_empty() and not mix.is_empty():
		var base_music := float(mix.combat) if _state == 'combat' else float(mix.explore)
		music_target = base_music * float(scale.music)

	var amb_id := Catalog.ambience_asset(_region, _state)
	var amb_target := 0.0
	if not amb_id.is_empty() and not mix.is_empty():
		var base_amb := float(mix.ambience)
		if _state == 'combat':
			base_amb = float(mix.combat_ambience)
		elif _state == 'stillness':
			base_amb = float(mix.stillness_ambience)
		amb_target = base_amb * float(scale.ambience)

	_music_slot = _route_channel(
		_music_players, _music_asset_ids, _music_gains, _music_targets,
		_music_slot, music_id, music_target, immediate_swap
	)
	_amb_slot = _route_channel(
		_amb_players, _amb_asset_ids, _amb_gains, _amb_targets,
		_amb_slot, amb_id, amb_target, immediate_swap
	)


func _route_channel(
	players: Array[AudioStreamPlayer],
	asset_ids: Array[String],
	gains: Array[float],
	targets: Array[float],
	active_slot: int,
	next_id: String,
	target_gain: float,
	immediate_swap: bool
) -> int:
	if next_id.is_empty() or target_gain <= STOP_EPS:
		targets[0] = 0.0
		targets[1] = 0.0
		if _muted or immediate_swap:
			for i in 2:
				gains[i] = 0.0
				players[i].volume_db = SILENT_DB
				players[i].stop()
				players[i].stream_paused = false
		return active_slot

	var next_stream: AudioStreamWAV = _streams.get(next_id)
	var cur_player := players[active_slot]
	if asset_ids[active_slot] == next_id and cur_player.stream == next_stream and (cur_player.playing or cur_player.stream_paused):
		targets[active_slot] = target_gain
		targets[1 - active_slot] = 0.0
		if not _muted:
			cur_player.stream_paused = false
			if not cur_player.playing:
				cur_player.play()
		return active_slot

	var next_slot := active_slot if immediate_swap else (1 - active_slot)
	var old_slot := 1 - next_slot
	targets[old_slot] = 0.0
	targets[next_slot] = target_gain
	if immediate_swap:
		gains[old_slot] = 0.0
		players[old_slot].volume_db = SILENT_DB
		players[old_slot].stop()
		players[old_slot].stream_paused = false
	var p := players[next_slot]
	p.stop()
	p.stream_paused = false
	p.stream = next_stream
	asset_ids[next_slot] = next_id
	gains[next_slot] = 0.0
	p.volume_db = SILENT_DB
	if next_stream != null and not _muted:
		p.play()
	return next_slot


func _ensure_playing() -> void:
	if _muted or not _initialized or not is_inside_tree():
		return
	if _music_targets[_music_slot] > STOP_EPS:
		var mp := _music_players[_music_slot]
		if mp.stream != null and not mp.playing:
			mp.stream_paused = false
			mp.play()
	if _amb_targets[_amb_slot] > STOP_EPS:
		var ap := _amb_players[_amb_slot]
		if ap.stream != null and not ap.playing:
			ap.stream_paused = false
			ap.play()


func _pick_cue_player() -> AudioStreamPlayer:
	for p in _cue_players:
		if not p.playing:
			return p
	var picked := _cue_players[_cue_cursor]
	_cue_cursor = (_cue_cursor + 1) % _cue_players.size()
	return picked


func _input(event: InputEvent) -> void:
	# Web Compatibility: browsers may defer audio playback until first user gesture.
	if _muted or not _initialized or not is_inside_tree() or not owns_music():
		return
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventScreenTouch:
		if event.is_pressed():
			_ensure_playing()


func _process(delta: float) -> void:
	advance(delta)


## Deterministic gain & ducking step (driven by _process; directly callable in headless tests).
func advance(delta: float) -> void:
	if not _initialized or delta <= 0.0:
		return
	var duck_rate := DUCK_DOWN_RATE if _music_duck_target < _music_duck_db else DUCK_UP_RATE
	_music_duck_db = move_toward(_music_duck_db, _music_duck_target, delta * duck_rate)
	var amb_duck_rate := DUCK_DOWN_RATE if _amb_duck_target < _amb_duck_db else DUCK_UP_RATE
	_amb_duck_db = move_toward(_amb_duck_db, _amb_duck_target, delta * amb_duck_rate)

	if _muted:
		return

	_step_channel(_music_players, _music_gains, _music_targets, delta * _music_fade_rate, _music_duck_db)
	_step_channel(_amb_players, _amb_gains, _amb_targets, delta * _amb_fade_rate, _amb_duck_db)


func _step_channel(
	players: Array[AudioStreamPlayer],
	gains: Array[float],
	targets: Array[float],
	step: float,
	duck_db: float
) -> void:
	for i in 2:
		var g := move_toward(gains[i], targets[i], step)
		gains[i] = g
		var p := players[i]
		if g <= STOP_EPS:
			p.volume_db = SILENT_DB
			if targets[i] <= STOP_EPS and (p.playing or p.stream_paused):
				p.stop()
				p.stream_paused = false
		else:
			if p.stream != null and not p.playing:
				p.stream_paused = false
				p.play()
			p.volume_db = linear_to_db(g) + duck_db


## Read-only diagnostic state snapshot for debugging and automated verification.
func snapshot() -> Dictionary:
	return {
		'region': _region,
		'state': _state,
		'owns_music': owns_music(),
		'muted': _muted,
		'dialogue': _dialogue,
		'voiced': _voiced,
		'music_duck_db': _music_duck_db,
		'music_duck_target': _music_duck_target,
		'amb_duck_db': _amb_duck_db,
		'music_asset': _music_asset_ids[_music_slot] if _music_targets[_music_slot] > STOP_EPS else '',
		'ambience_asset': _amb_asset_ids[_amb_slot] if _amb_targets[_amb_slot] > STOP_EPS else '',
		'music_gains': _music_gains.duplicate(),
		'music_targets': _music_targets.duplicate(),
		'amb_gains': _amb_gains.duplicate(),
		'amb_targets': _amb_targets.duplicate(),
		'music_playing': [_music_players[0].playing, _music_players[1].playing] if _initialized else [false, false],
		'music_paused': [_music_players[0].stream_paused, _music_players[1].stream_paused] if _initialized else [false, false],
		'amb_playing': [_amb_players[0].playing, _amb_players[1].playing] if _initialized else [false, false],
		'amb_paused': [_amb_players[0].stream_paused, _amb_players[1].stream_paused] if _initialized else [false, false],
		'loaded_streams': _streams.size(),
		'loaded_cues': _cues.size(),
	}
