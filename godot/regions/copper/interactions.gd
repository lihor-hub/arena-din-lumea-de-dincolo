extends RefCounted

const Water = preload('res://regions/copper/interactions/water.gd')
const WaterView = preload('res://regions/copper/interactions/water_view.gd')
const Forge = preload('res://regions/copper/interactions/forge.gd')
const ForgeView = preload('res://regions/copper/interactions/forge_view.gd')
const Facts = preload('res://regions/copper/story/facts.gd')
const ACTIVITIES := [Water.CONVOY,Water.SLUICE,'copper.forge']

## Call before Workbench (legacy forge) and the generic dialogue.
static func try_start(game: Node, id: String) -> bool:
	if id not in ACTIVITIES or game.mode!='walk' or not game.valley.region: return false
	var catalog: Script=game.Bells
	var data: Dictionary=game.story.data
	var event: Dictionary=catalog.event(id)
	if not data.bells.tracking or not catalog.available(data,id) or event.at!=game.valley.nearby or catalog.choices(event)!=2: return false
	if catalog.site_address(event.at)!=[data.bells.region,data.bells.floor]: return false
	var kicker: String=game.valley.region.spec.name
	var finished:=func(answer: int): game._resolve_bell(id,answer)
	game._screen('bell_activity')
	if id=='copper.forge':
		var view:=ForgeView.new()
		view.intro=catalog.page(data,id)
		view.sim=Forge.new(data.bells.events.get(Water.SLUICE,-1)==1)
		view.build(game.ui,finished,game._walk,kicker)
	else:
		var view:=WaterView.new()
		view.intro=page(id,data)
		var moved: bool=data.bells.events.get('copper.flour',-1)==1
		view.sim=Water.new(id,moved)
		view.fitting=Facts.fitting(data.bells.events)
		if id==Water.SLUICE and moved: view.fitting+=' Lina a mutat sacii; stuful poate primi încă două măsuri.'
		view.build(game.ui,finished,game._walk,kicker)
	return true

static func page(id: String, data: Dictionary) -> Dictionary:
	if id==Water.CONVOY:
		return {'speaker':'Căruța oprită pe grind','words':'La primul semn răspunde o voce, la al doilea lovește o talpă de cizmă în lemn. Sunt doi oameni pe grind; unul își ține celălalt picior cu mâna. „De noi să tragi întâi”, strigă căruțașul. „Arama am prins-o de țăruș. Nu ține până mâine, dar ține cât să vezi dacă ne împinge apa până la rampă.”'}
	if id==Water.SLUICE:
		var copper := Facts.fitting(data.get('bells',{}).get('events',{}))
		return {'speaker':'Cumpăna stăvilarului','words':'Rada își leagă șorțul de stâlp, la cât a urcat apa ultima oară. '+copper+' Cealaltă cale duce viitura prin gârla veche. Casele scapă și pe acolo, dar stuful și coșurile rămân sub apă. Lina încearcă pe rând măsurile înainte să pună mâna pe zăvor.'}
	if id=='copper.breach':
		return {'speaker':'Urma de la Digul Rupt','words':'O singură roată a trecut dincolo de ruptură. Celelalte urme sunt de om. Lângă par e un semn vechi, pentru un loc unde se leagă funia. Deasupra semnului stă o tăietură proaspătă: cineva a mutat țărușul mai sus, să nu lase carul în apă.'}
	if id=='copper.silt':
		if data.bells.events.get(Water.SLUICE,-1)==1:
			return {'speaker':'Gârla de sub stuf','words':'Gârla se vede acum după felul cum se pleacă stuful, pe toată lățimea vechiului tău drum. Tudora a prins o linie de scoici deasupra apei, de văzut din barcă. Sub ele, câmpul nu mai e potecă.'}
		return {'speaker':'Hotarul din stuf','words':'Între semne încă e uscat. Pe luțul alb se văd opincile Linei și ale cuiva cu pas mai mic; a adus creta pentru semnul de mâine.'}
	if id=='copper.petru':
		var words := '„Cine ajunge pe lac să-și spună numele întreg. Altfel, când seacă fântâna, nu vom ști pe cine să chemăm.” Sub vorbele Ilenii e desenat un corn de cerb, semnul casei vânătorului Petru.'
		if not data.answers.is_empty() and data.answers[0]==1:
			words='„Petru, tatăl lui Mihai. Nume rostit la lac, de păstrat cât ține apa.” Ielele îl mai cheamă la judecată și au păstrat o urmă în aramă. Dacă i s-ar șterge din amintire, ar ști de unde să-l ia.'
		elif not data.answers.is_empty():
			words='Lângă cornul de cerb al vânătorului Petru vezi semnul cu care ai învățat cântecul pentru Mihai. Ielele au înscris aici cântecul, din seara când l-ai lăsat la apă.'
		return {'speaker':'Însemnarea Ielelor','words':words}
	if id=='copper.names':
		return {'speaker':'Tabla minerilor','words':'Cuiele mari țin în perete trei foi de aramă. Un nume e încadrat de două mâini mici. Sub el: „Aici puneam palma, să văd cât ai crescut.” Pe dosul foii e semnul aceluiași clopot ca pe tăblița Ilincăi.'}
	if id=='copper.trail':
		var words := 'Lângă potecă zace dalta lui Luca. A lăsat o crestătură în piatră, drept săgeată, spre creastă.'
		if data.bells.events.get('copper.forge',-1)==0: words+=' Du-i vestea că foaia cu nume a scăpat. La șase nume, Rada poate arăta șapte plăți.'
		elif data.bells.events.get('copper.forge',-1)==1: words+=' Turnătorul ți-a dat și bucata turnată. E încă învelită în șorțul lui Luca.'
		return {'speaker':'Urma spre creastă','words':words}
	return {}
