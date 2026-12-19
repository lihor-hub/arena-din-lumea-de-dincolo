extends RefCounted

const Copper = preload('res://regions/copper/story/facts.gd')
const Facts = preload('res://regions/glass/story/facts.gd')
const Ascent = preload('res://regions/glass/interactions/ascent.gd')
const AscentView = preload('res://regions/glass/interactions/ascent_view.gd')
const Light = preload('res://regions/glass/interactions/light.gd')
const LightView = preload('res://regions/glass/interactions/light_view.gd')
const HOSPICE := 'glass.hospice'
const CLIMB := 'glass.ascent'
const RESCUE := 'glass.luca'
const ACTIVITIES := [HOSPICE,CLIMB,RESCUE]
const EXIT_CHOICES := ['Lasă funia la corn', 'Marchează ieșirea din ocnă']

## Call in Campaign._open_bell_event before the old glass.luca workbench.
static func try_start(game: Node, id: String) -> bool:
	if id not in ACTIVITIES or game.mode!='walk' or not game.valley.region: return false
	var catalog: Script=game.Bells
	var data: Dictionary=game.story.data
	var step: Dictionary=catalog.event(id)
	if not data.bells.tracking or not catalog.available(data,id) or step.at!=game.valley.nearby: return false
	if id==RESCUE and Facts.legacy(data.bells.events): return false
	if catalog.site_address(step.at)!=['glass',data.bells.floor] or data.bells.region!='glass': return false
	var expected:=2 if id==CLIMB else 1
	if catalog.choices(step)!=expected: return false
	var kicker: String=game.valley.region.spec.name
	var resolve:=func(answer: int): game._resolve_bell(id,answer)
	var view: Control
	var lit: bool=data.bells.events.has(HOSPICE)
	if id==CLIMB:
		view=AscentView.new()
		var record: Dictionary=data.bells.events
		var rope_case: int=record.get('glass.rope',-1)
		var short: bool=Facts.rope(record)=='veta' and rope_case!=0
		view.sim=Ascent.new(lit,Facts.guided(record),short,Facts.answer(record,'glass.keepsake'),rope_case>=0)
	else:
		view=LightView.new()
		view.sim=Light.new(id==HOSPICE,data.bells.events.get(CLIMB,-1),lit)
	view.intro=catalog.page(data,id)
	if view.intro.get('words','').is_empty(): view.intro=page(id,data)
	game._screen('bell_activity')
	view.build(game.ui,resolve,func(): game._walk('Poți reveni la lucrare. Rămâne numai ce ai pecetluit.'),kicker)
	return true

static func page(id: String, data: Dictionary) -> Dictionary:
	if id==HOSPICE:
		return {'speaker':'Bolnița Sfântului Ilie','words':'Pe vatră e o strachină întoarsă. Sub ea, un capăt de fitil. Cineva a vrut să-l păstreze uscat pentru următorul om. Aprinzi lampa și vezi ramele mișcătoare, lustruite acolo unde intră degetele.'}
	if id==CLIMB:
		var words := 'Deasupra podului, vântul ridică bruma în fâșii. Poți ieși pe corn dacă lași o funie legată sus. Dosul muntelui duce pe lângă troliul ocnei; acolo o iei după aerul care iese.'
		match data.get('bronze',-1):
			0: words+=' La primul răgaz, clopotul dinspre mănăstire se aude peste gheață.'
			1: words+=' Ghida îți arată cârpa din fag: „În dosul stâncii nu se zbate. Pe acolo e adăpost.”'
		if data.get('bells',{}).get('events',{}).has(HOSPICE): words+=' De la lampă ai văzut piatra uscată de sub cerdac.'
		return {'speaker':'Muchia oglinzilor','words':words}
	if id=='glass.reflection':
		var words := 'În sticlă vezi războiul de țesut așa cum era ieri: Mărioara izbește cu palma în suveica blocată, apoi o scoate cu grijă. Din cealaltă oglindă Luca o privește. Tot ridică mâna, dar palma i se oprește în luciu.'
		match Copper.echoes(data).get('plate',''):
			'sluice': words+=' Pe rama lui se usucă o urmă albă: semnul Linei că stăvilarul ține.'
			'bell': words+=' Pe sticla lui rămâne urma palmei lui Achim. Luca se uită la ea și nu știe ce să întrebe.'
			'melted': words+=' În dosul luciului crește o casă cu prag nou. Oana îl măsoară cu piciorul.'
			'tongue': words+=' Din luncă vine o bătaie scurtă. Luca nu-și retrage palma: e schimbul străjii, nu plata.'
		return {'speaker':'Luciul stâncii','words':words}
	if id!='glass.shelter': return {}
	var words := 'Pui palma pe piatră și încerci fiecare muchie cu piciorul. Pâcla alunecă de pe o adâncitură și lasă la vedere o treaptă.'
	if data.get('bronze',-1)==0: words='Bate clopotul maicii starețe, cu bronzul din fag în glas. Ecoul lui se rupe spre dreapta. Acolo e treapta pe care o caută Luca.'
	if data.get('bronze',-1)==1: words='Pe sub ramurile fagului crescut la loc, aerul stă locului. Sub frunze vezi o treaptă ferită de brumă.'
	return {'speaker':'Adăpostul de pe creastă','words':words}
