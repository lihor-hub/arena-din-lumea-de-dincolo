extends SceneTree
## First-year callbacks in the later chapters: Tale.memory, the Court pages that quote side arcs,
## the Tărâm reactions (wreath, oak blood, lake song) and the homecoming stops (mill, lodge).
## Every variant must fit the dialogue box, appear only when its first-year fact exists and leave
## older saves (no vow, no decisions, no forest) on the text they had.
##   godot --headless -s regions/beyond/story/tests/memory_test.gd
## Run in a private imported copy with a private XDG_DATA_HOME.

const Journey = preload('res://journey.gd')
const Tale = preload('res://tale.gd')
const Folio = preload('res://folio.gd')
const CourtStory = preload('res://regions/court/story.gd')
const Scenes = preload('res://regions/beyond/story/scenes.gd')
const Homecoming = preload('res://regions/beyond/story/homecoming.gd')
const Fixture = preload('res://regions/beyond/story/tests/fixture.gd')

var checks := 0
var failures := 0
var lines := 0

func _initialize() -> void:
	call_deferred('run')

func check(ok: bool, label: String) -> bool:
	checks+=1
	if not ok:
		failures+=1
		push_error('FAIL '+label)
	return ok

func fits(words: String, label: String) -> void:
	lines+=1
	var size:=20 if words.length()>220 else 22
	var h:=Folio.Title.get_multiline_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,915,size).y
	check(h<=131,'fits (%d px) %s: %s'%[h,label,words.left(50)])
	for bad in ['ş','ţ','Ş','Ţ','  ']: check(not words.contains(bad),'clean text '+label)

func run() -> void:
	memory()
	court()
	beyond()
	homecoming()
	print('Memory callbacks: %d checks, %d lines measured, %d failures'%[checks,lines,failures])
	quit(int(failures>0))

## --- Tale.memory ---------------------------------------------------------------

func memory() -> void:
	var fresh := Journey.new()
	var year := Tale.memory(fresh.data)
	for key in ['wreath','ionut','petru','letter','costea','radu','gate','ilinca','bronze','song','clay','blood']:
		check(year[key]=='','a new save holds no first-year fact %s'%key)
	check(not year.forest_done and not year.oath_done and not year.mountain_done,'a new save finished no side story')
	check(Tale.memory({}).wreath=='','a bare dictionary reads as an old save')
	var d := {'vow':1,'decisions':{'1':0,'6':1,'10':1,'15':0},'choices':{'9':1,'17':1,'19':0},'bronze':0,
		'answers':[0,1],'pledges':[1,0],'forest':Journey.ForestTale.STEPS.size(),'oath':Journey.Oath.STEPS.size(),
		'mountain':Journey.Mountain.STEPS.size()}
	year=Tale.memory(d)
	var want := {'wreath':'given','ionut':'safta','petru':'fir','letter':'ilinca','costea':'jailed','radu':'kept',
		'gate':'sealed','ilinca':'married','bronze':'abbey','song':'returned','clay':'hearths','blood':'hero'}
	for key in want: check(year[key]==want[key],'memory %s = %s (got %s)'%[key,want[key],year[key]])
	check(year.forest_done and year.oath_done and year.mountain_done,'finished side stories read as finished')
	d.oath=Tale.OATH_LAKE
	check(Tale.memory(d).song=='given','the song is still the Iele’s before the oath reaches the lake')
	d.pledges=[0,1]
	d.oath=Journey.Oath.STEPS.size()
	check(Tale.memory(d).song=='given','the brothers’ blood leaves the song at the lake')
	d.answers=[1,0]
	check(Tale.memory(d).song=='petru','Petru’s name paid at the lake')
	check(Journey.Oath.STEPS[Tale.OATH_LAKE].at=='lake','OATH_LAKE is the oath’s lake scene')
	d.vow=0
	check(Tale.memory(d).wreath=='roof','vow 0 is the roof')

## --- Court -------------------------------------------------------------------------

func court_data(decisions: Dictionary, events: Dictionary = {}) -> Dictionary:
	var record := {'valley.slate':0}
	record.merge(events)
	return {'choices':{'9':0,'17':0,'19':1},'decisions':decisions,'style':0,'vow':0,'bells':{'active':true,'events':record}}

func court() -> void:
	var old := CourtStory.page('court.guard',court_data({})).words as String
	var fires := CourtStory.page('court.guard',court_data({'15':1})).words as String
	check(not old.contains('focurile de pace') and fires.contains('focurile de pace'),'Dinu remembers the peace fires only after side arc 15')
	fits(fires,'court.guard fires')
	var married := court_data({'15':0})
	married.choices['19']=0
	married.choices['17']=1
	fits(CourtStory.page('court.guard',married).words,'court.guard married sealed fires')
	var seen := {}
	for d6 in [-1,0,1]:
		for stroe in [0,1]:
			var dec := {} if d6<0 else {'6':d6}
			var words := CourtStory.page('court.infirmary',court_data(dec,{'court.stroe':stroe})).words as String
			fits(words,'court.infirmary d6=%d'%d6)
			seen[d6]=words
			check(words.contains('Petru, tăietorul'),'Iana still names Petru')
	check(seen[-1]!=seen[0] and seen[0]!=seen[1] and seen[-1]!=seen[1],'the spring decision changes the infirmary')
	check(seen[0].contains('apa vie') and seen[1].contains('brad'),'healed and watered-fir variants read as such')
	for d15 in [-1,0,1]:
		var dec := {} if d15<0 else {'15':d15}
		for mircea in [false,true]:
			var words := CourtStory.page('court.costea',court_data(dec,{'court.mircea':0} if mircea else {})).words as String
			fits(words,'court.costea d15=%d'%d15)
			check(words.contains('conacul')==(d15>=0),'Costea corrects the ravine lie only if he told it (d15=%d)'%d15)
	for d1 in [-1,0,1]:
		for bargain in [0,1]:
			for d15 in [0,1]:
				var dec := {'15':d15}
				if d1>=0: dec['1']=d1
				var words := CourtStory.page('court.farewell',court_data(dec,{'court.bargain':bargain})).words as String
				fits(words,'court.farewell d1=%d'%d1)
				check(words.contains('moară')==(d1>=0),'Costea remembers the mill boy only after side arc 1 (d1=%d)'%d1)

## --- Tărâm ---------------------------------------------------------------------

func beyond_data(year: Dictionary) -> Dictionary:
	var d := Fixture.arrived({})
	for key in year: d[key]=year[key]
	return d

func beyond() -> void:
	for vow in [-1,0,1]:
		for answer in [0,1]:
			var lines_out: Array = Scenes.reaction('beyond.name',answer,beyond_data({'vow':vow}))
			check(lines_out.size()==(1 if vow<0 else 2),'Mărioara adds the wreath only after a vow (vow=%d)'%vow)
			check(lines_out[0].words.contains('Mărioara'),'she still says her name first')
			for line in lines_out: fits(line.words,'beyond.name vow=%d'%vow)
			if vow>=0: check(lines_out[1].words.contains('Tu nu-ți amintești'),'she remembers what the hero cannot')
	var done := Journey.Oath.STEPS.size()
	var cases := [
		[{'pledges':[0,0],'oath':done},2], [{'pledges':[0,1],'oath':done},1], [{'pledges':[0,0],'oath':8},1], [{},1],
	]
	for c in cases:
		var out: Array = Scenes.reaction('beyond.threshold',0,beyond_data(c[0]))
		check(out.size()==c[1],'Ignat hears the pear trees only for the hero’s blood in a sealed oak %s'%str(c[0]))
		for line in out: fits(line.words,'beyond.threshold')
	var songs := [[{'answers':[0,0],'pledges':[1,1],'oath':done},'Nu cânți'],[{'answers':[0,0],'pledges':[0,0],'oath':done},'strâmb'],
		[{'answers':[1,0],'pledges':[0,0],'oath':done},''],[{},'']]
	for c in songs:
		var out: Array = Scenes.reaction('beyond.cradle',0,beyond_data(c[0]))
		check(out.size()==(1 if c[1]=='' else 2),'Sânziana hears the hero’s song state %s'%str(c[0]))
		if c[1]!='': check(out[1].words.contains(c[1]),'song line '+c[1])
		for line in out: fits(line.words,'beyond.cradle')
	check(Scenes.reaction('beyond.cradle',1,beyond_data(songs[0][0])).size()==1,'only the sung lullaby reads the song')

## --- Homecoming ------------------------------------------------------------------

func home_data(oath: int, life: int, year: Dictionary) -> Dictionary:
	var d := Fixture.arrived({})
	check(Fixture.prefix(d,'beyond.vigil',{'beyond.life':life}),'reach the vigil for the homecoming')
	var r: Dictionary = d.bells.events
	r['beyond.vigil']=0
	for id in ['valley.reunion','valley.lucahome','valley.after']: r[id]=0
	r['valley.oath']=oath
	for key in year: d[key]=year[key]
	return d

func homecoming() -> void:
	var done := Journey.Oath.STEPS.size()
	var forest := Journey.ForestTale.STEPS.size()
	var years := [
		{'vow':-1,'decisions':{},'forest':0,'oath':0,'answers':[],'pledges':[]},
		{'vow':0,'decisions':{'1':0}},
		{'vow':1,'decisions':{'1':1},'forest':forest,'answers':[0,0],'oath':done,'pledges':[1,1]},
		{'vow':1,'forest':forest,'answers':[0,0],'oath':done,'pledges':[0,0]},
		{'vow':0,'forest':forest,'answers':[1,1],'oath':done,'pledges':[0,1]},
		{'vow':0,'forest':forest,'answers':[1,1],'oath':4,'pledges':[0]},
	]
	var lodges := 0
	for oath in [0,1,2]:
		for life in [0,1,2]:
			for year in years:
				var d := home_data(oath,life,year)
				var end := Homecoming.ending(d)
				if not check(Homecoming.ENDINGS.has(end),'ending reached oath=%d life=%d'%[oath,life]): continue
				var stops := Homecoming.stops(d)
				check(stops.size()<=8,'the journal lists every stop (%d) in %s'%[stops.size(),end])
				var memory := Tale.memory(d)
				var lodge := Homecoming.stop('lodge',d)
				check(lodge.is_empty()!=(memory.forest_done and memory.oath_done),'the lodge opens only after both forest stories')
				if not lodge.is_empty():
					lodges+=1
					check(lodge.speaker=='Vânătorul Petru','Petru speaks at the lodge')
					check(lodge.words.contains('cântecul tău')==(memory.song=='given'),'Mihai keeps the song only when it was given')
				for stop in stops: fits(stop.words,'home %s %s'%[end,stop.at])
				var mill := Homecoming.stop('mill',d)
				if mill.speaker=='Mărioara':
					check(mill.words.to_lower().contains('cunun')==(memory.wreath!=''),'Mărioara speaks of the wreath only after a vow')
				if mill.speaker=='Morărița Safta':
					check(mill.words.contains('Ionuț')==(memory.ionut!=''),'Safta speaks of Ionuț only after side arc 1')
	check(lodges>0,'some homecoming reached the lodge')
