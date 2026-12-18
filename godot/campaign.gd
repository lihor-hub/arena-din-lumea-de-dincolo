extends Node

const Journey = preload('res://journey.gd')
const Tale = preload('res://tale.gd')
const Threads = preload('res://threads.gd')
const Atlas = preload('res://atlas.gd')
const Secrets = preload('res://secrets.gd')
const ROOMS := {'toader':'Casa judelui','forge':'Atelierul lui Manea','manor':'Sala boierească'}
const Echoes = preload('res://echoes.gd')
const Outfit = preload('res://outfit.gd')
const Valley = preload('res://valley.gd')
const Folio = preload('res://folio.gd')
const Duel = preload('res://duel.gd')
const Sound = preload('res://soundscape.gd')
const CLASSES := ['Mai multă viață și lovituri mai puternice.','Pași iuți, tăieturi ușoare și săgeți de la distanță (U).','Scut magic mai trainic și mană din belșug.']
const BENEFITS := ['+5 la tăietură, +7 la lovitura grea','+12 viață și gardă mai rezistentă','+16 mană și scut mai ieftin']
const DYERS := {
	'hamlet':['Dochia, țesătoarea','În cătun vopsim lâna cu foi de ceapă. La umbră pare rugină, dar scoate-o în soare și lucește ca arama de pe turlă.'],
	'market':['Sima, negustorul','Am adus vopseaua asta de la Dunăre, pe fundul unei lăzi cu sare. Îți las un dram, să porți cu tine culoarea apei.'],
	'bailey':['Oprea, străjerul','La schimbul de seară, ne pierdem în umbra zidului. Straiele ni le vopsim cu boabe de soc. Ia și tu culoarea străjii.']
}
const GREETINGS := {
	'glade':'Un corn de cerb atârnă de poartă. Dincolo de ea, cărarea se pierde între fagi.',
	'lodge':'Pe pragul casei stau două perechi de opinci. Una e de copil.',
	'ruin':'Pe ușile de stejar, două mâini cioplite în lemn. Una albă, cealaltă neagră.',
	'well':'Pe cumpănă, cineva a scrijelit cu un cui: „Din apă și din lut.”',
	'dance':'Iarba a crescut de un cot în jurul cercului. Înăuntru nu se vede nicio urmă de pas.',
	'lake':'Lacul oglindește cerul, dar în apă sunt două luni.',
	'roots':'Rădăcinile stejarului strâng la piept o piatră despicată în două.',
	'altar':'Pe o lespede e o urmă de palmă. Pe cealaltă, un pumn strâns.',
	'pass':'Lângă potecă, un semn cioplit în lemn arată drumul către stână.',
	'sheep':'Dinspre țarc se aude o talangă. Câinii au ridicat capul, dar nu latră.',
	'hollow':'Două jumătăți ale aceluiași fag. Sub coajă se vede urma neagră a fulgerului.',
	'hermit':'De aici pot vedea până la pod, când se ridică negura.',
	'crest':'Vântul suflă dinspre mănăstire. Cât vezi cu ochii, numai culmi împădurite.',
	'abbey':'Ai urcat mult. Odihnește-te o clipă sub streașină, înainte să te întorci în vale.',
	'mill':'Safta cerne făina. Pe lemnul zăgazului se mai văd trei dâre de cenușă.',
	'spring':'Sub streașină atârnă un ulcior. Neagu îți arată unde izvorul se împarte în trei.',
	'shrine':'Ana ascultă talăngile din vale. Sub icoană, cineva a pus un fir de lână.',
	'watch':'Dinu veghează hotarul, cu mâna pe făclie. Peste munte se zărește Poarta de Aramă.',
	'square':'La Sânziene, sătenii se strâng în jurul clopotului. Nimeni nu mai știe când a tăcut ultima oară.',
	'toader':'De pe pod se văd bine și satul, și drumul dintre brazi. Ia seama la pașii tăi!',
	'bridge':'Apa se izbește de piatră. Dinspre munte vine miros de fum.',
	'grave':'Un fir de busuioc leagă două cruci. Vântul trece fără să-l clatine.',
	'manor':'Pe treptele conacului au rămas urme de noroi. Niciun cal în grajd.',
	'cart':'Pe drumul de căruță se văd făgașe adânci, de parcă în car ar fi încăput tot muntele.',
	'fort':'De pe zidurile cetății, străjerii numără focurile aprinse în vale.',
	'ilinca':'Ține minte ce auzi aici. Nu toate poveștile ajung întregi în sat.',
	'nest':'Printre pene lucește ceva. E doar o picătură de rouă.',
	'ravine':'Pământul frige sub tălpi. Din adânc se aude un gâfâit prelung.',
	'gate':'Pe aramă, două mâini țin același fir împletit.',
	'throne':'Glasul tău se întoarce din adânc. Ecoul pare al altcuiva.',
	'ruts':'Șanțurile din drum se pierd în desiș. Câteva boabe de grâu sclipesc în noroi.',
	'plume':'Trei pene aurii se clatină pe piatră, deși vântul s-a oprit.',
	'ford':'O voce se aude sub luciul apei. Rostul ei îl știe Ilinca.'
}
var story := Journey.new()
var valley := Valley.new()
var ui := Folio.new()
var audio := Sound.new()
var voice:=preload('res://voice.gd').new()
var replay_button:Button
var revel:=preload('res://revel.gd').new()
var duel: Duel
var mode := ''
var slot := Journey.SLOT
var has_save := false
var muted := false
var editor_name: LineEdit
var saved_pose := Transform3D.IDENTITY
var last_save := Vector3.ZERO
var timer := 0.0
var duel_paused := false
var forging := false
var choice_page := false
var mountain_page:=false
var forest_page:=false
var oath_page:=false
const Workshop=preload('res://workshop.gd')
const Smith=preload('res://smith.gd')
var woodsong:=preload('res://woodsong.gd').new()
var return_to_title := false
var echoes: Echoes
const PREFS:='user://controls.cfg'
const SLOTS:=[Journey.SLOT,'user://juramant-2.json','user://juramant-3.json']
var settings:=ConfigFile.new()
var sensitivity:=1.0
var invert:=false
var free_cursor:=false
var drag_start := Vector2.ZERO
var drag_button := 0
var rotating := false
var door_button:Button
var inspect_button:Button
var investigating:=''

func _ready() -> void:
	if settings.load(PREFS)==OK:
		sensitivity=clampf(float(settings.get_value('camera','speed',1.0)),.25,2.5)
		invert=settings.get_value('camera','invert',false)==true
		free_cursor=settings.get_value('camera','free',false)==true
		if slot==Journey.SLOT: slot=SLOTS[clampi(int(settings.get_value('hero','slot',0)),0,2)]
	add_child(audio)
	add_child(voice)
	add_child(woodsong)
	add_child(revel)
	add_child(valley)
	valley.build(story)
	valley.hunt.cue.connect(audio.cue)
	valley.hunt.cleared.connect(_quarry_down)
	valley.hunt.retreated.connect(_retreat)
	valley.footstep.connect(func(): audio.cue('step'))
	valley.arrival.connect(func(): audio.cue('select'))
	add_child(ui)
	_title()

func _exit_tree() -> void:
	if is_instance_valid(valley) and not valley.is_inside_tree(): valley.free()

func _screen(next: String) -> void:
	voice.clear()
	replay_button=null
	valley.conversation.finish(valley)
	mode=next
	_sync_mouse()
	drag_button=0
	ui.visible=true
	if next in ['title','create','inventory','duel']: audio.water(0)
	valley.active=next in ['walk','room','hunt']
	if not valley.active and next!='map': valley.route.clear()
	choice_page=false
	mountain_page=false
	forest_page=false
	oath_page=false
	ui.clear()
	if next=='title': _camera_hint()

func _camera_hint() -> void:
	ui.text('Trage cu mouse-ul pentru a roti   ·   Rotiță pentru zoom',617,655,640,45,17,ui.BONE,false,true)

func _title() -> void:
	_screen('title')
	revel.feast(false)
	audio.score('silent')
	var existing := Journey.new()
	has_save=existing.resume(slot)
	if has_save: story=existing
	valley.summer.restore(valley,story)
	valley.set_portrait(true)
	Outfit.dress(valley.hero.body,story.data)
	ui.box(57,60,547,595)
	ui.text('A R E N A   D I N   L U M E A   D E   D I N C O L O',82,95,497,32,16,ui.GOLD,false,true)
	ui.text('Jurământul celor\nTrei Clopote',77,145,507,152,59,ui.BONE,true,true)
	ui.text('În ajun de Sânziene, satul joacă în jurul\nfocului. La miezul nopții trebuie să bată\ntrei clopote. Dar dacă unul tace?',95,305,470,104,21,ui.FADED,true,true)
	if has_save:
		ui.button('Continuă   ·   '+story.data.name,101,439,460,_begin,true)
		ui.button('Erou nou',101,501,460,_new_hero)
	else:
		ui.button('Creează-ți eroul',101,439,460,_new_hero,true)
		ui.button('Cum se joacă',101,501,460,_help)
	ui.button('Salvări   ·   Locul '+str(SLOTS.find(slot)+1),101,564,460,_slots,false,42)
	if not has_save and FileAccess.file_exists(slot):
		ui.text('Salvarea nu a putut fi citită.',85,610,491,34,16,ui.FADED,false,true)

func _slots() -> void:
	_screen('slots')
	ui.open_panel('Alege salvarea','Trei locuri independente')
	for i in SLOTS.size():
		var save:=Journey.new()
		var title:='Liber'
		if save.resume(SLOTS[i]): title=save.data.name+'   ·   '+Outfit.STYLES[save.data.style]
		elif FileAccess.file_exists(SLOTS[i]): title='Salvare necitită'
		ui.button(str(i+1)+'   ·   '+title,91,197+i*85,456,_select_slot.bind(i),slot==SLOTS[i])
	ui.button('Înapoi',91,578,456,_title)

func _select_slot(i:int) -> void:
	slot=SLOTS[i]
	settings.set_value('hero','slot',i)
	settings.save(PREFS)
	story=Journey.new()
	valley.set_task(story)
	_title()

func _new_hero() -> void:
	if has_save or FileAccess.file_exists(slot):
		_screen('confirm')
		ui.open_panel('Un alt drum','Salvare locală')
		ui.text('Când pornești cu un erou nou, salvarea veche va fi înlocuită. Vrei să continui?',91,200,455,152,24,ui.BONE,true)
		ui.button('Creează un erou',91,407,455,_create,true)
		ui.button('Înapoi',91,473,455,_title)
	else: _create()

func _create() -> void:
	story=Journey.new()
	valley.set_task(story)
	_creator()

func _creator() -> void:
	_screen('create')
	var d := story.data
	Outfit.dress(valley.hero.body,d)
	ui.open_panel('Alege-ți eroul','Înainte de plecare')
	_camera_hint()
	editor_name=ui.input_name(d.name)
	editor_name.text_changed.connect(func(value): story.data.name=value)
	editor_name.text_submitted.connect(func(_value): _begin())
	ui.text('Meșteșug',91,230,453,36,19,ui.GOLD)
	ui.button('‹     '+Outfit.STYLES[d.style]+'     ›',91,274,456,_cycle_style)
	ui.text(CLASSES[d.style],91,329,459,60,18,ui.BONE)
	ui.text('Culoarea straielor',91,401,455,33,19,ui.GOLD)
	for i in 4:
		var dye := ui.button(Outfit.COLORS[i],91+i*116,437,108,_cycle_coat.bind(i),false,46)
		dye.add_theme_stylebox_override('normal',ui.frame(Color(Outfit.COATS[i]),ui.GOLD if d.coat==i else ui.INK,3))
	ui.button('Păr: '+Outfit.HAIR[d.hair],91,494,222,_feature.bind('hair'),false,43)
	ui.button('Ten: '+Outfit.SKIN[d.skin],324,494,223,_feature.bind('skin'),false,43)
	ui.button('Mergi la hora de Sânziene',91,550,456,_begin,true)
	ui.button('Înapoi',91,611,456,_title,false,43)
	ui.button('Chip',671,595,142,_portrait_view.bind(true),false,42)
	ui.button('Ținută',1044,595,142,_portrait_view.bind(false),false,42)

func _portrait_view(close:bool) -> void:
	valley.recenter()
	if close:
		valley.portrait_yaw=.39
		valley.portrait_zoom=1.45

func _feature(key:String) -> void:
	story.data[key]=(story.data[key]+1)%3
	_creator()
	_portrait_view(true)

func _cycle_style() -> void:
	story.data.style=(story.data.style+1)%3
	_creator()
	_portrait_view(false)

func _cycle_coat(i:int) -> void:
	story.data.coat=i
	_creator()
	_portrait_view(false)

func _begin() -> void:
	if mode=='create':
		story.data.name=story.data.name.strip_edges().left(20)
		if story.data.name.is_empty(): story.data.name='Toma'
	valley.hero.position=valley.ground.surface(Vector3(story.data.x,0,story.data.z))
	valley.hunt.reset_run(story.data.hunts)
	valley.yaw=0
	valley.pitch=valley.DEFAULT_PITCH
	valley.zoom=5.2
	valley.set_task(story)
	if story.in_prologue() and story.data.eve>0 and story.goal()=='square':
		var offset:Vector3=valley.hero.position-valley.villagers.child.position
		valley.yaw=atan2(offset.x,offset.z)
		valley.zoom=3.4
	if not valley.can_walk(valley.hero.position): valley.hero.position=Journey.START
	valley.set_portrait(false)
	Outfit.dress(valley.hero.body,story.data)
	_walk('Mouse: privește în jur   ·   Alt: cursor liber   ·   Spațiu: urmează drumul' if not story.task().is_empty() else 'Bine ai revenit la sărbătoare!')
	_save()
	if not story.in_prologue(): audio.cue('bell')

func _walk(note: String='') -> void:
	var from_map:=mode=='map'
	_screen('walk')
	ui.play_hud(story.tracked(),story.data.gold,_pause,_journal,_map)
	door_button=ui.button('',22,124,345,_enter,true,43)
	door_button.hide()
	if not story.mountain_task().is_empty():
		ui.button('P   ·   Înapoi în vale' if story.data.tracking else 'P   ·   Dincolo de vale',22,175,250,_switch_path,false,40)
	if not story.forest_task().is_empty() or not story.oath_task().is_empty():
		var label:='Intră în codru' if story.oath_task().is_empty() else 'Fier și sânge'
		ui.button('B   ·   '+('Înapoi în vale' if story.data.woodland else label),22,221,250,_switch_forest,story.data.woodland,40)
	if not from_map: valley.set_task(story)
	valley.marker.visible=valley.show_marker
	valley.lens.current=true
	if not note.is_empty(): ui.toast(note)
	var dancing:bool=story.celebrating() or story.data.q>=19
	revel.feast(dancing)
	if dancing: audio.score('silent')
	else: audio.score('night' if story.in_prologue() or story.data.q in [15,16,17] else 'village')

func _draw_weapon() -> void:
	if story.in_prologue() or valley.legend.escort:
		ui.toast('Du-l pe Mihai acasă mai întâi.' if valley.legend.escort else 'Poți scoate arma după sărbătoare.')
		return
	valley.route.clear()
	valley.face_route=false
	valley.manual_velocity=Vector3.ZERO
	if not valley.hunt.set_drawn(true,story.data): return
	valley.marker.hide()
	valley.face_quarry()
	_hunt_screen()

func _hunt_screen() -> void:
	_screen('hunt')
	valley.hunt.set_paused(false)
	ui.hunt_hud(Smith.NAMES[story.data.arm])
	ui.track_hunt(valley,0)

func _rest_hunt() -> void:
	valley.hunt.set_paused(true)
	_screen('hunt_pause')
	ui.open_panel('Vânătoare','Luptă întreruptă')
	ui.text('Apropie-te și întoarce-te spre fiară. Lovește după ce atacul ei a trecut. Ca să pui arma în teacă, îndepărtează-te întâi.',91,177,456,160,20,ui.BONE)
	ui.button('Continuă',91,382,456,_hunt_screen,true)
	ui.button('Părăsește vânătoarea',91,465,456,_abandon)

func _abandon() -> void:
	valley.hunt.set_paused(false)
	valley.hunt.set_drawn(false,{},true)
	_retreat()

func _retreat() -> void:
	_walk('Te-ai retras din luptă. Apasă X când ești pregătit.')
	_save()

func _quarry_down(id:int) -> void:
	if id in story.data.hunts: return
	story.data.hunts.append(id)
	audio.cue('coin')
	if _save(): ui.toast('Vânătoare încheiată   ·   +20 XP   ·   +2 fier   ·   X: pune arma în teacă')
	else: ui.toast('Nu am putut salva vânătoarea.')

func _save() -> bool:
	last_save=valley.outside_pose.origin if valley.room else valley.hero.position
	if story.save(last_save,slot):
		has_save=true
		return true
	if mode in ['walk','room']: ui.toast('Nu am putut salva. Verifică spațiul disponibil.')
	return false

func _process(dt:float) -> void:
	var east:=smoothstep(27,48,valley.hero.position.x) if mode in ['walk','hunt','dialogue','map','journal','trial','forest_notes'] and not valley.room else 0.0
	var duck:=-11.0 if voice.playing else 0.0
	woodsong.mix_forest(east,smoothstep(74,108,valley.hero.position.x),muted,duck)
	audio.duck_db=move_toward(audio.duck_db,duck-east*14.0,dt*38)
	revel.duck_db=audio.duck_db
	if mode=='omen':
		if valley.summer.tick(valley,dt): _finish_omen()
		return
	if _can_orbit() and not get_viewport().gui_get_focus_owner() is LineEdit:
		var turn:=int(Input.is_key_pressed(KEY_C))-int(Input.is_key_pressed(KEY_Q))
		var tilt:=int(Input.is_key_pressed(KEY_PAGEDOWN))-int(Input.is_key_pressed(KEY_PAGEUP))
		if turn or tilt: valley.orbit(Vector2(turn,tilt*.55)*dt*2.35)
	if mode=='hunt':
		ui.track_hunt(valley,dt)
		return
	if mode=='room':
		var item:=valley.nearby
		inspect_button.disabled=item.is_empty()
		inspect_button.text='E · '+Secrets.ROOMS[valley.room_id][item][0] if not item.is_empty() else '1 – 3 · Alege un obiect'
		ui.age_toast(dt)
		return
	if mode!='walk': return
	var door:=valley.entrance()
	door_button.visible=not door.is_empty()
	if door_button.visible: door_button.text='T   ·   Intră: '+ROOMS[door]
	var p:=valley.hero.position
	var water:=minf(p.distance_to(Journey.SITES.mill),p.distance_to(Journey.SITES.spring))
	water=minf(water,minf(absf(p.z+7),p.distance_to(Journey.SITES.ford)))
	audio.water(1-smoothstep(1.0,8.0,water))
	var near: String=Journey.PLACES.get(valley.nearby,'')
	if not story.in_prologue() and valley.nearby in ['ruin','roots','altar']:
		var id:=['ruin','roots','altar'].find(valley.nearby)
		if id not in story.data.hunts: near+='    ·    X: '+Journey.Oath.HUNTS[id]
	if valley.nearby=='forge' and story.data.q==3: near='Vorbește cu Luca'
	ui.track(valley,Journey.PLACES[story.goal()],near,dt)
	timer+=dt
	if timer>=4:
		timer=0
		if last_save.distance_to(valley.hero.position)>.35: _save()

func _interact() -> void:
	var id := valley.nearby
	if id.is_empty():
		ui.toast('Apropie-te de un om sau de un loc de pe hartă.')
		return
	var mountain:=story.mountain_task()
	var forest:=story.forest_task()
	var oath:=story.oath_task()
	if id==oath.get('at',''):
		if oath.has('hunt') and oath.hunt not in story.data.hunts:
			ui.toast('X   ·   Scoate arma și caută fiara din apropiere.')
		else: _dialogue(oath)
	elif id==forest.get('at',''):
		_dialogue(forest)
	elif id==mountain.get('at',''):
		_dialogue(mountain)
	elif story.task().is_empty() and id=='square':
		_ending()
	elif id==story.task().get('at',''):
		story.data.tracking=false
		story.data.woodland=false
		if story.task().has('omen'):
			_screen('omen')
			audio.water(0)
			revel.feast(false)
			valley.summer.start(valley,ui)
			revel.omen()
		else: _dialogue(story.task())
	elif DYERS.has(id):
		var dye:int=Journey.DYES[id]
		_dialogue({'speaker':DYERS[id][0],'words':DYERS[id][1],'dye':dye},false)
	elif id=='forge':
		_inventory(true)
	else:
		_dialogue({'speaker':Journey.PLACES[id],'words':GREETINGS[id]},false)

func _finish_omen() -> void:
	valley.summer.finish(valley)
	revel.mute(true)
	revel.mute(muted)
	_advance()

func _dialogue(step:Dictionary, main:=true) -> void:
	_screen('dialogue')
	mountain_page=step.get('chapter','')=='Fagul despicat'
	forest_page=step.get('chapter','')=='Codrul care șoptește'
	oath_page=step.get('chapter','')=='Fier și sânge'
	valley.conversation.begin(valley,step.speaker,valley.nearby)
	if valley.conversation.actor:
		ui.box(-8,-10,1296,44,Color('0e0a17'))
		ui.box(-8,694,1296,40,Color('0e0a17'))
	ui.box(143,389,994,294)
	ui.text(step.speaker if step.speaker else Journey.PLACES[valley.nearby],181,405,884,48,32,ui.GOLD,true)
	var words:String=step.words
	if main and not mountain_page and not forest_page and not oath_page and story.data.q==10 and not story.in_arc() and story.data.choices.get('9')==0:
		words='Am primit și scrisoarea judelui. '+words
	ui.text(words,181,457,915,131,20 if words.length()>220 else 22,ui.BONE,true)
	if step.has('dye'):
		var learned:bool=bool(story.data.dyes & (1<<(step.dye-4)))
		var action: String='Îmbracă' if learned else 'Primește și îmbracă'
		ui.button(action+'   ·   '+Outfit.COLORS[step.dye],181,602,451,_learn_dye.bind(step.dye),true)
		ui.button('Nu acum',642,602,450,_walk)
	elif not main:
		ui.button('Înapoi',181,602,911,_walk,true)
	elif forest_page and story.data.forest==9:
		ui.button('Cântă ca să-l trezești   ·   Enter',181,602,911,_trial,true)
	elif step.has('trial'):
		ui.button('Începe proba   ·   Enter',181,602,911,_trial,true)
	elif step.has('choices'):
		choice_page=true
		for i in 2: ui.button(str(i+1)+'   '+step.choices[i],181+i*461,602,451,_advance.bind(i),i==0)
	elif step.has('boss'):
		ui.button('Înfruntă adversarul',181,602,451,_fight,true)
		ui.button('Nu încă',642,602,450,_walk)
	else:
		ui.button('Continuă   ·   Enter',181,602,911,_advance,true)
	_read_aloud(words)

func _read_aloud(words:String) -> void:
	voice.prepare(words,valley.conversation.actor,muted)
	if voice.stream:
		replay_button=ui.button('R   ·   Repetă',908,333,188,_repeat,false,44)
		replay_button.disabled=muted

func _repeat() -> void:
	if not muted: voice.replay()

func _trial() -> void:
	var song:=forest_page
	_screen('trial')
	forest_page=song
	echoes=Echoes.new()
	echoes.note.connect(audio.cue)
	echoes.solved.connect(_advance,CONNECT_ONE_SHOT)
	echoes.build(ui,'iele' if song else story.task().trial,_walk)

func _advance(answer:=0) -> void:
	if oath_page:
		story.advance_oath(answer)
		audio.cue('select' if story.data.woodland else 'bell')
		_walk(story.oath_task().title if story.data.woodland else 'Jurământul a fost pecetluit. Citește urmările în jurnal.')
		_save()
		return
	if forest_page:
		var step:=story.forest_task()
		if step.has('correct') and step.correct!=answer:
			_dialogue({'speaker':step.speaker,'words':step.retry},false)
			return
		story.advance_forest(answer)
		audio.cue('select' if story.data.woodland else 'bell')
		_walk(story.forest_task().title if story.data.woodland else 'Codrul care șoptește   ·   Mihai s-a întors acasă')
		_save()
		return
	if mountain_page:
		var gave_bronze:=choice_page and answer==0
		story.advance_mountain(answer)
		audio.cue('bell' if gave_bronze else 'select')
		_walk(story.tracked().title if story.data.tracking else 'Fagul despicat   ·   Poveste încheiată')
		_save()
		return
	var before: int=story.data.q
	var task := story.task()
	var prologue:=story.in_prologue()
	story.advance(answer)
	if prologue:
		_walk(story.task().title if story.in_prologue() else 'În zori   ·   De vorbă cu judele Toader')
		_save()
		return
	if task.has('correct'):
		if task.correct==answer:
			audio.cue('bell')
			_walk(story.task().title)
			_save()
		else:
			_dialogue({'speaker':task.speaker,'words':task.retry},false)
		return
	audio.cue('bell' if before in [5,9,14,18,19] else 'select')
	if story.task().is_empty():
		_save()
		_ending()
		return
	_walk('Luca s-a întors la fierărie.' if before==2 else story.task().title)
	_save()
	if before==3: _inventory(true)

func _fight() -> void:
	_save()
	_screen('duel')
	remove_child(valley)
	duel=Duel.new()
	duel.campaign=story.data.duplicate(true)
	duel.campaign.boss=story.task().boss
	duel.cue.connect(audio.cue)
	duel.resolved.connect(_after_duel,CONNECT_ONE_SHOT|CONNECT_DEFERRED)
	add_child(duel)
	Outfit.dress(duel.hero,story.data)
	audio.score('duel')

func _after_duel(won:bool) -> void:
	remove_child(duel)
	duel.queue_free()
	duel=null
	add_child(valley)
	if won:
		story.advance()
		_walk('Victorie! Ai primit 25 de galbeni.')
		audio.cue('coin')
	else:
		_walk('Te-ai retras. Poți încerca din nou când ești gata.')
	_save()

func _inventory(shop:=false) -> void:
	if not valley.portrait:
		saved_pose=valley.hero.transform
		valley.set_portrait(true)
	_screen('inventory')
	forging=shop
	var d := story.data
	ui.open_panel('Fierăria lui Manea' if shop else 'Echipament',d.name+'   ·   '+str(d.gold)+' de galbeni')
	_camera_hint()
	for i in 3:
		var own: bool=(d.owned&(1<<i))!=0
		var action := 'Scoate' if d[Outfit.GEAR[i]] else 'Pune'
		if not own: action='25 galbeni' if shop else 'La fierărie'
		var button := ui.button(Outfit.ITEMS[i]+'   ·   '+action,91,178+i*98,456,_equip.bind(i),own and d[Outfit.GEAR[i]]==1)
		button.add_theme_stylebox_override('disabled',ui.frame(Color('211e31'),Color('604d46')))
		button.disabled=not own and (not shop or d.gold<Outfit.COST[i])
		button.add_theme_color_override('font_disabled_color',ui.FADED)
		ui.text(BENEFITS[i],93,231+i*98,452,38,17,ui.FADED)
	ui.button('Straie   ·   '+Outfit.COLORS[d.coat],91,483,456,_change_dye)
	ui.text('Vopsele de descoperit: cătun, târg și curtea străjerilor.',91,535,460,38,15,ui.FADED)
	ui.button('Înapoi în vale',91,579,456,_close_inventory,true)
	ui.button('Însușiri   ·   %d XP'%Journey.experience(d),928,36,305,_talents)
	ui.button('Arme   ·   %d fier'%Smith.iron(d),928,98,305,Workshop.weapons.bind(self,d.arm))
	var points:=Smith.points(d,Journey.experience(d))
	ui.button('Învățături   ·   '+('1 punct' if points==1 else '%d puncte'%points),928,160,305,Workshop.skills.bind(self))

func _talents() -> void:
	_screen('talents')
	var xp:=Journey.experience(story.data)
	ui.open_panel('Însușiri','Nivelul %d   ·   %d XP'%[1+mini(4,floori(xp/50.0)),xp])
	ui.text('Primești experiență înaintând în povești. La fiecare 50 XP câștigi 5 suflu pe drum, până la nivelul 5.',91,165,456,107,20,ui.BONE)
	ui.text('Alege un dar pentru duel. Îl poți schimba înaintea luptei.' if xp>=50 else 'Mai ai nevoie de %d XP pentru primul dar.'%(50-xp),91,277,456,72,19,ui.AQUA)
	for i in Journey.TALENTS.size():
		var b:=ui.button(Journey.TALENTS[i],91,355+64*i,456,_talent.bind(i),story.data.talent==i)
		b.disabled=xp<50
	ui.button('Înapoi',91,582,456,_back_to_gear)

func _talent(i:int) -> void:
	if Journey.experience(story.data)<50: return
	story.data.talent=i
	_talents()
	if not story.save(saved_pose.origin,slot): ui.text('Nu am putut salva.',91,545,456,32,17,ui.GOLD)

func _back_to_gear() -> void:
	mode='inventory'
	_inventory(forging)

func _learn_dye(dye:int) -> void:
	story.data.dyes |= 1<<(dye-4)
	story.data.coat=dye
	Outfit.dress(valley.hero.body,story.data)
	_walk('Poți alege din nou culoarea în Echipament (I).')
	_save()

func _change_dye() -> void:
	var next:int=(story.data.coat+1)%Outfit.COATS.size()
	while next>=4 and not (story.data.dyes & (1<<(next-4))): next=(next+1)%Outfit.COATS.size()
	story.data.coat=next
	_refresh_gear()

func _equip(i:int) -> void:
	if story.equip(i,forging):
		audio.cue('coin')
		_refresh_gear()

func _refresh_gear() -> void:
	Outfit.dress(valley.hero.body,story.data)
	_inventory(forging)
	if not story.save(saved_pose.origin,slot): ui.text('Nu am putut salva.',634,578,540,35,19,ui.GOLD,true,true)

func _close_inventory() -> void:
	valley.set_portrait(false)
	valley.hero.transform=saved_pose
	valley._update_camera(1)
	_walk()
	_save()

func _enter() -> void:
	var id:=valley.entrance()
	if id.is_empty():
		ui.toast('Caută intrarea la jude, la fierărie sau la conac.')
		return
	valley.enter(id)
	audio.water(0)
	audio.cue('step')
	_room('Alege un obiect, apoi apasă E pentru a-l cerceta.')
	_save()

func _leave() -> void:
	valley.leave(story)
	_walk()
	_save()

func _room(note:='') -> void:
	_screen('room')
	ui.box(22,20,370,75)
	ui.text(ROOMS[valley.room_id],43,29,333,34,25,ui.BONE,true)
	ui.text('%s   ·   %d/3 indicii'%[Secrets.TITLE,story.data.secrets.get('clues',[]).size()],43,62,343,24,16,ui.GOLD)
	ui.button('Jurnal   J',952,22,148,_journal)
	ui.button('Ieși   T',1112,22,146,_leave)
	for i in valley.objects.size():
		var key:String=valley.objects.keys()[i]
		var nameplate:String=Secrets.ROOMS[valley.room_id][key][0]
		ui.button('%d   ·   %s'%[i+1,nameplate],22,110+i*48,259,_approach.bind(i),false,42).add_theme_font_size_override('font_size',18)
	ui.box(22,639,1236,59,Color('121022df'))
	inspect_button=ui.button('Cercetează   ·   E',33,646,336,_inspect,true,45)
	inspect_button.add_theme_font_size_override('font_size',19)
	ui.text('WASD · Mers        Mouse · Cameră        J · Jurnal        T · Ieși',380,644,851,48,19,ui.BONE,false,true)
	ui.make_toast()
	if not note.is_empty(): ui.toast(note)

func _approach(index:int) -> void:
	var id:String=valley.objects.keys()[index]
	if valley.nearby==id: _inspect()
	elif not valley.plot(valley.objects[id]): ui.toast('Apropie-te cu tastele de mers.')

func _inspect() -> void:
	investigating=valley.nearby
	if investigating.is_empty():
		ui.toast('Apropie-te de un obiect sau alege-l din listă.')
		return
	var step:=Secrets.inspect(valley.room_id,investigating,story.data.secrets)
	_screen('inspect')
	valley.conversation.begin(valley,step.speaker,valley.room_id)
	ui.box(143,389,994,294)
	ui.text(step.title+'    ·    '+step.speaker,181,405,910,48,28,ui.GOLD,true)
	ui.text(step.words,181,457,915,131,22,ui.BONE,true)
	choice_page=step.has('choices')
	if choice_page:
		for i in 2: ui.button(str(i+1)+'   '+step.choices[i],181+i*461,602,451,_record.bind(i),i==0)
	else: ui.button('Continuă   ·   Enter',181,602,911,_record,true)
	_read_aloud(step.words)

func _record(answer:=-1) -> void:
	var state:Dictionary=story.data.secrets
	var solved:bool=state.get('solved',false)
	var note:=Secrets.advance(valley.room_id,investigating,state,answer)
	_room(note)
	if not note.is_empty():
		audio.cue('bell')
		if _save() and not solved and state.solved: _inspect()

func _journal() -> void:
	_screen('journal')
	var task := story.task()
	ui.open_panel('Jurnalul lui '+story.data.name,Outfit.STYLES[story.data.style]+'   ·   '+str(story.data.gold)+' de galbeni')
	var chapter: String=task.get('chapter','')
	if story.in_prologue():
		ui.text('Prolog   ·   '+chapter,91,178,455,44,26,ui.GOLD,true)
		ui.text('La miezul nopții, trei clopote își răspund: cel al boierului, cel al cetății și cel al satului.',91,229,450,95,19,ui.FADED)
	else:
		for i in Tale.CHAPTERS.size():
			var active: bool=Tale.CHAPTERS[i]==chapter
			ui.text('%d.   %s'%[i+1,Tale.CHAPTERS[i]],91,172+i*40,450,40,22,ui.GOLD if active else ui.FADED,true)
	ui.text(task.get('title','Legământul a fost rostit.'),91,344,459,69,25,ui.BONE,true)
	var previous: int=story.data.q-1
	var note:String=Tale.STEPS[previous].words if previous>=0 else 'Caută-l pe judele Toader în sat. El știe ce s-a petrecut de Sânziene.'
	if story.in_prologue():
		note='În ajun, caută-i pe cei din piață. La miezul nopții, satul așteaptă glasul celor trei clopote.'
		if task.has('omen'):
			note='Cununa mea a rămas pe acoperișul judelui.' if story.data.vow==0 else 'I-am dăruit cununa Mărioarei. Pe a ei a luat-o râul.'
		elif story.data.eve>0: note=Journey.Midsummer.adapt(Journey.Midsummer.STEPS[story.data.eve-1],story.data.vow).words
	elif story.data.arc>0:
		var prior:Dictionary=Threads.ARCS[story.data.q][story.data.arc-1]
		note=Threads.adapt(prior,story.data.decisions).words
	ui.text(note,91,412,456,115,16,ui.FADED)
	ui.box(617,42,606,396)
	ui.text('Cercetare   ·   '+Secrets.TITLE,650,70,543,52,30,ui.GOLD,true)
	var notes:=Secrets.journal(story.data.secrets)
	if notes.is_empty(): notes='La conac se cer doisprezece saci de grâu. În sat se numără numai opt. Cine a greșit socoteala?'
	ui.text(notes,650,128,535,203,19,ui.BONE)
	ui.text('Apasă T lângă casa judelui, fierărie sau conac ca să intri. Cercetează obiectele cu E.',650,341,537,78,17,ui.AQUA)
	if not story.in_prologue():
		var side:=story.mountain_task()
		ui.box(617,451,606,227)
		ui.text('Dincolo de vale   ·   Fagul despicat',650,465,545,44,26,ui.GOLD,true)
		if side.is_empty():
			ui.text(Journey.Mountain.ending(story.data.bronze),650,518,532,100,21,ui.BONE)
		else:
			ui.text(side.title+'   ·   '+Journey.PLACES[side.at],650,510,540,62,18,ui.BONE)
			if not valley.room:
				ui.button('Reia drumul prin vale' if story.data.tracking else 'Urmează poteca de munte',650,582,537,_switch_path,true)
	if not valley.room and not story.in_prologue():
		ui.button('Codrul care șoptește   ·   B',91,531,456,_forest_notes,false,40)
	if valley.room: ui.button('Înapoi',91,580,456,_room,true)
	else:
		ui.button('Înapoi',91,580,211,_walk)
		ui.button('Hartă',317,580,230,_map,true)

func _forest_notes() -> void:
	_screen('forest_notes')
	var page:=story.forest_task()
	ui.open_panel('Codrul care șoptește','Dincolo de izvor   ·   %d / %d'%[story.data.forest,Journey.ForestTale.STEPS.size()])
	ui.text(page.get('title','Mihai a ajuns acasă'),91,172,456,80,24,ui.GOLD,true)
	var note:='La răsărit de izvor se întind pădurile în care, se spune, Fârtatul și Nefârtatul au ascuns un pumn de lut din ziua facerii lumii.'
	if page.is_empty(): note=Journey.ForestTale.ending(story.data.answers)
	elif story.data.forest>0: note=Journey.ForestTale.step(story.data.forest-1,story.data.answers).words
	ui.text(note,91,254,455,186,20,ui.BONE)
	if not page.is_empty(): ui.button('Reia drumul prin vale' if story.data.woodland else 'Urmează firul poveștii',91,479,456,_switch_forest,true)
	else:
		var task:=story.oath_task()
		ui.box(625,53,605,602)
		ui.text('Fier și sânge',655,87,525,60,37,ui.GOLD,true)
		ui.text('Vânători: %d / 3    ·    Pași: %d / %d'%[story.data.hunts.size(),story.data.oath,Journey.Oath.STEPS.size()],655,158,525,44,20,ui.AQUA)
		if task.is_empty(): ui.text(Journey.Oath.ending(story.data.pledges),655,230,525,180,22,ui.BONE,true)
		else:
			ui.text(task.title+'   ·   '+Journey.PLACES[task.at],655,216,525,85,23,ui.GOLD,true)
			ui.text('X scoate arma. Caută fiarele lângă ruine, stejar și altar. Pune arma în teacă (X) înainte de a cerceta locul (E).',655,308,525,140,20,ui.BONE)
			ui.button('Înapoi în vale' if story.data.woodland else 'Urmează jurământul',655,479,525,_switch_forest,true)
	ui.button('Înapoi',91,578,456,_journal)

func _switch_forest() -> void:
	story.data.tracking=false
	story.data.woodland=not story.data.woodland
	_walk()
	_save()
	_route(story.goal())

func _switch_path() -> void:
	story.data.woodland=false
	story.data.tracking=not story.data.tracking
	_walk()
	_save()
	_route(story.goal())

func _map() -> void:
	_screen('map')
	Atlas.show_map(ui,story,valley,_route,_walk)

func _route(id:String) -> void:
	if mode!='walk': _walk()
	valley.route.clear()
	if valley.nearby==id: ui.toast('Ai ajuns deja. Apasă E.')
	elif not valley.plot(Journey.SITES[id],true): ui.toast('Drumul e blocat. Fă un pas în lături.')

func _pause() -> void:
	_screen('pause')
	var saved := _save()
	ui.open_panel('Popas','Progres salvat' if saved else 'Nu am putut salva')
	ui.button('Continuă',91,194,456,_walk,true)
	ui.button('Cum se joacă',91,265,456,_help)
	ui.button('Sunet   ·   '+('oprit' if muted else 'pornit'),91,336,456,_toggle_sound)
	ui.button('Echipament',91,407,456,_inventory)
	ui.button('Meniu principal',91,544,456,_title)
	ui.box(617,95,596,444)
	ui.text('Cameră și cursor',652,119,520,57,32,ui.GOLD,true)
	ui.text('Sensibilitate   ·   %d%%'%roundi(sensitivity*100),653,184,509,44,23,ui.BONE,true)
	ui.button('−',653,236,245,_camera_option.bind(-1))
	ui.button('+',919,236,245,_camera_option.bind(1))
	ui.button('Axă verticală   ·   '+('inversată' if invert else 'normală'),653,305,511,_camera_option.bind(2))
	ui.button('Privire   ·   '+('prin tragere' if free_cursor else 'directă'),653,373,511,_camera_option.bind(3))
	ui.text('Ține Alt pentru cursor. În browser, un clic în peisaj reia privirea directă.',653,440,515,77,18,ui.FADED)

func _camera_option(option:int) -> void:
	if option==3: free_cursor=not free_cursor
	elif option==2: invert=not invert
	else: sensitivity=clampf(sensitivity+option*.25,.25,2.5)
	settings.set_value('camera','speed',sensitivity)
	settings.set_value('camera','invert',invert)
	settings.set_value('camera','free',free_cursor)
	settings.save(PREFS)
	_pause()

func _toggle_sound() -> void:
	muted=not muted
	audio.mute(muted)
	revel.mute(muted)
	if replay_button: replay_button.disabled=muted
	if muted: voice.silence()
	else: voice.replay()
	if mode=='pause': _pause()

func _help() -> void:
	return_to_title=mode=='title'
	_screen('help')
	ui.open_panel('Cum se joacă','Pe drum și în luptă')
	ui.text('WASD: mergi. Shift: aleargă. Spațiu: urmează ținta. E / clic: interacțiune. Alt: cursor liber. T: intră ori ieși. În casă: 1–3.\n\nMouse: privire. Rotiță: zoom. B: codru și jurământ. P: munte. J: jurnal. M: hartă. I: echipament și învățături. F: fierărie. G: observă animalele. X: scoate arma sau pune-o în teacă. R: privește spre fiară.\n\nÎn duel: A/D: mers. Shift + direcție: pas iute. J sau clic: tai. W/S: sus/jos. K: lovitură grea. Ține L sau clic dreapta pentru gardă. Q: darul eroului. I: scut magic. U: arc (Arcaș). Esc: pauză. F2: sunet.',91,174,457,380,18,ui.BONE)
	ui.button('Înapoi',91,583,456,_title if return_to_title else _pause,true)
	ui.box(625,53,605,602)
	ui.text('Vânătoarea',655,92,530,61,34,ui.GOLD,true)
	ui.text('După prolog, mergi la Satul fără fum, la Stejarul legământului sau la Altarul celor doi. Apasă X ca să vezi fiara. Cu R o ții în față până miști mouse-ul.\n\nÎnaintează cu W. Taie cu J sau clic, lovește greu cu K, de sus cu U ori de jos cu O. Ține L pentru gardă, apasă Shift în mers pentru eschivă sau I pentru scut.\n\nDupă luptă, apasă X, apoi E la semnul de pe hartă. Cu fierul câștigat poți făuri arme la Manea: F → Arme.',655,165,530,433,20,ui.BONE)

func _ending() -> void:
	_screen('ending')
	ui.box(186,102,908,505)
	ui.text('Jurământul celor Trei Clopote',220,140,843,72,46,ui.GOLD,true,true)
	var end:=Tale.ending(story.data.choices)
	if not story.data.decisions.is_empty(): end+='\n\n'+Threads.aftermath(story.data.decisions)
	var secret:=Secrets.ending(story.data.secrets)
	if not secret.is_empty(): end+='\n'+secret
	var promise:=Journey.Midsummer.ending(story.data.vow)
	if not promise.is_empty(): end+=' '+promise
	if story.data.mountain==Journey.Mountain.STEPS.size(): end+=' '+Journey.Mountain.ending(story.data.bronze)
	if story.data.forest==Journey.ForestTale.STEPS.size(): end+=' '+Journey.ForestTale.ending(story.data.answers)
	if story.data.oath==Journey.Oath.STEPS.size(): end+=' '+Journey.Oath.bells(story.data.pledges)
	ui.text(end,229,205,822,272,15 if end.length()>900 else (16 if end.length()>750 else (18 if end.length()>550 else 19)),ui.BONE,true,true)
	ui.button('Rămâi în sat',247,490,378,_walk,true)
	ui.button('Meniu principal',654,490,379,_title)

func _pause_duel() -> void:
	duel_paused=not duel_paused
	duel.process_mode=Node.PROCESS_MODE_DISABLED if duel_paused else Node.PROCESS_MODE_INHERIT
	ui.clear()
	if duel_paused:
		ui.box(376,253,528,219)
		ui.text('Pauză',390,278,500,60,39,ui.GOLD,true,true)
		ui.button('Reia duelul   ·   Esc',424,371,432,_pause_duel,true)

func _can_orbit() -> bool:
	return mode in ['walk','room','hunt','create','inventory','title']

func _direct() -> bool:
	return mode in ['walk','room','hunt'] and not free_cursor

func _sync_mouse() -> void:
	if DisplayServer.get_name()=='headless': return
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if _direct() and not Input.is_key_pressed(KEY_ALT) else Input.MOUSE_MODE_VISIBLE

func _input(event:InputEvent) -> void:
	if mode=='hunt' and valley.hunt.handle_input(event):
		get_viewport().set_input_as_handled()
		return
	if _direct():
		if event is InputEventKey and event.keycode==KEY_ALT and not event.echo:
			drag_button=0
			Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if event.pressed else Input.MOUSE_MODE_CAPTURED
			return
		if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
			if event is InputEventMouseMotion:
				var delta:Vector2=event.screen_relative
				if delta!=Vector2.ZERO: valley.orbit(delta*Vector2(.0031,-.0025 if invert else .0025)*sensitivity)
				get_viewport().set_input_as_handled()
			elif event is InputEventMouseButton:
				get_viewport().set_input_as_handled()
				if not event.pressed: return
				match event.button_index:
					MOUSE_BUTTON_WHEEL_UP: valley.dolly(-.48)
					MOUSE_BUTTON_WHEEL_DOWN: valley.dolly(.48)
					MOUSE_BUTTON_LEFT:
						if mode=='walk': _interact()
						elif mode=='room': _inspect()
			return
	# Capture a drag that began in the world even if it ends over a control.
	if not drag_button: return
	if event is InputEventMouseMotion:
		if not rotating and event.position.distance_to(drag_start)>5:
			rotating=true
			valley.orbit((event.position-drag_start)*Vector2(.007,.0038))
		elif rotating: valley.orbit(event.relative*Vector2(.007,.0038))
	elif event is InputEventMouseButton and event.button_index==drag_button and not event.pressed:
		if not rotating and mode in ['walk','room'] and drag_button==MOUSE_BUTTON_LEFT: valley.click(event.position)
		drag_button=0
		get_viewport().set_input_as_handled()

func _notification(what:int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		drag_button=0
		if _direct(): Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func _unhandled_input(event:InputEvent) -> void:
	if not _can_orbit(): return
	if event is InputEventMouseButton and event.pressed:
		if _direct() and event.button_index==MOUSE_BUTTON_LEFT and not event.alt_pressed:
			_sync_mouse()
			return
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP: valley.dolly(-.48)
			MOUSE_BUTTON_WHEEL_DOWN: valley.dolly(.48)
			MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT,MOUSE_BUTTON_MIDDLE:
				drag_button=event.button_index
				drag_start=event.position
				rotating=false

func _unhandled_key_input(event:InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo: return
	var key: Key=event.keycode
	if key==KEY_F2: _toggle_sound()
	elif mode=='omen':
		if key==KEY_ESCAPE: _finish_omen()
	elif key==KEY_R and mode in ['dialogue','inspect']: _repeat()
	elif key==KEY_R and mode=='hunt': valley.face_quarry()
	elif key==KEY_R and _can_orbit(): valley.recenter()
	elif key==KEY_V and mode=='walk':
		ui.visible=not ui.visible
		valley.marker.visible=ui.visible and valley.show_marker
	elif mode=='trial' and echoes.solved_already: return
	elif mode=='trial' and key!=KEY_ESCAPE:
		if key in [KEY_R,KEY_ENTER,KEY_SPACE]: echoes.replay()
		elif key==KEY_H: echoes.reveal()
		elif key>=KEY_1 and key<=KEY_4: echoes.press(key-KEY_0)
	elif mode=='hunt':
		if key==KEY_ESCAPE: _rest_hunt()
		elif key==KEY_X and not valley.hunt.set_drawn(false):
			_walk()
			_save()
	elif mode=='duel':
		if key==KEY_ESCAPE: _pause_duel()
	elif mode=='room':
		match key:
			KEY_T,KEY_ESCAPE: _leave()
			KEY_J: _journal()
			KEY_1,KEY_2,KEY_3: _approach(key-KEY_1)
			KEY_E,KEY_ENTER: _inspect()
	elif mode=='inspect':
		if key==KEY_ESCAPE and choice_page: _room()
		elif not choice_page and key==KEY_ESCAPE: _record()
		elif choice_page and key in [KEY_1,KEY_2]: _record(key-KEY_1)
		elif not choice_page and key in [KEY_E,KEY_ENTER,KEY_KP_ENTER]: _record()
	elif mode=='journal' and valley.room and key in [KEY_ESCAPE,KEY_J,KEY_ENTER]: _room()
	elif mode=='walk':
		match key:
			KEY_T: _enter()
			KEY_X: _draw_weapon()
			KEY_G:
				var sight:=valley.wildlife.observe(valley.hero.position)
				ui.toast(sight if not sight.is_empty() else 'Nu zărești niciun animal prin preajmă.')
			KEY_E,KEY_ENTER: _interact()
			KEY_SPACE: _route(story.goal())
			KEY_J: _journal()
			KEY_M: _map()
			KEY_B:
				if not story.forest_task().is_empty() or not story.oath_task().is_empty(): _switch_forest()
				elif story.in_prologue(): ui.toast('Caută poarta codrului după zorii zilei.')
				else: _forest_notes()
			KEY_P:
				if not story.mountain_task().is_empty(): _switch_path()
				else: ui.toast('Poteca se deschide în zori.' if story.in_prologue() else 'Fagul despicat   ·   Poveste încheiată')
			KEY_I: _inventory()
			KEY_F:
				if valley.nearby=='forge': _inventory(true)
				else: ui.toast('Caută fierăria lui Manea pe hartă.')
			KEY_ESCAPE: _pause()
	elif key==KEY_B and mode=='journal' and not story.in_prologue() and not valley.room: _forest_notes()
	elif key==KEY_ESCAPE:
		match mode:
			'create','confirm','slots': _title()
			'inventory': _close_inventory()
			'talents','weapons','skills': _back_to_gear()
			'hunt_pause': _hunt_screen()
			'forest_notes': _journal()
			'help':
				if return_to_title: _title()
				else: _pause()
			'title': return
			_: _walk()
	elif key in [KEY_ENTER,KEY_KP_ENTER] and not ui.actions.is_empty():
		if mode=='create': _begin()
		elif not choice_page: ui.actions[0].pressed.emit()
	elif choice_page and key in [KEY_1,KEY_2]: _advance(key-KEY_1)
	elif mode=='dialogue' and not choice_page and key==KEY_E: ui.actions[0].pressed.emit()
	elif (key==KEY_M and mode=='map') or (key==KEY_J and mode=='journal'): _walk()
	elif key==KEY_I and mode=='inventory': _close_inventory()
	else: return
	get_viewport().set_input_as_handled()
