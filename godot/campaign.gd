extends Node

const ProofBoard = preload('res://proofs/board.gd')
var proof_board: ProofBoard

const Journey = preload('res://journey.gd')
const ParishLife = preload('res://horezu/life.gd')
const Bells = Journey.Bells
const Workbench = preload('res://regions/workbench.gd')
const WinterView = preload('res://regions/winter_view.gd')
const NightWatch = preload('res://regions/night_watch.gd')
const EvidenceBoard = preload('res://regions/evidence_board.gd')
const Deduction = preload('res://regions/deduction.gd')
const BellsUI = preload('res://regions/bells_ui.gd')
const CourtEncounters = preload('res://regions/court/encounters.gd')
const CourtInteractions = preload('res://regions/court/interactions.gd')
const CourtPuzzles = preload('res://regions/court/story/puzzles.gd')
const CopperPuzzles = preload('res://regions/copper/story/puzzles.gd')
const GlassPuzzles = preload('res://regions/glass/story/puzzles.gd')
const BeyondPuzzles = preload('res://regions/beyond/story/puzzles.gd')
const Tale = preload('res://tale.gd')
const Threads = preload('res://threads.gd')
const Atlas = preload('res://atlas.gd')
const Secrets = preload('res://secrets.gd')
const ROOMS := {'toader':'Casa judelui','forge':'Atelierul lui Manea','manor':'Sala boierească'}
const Echoes = preload('res://echoes.gd')
const Outfit = preload('res://outfit.gd')
const AppearanceEditor = preload('res://customization/editor.gd')
const Valley = preload('res://valley.gd')
const Folio = preload('res://folio.gd')
const Duel = preload('res://duel.gd')
const Sound = preload('res://soundscape.gd')
const RegionScore = preload('res://score/region_score.gd')
const PersonalEncounters = preload('res://atelier/portraits/encounters.gd')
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
# Other greetings describe the site in third person; no bystander reads them.
const GREETING_VOICES := {'toader':'Judele Toader','hermit':'Pustnicul Onufrie',
	'abbey':'Stareța Irina','ilinca':'Ilinca'}
signal bell_resolved(id: String, answer: int)
signal floor_entered(region_id: String, floor_id: String, landing: String)

var bell_page := ''
var score_page := ''
var bell_choice_answers: Array = []
var bell_restage := false
var story := Journey.new()
var valley := Valley.new()
var parish_life := ParishLife.new()
var ui := Folio.new()
var audio := Sound.new()
var region_score := RegionScore.new()
var voice:=preload('res://voice.gd').new()
var replay_button:Button
var revel:=preload('res://revel.gd').new()
var duel: Duel
var mode := ''
var slot := Journey.SLOT
var has_save := false
var muted := false
var saved_pose := Transform3D.IDENTITY
var last_save := Vector3.ZERO
var timer := 0.0
const BRIDGE_PREP_DISTANCE_SQ := 12.0 * 12.0
var bridge_view: SubViewport
var bridge_duel: Duel
var bridge_prepared := false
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
const Durable = preload('res://durable.gd')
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
var personal_button: Button
var personal_actions: Array[Button] = []
var ignore_primary_release := false
var warned_risk := 0
var web_canvas: JavaScriptObject

func _ready() -> void:
	if OS.has_feature('web'):
		web_canvas=JavaScriptBridge.get_interface('document').getElementById('canvas')
	if Durable.load_config(settings,PREFS)==OK:
		sensitivity=clampf(float(settings.get_value('camera','speed',1.0)),.25,2.5)
		invert=settings.get_value('camera','invert',false)==true
		free_cursor=settings.get_value('camera','free',false)==true
		muted=settings.get_value('audio','muted',false)==true
		if slot==Journey.SLOT: slot=SLOTS[clampi(int(settings.get_value('hero','slot',0)),0,2)]
	add_child(audio)
	add_child(voice)
	add_child(woodsong)
	add_child(revel)
	add_child(region_score)
	region_score.bind(self)
	_apply_mute()
	add_child(valley)
	valley.build(story)
	valley.mute_life(muted)
	valley.ground.add_child(parish_life)
	parish_life.build()
	PersonalEncounters.dress_children(valley)
	valley.hunt.cue.connect(audio.cue)
	valley.hunt.cleared.connect(_quarry_down)
	valley.hunt.retreated.connect(_retreat)
	valley.footstep.connect(func(): audio.cue('step'))
	valley.arrival.connect(func(): audio.cue('select'))
	add_child(ui)
	ui.board_intro.connect(_read_board_intro)
	ui.board_opened.connect(_stop_board_intro)
	_title()

func _exit_tree() -> void:
	if is_instance_valid(valley) and not valley.is_inside_tree(): valley.free()

func _screen(next: String) -> void:
	proof_board=null
	if next not in ['walk', 'dialogue', 'duel']:
		_discard_bridge()
	voice.clear()
	replay_button=null
	personal_actions.clear()
	valley.conversation.finish(valley)
	if mode=='hunt' or next=='hunt': valley.hunt.clear_combat_input()
	mode=next
	_sync_mouse()
	if drag_button==MOUSE_BUTTON_LEFT: ignore_primary_release=true
	drag_button=0
	ui.visible=true
	if next in ['title','create','inventory','duel']: audio.water(0)
	valley.active=next in ['walk','room','hunt']
	if not valley.active and next!='map': valley.route.clear()
	choice_page=false
	bell_page=''
	score_page=''
	bell_choice_answers.clear()
	mountain_page=false
	forest_page=false
	oath_page=false
	ui.clear()
	if next=='title': _camera_hint()

func _camera_hint() -> void:
	ui.text('Trage pentru rotire   ·   Derulează pentru zoom',617,655,640,45,17,ui.BONE,false,true)

func _title() -> void:
	if valley.room: valley.leave(story)
	_screen('title')
	valley.unload_floor()
	revel.feast(false)
	audio.score('silent')
	var existing := Journey.new()
	has_save=existing.resume(slot)
	if has_save: story=existing
	valley.set_task(story)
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
	if not has_save and Durable.exists(slot):
		ui.text('Salvarea nu a putut fi citită.',85,610,491,34,16,ui.FADED,false,true)

func _slots() -> void:
	_screen('slots')
	ui.open_panel('Alege salvarea','Trei locuri independente')
	var can_copy:=has_save and story.completed_legacy_copper()
	var offered:=false
	for i in SLOTS.size():
		var save:=Journey.new()
		var title:='Liber'
		if save.resume(SLOTS[i]): title=save.data.name+'   ·   '+Outfit.STYLES[save.data.style]
		elif Durable.exists(SLOTS[i]): title='Salvare necitită'
		ui.button(str(i+1)+'   ·   '+title,91,197+i*85,456,_select_slot.bind(i),slot==SLOTS[i])
		if can_copy and not Durable.exists(SLOTS[i]):
			ui.button('Joacă noua Câmpie în locul '+str(i+1),658,197+i*85,506,_copy_copper_slot.bind(i))
			offered=true
	if offered:
		ui.text('Copia pornește din Câmpie și duce mai departe alegerile din vale și Târg, inclusiv hotărârea de la vatră.',658,461,506,105,19,ui.BONE,true)
	elif can_copy:
		ui.text('Pentru a juca noua Câmpie din această salvare ai nevoie de un loc liber.',658,461,506,105,19,ui.BONE,true)
	ui.button('Înapoi',91,578,456,_title)

func _copy_copper_slot(i: int) -> void:
	if story.copy_for_copper(SLOTS[i]):
		_select_slot(i)
	else:
		ui.toast('Copia are nevoie de un loc de salvare liber.')

func _select_slot(i:int) -> void:
	slot=SLOTS[i]
	settings.set_value('hero','slot',i)
	Durable.save_config(settings,PREFS)
	story=Journey.new()
	valley.set_task(story)
	_title()

func _new_hero() -> void:
	if has_save or Durable.exists(slot):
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
	_open_appearance(story.data,true,_begin,_cancel_creation)

func _cancel_creation() -> void:
	story=Journey.new()
	_title()

func _open_appearance(data: Dictionary, creating: bool, apply: Callable, cancel: Callable) -> void:
	var editor := AppearanceEditor.new()
	editor.name='AppearanceEditor'
	ui.page.add_child(editor)
	editor.build(data,creating,CLASSES,apply,cancel)

func _appearance_editor() -> AppearanceEditor:
	return ui.page.get_node('AppearanceEditor') as AppearanceEditor

func _feature(key: String) -> void:
	var count := Outfit.HAIR.size() if key=='hair' else Outfit.SKIN.size()
	_appearance_editor().change(key,(story.data[key]+1)%count)

func _cycle_style() -> void:
	_appearance_editor().change('style',(story.data.style+1)%Outfit.STYLES.size())

func _cycle_coat(i: int) -> void:
	_appearance_editor().change('coat',i)

func _restyle() -> void:
	_screen('restyle')
	_open_appearance(story.data.duplicate(),false,_save_appearance,_back_to_gear)

func _save_appearance() -> void:
	var editor := _appearance_editor()
	if not story.save_appearance(editor.draft,saved_pose.origin,slot):
		editor.message.text='Nu am putut salva aspectul. Poți încerca din nou.'
		return
	last_save=saved_pose.origin
	has_save=true
	Outfit.dress(valley.hero.body,story.data)
	_back_to_gear()

func _begin() -> void:
	parish_life.reset_tile()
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
	valley.hero.position=valley.valley_landing(valley.hero.position)
	valley.set_portrait(false)
	Outfit.dress(valley.hero.body,story.data)
	if story.data.bells.region!='valley': valley.load_floor(story,story.data.bells.anchor)
	var welcome:='WASD sau săgeți pentru mers. Spațiu urmează drumul.'
	if valley.region: welcome='Ai revenit la pragul pe unde ai intrat.   ·   Spațiu: urmează drumul'
	elif story.data.bells.active: welcome='A treia bătaie   ·   J: urmele numelui uitat'
	elif story.task().is_empty(): welcome='Bine ai revenit la sărbătoare!'
	_walk(welcome)
	_save()
	if not story.in_prologue(): audio.cue('bell')

func _walk(note: String='') -> void:
	var from_map:=mode=='map'
	_screen('walk')
	if bell_restage:
		bell_restage=false
		_restore_bell_floor()
	var bell_task:=_bell_task()
	ui.play_hud(story.tracked() if bell_task.is_empty() else bell_task,story.data.gold,_pause,_journal,_map)
	door_button=ui.button('',22,124,345,_enter,true,43)
	door_button.hide()
	_personal_prompt()
	if not valley.region and not story.mountain_task().is_empty():
		ui.button('P   ·   Înapoi în vale' if story.data.tracking else 'P   ·   Dincolo de vale',22,175,250,_switch_path,false,40)
	if not valley.region and (not story.forest_task().is_empty() or not story.oath_task().is_empty()):
		var label:='Intră în codru' if story.oath_task().is_empty() else 'Fier și sânge'
		ui.button('B   ·   '+('Înapoi în vale' if story.data.woodland else label),22,221,250,_switch_forest,story.data.woodland,40)
	if not valley.region and story.can_continue_bells():
		var label:='A treia bătaie'
		if story.data.bells.tracking: label='Lasă cercetarea deoparte'
		ui.button('L   ·   '+label,22,267,328,_track_bells,false,40)
	if not from_map: valley.set_task(story,bell_task)
	valley.marker.visible=valley.show_marker
	valley.lens.current=true
	if not note.is_empty(): ui.toast(note)
	var dancing:bool=not story.data.bells.active and (story.celebrating() or story.data.q>=19)
	revel.feast(dancing)
	if dancing or valley.region: audio.score('silent')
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
	var position := valley.outside_pose.origin if valley.room else valley.hero.position
	if story.save(position,slot):
		last_save=position
		has_save=true
		# Once per kind of failure, or the four-second autosave would repeat it.
		if Durable.risk()>warned_risk and mode in ['walk','room']:
			warned_risk=Durable.risk()
			ui.toast('Copia rapidă a salvării a eșuat. Așteaptă câteva secunde înainte să închizi pagina.' if warned_risk==1 else 'Browserul blochează salvarea. Progresul se pierde la închiderea paginii.')
			ui.toast_left=6.0
		return true
	if mode in ['walk','room']: ui.toast('Nu am putut salva. Verifică spațiul disponibil.')
	return false

func _process(dt:float) -> void:
	_prepare_bridge()
	var east:=smoothstep(27,48,valley.hero.position.x) if mode in ['walk','hunt','dialogue','map','journal','trial','forest_notes'] and not valley.room and not valley.region else 0.0
	var duck:=-11.0 if voice.playing else 0.0
	woodsong.mix_forest(east,smoothstep(74,108,valley.hero.position.x),muted,duck)
	audio.duck_db=move_toward(audio.duck_db,duck-east*14.0,dt*38)
	revel.duck_db=audio.duck_db
	var region: String=story.data.bells.region if valley.region else 'valley'
	if region_score.sync_state(region,mode,score_page,muted,voice.playing):
		audio.score('silent')
		audio.water(0)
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
	if mode in ['walk','room']: _update_personal_prompt()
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
	if valley.region:
		audio.water(0)
		_track_field(_bell_hint(),dt)
		return
	var water:=minf(p.distance_to(Journey.SITES.mill),p.distance_to(Journey.SITES.spring))
	water=minf(water,minf(absf(p.z+7),p.distance_to(Journey.SITES.ford)))
	audio.water(1-smoothstep(1.0,8.0,water))
	var near: String=Journey.PLACES.get(valley.nearby,'')
	if ParishLife.INSPECTIONS.has(valley.nearby):
		near='Cercetează · '+near
	elif ParishLife.ROLES.has(valley.nearby):
		near=ParishLife.ROLES[valley.nearby][0]+' · '+near
	elif ParishLife.at_porch(p,valley.nearby):
		near='Cercetează · Pridvorul bisericii'
	if not story.in_prologue() and valley.nearby in ['ruin','roots','altar']:
		var id:=['ruin','roots','altar'].find(valley.nearby)
		if id not in story.data.hunts: near+='    ·    X: '+Journey.Oath.HUNTS[id]
	if valley.nearby=='forge' and story.data.q==3: near='Vorbește cu Luca'
	var bell_hint:=_bell_hint()
	_track_field(near if bell_hint.is_empty() else bell_hint,dt)
	timer+=dt
	if timer>=4:
		timer=0
		if last_save.distance_to(valley.hero.position)>.35: _save()

func _bell_task() -> Dictionary:
	return Bells.task(story.data) if story.data.bells.tracking else {}

func _site_name(id: String) -> String:
	return Journey.PLACES.get(id,Bells.site_name(id))

func _track_field(near: String, dt: float) -> void:
	ui.track(valley,_site_name(valley.goal),near,dt)

func _bell_hint() -> String:
	if not story.data.bells.tracking: return ''
	var id:=Bells.at_site(story.data,valley.nearby)
	if not id.is_empty(): return Bells.event(id).title
	var landing:=Bells.portal(story.data,valley.nearby)
	if not landing.is_empty(): return 'Spre '+_site_name(landing)
	var ambient:=_region_ambient()
	if ambient.has('speaker'):
		if ambient.has('inspect'): return 'Cercetează · '+_site_name(valley.nearby)
		return 'Vorbește cu '+str(ambient.speaker)
	return ''

func _region_ambient() -> Dictionary:
	var region: String=story.data.bells.region
	if valley.nearby.is_empty(): return {}
	if region=='valley': return valley.homecoming_stops.get(valley.nearby,{})
	if region=='beyond': return Bells.REGIONS.beyond.people.ambient_page(valley.nearby,story.data,valley.region.layout_state[2])
	if not Bells.REGIONS.has(region): return {}
	var page: Dictionary=Bells.REGIONS[region].people.ambient_page(valley.nearby,story.data)
	return Bells.REGIONS.court.world.inspect(valley.nearby) if region=='court' and page.is_empty() else page

func _track_bells() -> void:
	if not story.can_continue_bells() or valley.region or valley.room: return
	if not story.data.bells.active:
		_route('square')
		if valley.nearby=='square': _ending()
		else: ui.toast('Întoarce-te în piață pentru A treia bătaie.')
		return
	story.data.bells.tracking=not story.data.bells.tracking
	_walk()
	_save()

func _start_bells() -> void:
	if mode!='ending' or valley.nearby!='square' or not story.start_bells(): return
	audio.cue('bell')
	_walk('La Sânzienele următoare, a treia bătaie vine târziu.')
	_save()
	_interact_bells()

func _interact_bells() -> bool:
	if not story.data.bells.tracking: return false
	var id:=Bells.at_site(story.data,valley.nearby)
	if not id.is_empty():
		var lead: Array = Bells.page(story.data,id).get('lead_in',[])
		_bell_exchange(lead,_open_bell_event.bind(id),id)
		return true
	var landing:=Bells.portal(story.data,valley.nearby)
	if not landing.is_empty():
		_move_floor(valley.nearby)
		return true
	var ambient:=_region_ambient()
	if ambient.is_empty(): return false
	_dialogue(ambient,false,'',Callable(),valley.nearby)
	return true

func _open_bell_event(id: String) -> void:
	if EvidenceBoard.BOARDS.has(id) or Deduction.TESTS.has(id):
		_evidence_board(id,'Cercetări',func(_answer: int): _dialogue(Bells.page(story.data,id),true,id))
		return
	if id in Bells.Relay.BOARDS:
		_start_relay_board(id,func(_answer: int): _resolve_bell(id,0),valley.region.spec.name)
		return
	if id=='valley.winter':
		var view:=WinterView.new()
		view.intro=Bells.page(story.data,id)
		view.plan=Bells.Winter.plan(story.data.bells.events)
		_screen('bell_activity')
		score_page=id
		view.build(ui,func(answer: int): _resolve_bell(id,answer),_walk,'Prima iarnă')
		return
	if id=='beyond.winter':
		var watch:=NightWatch.new()
		watch.intro=Bells.page(story.data,id)
		watch.oath=story.data.bells.events['valley.oath']
		watch.tools=story.data.bells.events['valley.winter']==1
		if watch.oath==1: watch.name_on_note='Luca' if Bells.Home.luca_taken(story.data) else 'Achim'
		_screen('bell_activity')
		score_page=id
		watch.build(ui,func(answer: int): _resolve_bell(id,answer),_walk,'Prima iarnă')
		return
	if mode!='walk': _walk()
	if (CourtPuzzles.try_start(self,id) or CourtInteractions.try_start(self,id)
		or CopperPuzzles.try_start(self,id) or Bells.REGIONS.copper.inspect.try_start(self,id)
		or GlassPuzzles.try_start(self,id) or Bells.REGIONS.glass.inspect.try_start(self,id)
		or BeyondPuzzles.try_start(self,id) or Bells.REGIONS.beyond.inspect.try_start(self,id)):
		score_page=id
		return
	if id=='glass.luca' and Bells.REGIONS.glass.story.Facts.legacy(story.data.bells.events):
		var bench:=Workbench.new()
		bench.intro=Bells.page(story.data,id)
		_screen('bell_activity')
		score_page=id
		bench.build(ui,func(answer: int): _resolve_bell(id,answer),_walk,valley.region.spec.name)
		return
	_dialogue(Bells.page(story.data,id),true,id)

func _bell_exchange(pages: Array, done: Callable, id: String) -> void:
	if pages.is_empty():
		done.call()
		return
	_dialogue(pages[0],false,'',_bell_exchange.bind(pages.slice(1),done,id),id)

func _move_floor(site: String) -> void:
	if mode!='walk' or valley.nearby!=site: return
	_commit_floor(site)

func _commit_floor(site: String) -> void:
	var before := story.data.duplicate(true)
	var position := valley.hero.position
	var landing:=story.travel_bells(site)
	if landing.is_empty(): return
	# Regional saves use the paired arrival anchor. Preserve the last valley position
	# on departure, and write the new exterior landing when leaving a region.
	if before.bells.region=='valley':
		story.data.x=position.x
		story.data.z=position.z
	if story.data.bells.region=='valley':
		position=Journey.SITES[landing]
	if not _commit_bell_save(before,position,_commit_floor.bind(site)): return
	_screen('bell_loading')
	ui.open_panel('Treci pragul','Se pregătește locul de sosire…')
	var was_processing := valley.is_processing()
	valley.hide()
	valley.set_process(false)
	await get_tree().process_frame
	await valley.load_floor(story,landing,6000)
	valley.set_process(was_processing)
	valley.show()
	last_save=valley.hero.position
	_walk()
	floor_entered.emit(story.data.bells.region,story.data.bells.floor,landing)

func _resolve_bell(id: String, answer: int) -> void:
	var before := story.data.duplicate(true)
	if not story.resolve_bell(id,answer): return
	if not _commit_bell_save(before,valley.hero.position,_resolve_bell.bind(id,answer)): return
	var region:=id.get_slice('.',0)
	var reaction: Array = Bells.REGIONS[region].story.reaction(id,answer,story.data) if region in ['copper','glass','beyond'] else []
	if Bells.Cases.CASES.has(id):
		reaction=[Bells.Cases.consequence(id,answer)]
	bell_restage=true
	if region in ['glass','beyond'] and not reaction.is_empty(): _bell_exchange(reaction,_walk,id)
	else:
		_walk()
		if not reaction.is_empty(): _bell_exchange(reaction,_walk,id)
	bell_resolved.emit(id,answer)

func _commit_bell_save(before: Dictionary, position: Vector3, retry: Callable) -> bool:
	if story.save(position,slot):
		last_save=position
		has_save=true
		return true
	story.data=before
	_screen('bell_retry')
	ui.box(303,201,674,315)
	ui.text('Salvarea nu a reușit',347,226,586,58,33,ui.GOLD,true)
	ui.text('Verifică spațiul disponibil, apoi încearcă din nou. Poți și reveni pe drum.',347,295,586,79,22,ui.BONE,true)
	ui.button('Încearcă din nou   ·   Enter',347,390,586,retry,true)
	ui.button('Înapoi pe drum   ·   Esc',347,449,586,_walk)
	return false

func _restore_bell_floor() -> void:
	if not valley.region: return
	valley.region.restore(story.data)
	PersonalEncounters.stage_traces(valley, story.data, valley.region)
	if not valley.can_walk(valley.hero.position):
		var anchor: Vector3 = valley.region.point(story.data.bells.anchor)
		valley.hero.position=valley.region.recover_position(valley.hero.position,anchor)

func _interact() -> void:
	var id := valley.nearby
	if _interact_bells(): return
	if valley.region:
		ui.toast('Apropie-te de un loc de cercetat sau de o ieșire.')
		return
	if id.is_empty():
		if not valley.room and ParishLife.at_porch(valley.hero.position,id):
			_parish_page('Pridvorul bisericii',ParishLife.PORCH_NOTE)
			return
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
	elif ParishLife.INSPECTIONS.has(id):
		_parish_inspection(id)
	elif id=='forge':
		_inventory(true)
	else:
		_dialogue({'speaker':Journey.PLACES[id],'words':GREETINGS[id],
			'voice_speaker':GREETING_VOICES.get(id,'')},false)

func _parish_inspection(id: String) -> void:
	_parish_page(Journey.PLACES[id],ParishLife.inspection_words(id,parish_life.tile_set),
		id=='horezu_pottery' and not parish_life.tile_set)

func _parish_page(title: String, words: String, offer_tile := false) -> void:
	_screen('dialogue')
	ui.box(143,389,994,294)
	ui.text(title,181,405,884,48,32,ui.GOLD,true)
	ui.text(words,181,457,915,131,22,ui.BONE,true)
	if offer_tile:
		ui.button('Așază semnul pe suport',181,602,451,_set_parish_tile,true)
		ui.button('Înapoi la drum',642,602,450,_walk)
	else:
		ui.button('Înapoi la drum',181,602,911,_walk,true)
	# An inspected place has no actor: the narrator reads it, keeping the place as the caption.
	valley.conversation.begin(valley,'',valley.nearby)
	_read_aloud('',words)
	_focus_parish_actions()

func _focus_parish_actions() -> void:
	for button: Button in ui.actions:
		button.gui_input.connect(func(event: InputEvent):
			if event is InputEventJoypadButton and event.button_index==JOY_BUTTON_A and event.pressed:
				button.accept_event()
				button.pressed.emit())
	ui.actions[0].grab_focus()

func _set_parish_tile() -> void:
	parish_life.set_tile()
	_walk('Săgeata arată cotul uliței spre fântână.')

func _personal_prompt() -> void:
	personal_button=ui.button('',810,84,448,_open_personal,false,40)
	personal_button.add_theme_font_size_override('font_size',18)
	_update_personal_prompt()

func _update_personal_prompt() -> void:
	var nearby := PersonalEncounters.nearby(valley,story)
	personal_button.visible=not nearby.is_empty()
	if not personal_button.visible: return
	if nearby.size()>1:
		personal_button.text='H  ·  Vorbe la popas'
	else:
		var page: Dictionary=nearby[0]
		personal_button.text='H  ·  '+page.speaker if page.actor else 'H  ·  Ascultă: '+page.speaker

func _open_personal() -> void:
	var pages := PersonalEncounters.nearby(valley,story)
	if pages.is_empty(): return
	if pages.size()==1:
		_personal_scene(pages[0])
		return
	_screen('personal')
	var rows := ceili(pages.size()/2.0)
	ui.box(143,248,994,126+rows*58)
	ui.text('Vorbe la popas',181,263,900,50,30,ui.GOLD,true)
	for i in pages.size():
		var page: Dictionary=pages[i]
		var label: String=page.speaker if page.actor else 'Ascultă: '+page.speaker
		personal_actions.append(ui.button('%d   %s'%[i+1,label],
			181+(i%2)*461,319+floori(i/2.0)*58,451,_personal_scene.bind(page),i==0))
	ui.button('Esc · Înapoi',181,322+rows*58,451,_close_personal,false,42)

func _personal_scene(page: Dictionary, follow_index := 0, message := '') -> void:
	_screen('personal')
	valley.conversation.begin_actor(valley,page.actor)
	var row := PersonalEncounters.entry(page.id)
	var choice := PersonalEncounters.answer(story.data,page.id)
	var lines: Array[String] = [row[2]]
	if choice>=0: lines=PersonalEncounters.follow_up(story.data,page.id,choice)
	var observation := PersonalEncounters.observation(page.id, choice)
	var observing := not observation.is_empty() and follow_index == lines.size()
	var words := observation if observing else lines[follow_index]
	ui.box(143,364,994,319)
	ui.text(page.speaker,181,383,911,41,32,ui.GOLD,true)
	ui.text(row[1],181,429,911,34,19,ui.AQUA)
	ui.text(words,181,469,911,114,22,ui.BONE,true)
	if choice<0:
		for i in 2:
			personal_actions.append(ui.button('%d   %s'%[i+1,row[3+i][0]],
				181+i*461,591,451,_choose_personal.bind(page,i),i==0))
	elif follow_index+1<lines.size() or (not observing and not observation.is_empty()):
		personal_actions.append(ui.button('Continuă   ·   Enter',181,591,451,
			_personal_scene.bind(page,follow_index+1),true))
	ui.button('Esc · Înapoi',181,646,200,_close_personal,false,31)
	if not message.is_empty(): ui.text(message,395,646,697,31,17,ui.GOLD)
	# The save key identifies the person even when this scene uses a different caption.
	if not observing: _read_aloud(row[0],words)

func _choose_personal(page: Dictionary, answer: int) -> void:
	var before := story.data.duplicate(true)
	if not PersonalEncounters.record(story.data,page.id,answer): return
	if _save():
		_personal_scene(page)
	else:
		story.data=before
		_personal_scene(page,0,'Nu am putut salva. Poți alege din nou.')

func _close_personal() -> void:
	if valley.room: _room()
	else: _walk()

func _personal_key(key: Key) -> void:
	if key==KEY_ESCAPE:
		_close_personal()
	elif key>=KEY_1 and key<KEY_1+personal_actions.size():
		personal_actions[key-KEY_1].pressed.emit()
	elif key in [KEY_ENTER,KEY_KP_ENTER]:
		if personal_actions.size()==1: personal_actions[0].pressed.emit()
		elif personal_actions.is_empty(): _close_personal()

func _finish_omen() -> void:
	valley.summer.finish(valley)
	revel.mute(true)
	revel.mute(muted)
	_advance()

func _dialogue(step:Dictionary, main:=true, bell_id: String='', next:=Callable(), context := '') -> void:
	if main and ProofBoard.Cases.CASES.has(step.get('evidence','')):
		_open_proof(step)
		return
	_screen('dialogue')
	bell_page=bell_id
	score_page=context if not context.is_empty() else bell_id
	mountain_page=step.get('chapter','')=='Fagul despicat'
	forest_page=step.get('chapter','')=='Codrul care șoptește'
	oath_page=step.get('chapter','')=='Fier și sânge'
	var speaker: String=step.get('voice_speaker',step.speaker)
	valley.conversation.begin(valley,speaker,valley.nearby)
	if valley.conversation.actor:
		ui.box(-8,-10,1296,44,Color('0e0a17'))
		ui.box(-8,694,1296,40,Color('0e0a17'))
	ui.box(143,389,994,294)
	ui.text(step.speaker if step.speaker else _site_name(valley.nearby),181,405,884,48,32,ui.GOLD,true)
	var words:String=step.words
	if main and bell_page.is_empty() and not mountain_page and not forest_page and not oath_page and story.data.q==10 and not story.in_arc() and story.data.choices.get('9')==0:
		words='Am primit și scrisoarea judelui. '+words
	var role: Array=ParishLife.ROLES.get(valley.nearby,[])
	var identify: bool=not valley.region and not valley.room and not role.is_empty() and (
		step.speaker==role[0] or step.speaker==Journey.PLACES[valley.nearby])
	ui.text(words,181,457,915,102 if identify else 131,20 if words.length()>220 else 22,ui.BONE,true)
	if identify: ui.text(role[1],181,559,915,34,18,ui.AQUA)
	if step.has('dye'):
		var learned:bool=bool(story.data.dyes & (1<<(step.dye-4)))
		var action: String='Îmbracă' if learned else 'Primește și îmbracă'
		ui.button(action+'   ·   '+Outfit.COLORS[step.dye],181,602,451,_learn_dye.bind(step.dye),true)
		ui.button('Nu acum',642,602,450,_walk)
	elif next.is_valid():
		ui.button('Continuă   ·   Enter',181,602,911,next,true)
	elif not main:
		ui.button('Înapoi',181,602,911,_walk,true)
	elif forest_page and story.data.forest==9:
		ui.button('Cântă ca să-l trezești   ·   Enter',181,602,911,_trial,true)
	elif step.has('trial'):
		ui.button('Începe proba   ·   Enter',181,602,911,_trial,true)
	elif step.has('choices'):
		var prompts: Dictionary=step.get('prompts',{})
		for i in step.choices.size():
			if prompts.is_empty() or prompts.has(i): bell_choice_answers.append(i)
		var count:=bell_choice_answers.size()
		choice_page=count>1
		var width: float=(911.0-10.0*(count-1))/count
		for i in count:
			var answer: int=bell_choice_answers[i]
			var prefix:=str(i+1)+'   ' if choice_page else ''
			ui.button(prefix+prompts.get(answer,step.choices[answer]),181+i*(width+10),602,width,_advance.bind(answer),i==0)
		if not bell_page.is_empty():
			ui.button('Esc · Înapoi',704,333,188,_walk,false,44)
	elif step.has('boss'):
		ui.button('Înfruntă adversarul',181,602,451,_fight,true)
		ui.button('Nu încă',642,602,450,_walk)
	else:
		ui.button('Continuă   ·   Enter',181,602,911,_advance,true)
	if identify: _focus_parish_actions()
	_read_aloud(speaker,words)

func _open_proof(step: Dictionary, resolved := Callable(), closed := Callable()) -> void:
	_screen('proof')
	forest_page=step.get('chapter','')=='Codrul care șoptește'
	proof_board=ProofBoard.new()
	var accept := resolved if resolved.is_valid() else _advance.bind(step.correct)
	var leave := closed if closed.is_valid() else _walk
	var speaker: String=step.get('voice_speaker',step.speaker)
	proof_board.build(ui,step,accept,leave,_speak_proof.bind(speaker,step.words))
	valley.conversation.begin(valley,speaker,valley.nearby)

func _speak_proof(speaker: String,words: String) -> void:
	if muted: return
	if voice.stream: voice.replay()
	else: voice.prepare(speaker,words,valley.conversation.actor,false)

func _read_aloud(speaker: String,words: String) -> void:
	voice.prepare(speaker,words,valley.conversation.actor,muted)
	if voice.stream:
		replay_button=ui.button('R   ·   Repetă',908,333,188,_repeat,false,44)
		replay_button.disabled=muted

func _read_board_intro(page: Dictionary) -> void:
	voice.prepare(page.get('voice_speaker',page.get('speaker','')),page.words,null,muted)
	if voice.stream:
		replay_button=ui.button('R · Repetă',222,638,155,_repeat,false,42)
		replay_button.disabled=muted

func _stop_board_intro() -> void:
	voice.clear()
	if is_instance_valid(replay_button):
		ui.actions.erase(replay_button)
		replay_button.hide()
		replay_button.queue_free()
		replay_button=null

func _repeat() -> void:
	if not muted: voice.replay()

func _start_relay_board(id: String, done: Callable, caption: String) -> void:
	_screen('bell_activity')
	score_page=id
	Bells.Relay.board(id,story.data.bells.events).build(ui,done,_walk,caption)

func _evidence_board(id: String, caption: String, done: Callable) -> void:
	_screen('bell_activity')
	score_page=id
	var view: Control=Deduction.new() if Deduction.TESTS.has(id) else EvidenceBoard.new()
	view.id=id
	view.build(ui,done,_walk,caption)

func _trial() -> void:
	var trial: String=story.task().get('trial','')
	if not forest_page and trial==Bells.Relay.Board.BELL:
		_start_relay_board(trial,func(_answer: int): _advance(),'Satul din vale')
		return
	if not forest_page and EvidenceBoard.BOARDS.has(trial):
		_evidence_board(trial,'Satul din vale',func(_answer: int): _advance())
		return
	var song:=forest_page
	_screen('trial')
	forest_page=song
	echoes=Echoes.new()
	echoes.note.connect(audio.cue)
	echoes.solved.connect(_advance,CONNECT_ONE_SHOT)
	echoes.build(ui,'iele' if song else story.task().trial,_walk)

func _advance(answer:=0) -> void:
	if not bell_page.is_empty():
		var region:=bell_page.get_slice('.',0)
		if region in ['glass','beyond'] and Bells.event(bell_page).get('combat',{}).has(answer):
			Bells.REGIONS[region].encounter.try_start(self,bell_page,answer)
			return
		if CourtEncounters.try_start(self,bell_page,answer) or Bells.REGIONS.copper.encounter.try_start(self,bell_page,answer): return
		_resolve_bell(bell_page,answer)
		return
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

func _prepare_bridge() -> void:
	if mode not in ['walk', 'dialogue'] or valley.room or valley.region:
		return
	if (valley.hero.position.distance_squared_to(Journey.SITES.bridge) > BRIDGE_PREP_DISTANCE_SQ
			or story.task().get('boss', -1) != 0):
		_discard_bridge()
		return
	if bridge_prepared:
		return
	if not bridge_view:
		# A hidden Node3D skips first-draw shader work. Render each phase in a
		# separate world once, without routing input or adding a visible layer.
		bridge_view = SubViewport.new()
		bridge_view.own_world_3d = true
		bridge_view.gui_disable_input = true
		bridge_view.size = Vector2i(320, 180)
		bridge_view.size_2d_override = Vector2i(1280, 720)
		bridge_view.size_2d_override_stretch = true
		bridge_view.msaa_3d = get_viewport().msaa_3d
		bridge_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(bridge_view)
		bridge_duel = _new_duel(0)
		bridge_duel.staged = true
		bridge_duel.process_mode = Node.PROCESS_MODE_DISABLED
		bridge_view.add_child(bridge_duel)
		return
	bridge_prepared = bridge_duel.prepare_next()
	bridge_view.render_target_update_mode = SubViewport.UPDATE_ONCE

func _discard_bridge() -> void:
	if bridge_view:
		bridge_view.queue_free()
		bridge_view = null
		bridge_duel = null
		bridge_prepared = false

func _new_duel(boss: int) -> Duel:
	var next := Duel.new()
	next.campaign = story.data.duplicate(true)
	next.campaign.boss = boss
	next.dress_campaign_hero = true
	return next

func _fight() -> void:
	_save()
	_screen('duel')
	remove_child(valley)
	var boss: int = story.task().boss
	duel_paused=false
	if boss == 0 and bridge_duel:
		duel = bridge_duel
		duel.finish_setup()
		duel.reparent(self, false)
		duel.camera.make_current()
		duel.process_mode = Node.PROCESS_MODE_INHERIT
		_discard_bridge()
	else:
		_discard_bridge()
		duel = _new_duel(boss)
		add_child(duel)
	duel.cue.connect(audio.cue)
	duel.resolved.connect(_after_duel,CONNECT_ONE_SHOT|CONNECT_DEFERRED)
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
	ui.button('Garderobă   ·   Schimbă aspectul',91,483,456,_restyle)
	ui.text('Vopsele de descoperit: cătun, târg și curtea străjerilor.',91,535,460,38,15,ui.FADED)
	ui.button('Înapoi la drum',91,579,456,_close_inventory,true)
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
	_discard_bridge()
	story.data.dyes |= 1<<(dye-4)
	story.data.coat=dye
	Outfit.dress(valley.hero.body,story.data)
	_walk('Poți alege din nou culoarea în Echipament (I).')
	_save()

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
	_resume_exploration()
	_save()

func _enter() -> void:
	if valley.region: return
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
	ui.button('Popas',795,22,145,_pause)
	ui.button('Jurnal   J',952,22,148,_journal)
	ui.button('Ieși   T',1112,22,146,_leave)
	for i in valley.objects.size():
		var key:String=valley.objects.keys()[i]
		var nameplate:String=Secrets.ROOMS[valley.room_id][key][0]
		ui.button('%d   ·   %s'%[i+1,nameplate],22,110+i*48,259,_approach.bind(i),false,42).add_theme_font_size_override('font_size',18)
	ui.box(22,639,1236,59,Color('121022df'))
	inspect_button=ui.button('Cercetează   ·   E',33,646,336,_inspect,true,45)
	inspect_button.add_theme_font_size_override('font_size',19)
	ui.text('WASD / săgeți · Mers        T · Ieși',380,644,851,48,19,ui.BONE,false,true)
	ui.make_toast()
	_personal_prompt()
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
	if step.has('evidence'):
		_open_proof(step,_record.bind(Secrets.RIDDLE_CORRECT),_room)
		return
	_screen('inspect')
	var speaker: String=step.get('voice_speaker',step.speaker)
	valley.conversation.begin(valley,speaker,valley.room_id)
	ui.box(143,389,994,294)
	ui.text(step.title+'    ·    '+step.speaker,181,405,910,48,28,ui.GOLD,true)
	ui.text(step.words,181,457,915,131,22,ui.BONE,true)
	choice_page=step.has('choices')
	if choice_page:
		for i in 2: ui.button(str(i+1)+'   '+step.choices[i],181+i*461,602,451,_record.bind(i),i==0)
	else: ui.button('Continuă   ·   Enter',181,602,911,_record,true)
	_read_aloud(speaker,step.words)

func _record(answer:=-1) -> void:
	var state:Dictionary=story.data.secrets
	var solved:bool=state.get('solved',false)
	var note:=Secrets.advance(valley.room_id,investigating,state,answer)
	_room(note)
	if not note.is_empty():
		audio.cue('bell')
		if _save() and not solved and state.solved: _inspect()

func _journal() -> void:
	if valley.region or story.data.bells.tracking:
		_bells_journal()
		return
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
	if not valley.room and story.data.bells.active:
		ui.button('A treia bătaie',91,628,456,_bells_journal,false,38)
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
	if valley.region: return
	story.data.bells.tracking=false
	story.data.tracking=false
	story.data.woodland=not story.data.woodland
	_walk()
	_save()
	_route(story.goal())

func _switch_path() -> void:
	if valley.region: return
	story.data.bells.tracking=false
	story.data.woodland=false
	story.data.tracking=not story.data.tracking
	_walk()
	_save()
	_route(story.goal())

func _bells_cases() -> void:
	_screen('bells_cases')
	BellsUI.cases(self)

func _bells_journal() -> void:
	_screen('bells_journal')
	BellsUI.journal(self)

func _map() -> void:
	_screen('map')
	if valley.region:
		BellsUI.map(self)
		return
	Atlas.show_map(ui,story,valley,_route,_walk)

func route_to(site_id: String) -> bool:
	if mode not in ['walk','map','journal','bells_journal']: return false
	return _route(site_id)

func _route(id:String) -> bool:
	if mode!='walk': _walk()
	valley.route.clear()
	if id.is_empty() or (not id.contains('.') and not Journey.SITES.has(id)): return false
	var local:=Bells.route_to(story.data,id)
	if local.is_empty():
		ui.toast('Încă nu ai trecere pe acolo.')
		return false
	if valley.nearby==local:
		ui.toast('Ai ajuns deja. Apasă E.')
		return true
	var position: Vector3
	if valley.region:
		position=valley.region.point(local)
	else:
		if not Journey.SITES.has(local): return false
		position=Journey.SITES[local]
	if valley.plot(position,true): return true
	ui.toast('Drumul e blocat. Fă un pas în lături.')
	return false

func _resume_exploration() -> void:
	if valley.room: _room()
	else: _walk()

func _pause() -> void:
	_screen('pause')
	var saved := _save()
	ui.open_panel('Popas','Nu am putut salva' if not saved else ['Progres salvat','Așteaptă puțin înainte să închizi pagina','Nesalvat · browserul blochează datele'][Durable.risk()])
	ui.button('Continuă',91,194,456,_resume_exploration,true)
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
	Durable.save_config(settings,PREFS)
	_pause()

func _toggle_sound() -> void:
	muted=not muted
	_apply_mute()
	settings.set_value('audio','muted',muted)
	Durable.save_config(settings,PREFS)
	if mode=='pause': _pause()

func _apply_mute() -> void:
	audio.mute(muted)
	revel.mute(muted)
	region_score.mute(muted)
	if valley: valley.mute_life(muted)
	if is_instance_valid(replay_button): replay_button.disabled=muted
	if muted: voice.silence()
	else: voice.replay()

func _help() -> void:
	return_to_title=mode=='title'
	_screen('help')
	ui.open_panel('Cum se joacă','Pe drum și în luptă')
	ui.text('Mergi cu WASD sau săgețile. Ține Shift ca să alergi. Cu Spațiu pornești spre obiectiv. Apasă E când ajungi. T deschide ușa, iar în casă alegi obiectele cu 1–3.\n\nMișcă mouse-ul pentru a privi. Alt (Option) eliberează cursorul. Poți roti camera și cu Q/C, înclina cu Page Up/Page Down și apropia cu + sau derulare verticală. R recentrează.\n\nEsc deschide popasul. M arată harta, J jurnalul, I echipamentul. În meniu, mergi cu Tab și alege cu Enter. R repetă o replică. F2 schimbă sunetul.',91,174,457,380,19,ui.BONE)
	ui.button('Înapoi',91,583,456,_title if return_to_title else _pause,true)
	ui.box(625,53,605,602)
	ui.text('Lupta',655,92,530,61,34,ui.GOLD,true)
	ui.text('Taie cu clic sau J. K dă lovitura grea, Y și O taie de sus ori de jos. Ține clicul secundar sau L pentru gardă. Spațiu te ferește în direcția ținută, implicit înapoi. I ridică pavăza.\n\nÎn duel și în luptele din ținuturi, Q folosește darul eroului, iar U trage cu arcul Arcașului. În arenă, A/D sau săgețile laterale te apropie ori te retrag. În ținuturi, E lucrează la semnul arătat.\n\nDupă prolog, X scoate arma lângă ruine, stejar sau altar. Cu R ții fiara în față. Când ești la adăpost, X pune arma în teacă.',655,165,530,423,20,ui.BONE)
	ui.text('H sau clic pe nume · O vorbă aparte, când ești aproape. Ține Alt pentru cursor.',655,596,530,49,17,ui.BONE)

var ending_page := 0

func _ending(index := 0) -> void:
	_screen('ending')
	ui.box(186,72,908,562)
	ui.text('Sfârșitul primului an',220,99,843,62,43,ui.GOLD,true,true)
	var pages := [Tale.ending(story.data.choices),Threads.aftermath(story.data.decisions),
		Secrets.ending(story.data.secrets),Journey.Midsummer.ending(story.data.vow)]
	if story.data.mountain==Journey.Mountain.STEPS.size(): pages.append(Journey.Mountain.ending(story.data.bronze))
	if story.data.forest==Journey.ForestTale.STEPS.size(): pages.append(Journey.ForestTale.ending(story.data.answers))
	if story.data.oath==Journey.Oath.STEPS.size(): pages.append(Journey.Oath.bells(story.data.pledges))
	pages=pages.filter(func(text: String): return not text.is_empty())
	ending_page=clampi(index,0,pages.size()-1)
	ui.text(pages[ending_page],229,161,822,200,23,ui.BONE,true,true)
	if not story.data.bells.active:
		ui.text(Tale.THIRD_TOLL,247,420,786,82,20,ui.BONE,true,true)
		ui.button('A treia bătaie · Continuă povestea',247,514,786,_start_bells,true,52)
		if ending_page==0:
			voice.prepare('',Tale.THIRD_TOLL,null,muted)
			if voice.stream:
				replay_button=ui.button('R · Repetă vestea',655,576,378,_repeat)
				replay_button.disabled=muted
	ui.button('Rămâi în sat',247,576,378,_walk)
	if pages.size()>1:
		ui.text('%d / %d'%[ending_page+1,pages.size()],550,366,180,44,20,ui.GOLD,false,true)
		ui.button('← · Înapoi',247,366,245,_ending.bind(ending_page-1),false,44).disabled=ending_page==0
		ui.button('Înainte · →',788,366,245,_ending.bind(ending_page+1),false,44).disabled=ending_page==pages.size()-1

func _pause_duel() -> void:
	duel.clear_combat_input()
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

func _sync_mouse(world_click := false, release := false) -> void:
	if DisplayServer.get_name()=='headless': return
	var direct := _direct() and not release and not Input.is_key_pressed(KEY_ALT)
	if OS.has_feature('web'):
		# Pointer lock is asynchronous. A request still pending when an overlay opens must also be released.
		JavaScriptBridge.eval('''
			if (!window.arenaReleasePointer) {
				window.arenaReleasePointer = () => {
					if (!window.arenaDirectLook && document.pointerLockElement === document.getElementById('canvas') && document.pointerLockElement) document.exitPointerLock();
				};
				document.addEventListener('pointerlockchange', window.arenaReleasePointer);
			}
			window.arenaDirectLook = %s;
			window.arenaReleasePointer();
		''' % ('true' if direct else 'false'))
		if direct and not world_click: return
	var pointer := Input.MOUSE_MODE_CAPTURED if direct else Input.MOUSE_MODE_VISIBLE
	if mode=='hunt' and pointer!=Input.mouse_mode: valley.hunt.clear_combat_input()
	Input.mouse_mode=pointer

func _look_delta(event: InputEventMouseMotion) -> Vector2:
	var delta := event.screen_relative
	if web_canvas:
		# Godot's Web backend multiplies movement by canvas backing pixels per CSS pixel.
		var bounds: JavaScriptObject=web_canvas.getBoundingClientRect()
		if web_canvas.width>0 and web_canvas.height>0:
			delta*=Vector2(float(bounds.width)/web_canvas.width,float(bounds.height)/web_canvas.height)
	return delta

func _input(event:InputEvent) -> void:
	if event is InputEventKey and event.keycode==KEY_F2 and event.pressed and not event.echo:
		_toggle_sound()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and ignore_primary_release:
		ignore_primary_release=false
		if not event.pressed:
			get_viewport().set_input_as_handled()
			return
	if _direct() and event is InputEventKey and event.keycode==KEY_ALT and not event.echo:
		drag_button=0
		_sync_mouse(false,event.pressed)
		return
	if _direct() and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and event is InputEventMouseMotion:
		var delta:=_look_delta(event)
		if delta!=Vector2.ZERO: valley.orbit(delta*Vector2(.0031,-.0025 if invert else .0025)*sensitivity)
		get_viewport().set_input_as_handled()
		return
	# Capture a drag that began in the world even if it ends over a control.
	if not drag_button: return
	if event is InputEventMouseMotion:
		if not rotating and event.position.distance_to(drag_start)>5:
			rotating=true
			valley.orbit((event.position-drag_start)*Vector2(.007,.0038))
		elif rotating: valley.orbit(event.relative*Vector2(.007,.0038))
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index==drag_button and not event.pressed:
		if not rotating and mode in ['walk','room'] and drag_button==MOUSE_BUTTON_LEFT: valley.click(event.position)
		drag_button=0
		get_viewport().set_input_as_handled()

func _notification(what:int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		drag_button=0
		ignore_primary_release=false
		if _direct(): _sync_mouse(false,true)
		if mode in ['hunt','duel']: _pause_unfocused.call_deferred()

func _pause_unfocused() -> void:
	if mode=='hunt': _rest_hunt()
	elif mode=='duel' and is_instance_valid(duel) and not duel_paused and not duel.finished:
		_pause_duel()

func _unhandled_input(event:InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed and not valley.region:
		if mode=='walk' and event.button_index==JOY_BUTTON_A:
			_interact()
		elif mode=='walk' and event.button_index==JOY_BUTTON_BACK:
			_map()
		elif mode=='map' and event.button_index in [JOY_BUTTON_BACK,JOY_BUTTON_B]:
			_resume_exploration()
		else: return
		get_viewport().set_input_as_handled()
		return
	if not _can_orbit(): return
	var captured:=_direct() and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED
	if event is InputEventPanGesture:
		if absf(event.delta.y)>absf(event.delta.x) and (captured or not get_viewport().gui_get_hovered_control()):
			valley.dolly(event.delta.y*.48)
			get_viewport().set_input_as_handled()
		return
	if not event is InputEventMouseButton or not event.pressed or event.is_canceled(): return
	if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		if captured or not get_viewport().gui_get_hovered_control():
			valley.dolly(-.48 if event.button_index==MOUSE_BUTTON_WHEEL_UP else .48)
			get_viewport().set_input_as_handled()
		return
	if _direct() and not captured and not event.alt_pressed:
		if event.button_index==MOUSE_BUTTON_LEFT:
			ignore_primary_release=true
			get_viewport().set_input_as_handled()
			_sync_mouse(true)
		return
	if mode=='hunt' and valley.hunt.handle_combat_event(event):
		get_viewport().set_input_as_handled()
		return
	if captured:
		if event.button_index!=MOUSE_BUTTON_LEFT: return
		get_viewport().set_input_as_handled()
		ignore_primary_release=true
		if mode=='walk': _interact()
		elif mode=='room': _inspect()
	elif event.button_index==MOUSE_BUTTON_LEFT or (mode!='hunt' and event.button_index in [MOUSE_BUTTON_RIGHT,MOUSE_BUTTON_MIDDLE]):
		get_viewport().set_input_as_handled()
		drag_button=event.button_index
		drag_start=event.position
		rotating=false

func _unhandled_key_input(event:InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo: return
	var key: Key=event.keycode
	if key==KEY_R and is_instance_valid(replay_button): _repeat()
	elif mode=='proof':
		if key==KEY_ESCAPE:
			if valley.room: _room()
			else: _walk()
		elif not proof_board.handle_key(key): return
	elif mode=='personal': _personal_key(key)
	elif key==KEY_H and mode in ['walk','room']: _open_personal()
	elif mode in ['court_combat','court_activity','court_story','bell_activity','bell_loading']: return
	elif mode=='omen':
		if key==KEY_ESCAPE: _finish_omen()
	elif key==KEY_R and mode in ['dialogue','inspect']: _repeat()
	elif key==KEY_R and mode=='hunt': valley.face_quarry()
	elif key==KEY_R and _can_orbit(): valley.recenter()
	elif _can_orbit() and key in [KEY_MINUS,KEY_PLUS,KEY_EQUAL,KEY_KP_SUBTRACT,KEY_KP_ADD]:
		valley.dolly(.48 if key in [KEY_MINUS,KEY_KP_SUBTRACT] else -.48)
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
			KEY_T: _leave()
			KEY_ESCAPE: _pause()
			KEY_I: _inventory()
			KEY_J: _journal()
			KEY_1,KEY_2,KEY_3: _approach(key-KEY_1)
			KEY_E,KEY_ENTER: _inspect()
	elif mode=='inspect':
		if key==KEY_ESCAPE and choice_page: _room()
		elif not choice_page and key==KEY_ESCAPE: _record()
		elif choice_page and key in [KEY_1,KEY_2]: _record(key-KEY_1)
		elif not choice_page and key in [KEY_E,KEY_ENTER,KEY_KP_ENTER]: _record()
	elif mode=='journal' and valley.room and key in [KEY_ESCAPE,KEY_J,KEY_ENTER]: _room()
	elif mode=='walk' and valley.region:
		match key:
			KEY_E,KEY_ENTER: _interact()
			KEY_SPACE: _route(valley.goal)
			KEY_J: _bells_journal()
			KEY_M: _map()
			KEY_I: _inventory()
			KEY_ESCAPE: _pause()
	elif mode=='walk':
		match key:
			KEY_T: _enter()
			KEY_X: _draw_weapon()
			KEY_G:
				var sight:=valley.wildlife.observe(valley.hero.position)
				ui.toast(sight if not sight.is_empty() else 'Nu zărești niciun animal prin preajmă.')
			KEY_E,KEY_ENTER: _interact()
			KEY_SPACE: _route(valley.goal)
			KEY_L: _track_bells()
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
	elif mode=='ending' and key in [KEY_LEFT,KEY_RIGHT]:
		_ending(ending_page+(1 if key==KEY_RIGHT else -1))
	elif key==KEY_ESCAPE:
		match mode:
			'create','confirm','slots': _title()
			'restyle': _back_to_gear()
			'inventory': _close_inventory()
			'talents','weapons','skills': _back_to_gear()
			'hunt_pause': _hunt_screen()
			'forest_notes': _journal()
			'bells_cases': _bells_journal()
			'help':
				if return_to_title: _title()
				else: _pause()
			'map','pause': _resume_exploration()
			'title': return
			_: _walk()
	elif key in [KEY_ENTER,KEY_KP_ENTER] and mode=='create': _begin()
	elif key in [KEY_ENTER,KEY_KP_ENTER] and not ui.actions.is_empty():
		if mode=='map' and valley.region:
			var focused:=get_viewport().gui_get_focus_owner()
			if focused is Button and ui.actions.has(focused): focused.pressed.emit()
		elif not choice_page: ui.actions[0].pressed.emit()
	elif mode=='dialogue' and choice_page and key>=KEY_1 and key<KEY_1+bell_choice_answers.size():
		_advance(bell_choice_answers[key-KEY_1])
	elif mode=='dialogue' and not choice_page and key==KEY_E: ui.actions[0].pressed.emit()
	elif key==KEY_M and mode=='map': _resume_exploration()
	elif key==KEY_J and mode in ['journal','bells_journal']: _resume_exploration()
	elif key==KEY_I and mode=='inventory': _close_inventory()
	else: return
	get_viewport().set_input_as_handled()
