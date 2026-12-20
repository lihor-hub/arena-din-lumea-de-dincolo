extends AudioStreamPlayer

# Only the selected Ogg clip is held in memory. Caption aliases never pick a different voice.
const BANK := 'res://sounds/ro.bank'
static var roles: Variant = JSON.parse_string(FileAccess.get_file_as_string('res://sounds/voice-roles.json'))
var bank:FileAccess
var index:Dictionary={}
var bank_id: String
var start:=0
var envelope:=''
var actor:Node3D

func _ready() -> void:
	playback_type=AudioServer.PLAYBACK_TYPE_STREAM
	finished.connect(_rest)
	bank=FileAccess.open(BANK,FileAccess.READ)
	if bank:
		var header=JSON.parse_string(bank.get_line())
		if header is Dictionary and header.get('format')==2:
			index=header.clips
			bank_id=header.id
			start=bank.get_position()
	if index.is_empty(): push_warning('Pachetul de voci lipsește sau este incompatibil. Subtitrările rămân active.')

static func role(speaker: String) -> String:
	return roles.get(speaker,speaker) if roles is Dictionary else speaker

static func clip_key(speaker: String, words: String) -> String:
	return (role(speaker)+'\u001f'+words).sha256_text()

func prepare(speaker: String,words: String,person: Node3D,muted: bool) -> void:
	clear()
	var entry:Array=index.get(clip_key(speaker,words),[])
	if entry.is_empty():
		push_warning('Replică fără înregistrare: '+words.left(40))
		return
	var part := int(entry[3])
	var source := bank if part==0 else FileAccess.open('res://sounds/ro-%d.bank'%part,FileAccess.READ)
	if not source or (part!=0 and source.get_buffer(65).get_string_from_ascii()!=(bank_id+'\n')):
		push_warning('Parte lipsă sau incompatibilă în pachetul de voci: %d.'%part)
		return
	var offset := (start if part==0 else source.get_position())+int(entry[0])
	var length := int(entry[1])
	if offset<0 or length<=0 or offset+length>source.get_length(): return
	source.seek(offset)
	stream=AudioStreamOggVorbis.load_from_buffer(source.get_buffer(length))
	if not stream: return
	envelope=entry[2]
	actor=person
	if muted: _rest()
	else: replay()

func replay() -> void:
	if not stream: return
	stop()
	if is_instance_valid(actor): actor.speak(true)
	play()

func _process(_dt:float) -> void:
	if not is_instance_valid(actor) or not playing: return
	var frame:=int(get_playback_position()*25)
	actor.speech_open=(envelope.unicode_at(frame)-48)/9.0 if frame>=0 and frame<envelope.length() else 0.0

func _rest() -> void:
	if is_instance_valid(actor):
		actor.speech_open=-1.0
		actor.speak(false)

func silence() -> void:
	stop()
	_rest()

func clear() -> void:
	silence()
	actor=null
	stream=null
	envelope=''
