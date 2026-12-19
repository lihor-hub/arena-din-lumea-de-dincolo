extends RefCounted
## Pure-data catalog for regional scores, ambience beds, combat loops, and gameplay cues.
## Kept as GDScript constants (no JSON) so Godot's `all_resources` export packs everything
## cleanly for Linux, Windows, and single-threaded Web Compatibility builds.

const ASSETS_DIR := 'res://score/assets/'
const REGIONS := ['court', 'copper', 'glass', 'beyond']
const STATES := ['inactive', 'explore', 'activity', 'menu', 'combat', 'stillness']

# Stream assets: asset_id -> {file, loop, seconds, kind}
const STREAMS := {
	'court_music': {'file': 'court_music.wav', 'loop': true, 'seconds': 12.80, 'kind': 'music', 'region': 'court'},
	'copper_music': {'file': 'copper_music.wav', 'loop': true, 'seconds': 12.00, 'kind': 'music', 'region': 'copper'},
	'glass_music': {'file': 'glass_music.wav', 'loop': true, 'seconds': 13.60, 'kind': 'music', 'region': 'glass'},
	'beyond_music': {'file': 'beyond_music.wav', 'loop': true, 'seconds': 14.40, 'kind': 'music', 'region': 'beyond'},
	'court_ambience': {'file': 'court_ambience.wav', 'loop': true, 'seconds': 8.00, 'kind': 'ambience', 'region': 'court'},
	'copper_ambience': {'file': 'copper_ambience.wav', 'loop': true, 'seconds': 8.00, 'kind': 'ambience', 'region': 'copper'},
	'glass_ambience': {'file': 'glass_ambience.wav', 'loop': true, 'seconds': 8.40, 'kind': 'ambience', 'region': 'glass'},
	'beyond_ambience': {'file': 'beyond_ambience.wav', 'loop': true, 'seconds': 8.80, 'kind': 'ambience', 'region': 'beyond'},
	'court_clash': {'file': 'court_clash.wav', 'loop': true, 'seconds': 7.68, 'kind': 'combat', 'region': 'court'},
	'copper_clash': {'file': 'copper_clash.wav', 'loop': true, 'seconds': 7.68, 'kind': 'combat', 'region': 'copper'},
	'glass_clash': {'file': 'glass_clash.wav', 'loop': true, 'seconds': 7.80, 'kind': 'combat', 'region': 'glass'},
	'beyond_clash': {'file': 'beyond_clash.wav', 'loop': true, 'seconds': 8.00, 'kind': 'combat', 'region': 'beyond'},
}

# Linear mix gains per region: {explore, combat, ambience, combat_ambience, stillness_ambience}
const REGION_MIX := {
	'court': {
		'explore': 0.34,          # ~ -9.4 dB watchful E Phrygian town bed
		'combat': 0.39,           # ~ -8.2 dB taut civic standoff
		'ambience': 0.16,         # ~ -15.9 dB courtyard air & eaves drips
		'combat_ambience': 0.08,  # tucked during combat
		'stillness_ambience': 0.12,
	},
	'copper': {
		'explore': 0.35,          # ~ -9.1 dB grounded D Dorian bronze & caval
		'combat': 0.40,           # ~ -8.0 dB driving foundry/levee clash
		'ambience': 0.19,         # ~ -14.4 dB sluice floodwater & reeds
		'combat_ambience': 0.10,
		'stillness_ambience': 0.14,
	},
	'glass': {
		'explore': 0.30,          # ~ -10.5 dB crystalline sparse ridge score
		'combat': 0.38,           # ~ -8.4 dB sharp 5-beat ridge tension
		'ambience': 0.21,         # ~ -13.6 dB Nefârtatul ridge wind & frost
		'combat_ambience': 0.11,
		'stillness_ambience': 0.15,
	},
	'beyond': {
		'explore': 0.32,          # ~ -9.9 dB intimate C# Dorian shadow of home
		'combat': 0.39,           # ~ -8.2 dB solemn Zmeu/bell-rope standoff
		'ambience': 0.18,         # ~ -14.9 dB inverted well & hushed twilight
		'combat_ambience': 0.09,
		'stillness_ambience': 0.13,
	},
}

# State multipliers applied on top of region gains (linear scale for music / ambience)
const STATE_SCALE := {
	'inactive': {'music': 0.0, 'ambience': 0.0},
	'explore': {'music': 1.0, 'ambience': 1.0},
	'activity': {'music': 0.67, 'ambience': 0.92},   # ~ -3.5 dB on puzzle boards
	'menu': {'music': 0.60, 'ambience': 0.85},       # ~ -4.4 dB on map/journal/pause
	'combat': {'music': 1.0, 'ambience': 1.0},       # uses combat & combat_ambience levels
	'stillness': {'music': 0.0, 'ambience': 1.0},    # eerie silence: zero music, hushed ambience
}

# One-shot gameplay feedback cues: cue_id -> [file, volume_db, pitch_jitter, min_interval_sec]
const CUES := {
	'bell_life': ['bell_life.wav', -5.5, 0.0, 0.12],
	'bell_death': ['bell_death.wav', -5.0, 0.0, 0.12],
	'bell_covenant': ['bell_covenant.wav', -5.0, 0.0, 0.12],
	'bell_absent': ['bell_absent.wav', -4.8, 0.0, 0.12],
	'clue_found': ['clue_found.wav', -7.0, 0.015, 0.08],
	'seal_stamp': ['seal_stamp.wav', -6.2, 0.025, 0.06],
	'board_step': ['board_step.wav', -8.5, 0.045, 0.035],
	'board_warn': ['board_warn.wav', -7.2, 0.025, 0.07],
	'portal_step': ['portal_step.wav', -7.5, 0.020, 0.14],
	'copper_forge': ['copper_forge.wav', -6.0, 0.030, 0.08],
	'glass_chime': ['glass_chime.wav', -6.8, 0.012, 0.08],
	'loom_shuttle': ['loom_shuttle.wav', -7.0, 0.035, 0.06],
}

# Semantic aliases for callers that prefer intent-based names
const FEEDBACK_ALIASES := {
	'life': 'bell_life',
	'death': 'bell_death',
	'covenant': 'bell_covenant',
	'absent': 'bell_absent',
	'clue': 'clue_found',
	'seal': 'seal_stamp',
	'step': 'board_step',
	'warn': 'board_warn',
	'portal': 'portal_step',
	'forge': 'copper_forge',
	'counterplay': 'copper_forge',
	'mirror': 'glass_chime',
	'light': 'glass_chime',
	'loom': 'loom_shuttle',
}

# Story pages whose emotional weight calls for eerie silence (music fades out; hushed air stays)
const STILLNESS_EVENTS := {
	'court.belfry': true,
	'court.pen': true,
	'court.vochita': true,
	'copper.return': true,
	'glass.luca': true,
	'beyond.name': true,
	'beyond.vigil': true,
	'beyond.lucaafter': true,
}

# Modes where regional music/ambience must stay inactive so title/valley/omen stay clean
const INACTIVE_MODES := {
	'title': true,
	'slots': true,
	'confirm': true,
	'create': true,
	'omen': true,
	'ending': true,
}

const ACTIVITY_MODES := {
	'court_story': true,
	'court_activity': true,
	'bell_activity': true,
}

const MENU_MODES := {
	'map': true,
	'journal': true,
	'bells_journal': true,
	'forest_notes': true,
	'inventory': true,
	'talents': true,
	'weapons': true,
	'skills': true,
	'pause': true,
	'help': true,
	'bell_retry': true,
}

# Direct resolution-event to cue mapping for Campaign.bell_resolved(id, answer)
const RESOLUTION_CUES := {
	'court.belfry': 'bell_death',
	'court.register': 'clue_found',
	'court.font': 'clue_found',
	'court.habits': 'clue_found',
	'court.painting': 'clue_found',
	'court.cradle': 'loom_shuttle',
	'copper.convoy': 'copper_forge',
	'copper.braces': 'copper_forge',
	'copper.sluice': 'copper_forge',
	'copper.forge': 'copper_forge',
	'copper.cast': 'copper_forge',
	'copper.sheet': 'clue_found',
	'copper.cup': 'clue_found',
	'copper.zmeu': 'clue_found',
	'copper.trail': 'clue_found',
	'copper.lucanote': 'clue_found',
	'copper.brothers': 'clue_found',
	'copper.petru': 'clue_found',
	'glass.reflection': 'glass_chime',
	'glass.ascent': 'glass_chime',
	'glass.luca': 'glass_chime',
	'glass.signal': 'glass_chime',
	'glass.ledger': 'clue_found',
	'glass.cairn': 'clue_found',
	'glass.shift': 'clue_found',
	'glass.tally': 'clue_found',
	'beyond.well': 'clue_found',
	'beyond.wall': 'clue_found',
	'beyond.table': 'loom_shuttle',
	'beyond.name': 'loom_shuttle',
	'beyond.spindle': 'loom_shuttle',
	'beyond.life': 'bell_life',
	'beyond.death': 'bell_death',
	'beyond.bell': 'bell_covenant',
	'beyond.parley': 'bell_covenant',
	'beyond.vigil': 'bell_absent',
}


static func stream_path(asset_id: String) -> String:
	if not STREAMS.has(asset_id):
		return ''
	return ASSETS_DIR + str(STREAMS[asset_id].file)


static func cue_path(cue_id: String) -> String:
	if not CUES.has(cue_id):
		return ''
	return ASSETS_DIR + str(CUES[cue_id][0])


static func all_asset_paths() -> Array[String]:
	var paths: Array[String] = []
	for id in STREAMS:
		paths.append(stream_path(id))
	for id in CUES:
		paths.append(cue_path(id))
	return paths


static func resolve_cue_alias(name: String) -> String:
	var key := name.strip_edges().to_lower()
	if CUES.has(key):
		return key
	return str(FEEDBACK_ALIASES.get(key, ''))


static func music_asset(region_id: String, state: String) -> String:
	if region_id not in REGIONS:
		return ''
	if state == 'combat':
		return region_id + '_clash'
	if state in ['explore', 'activity', 'menu']:
		return region_id + '_music'
	return ''


static func ambience_asset(region_id: String, state: String) -> String:
	if region_id not in REGIONS or state == 'inactive':
		return ''
	return region_id + '_ambience'


static func cue_for_resolution(id: String, answer: int, data: Dictionary = {}) -> String:
	if id == 'valley.oath':
		if answer == 2:
			return 'bell_covenant'
		if answer == 1:
			return 'bell_death'
		return 'bell_absent'
	if id == 'copper.cast':
		var obste: int = int(data.get('bells', {}).get('events', {}).get('copper.obste', -1))
		if obste == 0:
			return 'bell_death'
		if obste == 2:
			return 'bell_covenant'
		return 'copper_forge'
	if RESOLUTION_CUES.has(id):
		return str(RESOLUTION_CUES[id])
	return 'seal_stamp'
