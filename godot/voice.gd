extends AudioStreamPlayer

# Only the selected Ogg clip is held in memory. The subtitle itself is its key.
const BANK := 'res://sounds/ro.bank'
var bank:FileAccess
var index:Dictionary={}
var start:=0
var envelope:=''
var actor:Node3D

func _ready() -> void:
	playback_type=AudioServer.PLAYBACK_TYPE_STREAM
	finished.connect(_rest)
	bank=FileAccess.open(BANK,FileAccess.READ)
	if bank:
		var header=JSON.parse_string(bank.get_line())
		if header is Dictionary: index=header
		start=bank.get_position()
	if index.is_empty(): push_warning('Lipsește pachetul de voci. Subtitrările rămân active.')

func prepare(words:String,person:Node3D,muted:bool) -> void:
	clear()
	var entry:Array=index.get(words.sha256_text(),[])
	if entry.is_empty():
		push_warning('Replică fără înregistrare: '+words.left(40))
		return
	var part := int(entry[3]) if entry.size()>3 else 0
	var source := bank if part==0 else FileAccess.open('res://sounds/ro-%d.bank'%part,FileAccess.READ)
	if not source:
		push_warning('Lipsește partea %d din pachetul de voci.'%part)
		return
	source.seek((start if part==0 else 0)+int(entry[0]))
	stream=AudioStreamOggVorbis.load_from_buffer(source.get_buffer(int(entry[1])))
	if not stream: return
	envelope=entry[2]
	actor=person
	if muted: _rest()
	else: replay()

func replay() -> void:
	if not stream: return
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
