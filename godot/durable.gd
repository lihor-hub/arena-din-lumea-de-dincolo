extends RefCounted
## Web save journal. Godot Web keeps user:// in memory and copies it to IndexedDB asynchronously, so a
## reload or tab close a few frames after a save can roll the slot back. After every successful file
## write, the same text is also stored synchronously in localStorage and read back. On load, the copy
## with the higher `rev` wins (the file wins ties); unreadable or invalid copies are ignored, never deleted.
## A file that IndexedDB restores with a modification time later than its journal entry was written by
## a writer that does not journal (an older build still open in another tab), so the file wins then.
## Native builds have no journal and use the files unchanged.

const PREFIX := 'godot:ArenaDincolo:journal:'
const MAX_REV := 9007199254740991
## Tests replace localStorage with a Dictionary; null means the browser (or nothing on native).
static var backend: Variant = null
static var last_write_ok := true

static func active() -> bool:
	return backend is Dictionary or OS.has_feature('web')

static func parse_json(raw: String) -> Variant:
	if raw.is_empty(): return null
	var json := JSON.new()
	return json.data if json.parse(raw)==OK else null

static func _raw(path: String) -> String:
	if backend is Dictionary: return str(backend.get(path,''))
	if not OS.has_feature('web'): return ''
	var value: Variant = JavaScriptBridge.eval('(function(k){try{var v=localStorage.getItem(k);return v===null?"":v}catch(e){return ""}})(%s)'%JSON.stringify(PREFIX+path),true)
	return value if value is String else ''

## The journal entry {t: seconds, text: String}, or {} when absent or unreadable.
static func entry(path: String) -> Dictionary:
	var raw := _raw(path)
	if raw.is_empty(): return {}
	var e: Variant = parse_json(raw)
	if not e is Dictionary or not e.get('text') is String or typeof(e.get('t')) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(e.t) or e.t<0: return {}
	return e

static func read(path: String) -> String:
	return entry(path).get('text','')

## JavaScriptBridge.eval returns a JS boolean as int 1/0 (Godot 4.5), or null if the script throws. Comparing that
## int with `true` stops the function: with a script error in debug exports, silently in release exports.
static func flag(value: Variant) -> bool:
	return typeof(value) in [TYPE_BOOL,TYPE_INT] and int(value)==1

## Returns true only if the browser reads back exactly the entry just stored.
static func write(path: String, text: String) -> bool:
	var now := Time.get_unix_time_from_system()
	var stamp := now
	if FileAccess.file_exists(path):
		var mtime := float(FileAccess.get_modified_time(path))
		if mtime<=now+86400.0: stamp=maxf(stamp,mtime)
	var prev := entry(path)
	if not prev.is_empty():
		var prev_t := float(prev.t)
		if prev_t<=now+86400.0: stamp=maxf(stamp,prev_t)
	var raw := JSON.stringify({'t':stamp,'text':text})
	if backend is Dictionary:
		backend[path]=raw
		last_write_ok=true
	elif OS.has_feature('web'):
		var ok: Variant = JavaScriptBridge.eval('(function(k,t){try{localStorage.setItem(k,t);return localStorage.getItem(k)===t}catch(e){return false}})(%s,%s)'%[JSON.stringify(PREFIX+path),JSON.stringify(raw)],true)
		last_write_ok=flag(ok)
		if not last_write_ok: push_warning('Jurnalul salvării nu a putut fi scris: '+path)
	return last_write_ok

## How exposed the last write is to a reload. 0: the journal has it (always, on native). 1: the journal refused it, so
## only the slower IndexedDB copy is left. 2: there is no IndexedDB either, so user:// lives only in memory.
## The engine checks IndexedDB once, at startup; a later IndexedDB failure still reads as 1.
static func risk() -> int:
	return 0 if last_write_ok else 1 if OS.is_userfs_persistent() else 2

static func exists(path: String) -> bool:
	return FileAccess.file_exists(path) or not read(path).is_empty()

## The journal text, unless the file was rewritten after it by a writer without a journal.
static func current(path: String) -> String:
	var e := entry(path)
	if e.is_empty(): return ''
	if FileAccess.file_exists(path) and FileAccess.get_modified_time(path)>float(e.t)+1.0: return ''
	return e.text

## Revision of a parsed JSON save: 0 for older saves without one, -1 when unusable.
static func rev_of(d: Variant) -> int:
	if not d is Dictionary: return -1
	var rev: Variant=d.get('rev',0)
	if typeof(rev) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(rev) or rev<0 or rev>MAX_REV or int(rev)!=rev: return -1
	return int(rev)

## Save texts to consider for a slot: the file first, so it wins a tie.
static func sources(path: String) -> Array[String]:
	var found: Array[String]=[]
	if FileAccess.file_exists(path): found.append(FileAccess.get_file_as_string(path))
	if active(): found.append(current(path))
	return found

## Next revision for a slot, above everything this tab or another tab has stored.
static func next_rev(path: String, now: Dictionary) -> int:
	var rev := maxi(rev_of(now),0)
	var texts := sources(path)
	texts.append(read(path))
	for text in texts:
		if not text.is_empty(): rev=maxi(rev,rev_of(parse_json(text)))
	return mini(rev+1,MAX_REV)

## Revision of a ConfigFile: 0 when absent, -1 when malformed.
static func config_rev(cfg: ConfigFile) -> int:
	if not cfg.has_section_key('journal','rev'): return 0
	var rev: Variant=cfg.get_value('journal','rev')
	if typeof(rev) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(rev) or rev<0 or rev>MAX_REV or int(rev)!=rev: return -1
	return int(rev)

static func save_config(cfg: ConfigFile, path: String) -> Error:
	var had_rev := cfg.has_section_key('journal','rev')
	var prev_rev: Variant = cfg.get_value('journal','rev') if had_rev else null
	if active():
		var rev := maxi(config_rev(cfg),0)
		var disk := ConfigFile.new()
		if disk.load(path)==OK: rev=maxi(rev,config_rev(disk))
		var stored := ConfigFile.new()
		var text := read(path)
		if not text.is_empty() and stored.parse(text)==OK: rev=maxi(rev,config_rev(stored))
		cfg.set_value('journal','rev',mini(rev+1,MAX_REV))
	var err := cfg.save(path)
	if err!=OK:
		if active():
			if had_rev: cfg.set_value('journal','rev',prev_rev)
			else:
				cfg.erase_section_key('journal','rev')
				if cfg.has_section('journal') and cfg.get_section_keys('journal').is_empty(): cfg.erase_section('journal')
		return err
	if active(): write(path,cfg.encode_to_text())
	return err

static func load_config(cfg: ConfigFile, path: String) -> Error:
	var err := cfg.load(path)
	if not active(): return err
	var text := current(path)
	var stored := ConfigFile.new()
	if text.is_empty() or stored.parse(text)!=OK: return err
	var stored_rev := config_rev(stored)
	if stored_rev<0: return err
	if err==OK and stored_rev<=config_rev(cfg): return err
	cfg.clear()
	return cfg.parse(text)
