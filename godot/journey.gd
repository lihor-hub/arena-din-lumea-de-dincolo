extends RefCounted

const Horezu = preload('res://horezu/layout.gd')
const Bells = preload('res://regions/catalog.gd')
const Mountain = preload('res://mountain_tale.gd')
const Oath = preload('res://oath_tale.gd')
const Smith = preload('res://smith.gd')
const ForestTale = preload('res://forest_tale.gd')
const TALENTS := ['Inimă de zimbru   ·   +20 viață','Pas de cerb   ·   +24 suflu','Harul apei   ·   +25 mană']
const Tale = preload('res://tale.gd')
const Midsummer = preload('res://midsummer.gd')
const Threads = preload('res://threads.gd')
const Secrets = preload('res://secrets.gd')
const Outfit = preload('res://outfit.gd')
const Appearance = preload('res://hero_face/appearance.gd')
const Durable = preload('res://durable.gd')
const SLOT := 'user://juramant.json'
const DYES := {'hamlet':4,'market':5,'bailey':6}
const SITES := {
	'horezu_pottery':Horezu.POTTERY, 'horezu_well':Horezu.WELL,
	'hamlet':Vector3(-26,0,1), 'market':Vector3(14,0,4), 'bailey':Vector3(14,0,-30),
	'mill':Vector3(-19,0,1), 'spring':Vector3(20,0,-22), 'shrine':Vector3(-19,0,-31), 'watch':Vector3(17,0,-51),
	'square':Vector3(0,0,6), 'toader':Vector3(-6,0,2), 'forge':Vector3(7,0,2),
	'bridge':Vector3(0,0,-7), 'grave':Vector3(-12,0,-14), 'manor':Vector3(11,0,-15),
	'cart':Vector3(-6,0,-24), 'fort':Vector3(5,0,-32), 'ilinca':Vector3(-5,0,-33),
	'nest':Vector3(-15,0,-39), 'ravine':Vector3(9,0,-41), 'gate':Vector3(0,0,-47),
	'throne':Vector3(0,0,-57), 'ruts':Vector3(1,0,-20), 'plume':Vector3(-9,0,-36), 'ford':Vector3(0,0,-52),
	'pass':Vector3(-38,0,-33), 'sheep':Vector3(-49,0,-21), 'hollow':Vector3(-62,0,-32),
	'hermit':Vector3(-75,0,-22), 'crest':Vector3(-76,0,-48), 'abbey':Vector3(-56,0,-54),
	'glade':Vector3(40,0,-24), 'lodge':Vector3(53,0,-39), 'ruin':Vector3(69,0,-24), 'well':Vector3(83,0,-45),
	'dance':Vector3(98,0,-28), 'lake':Vector3(113,0,-48), 'roots':Vector3(131,0,-32), 'altar':Vector3(138,0,-54)
}
const PLACES := {
	'horezu_pottery':'Atelierul olarului', 'horezu_well':'Fântâna de la livadă',
	'hamlet':'Cătunul țesătoarelor', 'market':'Ulița târgului', 'bailey':'Curtea străjerilor',
	'mill':'Moara din luncă', 'spring':'Izvorul Tămăduirii', 'shrine':'Troița din munte', 'watch':'Turnul de veghe',
	'square':'Piața satului', 'toader':'Judele Toader', 'forge':'Fierăria lui Manea',
	'bridge':'Podul de Piatră', 'grave':'Cimitirul', 'manor':'Conacul lui Radu',
	'cart':'Carul din codru', 'fort':'Cetatea lui Mircea', 'ilinca':'Ilinca',
	'nest':'Cuibul de pe stânci', 'ravine':'Prăpastia Focului', 'gate':'Poarta de Aramă',
	'throne':'Scaunul zmeilor', 'ruts':'Răscrucea', 'plume':'Cele trei pene', 'ford':'Apa Umbrelor',
	'pass':'Poteca fagilor', 'sheep':'Stâna din plai', 'hollow':'Fagul despicat',
	'hermit':'Chilia pustnicului', 'crest':'Piatra Vântului', 'abbey':'Mănăstirea din nori',
	'glade':'Poarta codrului', 'lodge':'Casa vânătorului', 'ruin':'Satul fără fum', 'well':'Fântâna de lut',
	'dance':'Poiana Ielelor', 'lake':'Lacul Ielelor', 'roots':'Stejarul legământului', 'altar':'Altarul celor doi'
}
const START := Vector3(0,0,10)
# Existing links that close the parish circuit and continue to the mountain.
const SHRINE_APPROACH := [Vector2(-5.9,-24),Vector2(-10.2,-26),Vector2(-14.6,-29.4),Vector2(-17.1,-30.8),Vector2(SITES.shrine.x,SITES.shrine.z)]
const SHRINE_TRAIL := [Vector2(SITES.shrine.x,SITES.shrine.z),Vector2(-26,-32.6),Vector2(-33,-33)]
var data: Dictionary

func _init() -> void:
	create('Toma',0,0)

func create(hero_name: String, style: int, coat: int) -> void:
	data = {'name':hero_name.strip_edges().left(20), 'style':style, 'coat':coat, 'q':0,
		'mountain':0, 'bronze':-1, 'tracking':false,
		'forest':0, 'answers':[], 'woodland':false, 'talent':-1,
		'oath':0, 'pledges':[], 'hunts':[], 'arm':0, 'forged':1, 'skills':[0,0,0],
		'eve':0, 'vow':-1, 'dyes':0, 'secrets':{}, 'arc':0, 'decisions':{}, 'hair':0, 'skin':0, 'clue':false, 'gold':0, 'owned':0, 'weapon':0, 'armor':0, 'charm':0, 'choices':{}, 'x':START.x,'z':START.z,'bells':Bells.fresh()}
	if data.name.is_empty(): data.name = 'Toma'

func in_prologue() -> bool:
	return data.eve<Midsummer.STEPS.size()

func celebrating() -> bool:
	if not in_prologue(): return false
	for i in data.eve:
		if Midsummer.STEPS[i].has('omen'): return false
	return true

func in_arc() -> bool:
	return Threads.ARCS.has(data.q) and data.arc<Threads.ARCS[data.q].size()

func task() -> Dictionary:
	if in_prologue():
		var page:=Midsummer.adapt(Midsummer.STEPS[data.eve],data.vow).duplicate()
		page.chapter='Noaptea de Sânziene'
		return page
	if in_arc():
		var step := Threads.adapt(Threads.ARCS[data.q][data.arc],data.decisions)
		step.chapter=Tale.STEPS[data.q].chapter
		return step
	if not data.clue and Tale.CLUES.has(data.q): return Tale.CLUES[data.q]
	if data.q>=Tale.STEPS.size(): return {}
	return Midsummer.adapt(Threads.adapt(Tale.STEPS[data.q],data.decisions),data.vow)

func mountain_task() -> Dictionary:
	if in_prologue(): return {}
	var step:=Mountain.step(data.mountain,data.bronze)
	if not step.is_empty(): step.chapter='Fagul despicat'
	return step

func forest_task() -> Dictionary:
	if in_prologue() or data.forest>=ForestTale.STEPS.size(): return {}
	var page:=ForestTale.step(data.forest,data.answers).duplicate()
	page.chapter='Codrul care șoptește'
	return page

func oath_task() -> Dictionary:
	if data.forest!=ForestTale.STEPS.size(): return {}
	var step:=Oath.step(data.oath,data.pledges,data.answers)
	if not step.is_empty():
		step.chapter='Fier și sânge'
		if step.has('hunt') and step.hunt in data.hunts: step.title='Cercetează locul luptei'
	return step

func advance_oath(answer:int) -> void:
	var page:=oath_task()
	if page.is_empty() or (page.has('hunt') and page.hunt not in data.hunts): return
	if page.has('choices'):
		if answer not in [0,1]: return
		data.pledges.append(answer)
	data.oath+=1
	data.tracking=false
	data.woodland=data.oath<Oath.STEPS.size()

func advance_forest(answer:int) -> void:
	var page:=forest_task()
	if page.is_empty(): return
	if page.has('correct'):
		if answer!=page.correct: return
	elif page.has('choices'): data.answers.append(answer)
	data.forest+=1
	data.tracking=false
	data.woodland=data.forest<ForestTale.STEPS.size()

# Derive rewards from completed objectives so old saves get credit and repeat visits never farm XP.
static func experience(d:Dictionary) -> int:
	return d.q*15+d.mountain*10+d.forest*10+d.get('oath',0)*10+d.get('hunts',[]).size()*20+d.decisions.size()*15+(25 if d.secrets.get('solved',false) else 0)

func tracked() -> Dictionary:
	if data.woodland: return forest_task() if data.forest<ForestTale.STEPS.size() else oath_task()
	return mountain_task() if data.tracking else task()

func goal() -> String:
	return tracked().get('at','square')

func advance_mountain(answer:int) -> void:
	var page:=mountain_task()
	if page.is_empty(): return
	if page.has('choices'):
		data.bronze=answer
		if answer==0: data.mountain+=1 # The abbess keeps the bronze; skip the return to the beech.
	data.mountain+=1
	data.tracking=data.mountain<Mountain.STEPS.size()
	data.woodland=false

static func inside(x:float,z:float) -> bool:
	return z>=-62 and ((x>=-33 and x<=33 and z<=14) or (x>=-85 and x<=145 and z<=-10))

func advance(answer := 0) -> void:
	var step := task()
	if step.is_empty(): return
	if in_prologue():
		if step.has('choices'): data.vow=answer
		data.eve+=1
		return
	if in_arc():
		if step.has('correct'):
			if step.correct!=answer: return
		elif step.has('choices'): data.decisions[str(data.q)]=answer
		data.arc+=1
		return
	data.arc=0
	if step.has('correct'):
		data.clue=step.correct==answer
		return
	data.clue=false
	if step.has('choices'): data.choices[str(data.q)] = answer
	if step.has('boss'): data.gold += 25
	data.q += 1

func equip(i: int, buy: bool) -> bool:
	if i<0 or i>=Outfit.GEAR.size(): return false
	var key: String = Outfit.GEAR[i]
	if not data.owned & (1<<i):
		if not buy or data.gold<Outfit.COST[i]: return false
		data.gold -= Outfit.COST[i]
		data.owned |= 1<<i
	data[key] = 1-data[key]
	return true

func can_continue_bells() -> bool:
	return not in_prologue() and data.q==Tale.STEPS.size()

func start_bells() -> bool:
	if not can_continue_bells() or data.bells.active: return false
	data.bells.active=true
	data.bells.tracking=true
	return true

func resolve_bell(id: String, answer: int) -> bool:
	if not Bells.available(data,id) or answer<0 or answer>=Bells.choices(Bells.event(id)): return false
	if Bells.event(id).at.contains('.') and Bells.site_address(Bells.event(id).at)!=[data.bells.region,data.bells.floor]: return false
	if id.begins_with('valley.') and data.bells.region!='valley': return false
	if id=='valley.oath' and not Bells.Home.allows_oath(data,answer): return false
	var region:=id.get_slice('.',0)
	if region in ['copper','glass','beyond'] and not Bells.REGIONS[region].story.allows_answer(data.bells.events,id,answer): return false
	if id=='court.nae' and answer==0:
		var price: int = Bells.REGIONS.court.story.nae_price(data)
		if data.gold<price: return false
		if price>0:
			data.gold-=price
			data.bells.nae_paid=true
	data.bells.events[id]=answer
	if id=='valley.oath' and answer==1 and Bells.REGIONS.copper.story.echoes(data).get('border_paid',false):
		data.bells.kept_achim_payment=true
	data.gold+=Bells.reward(id,answer)
	return true

func travel_bells(from_site: String) -> String:
	if Bells.site_address(from_site)!=[data.bells.region,data.bells.floor]: return ''
	var landing:=Bells.portal(data,from_site)
	if landing.is_empty(): return ''
	var address:=Bells.site_address(landing)
	data.bells.region=address[0]
	data.bells.floor=address[1]
	data.bells.anchor='' if address[0]=='valley' else landing
	data.bells.tracking=true
	return landing

func completed_legacy_copper() -> bool:
	var record: Dictionary = data.bells.events
	return record.has('copper.trail') and not record.has(Bells.REGIONS.copper.story.MARKER)

func copy_for_copper(target: String) -> bool:
	if not completed_legacy_copper() or Durable.exists(target): return false
	var replay = get_script().new()
	replay.data=data.duplicate(true)
	replay.data.erase('rev')
	var record: Dictionary = replay.data.bells.events
	for id in record.keys():
		if id=='copper.trail' or id.begins_with('glass.') or id.begins_with('beyond.') or Bells.Home.EVENTS.has(id) or Bells.Winter.EVENTS.has(id):
			replay.data.gold-=Bells.reward(id,record[id])
			record.erase(id)
	replay.data.bells.merge({
		'region':'copper','floor':'foundry','tracking':true,
		'anchor':'copper.entry' if data.choices.get('17')==0 else 'copper.well',
	},true)
	if not valid(replay.data): return false
	return replay.save(Vector3.ZERO,target)

func save(p: Vector3, slot := SLOT) -> bool:
	if data.bells.region=='valley':
		data.x = p.x
		data.z = p.z
	# Web: a monotonic revision lets load pick the newest of the file and its journal.
	var had_rev := data.has('rev')
	var prev_rev: Variant = data.get('rev')
	if Durable.active(): data.rev=Durable.next_rev(slot,data)
	var text := JSON.stringify(data)
	var file := FileAccess.open(slot+'.new',FileAccess.WRITE)
	if not file:
		if had_rev: data.rev=prev_rev
		else: data.erase('rev')
		return false
	file.store_string(text)
	file.flush()
	var write_ok := file.get_error()==OK
	file.close()
	if not write_ok or DirAccess.rename_absolute(slot+'.new',slot)!=OK:
		if had_rev: data.rev=prev_rev
		else: data.erase('rev')
		return false
	if Durable.active(): Durable.write(slot,text)
	return true

func save_appearance(draft: Dictionary, position: Vector3, slot := SLOT) -> bool:
	var previous := data.duplicate()
	var coat = draft.get('coat')
	if coat is int and coat in Outfit.coat_choices(data.dyes): data.coat=coat
	for key in ['hair','skin']:
		var value = draft.get(key)
		if value is int and value>=0 and value<(Outfit.HAIR.size() if key=='hair' else Outfit.SKIN.size()):
			data[key]=value
	# Keep legacy saves sparse and preserve unsupported options unless the player changes them.
	for entry in [['face_shape',Appearance.FACES],['hair_shape',Appearance.HAIR],['beard_shape',Appearance.BEARDS]]:
		if draft.get(entry[0]) in entry[1]: data[entry[0]]=draft[entry[0]]
	for key in ['cap_visible','mantle_visible']:
		if draft.get(key) is bool: data[key]=draft[key]
	if save(position,slot): return true
	data.assign(previous)
	return false

func resume(slot := SLOT) -> bool:
	var best: Variant = null
	var best_rev := -1
	for text in Durable.sources(slot):
		if text.is_empty(): continue
		var decoded = Durable.parse_json(text)
		# Native files carry no revision and are read exactly as before.
		var rev := Durable.rev_of(decoded) if Durable.active() else (0 if decoded is Dictionary else -1)
		if rev>best_rev and valid(decoded):
			best=decoded
			best_rev=rev
	if best==null: return false
	if Durable.active() and best.has('rev'): best.rev=best_rev
	data = best
	return true

static func valid(d: Dictionary) -> bool:
	if not d.get('name') is String or d.name.strip_edges().is_empty() or d.name.length()>20: return false
	if not d.has('secrets'): d.secrets={}
	if not d.secrets is Dictionary or not Secrets.valid(d.secrets): return false
	if not d.get('choices') is Dictionary or not d.get('clue') is bool: return false
	for key in ['hair','skin','dyes']:
		if not d.has(key): d[key]=0
	for key in ['q','style','coat','dyes','hair','skin','gold','owned','weapon','armor','charm','x','z']:
		if typeof(d.get(key)) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(d[key]): return false
		if key in ['x','z']: continue
		if int(d[key])!=d[key] or d[key]<0: return false
		d[key] = int(d[key])
	# Pre-festival characters stay on their saved objective, with no invented promise.
	if not d.has('eve') and not d.has('vow'):
		d.eve=Midsummer.STEPS.size()
		d.vow=-1
	for field in ['eve','vow']:
		if typeof(d.get(field)) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(d[field]) or int(d[field])!=d[field]: return false
		d[field]=int(d[field])
	if d.eve<0 or d.eve>Midsummer.STEPS.size() or d.vow not in [-1,0,1]: return false
	if d.eve<Midsummer.STEPS.size():
		if d.q!=0: return false
		for i in Midsummer.STEPS.size():
			if Midsummer.STEPS[i].has('choices') and (i<d.eve)!=(d.vow!=-1): return false
	if d.q>Tale.STEPS.size() or d.style>=Outfit.STYLES.size() or d.coat>=Outfit.COATS.size() or d.owned>7: return false
	# Previous saves keep their current objective; later chapters still open the new paths.
	var length: int=Threads.ARCS.get(d.q,[]).size()
	if not d.has('arc') and not d.has('decisions'):
		d.arc=length
		d.decisions={}
	if not d.get('decisions') is Dictionary or typeof(d.get('arc')) not in [TYPE_INT,TYPE_FLOAT]: return false
	if d.arc<0 or d.arc>length or int(d.arc)!=d.arc: return false
	d.arc=int(d.arc)
	for key in d.decisions:
		var v=d.decisions[key]
		if not key in ['1','6','10','15'] or int(key)>d.q: return false
		if typeof(v) not in [TYPE_INT,TYPE_FLOAT] or (v!=0 and v!=1): return false
		d.decisions[key]=int(v)
	if d.dyes>7 or (d.coat>=4 and not (d.dyes & (1<<(d.coat-4)))): return false
	if d.hair>=Outfit.HAIR.size() or d.skin>=Outfit.SKIN.size(): return false
	if d.clue and not Tale.CLUES.has(d.q): return false
	if not inside(d.x,d.z): return false
	if not d.has('mountain') and not d.has('bronze') and not d.has('tracking'):
		d.mountain=0
		d.bronze=-1
		d.tracking=false
	if not d.get('tracking') is bool: return false
	for key in ['mountain','bronze']:
		if typeof(d.get(key)) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(d[key]) or int(d[key])!=d[key]: return false
		d[key]=int(d[key])
	if d.mountain<0 or d.mountain>Mountain.STEPS.size() or d.bronze not in [-1,0,1]: return false
	if (d.mountain>=6)!=(d.bronze!=-1) or (d.mountain==6 and d.bronze!=1): return false
	if d.tracking and d.mountain==Mountain.STEPS.size(): return false
	if d.eve<Midsummer.STEPS.size() and (d.tracking or d.mountain>0): return false
	if not d.has('forest') and not d.has('answers') and not d.has('woodland') and not d.has('talent'):
		d.forest=0
		d.answers=[]
		d.woodland=false
		d.talent=-1
	if not d.get('woodland') is bool or not d.get('answers') is Array: return false
	for key in ['forest','talent']:
		if typeof(d.get(key)) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(d[key]) or int(d[key])!=d[key]: return false
		d[key]=int(d[key])
	if d.forest<0 or d.forest>ForestTale.STEPS.size(): return false
	if d.woodland and d.tracking: return false
	if d.eve<Midsummer.STEPS.size() and (d.woodland or d.forest>0): return false
	var count:=0
	for i in d.forest:
		var page:Dictionary=ForestTale.STEPS[i]
		if page.has('choices') and not page.has('correct'): count+=1
	if d.answers.size()!=count: return false
	for i in count:
		if typeof(d.answers[i]) not in [TYPE_INT,TYPE_FLOAT] or (d.answers[i]!=0 and d.answers[i]!=1): return false
		d.answers[i]=int(d.answers[i])
	if not d.has('oath'):
		for key in ['pledges','hunts','arm','forged','skills']:
			if d.has(key): return false
		d.merge({'oath':0,'pledges':[],'hunts':[],'arm':0,'forged':1,'skills':[0,0,0]})
	if typeof(d.oath) not in [TYPE_INT,TYPE_FLOAT] or d.oath!=int(d.oath) or d.oath<0 or d.oath>Oath.STEPS.size(): return false
	d.oath=int(d.oath)
	if d.oath>0 and d.forest!=ForestTale.STEPS.size(): return false
	if d.woodland and d.oath==Oath.STEPS.size(): return false
	if not d.get('hunts') is Array or not d.get('pledges') is Array or d.hunts.size()>3: return false
	if d.eve<Midsummer.STEPS.size() and not d.hunts.is_empty(): return false
	for i in d.hunts.size():
		var id=d.hunts[i]
		if typeof(id) not in [TYPE_INT,TYPE_FLOAT] or id!=int(id) or id<0 or id>=3: return false
		d.hunts[i]=int(id)
		if d.hunts.find(int(id))!=i: return false
	count=0
	for i in d.oath:
		var step:Dictionary=Oath.STEPS[i]
		if step.has('hunt') and step.hunt not in d.hunts: return false
		if step.has('choices'): count+=1
	if d.pledges.size()!=count: return false
	for i in count:
		if typeof(d.pledges[i]) not in [TYPE_INT,TYPE_FLOAT] or (d.pledges[i]!=0 and d.pledges[i]!=1): return false
		d.pledges[i]=int(d.pledges[i])
	if not Smith.valid(d,experience(d)): return false
	if d.talent< -1 or d.talent>=TALENTS.size() or (d.talent>=0 and experience(d)<50): return false
	var balance := 0
	for q in d.q:
		if Tale.STEPS[q].has('boss'): balance+=25
		if Tale.STEPS[q].has('choices'):
			var answer = d.choices.get(str(q))
			if typeof(answer) not in [TYPE_INT,TYPE_FLOAT] or (answer!=0 and answer!=1): return false
			d.choices[str(q)] = int(answer)
	for i in Outfit.GEAR.size():
		if d.owned & (1<<i): balance -= Outfit.COST[i]
		if d[Outfit.GEAR[i]] > ((d.owned>>i)&1): return false
	if not Bells.valid(d,d.eve==Midsummer.STEPS.size() and d.q==Tale.STEPS.size()): return false
	for id in d.bells.events:
		balance+=Bells.reward(id,d.bells.events[id])
	if d.bells.get('nae_paid',false): balance-=Bells.REGIONS.court.story.NAE_PRICE
	return balance==d.gold
