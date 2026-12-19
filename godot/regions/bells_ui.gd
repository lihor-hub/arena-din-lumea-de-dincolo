extends RefCounted

const Bells = preload('res://regions/catalog.gd')

static func journal(game) -> void:
	var ui = game.ui
	var d: Dictionary = game.story.data
	var task:=Bells.task(d)
	ui.open_panel('A treia bătaie',task.chapter)
	ui.text(task.title,91,178,457,92,24,ui.GOLD,true)
	var target: String = task.at
	if not target.is_empty():
		ui.text(game._site_name(target),91,277,456,60,20,ui.BONE,true)
		ui.button('Urmează drumul',91,353,456,func():
			d.bells.tracking=true
			game.route_to(target)
			game._save(),true)
	elif d.bells.events.has('valley.oath'):
		ui.text(Bells.Home.ending(d),91,275,456,221,19,ui.BONE)
	if task.has('hint') and Bells.site_address(target)==[d.bells.region,d.bells.floor]:
		ui.text(task.hint,91,421,456,98,19,ui.FADED)
	if d.bells.region=='copper':
		for id in ['copper.cup','copper.zmeu','copper.petru','copper.petruvoice']:
			if not Bells.available(d,id): continue
			if id=='copper.cup' and d.bells.events.has('copper.achim'): continue
			if id=='copper.zmeu' and d.bells.events.has('copper.obste'): continue
			var site: String=Bells.event(id).at
			ui.button('Urmă: '+game._site_name(site),91,520,456,game.route_to.bind(site),false,44)
			break
	if d.bells.region=='glass':
		for id in ['glass.petru','glass.gavril','glass.signal','glass.tally','glass.lamp']:
			if not Bells.available(d,id): continue
			var site: String=Bells.event(id).at
			if Bells.at_site(d,site)!=id: continue
			ui.button('Urmează o urmă · '+game._site_name(site),91,520,456,game.route_to.bind(site),false,44)
			break
	if d.bells.region=='beyond':
		var candidates := ['beyond.parley','beyond.cradle','beyond.iovan','beyond.spindle','beyond.sanziana',
			'beyond.pages','beyond.sluice','beyond.petru','beyond.achim','beyond.veta','beyond.sima','beyond.dawn','beyond.brothers','beyond.lucaafter']
		for id in candidates:
			if not Bells.available(d,id): continue
			var site: String=Bells.event(id).at
			if site==target or Bells.at_site(d,site)!=id: continue
			ui.button('O altă urmă · '+game._site_name(site),91,520,456,game.route_to.bind(site),false,44)
			break
	if d.bells.region=='valley' and Bells.available(d,'valley.winter'):
		ui.button('Prima iarnă · Carul cu unelte',91,520,456,game.route_to.bind(Bells.Winter.EVENTS['valley.winter'].at),true,44)
	ui.button('Înapoi la drum',91,579,456,game._walk)
	ui.box(615,42,615,636)
	var home: Script=Bells.REGIONS.beyond.story.Homecoming
	if d.bells.region=='valley' and d.bells.events.has('valley.after') and not home.ending(d).is_empty():
		ui.text('Acasă · După jurământ',645,70,545,48,29,ui.GOLD,true)
		ui.text(home.closing(d),645,130,545,105,19,ui.BONE)
		var y:=250
		for stop in home.stops(d):
			ui.button(game._site_name(stop.at)+' · '+stop.speaker,645,y,545,game.route_to.bind(stop.at),false,44)
			y+=54
		return
	ui.text('Urme și mărturii',645,70,545,48,29,ui.GOLD,true)
	var notes: Array[String] = []
	if d.bells.events.has('valley.loom'): notes.append('În cătun a rămas pânza semnată de Mărioara.')
	if d.bells.events.has('valley.luca'): notes.append('Luca și-a amintit-o când a ținut arama.')
	var record: Dictionary = d.bells.events
	if d.bells.region=='court':
		if record.has('court.cradle'): notes.append('În scutec au rămas găurile de ac ale numelui Sânzianei.')
		if record.has('court.bargain'): notes.append('Mama lui Costea se numea Smaranda.')
		if record.get('court.belfry',2)!=2: notes.append('Iovan a turnat Clopotul Morții. Tot el a plătit primul.')
		if record.has('court.verdict'):
			notes.append(['Sfatul veghează pana lui Mircea.','Stroe trage sorții în fața breslelor.','Pana rămâne jos până la adunare.'][record['court.verdict']])
	if record.has('court.watch'):
		notes.append('Ilinca a copiat numele în piață.' if record['court.watch']==0 else 'Ilinca a împărțit copiile în casele familiilor.')
	if record.has('copper.petru'): notes.append('Ielele păstrează ce li se încredințează la lac.')
	if record.has('copper.forge'):
		notes.append('Foaia minerilor a scăpat întreagă.' if record['copper.forge']==0 else 'Șerban a salvat turnătura lui Luca.')
	match Bells.REGIONS.copper.story.echoes(d).get('plate',''):
		'sluice': notes.append('Placa ține stăvilarul. Achim a rămas în luncă.')
		'bell': notes.append('Clopotul a luat numele lui Achim. Cana lui a rămas la ușă.')
		'melted': notes.append('Obștea a topit placa pentru case.')
		'tongue': notes.append('Limba nouă cheamă straja, nu ia un nume.')
	if record.has('glass.luca'): notes.append('Luca a ieșit din oglindă.')
	if record.has('glass.brothers'):
		notes.append('Frații au de dat câte o mărturie.' if record['glass.brothers']==0 else 'Frații sunt așteptați în satul uitat.')
	if record.has('beyond.name'): notes.append('Mărioara și-a spus numele cu voce tare.')
	if record.has('beyond.vigil'):
		notes.append('Costea mai are un loc la adunare.' if record['beyond.vigil']==0 else 'Costea rămâne la masa mamei sale.')
	if d.bells.region=='glass' and record.has('glass.ruxandra'):
		notes=_ridge_notes(record)
	if d.bells.region=='beyond' and not Bells.REGIONS.beyond.story.Facts.legacy(record):
		notes=_beyond_notes(record)
	var fieldwork: bool=Bells.Cases.INTRO.has(d.bells.region) and record.has(Bells.Cases.INTRO[d.bells.region])
	var relay:=Bells.Relay.pending(d.bells.region,record)
	ui.text('\n\n'.join(notes),645,130,545,415 if not relay.is_empty() else (465 if fieldwork else 516),19,ui.BONE)
	if not relay.is_empty():
		var step:=Bells.event(relay)
		ui.button(step.title.get_slice(' · ',0)+' · Urmărește lucrarea',645,558,545,game.route_to.bind(step.at),false,44)
	if fieldwork: ui.button('Cercetări · Urme, probe și hotărâri',645,610,545,game._bells_cases,false,44)

static func cases(game) -> void:
	var ui=game.ui
	var data: Dictionary=game.story.data
	var record: Dictionary=data.bells.events
	ui.box(57,42,1166,636)
	ui.text('Cercetări',91,65,1084,58,39,ui.GOLD,true)
	ui.text('Cercetează urmele în orice ordine, apoi probează-le la martor înainte de hotărâre.',91,128,1084,39,21,ui.BONE)
	var y:=183
	for id in Bells.Cases.CASES:
		if not id.begins_with(data.bells.region+'.'): continue
		var step:=Bells.event(id)
		ui.text(Bells.Cases.CASES[id][0],91,y,430,45,24,ui.GOLD,true)
		if record.has(id):
			ui.text(step.choices[record[id]],531,y,636,48,20,ui.AQUA)
		else:
			for i in 2:
				var clue: String=step.needs[i]
				var at: String=Bells.event(clue).at
				ui.button(('%s · ' % ('Citită' if record.has(clue) else 'Urmă'))+game._site_name(at),91+i*548,y+47,526,game.route_to.bind(at),false,44).disabled=record.has(clue)
			if Bells.available(data,id):
				ui.button('Martor · '+game._site_name(step.at),639,y,526,game.route_to.bind(step.at),true,44)
		y+=137
	ui.button('Înapoi la jurnal',91,602,500,game._bells_journal)

static func _beyond_notes(record: Dictionary) -> Array[String]:
	var notes: Array[String] = ['Cei luați de clopot își amintesc satul. Satul i-a uitat.']
	if record.has('beyond.name'): notes.append('Mărioara și-a spus numele cu voce tare.')
	if record.has('beyond.sluice'): notes.append('Apa a trecut de cuiele Fârtatului. Paznicul își știe numele: Lazăr.')
	if record.has('beyond.life'):
		notes.append(['Pragul rămâne închis după Mărioara.','La Sânziene se va aprinde o lumină la prag.','Sânziana vine acasă dacă o strigă mama.'][record['beyond.life']])
	if record.has('beyond.death'):
		notes.append(['Ilinca va citi ambele file la obște.','Smaranda păstrează fila Tărâmului.','Iovan bate numele în buza clopotului.'][record['beyond.death']])
	if record.has('beyond.bell'): notes.append('Zmeul nu mai ține funia Clopotului Învoielii.')
	if record.has('beyond.vigil'):
		notes.append('Costea mai are un loc la adunare.' if record['beyond.vigil']==0 else 'Costea rămâne cu mama lui.')
	return notes

static func _ridge_notes(record: Dictionary) -> Array[String]:
	var notes: Array[String] = ['Călăuza urcă după Gavril.' if record['glass.ruxandra']==1 else 'Ruxandra îți arată drumul de întoarcere.']
	if record.has('glass.veta'):
		notes.append('Dobra a pus a șaptea strachină pentru Veta.' if record['glass.veta']<2 else 'Ilinca păstrează rândul din condică. Dobra nu știe ce scrie.')
	if record.has('glass.ascent'):
		notes.append('Ai lăsat funia legată la corn.' if record['glass.ascent']==0 else 'Ai însemnat cu var ieșirea din ocnă.')
	if record.has('glass.shift') or record.has('glass.tally'): notes.append('Doisprezece au intrat în ocnă și n-au mai ieșit. Nistor i-a numărat la tabla veche.')
	if record.has('glass.luca'): notes.append('Luca a ieșit din oglindă. Costea își duce amintirea la Smaranda.' if record.has('glass.costea') else 'Luca a ieșit din oglindă.')
	if record.has('glass.brothers'):
		notes.append('Frații au de dat câte o mărturie.' if record['glass.brothers']==0 else 'Frații sunt așteptați în satul uitat.')
	return notes

static func map(game) -> void:
	var ui = game.ui
	var floor: Node3D = game.valley.region
	ui.open_panel('Harta locului',floor.spec.name)
	var scroll:=ScrollContainer.new()
	scroll.follow_focus=true
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	ui.put(scroll,91,171,456,391)
	var rows:=VBoxContainer.new()
	rows.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override('separation',5)
	scroll.add_child(rows)
	var ids: Array=floor.spec.get('landmarks',[]).duplicate()
	for id in floor.sites:
		if not id in ids: ids.append(id)
	for id in ids:
		var name := _map_label(game.story.data,id,floor.sites[id][0])
		if not Bells.portal(game.story.data,id).is_empty(): name+='  ·  trecere'
		var row: Button=ui.button(name,0,0,1,game.route_to.bind(id),game.valley.goal==id,44)
		row.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		row.tooltip_text=name
		row.custom_minimum_size.y=44
		row.reparent(rows,false)
	if rows.get_child_count()>0: (rows.get_child(0) as Button).grab_focus()
	ui.button('Înapoi la drum',91,579,456,game._walk)
	if floor.sites.size()>8: ui.text('Derulează lista  ·  Tab / clic pentru destinație',91,637,456,28,15,ui.FADED)
	ui.box(614,43,616,635)
	var paper:=Control.new()
	paper.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.put(paper,632,62,580,598)
	var origin:=Vector2(290,299)
	var scale:=minf(499.0/floor.bounds.size.x,508.0/floor.bounds.size.y)
	var water: Array[AABB]=[]
	for i in int(floor.spec.get('map_water_count',0)):
		var shape: Array=floor.spec.collision[i]
		water.append(AABB(shape[0]-shape[1]*.5,shape[1]))
	paper.draw.connect(func():
		var rect:=Rect2(origin+(floor.bounds.position-floor.bounds.get_center())*scale,floor.bounds.size*scale)
		paper.draw_rect(rect,Color(floor.spec.ground))
		paper.draw_rect(rect,Color(floor.spec.wall),false,3)
		for solid: AABB in floor.solids:
			# In the floodplain, show the walkable plan, not roofs or a raised gate.
			if not water.is_empty() and solid.position.y>=1.6: continue
			var p: Vector2 = Vector2(solid.position.x,solid.position.z)-floor.bounds.get_center()
			var ink:=Color('39746f') if solid in water else Color(floor.spec.wall)
			paper.draw_rect(Rect2(origin+p*scale,Vector2(solid.size.x,solid.size.z)*scale),ink)
	)
	for id in floor.sites:
		var p:Vector3=floor.point(id)
		var pin: Vector2 = Vector2(p.x,p.z)-floor.bounds.get_center()
		var marker: Button = ui.button('◆',622+origin.x+pin.x*scale,52+origin.y+pin.y*scale,20,game.route_to.bind(id),game.valley.goal==id,20)
		marker.add_theme_font_size_override('font_size',12)
		marker.focus_mode=Control.FOCUS_NONE # Every pin also has a keyboard-focusable legend row.
		marker.tooltip_text=_map_label(game.story.data,id,floor.sites[id][0])
	var position_layer := Control.new()
	position_layer.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.put(position_layer,632,62,580,598)
	position_layer.draw.connect(func():
		var hero: Vector3=game.valley.hero.position
		var point: Vector2=origin+(Vector2(hero.x,hero.z)-floor.bounds.get_center())*scale
		position_layer.draw_circle(point,7,Color('172832'))
		position_layer.draw_circle(point,5,ui.AQUA))

static func _map_label(data: Dictionary, id: String, label: String) -> String:
	var record: Dictionary=data.bells.events
	if id.begins_with('glass.') and not Bells.REGIONS.glass.story.Facts.legacy(record):
		if id=='glass.luca' and not record.has('glass.reflection'): return 'Stânca de deasupra râpei'
		if id=='glass.brothers' and not record.has('glass.costea'): return 'Piatra din vârf'
	if id=='beyond.home' and not record.has('beyond.vigil'): return label+' · închisă'
	if id=='beyond.veta' and record.has('glass.ledger'): return label+' · Veta'
	if id=='beyond.sima' and record.has('glass.gavril'): return label+' · Sima'
	return label
