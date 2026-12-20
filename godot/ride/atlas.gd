extends RefCounted

const L = preload('res://ride/layout.gd')
const PAPER := Rect2(22, 14, 876, 692)
const INK := Color('453522')
const NAMES := ['Spre piață', 'Spre târg']
const RETURN_IDS := ['calare_piata', 'calare_targ']
const PARK := [Vector2(0, 18.5), Vector2(26, 18.5)]
const APPROACH := {
	'calare_grajd': Vector2(7.7, 27.8),
	'calare_faneata': Vector2(-35, 50),
	'calare_coasta': Vector2(-47, 129),
	'calare_cuptor': Vector2(11, 131.6),
	'calare_izvor': Vector2(79.8, 96),
}

static func show_map(ui, world, route: Callable, other: Callable, close: Callable) -> void:
	var art := Control.new()
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.page.add_child(art)
	var hero := L.flat(world.hero.position)
	var horse := L.flat(world.horse.position)
	var heading: float = world.horse.rotation.y if world.mounted else world.hero.rotation.y
	art.draw.connect(_draw.bind(art, hero, horse, heading, world.mounted))
	ui.box(908,14,360,692)
	ui.text('Drumul de fân',930,33,316,49,32,ui.GOLD,true,true)
	var hint := 'Alege un loc. La porți, oprește și coboară.' if world.mounted else 'Alege un loc ca să pornești spre el.'
	ui.text(hint,930,89,316,66,18,ui.BONE,false,true)
	for i in L.STOPS.size():
		var id: String = L.STOPS.keys()[i]
		var button: Button = ui.button(L.STOPS[id][1],930,158+i*50,316,route.bind(id),i==0,44)
		if i==0: button.grab_focus()
	for i in 2:
		ui.button(NAMES[i],930,432+i*48,316,route.bind(RETURN_IDS[i]),false,42)
	ui.button('Harta văii și a codrului',930,590,316,other,false,44)
	ui.button('Înapoi la drum   ·   M',930,644,316,close,false,44)

static func _point(q: Vector2) -> Vector2:
	return Vector2(450,92) + Vector2(q.x-16,q.y-14)*3.94

static func _draw(c: Control, hero: Vector2, horse: Vector2, heading: float, mounted: bool) -> void:
	c.draw_rect(PAPER,Color('dbc394'))
	c.draw_rect(PAPER.grow(-8),Color('9a7950'),false,2)
	c.draw_rect(Rect2(_point(L.LAND.position),L.LAND.size*3.94),Color('b5b083'))
	c.draw_rect(Rect2(_point(Vector2(-78,-1)),Vector2(188,15)*3.94),Color('c3a179'))
	var font := ThemeDB.fallback_font
	c.draw_string(font, Vector2(42,52), '↑ N', HORIZONTAL_ALIGNMENT_LEFT, -1, 21, INK)
	for branch in L.SPURS + [L.RING + [L.RING[0]]]:
		var points := PackedVector2Array()
		for q in branch: points.append(_point(q))
		c.draw_polyline(points,Color('856646'),7,true)
		c.draw_polyline(points,Color('e8cd97'),4,true)
	for i in 2:
		var p := _point(L.GATES[i])
		c.draw_circle(p,5,INK,true,-1,true)
		c.draw_string(font,p+Vector2(-45,-15),NAMES[i],HORIZONTAL_ALIGNMENT_LEFT,-1,15,INK)
	for id in L.STOPS:
		var p := _point(L.STOPS[id][0])
		c.draw_circle(p,6,INK,true,-1,true)
		var offset := Vector2(-107,-14) if id=='calare_coasta' else Vector2(10,-10)
		c.draw_string(font,p+offset,L.STOPS[id][1],HORIZONTAL_ALIGNMENT_LEFT,-1,17,INK)
	if not mounted:
		var p := _point(horse)
		c.draw_circle(p,5,Color('74522f'),true,-1,true)
		c.draw_string(font,p+Vector2(-49,-9),'Murg',HORIZONTAL_ALIGNMENT_LEFT,-1,14,INK)
	if L.LAND.grow(8).has_point(hero):
		var p := _point(hero)
		var forward := Vector2(cos(heading),-sin(heading))
		var side := forward.orthogonal()
		c.draw_colored_polygon(PackedVector2Array([p+forward*11,p-forward*7+side*7,p-forward*4,p-forward*7-side*7]),Color('8b2d26'))
