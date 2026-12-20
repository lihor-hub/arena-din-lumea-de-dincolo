extends RefCounted

# Illustrated parchment map of the valley. Drawn procedurally on one Control,
# with true world positions (uniform scale), clickable pins and a keyboard legend.
# Usage (after ui.clear()): Atlas.show_map(ui, journey, valley, route, close)

const Horezu = preload('res://horezu/layout.gd')
const Journey = preload('res://journey.gd')
const SERIF = preload('res://fonts/LiberationSerif-Bold.ttf')

# Map frame and world→map transform (north = -Z is up, one scale on both axes).
const PAPER := Rect2(22, 14, 876, 692)
const PIN_SIZE := Vector2(26, 26)
# Two parchment sheets: the valley with the western uplands, and the eastern forest.
const VIEWS := [
	{'tab': 'Valea și plaiul', 'title': 'Ținutul celor Trei Clopote', 'x0': -86.0, 'x1': 33.5, 'scale': 6.9, 'origin': Vector2(637, 108)},
	{'tab': 'Codrul care șoptește', 'title': 'Codrul care șoptește', 'x0': 15.0, 'x1': 146.0, 'scale': 6.4, 'origin': Vector2(-44, 120)},
]
const FOREST_IDS := ['glade', 'lodge', 'ruin', 'well', 'dance', 'lake', 'roots', 'altar']
const FOREST_TRAIL := [Vector2(20,-22), Vector2(26,-23.4), Vector2(33,-24), Vector2(40,-24), Vector2(46,-31), Vector2(53,-39), Vector2(61,-31), Vector2(69,-24), Vector2(76,-35), Vector2(83,-45), Vector2(90,-36), Vector2(98,-28), Vector2(106,-38), Vector2(113,-48), Vector2(122,-40), Vector2(131,-32), Vector2(135,-43), Vector2(138,-54)]
const LAKE := Vector2(113, -52.5)
static var SCALE := 6.9
static var ORIGIN := Vector2(637, 108)
static var VIEW := 0
const MIN_Z := -62.0

# Road network mirrors landscape.gd (x, z).
const ROADS := [
	[Vector2(0,14), Vector2(0,9), Vector2(0,6), Vector2(.64,1.5), Vector2(.76,-2.8), Vector2(0,-5.7), Vector2(0,-9.6), Vector2(-.8,-14), Vector2(-.3,-18), Vector2(.9,-24), Vector2(0,-31), Vector2(.76,-38), Vector2(0,-45), Vector2(0,-49), Vector2(.5,-53), Vector2(0,-57), Vector2(0,-62)],
	[Vector2(0,5), Vector2(-2.8,4.7), Vector2(-4.3,3.8), Vector2(-6,2)],
	[Vector2(0,5), Vector2(3.9,5), Vector2(6.7,3.8), Vector2(7,2)],
	[Vector2(-.4,-12), Vector2(-4.2,-11.2), Vector2(-8.8,-12.1), Vector2(-12,-14)],
	[Vector2(.6,-12.4), Vector2(4.0,-11.7), Vector2(7.7,-12.6), Vector2(11,-15)],
	[Vector2(.4,-21), Vector2(-2.7,-21.6), Vector2(-6,-24), Vector2(-5.5,-29), Vector2(-5,-33), Vector2(-9.1,-35), Vector2(-12.2,-36), Vector2(-15,-39)],
	[Vector2(0,-31), Vector2(-2.6,-31.9), Vector2(-5,-33)],
	[Vector2(.1,-29), Vector2(2.7,-29.6), Vector2(5,-32)],
	[Vector2(.6,-37), Vector2(4.4,-38.7), Vector2(9,-41)],
]
# Use the same switchbacks as the mountain terrain.
static var trails := [Journey.SHRINE_TRAIL] + preload('res://uplands.gd').TRAILS
const LABEL_AT := Vector2(-58, -41.5)
# Footpaths to outlying sites (x, z), drawn dotted.
const PATHS := [
	[Vector2(-19,1), Vector2(-22,2), Vector2(-26,1)],
	[Vector2(7,2), Vector2(10,4), Vector2(14,4)],
	[Vector2(5,-32), Vector2(10,-29.4), Vector2(14,-30)],
	[Vector2(-6,2), Vector2(-10,3.5), Vector2(-15,2.5), Vector2(-19,1)],
	[Vector2(.4,-21), Vector2(6,-20), Vector2(13,-21.5), Vector2(20,-22)],
	[Vector2(0,-45), Vector2(5,-47), Vector2(11,-50), Vector2(17,-51)],
	Horezu.COURT, Horezu.GRAVES,
]

const INK := Color('3b2a1c')
const INK_SOFT := Color('3b2a1c8c')
const PAPER_C := Color('e9d4a7')
const PAPER_DARK := Color('c9a873')
const WATER := Color('5f93a0')
const WATER_HI := Color('9cc6c6')
const FIR := Color('4f6b48')
const FIR_DARK := Color('2f4634')
const ROCK := Color('a99a86')
const ROCK_DARK := Color('6f6152')
const RED := Color('a8262e')
const GILT := Color('c8902f')

static func show_map(ui, journey, valley, route: Callable, close: Callable, view := -1) -> void:
	var hero_at: Vector3 = valley.hero.position
	if view < 0: view = 1 if hero_at.x > 33.0 else 0
	VIEW = view
	SCALE = VIEWS[view].scale
	ORIGIN = VIEWS[view].origin
	var sites := {}
	for k in Journey.SITES:
		var at: Vector3 = Journey.SITES[k]
		if at.x >= VIEWS[view].x0 and at.x <= VIEWS[view].x1: sites[k] = at
	var names := Journey.PLACES
	var order: Array = sites.keys()
	# number the legend from the village outward, south to north
	if view == 1: order.sort_custom(func(a, b): return (sites[a] as Vector3).x < (sites[b] as Vector3).x)
	else: order.sort_custom(func(a, b): return (sites[a] as Vector3).z > (sites[b] as Vector3).z)
	var goal: String = valley.goal
	var hero_p: Vector3 = valley.hero.position
	var heading: float = valley.hero.rotation.y
	var state := {'hover': '', 'focus': '', 't': 0.0}

	var art := Control.new()
	art.size = Vector2(1280, 720)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.page.add_child(art)
	art.draw.connect(func(): _paint(art, sites, order))

	var live := Control.new()
	live.size = Vector2(1280, 720)
	live.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.page.add_child(live)
	live.draw.connect(func(): _overlay(live, sites, names, order, goal, hero_p, heading, state))
	var tick := Timer.new()
	tick.wait_time = 1.0 / 30
	tick.autostart = true
	live.add_child(tick)
	tick.timeout.connect(func():
		state.t = float(state.t) + tick.wait_time
		live.queue_redraw())

	# clickable pins on the map
	for key in order:
		var pin := Button.new()
		pin.flat = true
		pin.focus_mode = Control.FOCUS_NONE
		pin.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for s in ['normal', 'hover', 'pressed', 'focus']:
			pin.add_theme_stylebox_override(s, StyleBoxEmpty.new())
		pin.size = PIN_SIZE
		pin.position = _pin_at(sites[key]) - PIN_SIZE * .5
		pin.mouse_entered.connect(func(): state.hover = key)
		pin.mouse_exited.connect(func(): if state.hover == key: state.hover = '')
		pin.pressed.connect(func(): route.call(key))
		ui.page.add_child(pin)

	# side legend: numbered, readable, keyboard focusable
	_legend_frame(ui)
	var tabs: Array[Button]=[]
	for t in VIEWS.size():
		var tab: Button = ui.button(VIEWS[t].tab, 918 + t * 172, 84, 168, func():
			ui.clear()
			show_map(ui, journey, valley, route, close, t), t == view, 30)
		tab.add_theme_font_size_override('font_size', 14)
		_bind_confirm(tab)
		tabs.append(tab)
	var first: Button
	var entries: Array[Button]=[]
	var cols := 1 if order.size() <= 14 else 2
	var rows := ceili(order.size() / float(cols))
	var step := minf(36.0, 516.0 / rows)
	var width := 340.0 if cols == 1 else 168.0
	for i in order.size():
		var key: String = order[i]
		var col := floori(float(i) / rows)
		var b: Button = ui.button(names[key], 918 + col * 172, 124 + (i % rows) * step, width, func(): route.call(key), key == goal, step - 4)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.add_theme_font_size_override('font_size', 14)
		for style in ['normal', 'hover', 'pressed', 'focus']:
			var box := b.get_theme_stylebox(style)
			if box: box.content_margin_left = 28
		var num := Label.new()
		num.text = str(i + 1)
		num.mouse_filter = Control.MOUSE_FILTER_IGNORE
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		num.size = Vector2(21, step - 4)
		num.position = Vector2(1, 0)
		num.add_theme_font_size_override('font_size', 13)
		num.add_theme_color_override('font_color', Color('f0bd71'))
		b.add_child(num)
		b.focus_entered.connect(func(): state.focus = key)
		b.focus_exited.connect(func(): if state.focus == key: state.focus = '')
		b.mouse_entered.connect(func(): state.hover = key)
		b.mouse_exited.connect(func(): if state.hover == key: state.hover = '')
		_bind_confirm(b)
		entries.append(b)
		if key == goal or first == null: first = b
	var back: Button = ui.button('Înapoi la drum   ·   M', 918, 644, 340, close, false, 44)
	back.add_theme_font_size_override('font_size', 18)
	_bind_confirm(back)
	for i in entries.size():
		var b := entries[i]
		var col := i / rows
		b.focus_neighbor_top=b.get_path_to(tabs[col] if i%rows==0 else entries[i-1])
		b.focus_neighbor_bottom=b.get_path_to(back if i%rows==rows-1 or i==entries.size()-1 else entries[i+1])
		if col>0: b.focus_neighbor_left=b.get_path_to(entries[i-rows])
		elif i+rows<entries.size(): b.focus_neighbor_right=b.get_path_to(entries[i+rows])
	for t in tabs.size():
		tabs[t].focus_neighbor_bottom=tabs[t].get_path_to(entries[mini(t*rows,entries.size()-1)])
	back.focus_neighbor_top=back.get_path_to(entries[rows-1])
	if first: first.grab_focus()

static func _bind_confirm(button: Button) -> void:
	# The project has no global joypad accept binding; enable it only in the atlas.
	button.gui_input.connect(func(event: InputEvent):
		var confirm: bool=event is InputEventJoypadButton and event.button_index==JOY_BUTTON_A
		confirm=confirm or (event is InputEventKey and event.keycode in [KEY_ENTER,KEY_KP_ENTER])
		if confirm and event.is_pressed() and not event.is_echo():
			button.accept_event()
			button.pressed.emit())

static func map_point(p: Vector3) -> Vector2:
	return ORIGIN + Vector2(p.x, p.z - MIN_Z) * SCALE

static func _pin_at(p: Vector3) -> Vector2:
	return map_point(p) + Vector2(0, 8)

static func _mp(v: Vector2) -> Vector2:
	return ORIGIN + Vector2(v.x, v.y - MIN_Z) * SCALE

static func _legend_frame(ui) -> void:
	ui.box(908, 14, 360, 692)
	ui.text('Harta ținutului', 922, 24, 332, 34, 26, ui.GOLD, true, true)
	ui.text('Alege un loc: eroul merge până acolo.', 922, 54, 332, 24, 14, ui.FADED, false, true)

# ---------------- static artwork ----------------

static func _paint(c: CanvasItem, sites: Dictionary, order: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4021
	_parchment(c, rng)
	if VIEW == 1:
		_forest_sheet(c, rng, sites, order)
		return
	var avoid: Array[Vector2] = []
	for k in sites: avoid.append(map_point(sites[k]))
	var road_pts: Array[Vector2] = []
	var roads := ROADS + [Horezu.ROAD, Journey.SHRINE_APPROACH]
	for road in roads:
		for p in _smooth(road): road_pts.append(p)
	for road in PATHS:
		for p in _smooth(road): road_pts.append(p)
	for road in trails:
		for p in _smooth(road): road_pts.append(p)
	_river(c)
	_ford(c)
	_ravine(c)
	_wilds(c, rng, avoid, road_pts)
	for road in roads: _road(c, _smooth(road))
	for road in PATHS: _path(c, _smooth(road))
	for road in trails: _trail(c, _smooth(road))
	_region_label(c, 'DINCOLO DE VALE', _mp(LABEL_AT))
	for i in order.size():
		var key: String = order[i]
		var at := map_point(sites[key])
		# landmarks slightly smaller so close neighbours keep their space
		c.draw_set_transform(at * .18, 0, Vector2(.82, .82))
		_landmark(c, key, at)
		c.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	_compass(c, Vector2(96, 612))
	_cartouche(c)
	_scale_bar(c, Vector2(642, 676))
	# inner frame lines
	var inner := PAPER.grow(-12)
	c.draw_rect(inner, INK_SOFT, false, 2.0)
	c.draw_rect(inner.grow(-5), Color(INK, .35), false, 1.0)

static func _parchment(c: CanvasItem, rng: RandomNumberGenerator) -> void:
	var edge := PackedVector2Array()
	var r := PAPER
	var n := 28
	for i in n: edge.append(Vector2(r.position.x + r.size.x * i / n, r.position.y + rng.randf_range(-3, 4)))
	for i in n: edge.append(Vector2(r.end.x + rng.randf_range(-4, 3), r.position.y + r.size.y * i / n))
	for i in n: edge.append(Vector2(r.end.x - r.size.x * i / n, r.end.y + rng.randf_range(-4, 3)))
	for i in n: edge.append(Vector2(r.position.x + rng.randf_range(-3, 4), r.end.y - r.size.y * i / n))
	c.draw_colored_polygon(_offset(edge, Vector2(5, 7)), Color(0, 0, 0, .35))
	c.draw_colored_polygon(edge, PAPER_DARK)
	# layered vignette: lighter towards the centre
	for k in 6:
		var t := float(k + 1) / 6.0
		var inset := PackedVector2Array()
		var centre := r.get_center()
		for p in edge: inset.append(centre + (p - centre) * (1.0 - t * .09))
		c.draw_colored_polygon(inset, PAPER_DARK.lerp(PAPER_C, t))
	# stains and fibres
	for i in 40:
		var p := Vector2(rng.randf_range(r.position.x + 20, r.end.x - 20), rng.randf_range(r.position.y + 20, r.end.y - 20))
		c.draw_circle(p, rng.randf_range(8, 44), Color(PAPER_DARK, rng.randf_range(.05, .13)))
	for i in 90:
		var p := Vector2(rng.randf_range(r.position.x + 10, r.end.x - 10), rng.randf_range(r.position.y + 10, r.end.y - 10))
		var a := rng.randf() * TAU
		c.draw_line(p, p + Vector2(cos(a), sin(a)) * rng.randf_range(4, 12), Color(INK, .07), 1.0)
	c.draw_polyline(edge + PackedVector2Array([edge[0]]), Color('7a5532'), 2.0, true)

static func _river(c: CanvasItem) -> void:
	var top := PackedVector2Array()
	var bottom := PackedVector2Array()
	var mid := PackedVector2Array()
	var x := -62.0
	while x <= 62.0:
		var z := -7.0 + 1.28 * sin(x * .115) * smoothstep(2.8, 12.0, absf(x)) + .44 * sin(x * .39)
		var w := 1.65 + .24 * sin(x * .31) * sin(x * .145) + absf(x) * .015
		top.append(_clip(_mp(Vector2(x, z - w))))
		bottom.append(_clip(_mp(Vector2(x, z + w))))
		mid.append(_clip(_mp(Vector2(x, z))))
		x += 1.0
	var shape := top.duplicate()
	var rev := bottom.duplicate()
	rev.reverse()
	shape.append_array(rev)
	c.draw_colored_polygon(shape, WATER)
	c.draw_polyline(mid, WATER_HI, 3.0, true)
	c.draw_polyline(top, INK, 1.6, true)
	c.draw_polyline(bottom, INK, 1.6, true)
	# ripple strokes
	for i in range(2, mid.size() - 2, 3):
		var p := mid[i] + Vector2(0, (i % 2) * 4 - 2)
		c.draw_line(p - Vector2(5, 0), p + Vector2(5, 0), Color(WATER_HI, .9), 1.2)

static func _ford(c: CanvasItem) -> void:
	# Apa Umbrelor: a dark brook across the northern road
	var top := PackedVector2Array()
	var bottom := PackedVector2Array()
	var x := -20.0
	while x <= 16.0:
		var z := -52.0 + 1.2 * sin(x * .3) + .4 * sin(x * .9)
		var w := (.55 + .3 * smoothstep(12.0, 0.0, absf(x))) * smoothstep(-21.0, -15.0, x) * smoothstep(17.0, 12.0, x) + .05
		top.append(_mp(Vector2(x, z - w)))
		bottom.append(_mp(Vector2(x, z + w)))
		x += 1.0
	var shape := top.duplicate()
	var rev := bottom.duplicate()
	rev.reverse()
	shape.append_array(rev)
	c.draw_colored_polygon(shape, Color('3d5f6e'))
	c.draw_polyline(top, INK, 1.2, true)
	c.draw_polyline(bottom, INK, 1.2, true)

static func _ravine(c: CanvasItem) -> void:
	var pts := [Vector2(6.5,-40.4), Vector2(10,-42.2), Vector2(13,-41.6), Vector2(17,-43.8), Vector2(21,-43), Vector2(26,-45.5), Vector2(33,-45)]
	var top := PackedVector2Array()
	var bottom := PackedVector2Array()
	for i in pts.size():
		var v: Vector2 = pts[i]
		var w := .9 * sin(PI * (float(i) + .5) / pts.size()) + .25
		top.append(_mp(v + Vector2(0, -w)))
		bottom.append(_mp(v + Vector2(.3, w)))
	var shape := top.duplicate()
	var rev := bottom.duplicate()
	rev.reverse()
	shape.append_array(rev)
	c.draw_colored_polygon(shape, Color('2a1712'))
	var glow := PackedVector2Array()
	for i in top.size(): glow.append((top[i] + bottom[i]) * .5)
	c.draw_polyline(glow, Color('e8692e'), 2.4, true)
	c.draw_polyline(glow, Color('ffc35a'), 1.0, true)
	c.draw_polyline(top, INK, 1.4, true)

static func _wilds(c: CanvasItem, rng: RandomNumberGenerator, avoid: Array[Vector2], roads: Array[Vector2]) -> void:
	var items: Array = []
	# mountain rim: the north, the east flank, and the wild south-west beyond the uplands
	for i in 90:
		var x := rng.randf_range(-92, 42)
		var z := rng.randf_range(-67, -57.5)
		if i >= 40 and i < 58:
			x = rng.randf_range(26, 42)
			z = rng.randf_range(-62, 12)
		elif i >= 58:
			x = rng.randf_range(-88, -36)
			z = rng.randf_range(-4, 14)
		items.append([_mp(Vector2(x, z)), 'peak', rng.randf_range(.75, 1.3)])
	# forests: clustered firs in the valley, beech groves in the uplands
	for cl in 34:
		var centre := Vector2(rng.randf_range(-30, 26), rng.randf_range(-58, 12))
		for i in rng.randi_range(5, 12):
			var v := centre + Vector2(rng.randf_range(-4, 4), rng.randf_range(-3, 3))
			items.append([_mp(v), 'fir', rng.randf_range(.75, 1.15)])
	for cl in 22:
		var centre := Vector2(rng.randf_range(-83, -35), rng.randf_range(-60, -12))
		for i in rng.randi_range(4, 9):
			var v := centre + Vector2(rng.randf_range(-3.5, 3.5), rng.randf_range(-2.5, 2.5))
			items.append([_mp(v), 'beech', rng.randf_range(.8, 1.15)])
	for i in 16:
		items.append([_mp(Vector2(rng.randf_range(-83, -36), rng.randf_range(-58, -12))), 'hill', rng.randf_range(.9, 1.4)])
	for i in 14:
		items.append([_mp(Vector2(rng.randf_range(-84, -64), rng.randf_range(-60, -40))), 'peak', rng.randf_range(.55, .8)])
	# meadow hillocks and stray boulders
	for i in 26:
		items.append([_mp(Vector2(rng.randf_range(-30, 28), rng.randf_range(-50, 12))), 'hill', rng.randf_range(.8, 1.3)])
	items.sort_custom(func(a, b): return (a[0] as Vector2).y < (b[0] as Vector2).y)
	var inner := PAPER.grow(-26)
	for it in items:
		var p: Vector2 = it[0]
		var kind: String = it[1]
		var s: float = it[2]
		if not inner.has_point(p) or not inner.has_point(p - Vector2(0, 44.0 * s)): continue
		if _blocked(p, kind == 'peak'): continue
		if Rect2(_mp(LABEL_AT) - Vector2(96, 26), Vector2(192, 44)).has_point(p): continue
		var keep := 34.0 if kind == 'peak' else 24.0
		if _near(p, avoid, keep) or _near(p, roads, 11.0 if kind != 'peak' else 18.0) or _in_river(p): continue
		match kind:
			'peak': _peak(c, p, s)
			'fir': _fir(c, p, s)
			'beech': _beech(c, p, s)
			'hill': _hill(c, p, s)

static func _peak(c: CanvasItem, p: Vector2, s: float) -> void:
	var w := 26.0 * s
	var h := 30.0 * s
	var tip := p + Vector2(w * .08, -h)
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(-w * .5, 0), tip, p + Vector2(w * .1, 0)]), ROCK)
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(w * .1, 0), tip, p + Vector2(w * .5, 0)]), ROCK_DARK)
	c.draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-w * .15, h * .28), tip + Vector2(0, h * .2), tip + Vector2(w * .14, h * .3)]), Color('f4ead6'))
	c.draw_polyline(PackedVector2Array([p + Vector2(-w * .5, 0), tip, p + Vector2(w * .5, 0)]), INK, 1.4, true)
	for k in 3:
		var a := tip + Vector2(w * (.1 + k * .09), h * (.35 + k * .15))
		c.draw_line(a, a + Vector2(-3, 6) * s, Color(INK, .6), 1.0)

static func _beech(c: CanvasItem, p: Vector2, s: float) -> void:
	c.draw_line(p, p + Vector2(0, -6 * s), Color('5a3d26'), 1.8)
	for k in 3:
		var o := Vector2((k - 1) * 3.6 * s, -9 * s - (1 - absf(k - 1)) * 3 * s)
		c.draw_circle(p + o, 4.6 * s, Color('7d8a45') if k != 2 else Color('5f6e38'))
	c.draw_arc(p + Vector2(0, -10 * s), 7.4 * s, PI * 1.05, TAU * .98, 10, Color(INK, .6), 1.0, true)

static func _trail(c: CanvasItem, pts: PackedVector2Array) -> void:
	c.draw_polyline(pts, Color('6b4a2e'), 4.4, true)
	c.draw_polyline(pts, Color('cfae78'), 2.2, true)
	for i in range(0, pts.size() - 1, 3):
		c.draw_line(pts[i], pts[i + 1], Color('6b4a2e'), 1.6)

static func _region_label(c: CanvasItem, text: String, at: Vector2) -> void:
	var spaced := ' '.join(text.split(''))
	c.draw_string(SERIF, at + Vector2(-160, 0), spaced, HORIZONTAL_ALIGNMENT_CENTER, 320, 15, Color(INK, .55))

static func _fir(c: CanvasItem, p: Vector2, s: float) -> void:
	var h := 16.0 * s
	var w := 6.5 * s
	c.draw_line(p, p + Vector2(0, -3 * s), Color('5a3d26'), 1.6)
	for k in 3:
		var y := -3 * s - k * h * .26
		var ww := w * (1.0 - k * .26)
		c.draw_colored_polygon(PackedVector2Array([p + Vector2(-ww, y), p + Vector2(0, y - h * .42), p + Vector2(ww, y)]), FIR if k % 2 == 0 else FIR.lightened(.08))
		c.draw_colored_polygon(PackedVector2Array([p + Vector2(0, y), p + Vector2(0, y - h * .42), p + Vector2(ww, y)]), FIR_DARK)
	c.draw_polyline(PackedVector2Array([p + Vector2(-w, -3 * s), p + Vector2(0, -3 * s - h * .94), p + Vector2(w, -3 * s)]), Color(INK, .7), 1.0, true)

static func _hill(c: CanvasItem, p: Vector2, s: float) -> void:
	var pts := PackedVector2Array()
	for i in 9:
		var a := PI + PI * i / 8.0
		pts.append(p + Vector2(cos(a) * 16 * s, sin(a) * 7 * s))
	c.draw_colored_polygon(pts, Color('b9a86f'))
	c.draw_polyline(pts, Color(INK, .55), 1.0, true)
	c.draw_line(p + Vector2(-5 * s, -3 * s), p + Vector2(-1 * s, -5 * s), Color(INK, .4), 1.0)

static func _road(c: CanvasItem, pts: PackedVector2Array) -> void:
	c.draw_polyline(pts, Color('6b4a2e'), 7.0, true)
	c.draw_polyline(pts, Color('d8b77d'), 4.2, true)
	for i in range(0, pts.size() - 1, 2):
		c.draw_line(pts[i], pts[i + 1], Color('a17a4c'), 1.0)

static func _path(c: CanvasItem, pts: PackedVector2Array) -> void:
	for i in range(0, pts.size() - 1, 2):
		c.draw_line(pts[i], pts[i + 1], Color('6b4a2e'), 2.2, true)

static func _compass(c: CanvasItem, p: Vector2) -> void:
	c.draw_circle(p, 46, Color(PAPER_C, .9))
	c.draw_arc(p, 46, 0, TAU, 48, INK, 1.6, true)
	c.draw_arc(p, 40, 0, TAU, 48, Color(INK, .5), 1.0, true)
	for i in 16:
		var a := TAU * i / 16
		var l := 40.0 if i % 4 == 0 else (34.0 if i % 2 == 0 else 28.0)
		c.draw_line(p + Vector2(cos(a), sin(a)) * 36, p + Vector2(cos(a), sin(a)) * minf(l + 4, 44), Color(INK, .55), 1.0)
	for i in 4:
		var a := -PI * .5 + PI * .5 * i
		var d := Vector2(cos(a), sin(a))
		var n := Vector2(-d.y, d.x)
		var tip := p + d * 38
		c.draw_colored_polygon(PackedVector2Array([p, tip, p + n * 8 + d * 8]), RED if i == 0 else Color('8f7552'))
		c.draw_colored_polygon(PackedVector2Array([p, tip, p - n * 8 + d * 8]), Color('5e1218') if i == 0 else INK)
	c.draw_circle(p, 4, GILT)
	c.draw_string(SERIF, p + Vector2(-6, -50), 'N', HORIZONTAL_ALIGNMENT_LEFT, -1, 18, INK)

static func _cartouche(c: CanvasItem) -> void:
	var r := Rect2(58, 34, 312, 64)
	var ribbon := PackedVector2Array([r.position + Vector2(-16, 18), r.position, Vector2(r.end.x, r.position.y), Vector2(r.end.x + 16, r.position.y + 18), Vector2(r.end.x, r.end.y), Vector2(r.position.x, r.end.y)])
	c.draw_colored_polygon(_offset(ribbon, Vector2(3, 4)), Color(0, 0, 0, .2))
	c.draw_colored_polygon(ribbon, Color('f1e2bf'))
	c.draw_polyline(ribbon + PackedVector2Array([ribbon[0]]), INK, 1.6, true)
	c.draw_rect(r.grow(-6), Color(RED, .7), false, 1.0)
	c.draw_string(SERIF, r.position + Vector2(0, 30), VIEWS[VIEW].title, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 22, INK)
	# small embroidered band of diamonds
	for i in 13:
		var q := r.position + Vector2(40 + i * 18.6, 48)
		c.draw_colored_polygon(PackedVector2Array([q + Vector2(0, -5), q + Vector2(5, 0), q + Vector2(0, 5), q + Vector2(-5, 0)]), RED if i % 2 == 0 else INK)

static func _scale_bar(c: CanvasItem, p: Vector2) -> void:
	var w := 10.0 * SCALE
	for i in 2:
		c.draw_rect(Rect2(p + Vector2(w * i, 0), Vector2(w, 6)), INK if i == 0 else PAPER_C)
	c.draw_rect(Rect2(p, Vector2(w * 2, 6)), INK, false, 1.2)
	c.draw_string(SERIF, p + Vector2(0, -6), '0', HORIZONTAL_ALIGNMENT_LEFT, -1, 13, INK)
	c.draw_string(SERIF, p + Vector2(w - 8, -6), '10', HORIZONTAL_ALIGNMENT_LEFT, -1, 13, INK)
	c.draw_string(SERIF, p + Vector2(w * 2 - 10, -6), '20 m', HORIZONTAL_ALIGNMENT_LEFT, -1, 13, INK)

# ---------------- landmarks ----------------

static func _landmark(c: CanvasItem, key: String, p: Vector2) -> void:
	var q := p + Vector2(0, -6)
	match key:
		'pass':
			# beech arch over the path
			for s in [-1, 1]:
				c.draw_line(q + Vector2(s * 9, 2), q + Vector2(s * 6, -14), Color('5a3d26'), 2.4)
				c.draw_circle(q + Vector2(s * 7, -18), 7, Color('7d8a45'))
			c.draw_circle(q + Vector2(0, -24), 7.5, Color('8f9a50'))
			c.draw_arc(q + Vector2(0, -19), 14, PI * 1.05, TAU * .97, 14, INK, 1.2, true)
		'sheep':
			for k in 5: c.draw_line(q + Vector2(-16 + k * 8, 2), q + Vector2(-16 + k * 8, -8), Color('6b4a2e'), 1.6)
			c.draw_line(q + Vector2(-17, -5), q + Vector2(17, -5), Color('6b4a2e'), 1.4)
			for k in 3:
				var sh := q + Vector2(-9 + k * 9, -12 - (k % 2) * 3)
				c.draw_circle(sh, 4.4, Color('f4ead6'))
				c.draw_arc(sh, 4.4, 0, TAU, 10, INK, 1.0, true)
				c.draw_circle(sh + Vector2(4, -1), 1.8, INK)
		'hollow':
			# the split beech: two leaning halves of one trunk
			for s in [-1, 1]:
				c.draw_colored_polygon(PackedVector2Array([q + Vector2(s * 1, 2), q + Vector2(s * 9, 2), q + Vector2(s * 12, -22), q + Vector2(s * 4, -18)]), Color('8a6a48'))
				c.draw_polyline(PackedVector2Array([q + Vector2(s * 1, 2), q + Vector2(s * 4, -18), q + Vector2(s * 12, -22), q + Vector2(s * 9, 2)]), INK, 1.2, true)
				c.draw_circle(q + Vector2(s * 13, -26), 5.5, Color('6f7c3e'))
			c.draw_line(q + Vector2(0, 0), q + Vector2(0, -16), Color('2a1712'), 2.0)
		'hermit':
			c.draw_colored_polygon(PackedVector2Array([q + Vector2(-18, 2), q + Vector2(-12, -16), q + Vector2(2, -22), q + Vector2(16, -12), q + Vector2(18, 2)]), ROCK)
			c.draw_polyline(PackedVector2Array([q + Vector2(-18, 2), q + Vector2(-12, -16), q + Vector2(2, -22), q + Vector2(16, -12), q + Vector2(18, 2)]), INK, 1.2, true)
			c.draw_arc(q + Vector2(0, 0), 6, PI, TAU, 10, INK, 1.6, true)
			c.draw_rect(Rect2(q + Vector2(-5, -5), Vector2(10, 5)), Color('2a1712'))
			c.draw_line(q + Vector2(0, -22), q + Vector2(0, -32), INK, 1.6)
			c.draw_line(q + Vector2(-4, -28), q + Vector2(4, -28), INK, 1.6)
		'crest':
			c.draw_colored_polygon(PackedVector2Array([q + Vector2(-7, 2), q + Vector2(-5, -24), q + Vector2(2, -28), q + Vector2(6, -20), q + Vector2(7, 2)]), Color('8c8478'))
			c.draw_polyline(PackedVector2Array([q + Vector2(-7, 2), q + Vector2(-5, -24), q + Vector2(2, -28), q + Vector2(6, -20), q + Vector2(7, 2)]), INK, 1.3, true)
			for k in 3:
				var y := -22 + k * 7
				c.draw_arc(q + Vector2(16, y), 6, PI * .7, PI * 1.5, 6, Color('2e4f6e', .8), 1.4, true)
		'abbey':
			# monastery on a cloud: white walls, church with three onion domes
			for k in 4: c.draw_circle(q + Vector2(-15 + k * 10, 2), 6, Color('f6efe2'))
			c.draw_rect(Rect2(q + Vector2(-14, -12), Vector2(28, 12)), Color('efe6d2'))
			c.draw_rect(Rect2(q + Vector2(-14, -12), Vector2(28, 12)), INK, false, 1.0)
			for k in 3:
				var dx := -9 + k * 9
				var h := 10.0 if k == 1 else 6.0
				c.draw_rect(Rect2(q + Vector2(dx - 3, -12 - h), Vector2(6, h)), Color('e4d6b8'))
				c.draw_circle(q + Vector2(dx, -14 - h), 4.0 if k == 1 else 3.2, Color('2e4f6e'))
				c.draw_line(q + Vector2(dx, -18 - h), q + Vector2(dx, -23 - h), GILT, 1.2)
		'hamlet','market','bailey':
			var roof:Color={'hamlet':Color('ae5b34'),'market':Color('267579'),'bailey':Color('474363')}[key]
			for i in [-1,1]: _house(c,q+Vector2(10*i,0),.7,Color('f5e1b4'),roof)
			_house(c,q+Vector2(0,-9),.77,Color('dcb98a'),roof)
		'square':
			_house(c, q + Vector2(-13, 2), .8, Color('e8dcc2'), Color('7b3b2b'))
			_house(c, q + Vector2(13, 2), .8, Color('e8dcc2'), Color('5a4632'))
			_church(c, q + Vector2(0, -2), .9)
		'toader': _house(c, q, 1.05, Color('efe3c8'), Color('8c3a2b'))
		'forge':
			_house(c, q, 1.0, Color('b9a58a'), Color('3f3a3c'))
			c.draw_rect(Rect2(q + Vector2(5, -22), Vector2(4, 8)), INK)
			for k in 3: c.draw_circle(q + Vector2(8 + k * 3, -26 - k * 5), 2.5 + k, Color(.35, .32, .32, .45 - k * .1))
			c.draw_circle(q + Vector2(-2, -3), 2.4, Color('ff9a3c'))
		'bridge':
			var arc := PackedVector2Array()
			for i in 11: arc.append(q + Vector2(-16 + i * 3.2, -6 - sin(PI * i / 10.0) * 8))
			c.draw_polyline(arc, Color('8d8172'), 6.0, true)
			c.draw_polyline(arc, INK, 1.2, true)
			c.draw_arc(q + Vector2(0, 2), 8, PI, TAU, 12, INK, 1.4, true)
		'grave':
			_church(c, q + Vector2(0, -18), .65)
			for k in 3: _cross(c, q + Vector2(-10 + k * 10, (k % 2) * 3), .7 + .15 * (k % 2))
		'horezu_pottery':
			for dx in [-7, 7]:
				c.draw_circle(q + Vector2(dx, -6), 6, Color('af6742'))
				c.draw_rect(Rect2(q + Vector2(dx - 3, -15), Vector2(6, 4)), INK)
		'horezu_well':
			c.draw_circle(q + Vector2(0, -7), 8, INK)
			c.draw_circle(q + Vector2(0, -7), 5, WATER)
		'manor':
			_house(c, q + Vector2(-8, 0), 1.0, Color('f0e6cf'), Color('6e1430'))
			_house(c, q + Vector2(9, 2), .8, Color('f0e6cf'), Color('6e1430'))
			c.draw_line(q + Vector2(-8, -24), q + Vector2(-8, -32), INK, 1.2)
			c.draw_colored_polygon(PackedVector2Array([q + Vector2(-8, -32), q + Vector2(1, -29), q + Vector2(-8, -27)]), GILT)
		'cart':
			c.draw_rect(Rect2(q + Vector2(-12, -10), Vector2(22, 6)), Color('7b5533'))
			c.draw_rect(Rect2(q + Vector2(-12, -10), Vector2(22, 6)), INK, false, 1.0)
			for dx in [-7, 6]:
				c.draw_arc(q + Vector2(dx, -2), 5, 0, TAU, 14, INK, 1.6, true)
				c.draw_line(q + Vector2(dx - 5, -2), q + Vector2(dx + 5, -2), INK, 1.0)
		'fort':
			c.draw_rect(Rect2(q + Vector2(-16, -14), Vector2(32, 14)), Color('a39a8f'))
			for dx in [-16, 10]:
				c.draw_rect(Rect2(q + Vector2(dx, -26), Vector2(7, 26)), Color('8f877d'))
				c.draw_colored_polygon(PackedVector2Array([q + Vector2(dx - 2, -26), q + Vector2(dx + 3.5, -35), q + Vector2(dx + 9, -26)]), RED)
			c.draw_rect(Rect2(q + Vector2(-16, -14), Vector2(32, 14)), INK, false, 1.2)
			c.draw_arc(q + Vector2(0, 0), 4, PI, TAU, 8, INK, 1.4)
		'ilinca':
			_house(c, q, .85, Color('fbf3e2'), Color('2f3a6a'))
			for k in 4: c.draw_circle(q + Vector2(-12 + k * 8, 1), 2.2, RED if k % 2 else Color('f2c94c'))
		'nest':
			_peak(c, q + Vector2(0, 4), .7)
			c.draw_arc(q + Vector2(1, -17), 6, 0, PI, 10, Color('6b4a2e'), 3.0, true)
			c.draw_circle(q + Vector2(1, -18), 2.5, Color('f4ead6'))
		'ravine':
			for k in 3:
				var a := q + Vector2(-8 + k * 8, -4)
				c.draw_colored_polygon(PackedVector2Array([a + Vector2(-4, 0), a + Vector2(0, -12 - k * 3), a + Vector2(4, 0)]), Color('e8692e'))
				c.draw_colored_polygon(PackedVector2Array([a + Vector2(-2, 0), a + Vector2(0, -6 - k * 2), a + Vector2(2, 0)]), Color('ffd15a'))
		'gate':
			c.draw_rect(Rect2(q + Vector2(-14, -22), Vector2(6, 22)), Color('b0723a'))
			c.draw_rect(Rect2(q + Vector2(8, -22), Vector2(6, 22)), Color('b0723a'))
			c.draw_arc(q + Vector2(0, -20), 11, PI, TAU, 14, Color('c98a48'), 5.0, true)
			c.draw_arc(q + Vector2(0, -20), 13.5, PI, TAU, 14, INK, 1.2, true)
			c.draw_rect(Rect2(q + Vector2(-8, -18), Vector2(16, 18)), Color('6e3d1f', .8))
		'throne':
			c.draw_colored_polygon(PackedVector2Array([q + Vector2(-20, 2), q + Vector2(-6, -30), q + Vector2(0, -22), q + Vector2(7, -36), q + Vector2(20, 2)]), Color('3a2c3c'))
			c.draw_polyline(PackedVector2Array([q + Vector2(-20, 2), q + Vector2(-6, -30), q + Vector2(0, -22), q + Vector2(7, -36), q + Vector2(20, 2)]), INK, 1.4, true)
			c.draw_rect(Rect2(q + Vector2(-5, -14), Vector2(10, 12)), Color('8d2a2a'))
			c.draw_circle(q + Vector2(0, -18), 2, Color('ffcf5a'))
		'ruts':
			c.draw_line(q + Vector2(0, 2), q + Vector2(0, -24), Color('6b4a2e'), 2.4)
			c.draw_colored_polygon(PackedVector2Array([q + Vector2(1, -22), q + Vector2(14, -22), q + Vector2(18, -19), q + Vector2(14, -16), q + Vector2(1, -16)]), Color('c8a06a'))
			c.draw_colored_polygon(PackedVector2Array([q + Vector2(-1, -14), q + Vector2(-13, -14), q + Vector2(-17, -11), q + Vector2(-13, -8), q + Vector2(-1, -8)]), Color('c8a06a'))
		'plume':
			for k in 3:
				var a := q + Vector2(-7 + k * 7, 0)
				var tip := a + Vector2(-3 + k * 3, -20)
				c.draw_colored_polygon(PackedVector2Array([a, tip + Vector2(-4, 6), tip, tip + Vector2(4, 6)]), [Color('e8b33a'), Color('d1453a'), Color('3f8fa0')][k])
				c.draw_line(a, tip, INK, 1.0)
		'ford':
			for k in 4: c.draw_circle(q + Vector2(-12 + k * 8, (k % 2) * 3 - 2), 3.2, Color('9a9184'))
			for k in 4: c.draw_arc(q + Vector2(-12 + k * 8, (k % 2) * 3 - 2), 3.2, 0, TAU, 8, INK, 1.0)
		'mill':
			_house(c, q + Vector2(4, 0), .85, Color('e3d4b6'), Color('6a4b30'))
			c.draw_arc(q + Vector2(-12, -6), 8, 0, TAU, 16, Color('6b4a2e'), 2.4, true)
			for k in 4:
				var a := TAU * k / 8.0
				c.draw_line(q + Vector2(-12, -6) - Vector2(cos(a), sin(a)) * 8, q + Vector2(-12, -6) + Vector2(cos(a), sin(a)) * 8, Color('6b4a2e'), 1.4)
		'spring':
			c.draw_circle(q + Vector2(0, -2), 9, Color('4f6b48'))
			c.draw_circle(q + Vector2(0, -2), 6, WATER)
			c.draw_arc(q + Vector2(0, -2), 6, 0, TAU, 16, INK, 1.2, true)
			c.draw_colored_polygon(PackedVector2Array([q + Vector2(0, -22), q + Vector2(4, -13), q + Vector2(0, -10), q + Vector2(-4, -13)]), WATER_HI)
		'shrine':
			c.draw_line(q + Vector2(0, 2), q + Vector2(0, -26), Color('6b4a2e'), 3.0)
			c.draw_line(q + Vector2(-8, -18), q + Vector2(8, -18), Color('6b4a2e'), 3.0)
			c.draw_colored_polygon(PackedVector2Array([q + Vector2(-11, -26), q + Vector2(0, -33), q + Vector2(11, -26)]), Color('5a3d26'))
			c.draw_circle(q + Vector2(0, -18), 2, RED)
		'watch':
			c.draw_line(q + Vector2(-7, 2), q + Vector2(-4, -26), Color('6b4a2e'), 2.4)
			c.draw_line(q + Vector2(7, 2), q + Vector2(4, -26), Color('6b4a2e'), 2.4)
			c.draw_line(q + Vector2(-6, -6), q + Vector2(5, -18), Color('6b4a2e'), 1.4)
			c.draw_line(q + Vector2(6, -6), q + Vector2(-5, -18), Color('6b4a2e'), 1.4)
			c.draw_rect(Rect2(q + Vector2(-7, -32), Vector2(14, 7)), Color('a1784a'))
			c.draw_colored_polygon(PackedVector2Array([q + Vector2(-10, -32), q + Vector2(0, -44), q + Vector2(10, -32)]), Color('4a3324'))
		_:
			_house(c, q, .9, Color('efe3c8'), Color('7b3b2b'))

static func _house(c: CanvasItem, p: Vector2, s: float, wall: Color, roof: Color) -> void:
	var w := 12.0 * s
	c.draw_rect(Rect2(p + Vector2(-w * .5, -10 * s), Vector2(w, 10 * s)), wall)
	var r := PackedVector2Array([p + Vector2(-w * .75, -9 * s), p + Vector2(0, -22 * s), p + Vector2(w * .75, -9 * s)])
	c.draw_colored_polygon(r, roof)
	c.draw_polyline(r, INK, 1.2, true)
	c.draw_rect(Rect2(p + Vector2(-w * .5, -10 * s), Vector2(w, 10 * s)), INK, false, 1.0)
	c.draw_rect(Rect2(p + Vector2(-1.5 * s, -5 * s), Vector2(3 * s, 5 * s)), INK)

static func _church(c: CanvasItem, p: Vector2, s: float) -> void:
	c.draw_rect(Rect2(p + Vector2(-5 * s, -14 * s), Vector2(10 * s, 14 * s)), Color('d9c8a6'))
	var spire := PackedVector2Array([p + Vector2(-6 * s, -14 * s), p + Vector2(0, -38 * s), p + Vector2(6 * s, -14 * s)])
	c.draw_colored_polygon(spire, Color('4a3324'))
	c.draw_polyline(spire, INK, 1.2, true)
	c.draw_rect(Rect2(p + Vector2(-5 * s, -14 * s), Vector2(10 * s, 14 * s)), INK, false, 1.0)
	c.draw_line(p + Vector2(0, -38 * s), p + Vector2(0, -44 * s), INK, 1.0)
	c.draw_line(p + Vector2(-2.5 * s, -42 * s), p + Vector2(2.5 * s, -42 * s), INK, 1.0)
	c.draw_circle(p + Vector2(0, -9 * s), 2 * s, GILT)

static func _cross(c: CanvasItem, p: Vector2, s: float) -> void:
	c.draw_line(p, p + Vector2(0, -16 * s), INK, 2.2)
	c.draw_line(p + Vector2(-5 * s, -11 * s), p + Vector2(5 * s, -11 * s), INK, 2.2)
	c.draw_arc(p, 5 * s, PI, TAU, 8, Color(INK, .6), 1.0)

# ---------------- live overlay ----------------

static func _overlay(c: CanvasItem, sites: Dictionary, names: Dictionary, order: Array, goal: String, hero: Vector3, heading: float, state: Dictionary) -> void:
	var t: float = state.t
	var sel: String = state.hover if not state.hover.is_empty() else state.focus
	var hp := map_point(hero)
	var away := not PAPER.grow(-30).has_point(hp)
	if away: hp = Vector2(clampf(hp.x, PAPER.position.x + 34, PAPER.end.x - 34), clampf(hp.y, PAPER.position.y + 34, PAPER.end.y - 34))
	# numbered badges
	for i in order.size():
		var key: String = order[i]
		var p := _pin_at(sites[key])
		var focus := key == sel
		var is_goal := key == goal
		c.draw_circle(p + Vector2(1.5, 2), 10.5, Color(0, 0, 0, .3))
		c.draw_circle(p, 10.5 + (2.0 if focus else 0.0), RED if is_goal else (Color('2e4f6e') if focus else Color('f1e2bf')))
		c.draw_arc(p, 10.5 + (2.0 if focus else 0.0), 0, TAU, 20, GILT if is_goal or focus else INK, 1.8, true)
		var num := str(i + 1)
		var tint := Color('fff1d2') if is_goal or focus else INK
		c.draw_string(SERIF, p + Vector2(-10.5, 5), num, HORIZONTAL_ALIGNMENT_CENTER, 21, 14, tint)
	# quest marker: bobbing banner above the goal
	if sites.has(goal):
		var g := map_point(sites[goal])
		var bob := sin(t * 3.0) * 3.0
		c.draw_arc(g + Vector2(0, 8), 16 + fmod(t * 14.0, 14.0), 0, TAU, 28, Color(RED, 1.0 - fmod(t * 14.0, 14.0) / 14.0), 2.0, true)
		var pole := g + Vector2(14, -18 + bob)
		c.draw_line(pole, pole + Vector2(0, -26), INK, 2.0)
		c.draw_colored_polygon(PackedVector2Array([pole + Vector2(0, -26), pole + Vector2(16, -21), pole + Vector2(0, -15)]), RED)
		c.draw_string(SERIF, pole + Vector2(4, -18), '!', HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color('fff1d2'))
	# hero: pulsing ring and heading arrow (rotation.y = 0 faces +X)
	var pulse := fmod(t * 1.4, 1.0)
	c.draw_arc(hp, 9 + pulse * 16, 0, TAU, 28, Color(GILT, 1.0 - pulse), 2.0, true)
	var f := Vector2(cos(heading), -sin(heading))
	var n := Vector2(-f.y, f.x)
	var arrow := PackedVector2Array([hp + f * 15, hp + n * 8 - f * 8, hp - f * 3, hp - n * 8 - f * 8])
	c.draw_colored_polygon(_offset(arrow, Vector2(1.5, 2)), Color(0, 0, 0, .35))
	c.draw_colored_polygon(arrow, Color('f0bd71'))
	c.draw_polyline(arrow + PackedVector2Array([arrow[0]]), INK, 1.6, true)
	c.draw_circle(hp, 2.5, INK)
	# tooltip with the full name next to the selected pin
	if sites.has(sel):
		var p := map_point(sites[sel])
		var spot: Vector3 = sites[sel]
		var label: String = '%s   ·   %d m' % [names.get(sel, sel), roundi(Vector2(hero.x - spot.x, hero.z - spot.z).length())]
		var w := SERIF.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 22
		var pins: Array[Vector2] = []
		for k in sites:
			if k != sel: pins.append(_pin_at(sites[k]))
		var box := Rect2()
		var best := INF
		for off in [Vector2(-w * .5, 22), Vector2(18, -5), Vector2(-w - 18, -5), Vector2(-w * .5, -66)]:
			var cand := Rect2(p + off, Vector2(w, 26))
			var lim := PAPER.grow(-16)
			cand.position.x = clampf(cand.position.x, lim.position.x, lim.end.x - w)
			cand.position.y = clampf(cand.position.y, lim.position.y, lim.end.y - 26)
			var cost := 10.0 if cand.grow(16).has_point(hp) else 0.0
			for q in pins:
				if cand.grow(12).has_point(q): cost += 1.0
			if cost < best:
				best = cost
				box = cand
		c.draw_rect(box.grow(1), INK)
		c.draw_rect(box, Color('f6ead0'))
		c.draw_string(SERIF, box.position + Vector2(0, 19), label, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 17, INK)

# ---------------- helpers ----------------

static func _smooth(points: Array) -> PackedVector2Array:
	var curve := Curve2D.new()
	curve.bake_interval = 6.0
	for i in points.size():
		var prev: Vector2 = points[maxi(i - 1, 0)]
		var next: Vector2 = points[mini(i + 1, points.size() - 1)]
		var tangent := (_mp(next) - _mp(prev)) * .18
		curve.add_point(_mp(points[i]), -tangent, tangent)
	return curve.get_baked_points()

static func _offset(pts: PackedVector2Array, d: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts: out.append(p + d)
	return out

static func _clip(p: Vector2) -> Vector2:
	var r := PAPER.grow(-14)
	return Vector2(clampf(p.x, r.position.x, r.end.x), clampf(p.y, r.position.y, r.end.y))

static func _near(p: Vector2, pts: Array[Vector2], r: float) -> bool:
	var r2 := r * r
	for q in pts:
		if p.distance_squared_to(q) < r2: return true
	return false

static func _blocked(p: Vector2, tall: bool) -> bool:
	var reach := Vector2(18, 44) if tall else Vector2(10, 20)
	for r in [Rect2(36, 26, 350, 82), Rect2(40, 552, 112, 116), Rect2(630, 650, 210, 40)]:
		var zone: Rect2 = r
		if zone.grow_individual(reach.x, 6, reach.x, reach.y).has_point(p): return true
	return false

static func _in_river(p: Vector2) -> bool:
	var x := (p.x - ORIGIN.x) / SCALE
	var z := (p.y - ORIGIN.y) / SCALE + MIN_Z
	var w := -7.0 + 1.28 * sin(x * .115) * smoothstep(2.8, 12.0, absf(x)) + .44 * sin(x * .39)
	if absf(z - w) < 2.6: return true
	return absf(z + 52.0 - 1.2 * sin(x * .3)) < 1.6 and x > -21 and x < 17

# ---------------- eastern forest sheet ----------------

static func _forest_trails() -> Array:
	var out: Array = [FOREST_TRAIL]
	if ResourceLoader.exists('res://forest.gd'):
		var script: Script = load('res://forest.gd')
		var extra = script.get_script_constant_map().get('TRAILS', [])
		if extra is Array and not (extra as Array).is_empty(): out = extra
	return out

static func _forest_sheet(c: CanvasItem, rng: RandomNumberGenerator, sites: Dictionary, order: Array) -> void:
	var avoid: Array[Vector2] = []
	for k in sites: avoid.append(map_point(sites[k]))
	var trails := _forest_trails()
	var road_pts: Array[Vector2] = []
	for road in trails:
		for p in _smooth(road): road_pts.append(p)
	# the forest mass: soft green washes over the parchment
	for i in 70:
		var v := Vector2(rng.randf_range(36, 144), rng.randf_range(-61, -11))
		c.draw_circle(_mp(v), rng.randf_range(26, 60), Color('6f7c4a', .13))
	# ielele's lake
	var shore := PackedVector2Array()
	for i in 28:
		var a := TAU * i / 28.0
		var r := 1.0 + .13 * sin(a * 3.0 + 1.0) + .08 * sin(a * 5.0)
		shore.append(_mp(LAKE + Vector2(cos(a) * 6.4 * r, sin(a) * 3.6 * r)))
	c.draw_colored_polygon(shore, WATER)
	var inner := PackedVector2Array()
	for p in shore: inner.append(_mp(LAKE) + (p - _mp(LAKE)) * .62)
	c.draw_colored_polygon(inner, Color('4f8291'))
	c.draw_polyline(shore + PackedVector2Array([shore[0]]), INK, 1.6, true)
	for k in 5:
		var q := _mp(LAKE + Vector2(-3.5 + k * 1.8, -.6 + (k % 2) * 1.1))
		c.draw_line(q - Vector2(5, 0), q + Vector2(5, 0), WATER_HI, 1.2)
	# a brook from the lake down to the fairy glade
	var brook := PackedVector2Array()
	for i in 12:
		var t := i / 11.0
		var v := Vector2(lerpf(107.5, 99.0, t), lerpf(-50.5, -31.0, t) + sin(t * 9.0) * .8)
		brook.append(_mp(v))
	c.draw_polyline(brook, Color(INK, .8), 4.0, true)
	c.draw_polyline(brook, WATER, 2.4, true)
	# trees, hills and the mountain rim
	var items: Array = []
	for i in 34:
		items.append([_mp(Vector2(rng.randf_range(12, 148), rng.randf_range(-68, -58.5))), 'peak', rng.randf_range(.75, 1.25)])
	for i in 20:
		items.append([_mp(Vector2(rng.randf_range(36, 148), rng.randf_range(-6, 15))), 'peak' if i % 3 == 0 else 'hill', rng.randf_range(.8, 1.3)])
	for i in 520:
		var v := Vector2(rng.randf_range(34, 146), rng.randf_range(-61, -9))
		items.append([_mp(v), 'oak' if rng.randf() < .62 else 'fir', rng.randf_range(.75, 1.1)])
	for i in 50:
		items.append([_mp(Vector2(rng.randf_range(14, 33), rng.randf_range(-58, 12))), 'fir' if i % 3 else 'hill', rng.randf_range(.8, 1.1)])
	items.sort_custom(func(a, b): return (a[0] as Vector2).y < (b[0] as Vector2).y)
	var paper := PAPER.grow(-26)
	var lake_rect := Rect2(_mp(LAKE - Vector2(7.5, 4.6)), Vector2(15, 9.2) * SCALE)
	var label_at := _mp(Vector2(88, -3.5))
	for it in items:
		var p: Vector2 = it[0]
		var kind: String = it[1]
		var sc: float = it[2]
		if not paper.has_point(p) or not paper.has_point(p - Vector2(0, 44.0 * sc)): continue
		if _blocked(p, kind == 'peak') or lake_rect.has_point(p): continue
		if Rect2(label_at - Vector2(130, 26), Vector2(260, 40)).has_point(p): continue
		if _near(p, avoid, 30.0 if kind == 'peak' else 22.0) or _near(p, road_pts, 10.0 if kind != 'peak' else 18.0): continue
		match kind:
			'peak': _peak(c, p, sc)
			'fir': _fir(c, p, sc)
			'oak': _oak(c, p, sc)
			'hill': _hill(c, p, sc)
	for road in trails: _trail(c, _smooth(road))
	_region_label(c, 'CODRUL CARE ȘOPTEȘTE', label_at)
	c.draw_string(SERIF, _mp(Vector2(18, -6)) + Vector2(-6, 0), '‹ spre sat', HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(INK, .7))
	for i in order.size():
		var key: String = order[i]
		var at := map_point(sites[key])
		c.draw_set_transform(at * .18, 0, Vector2(.82, .82))
		if key in FOREST_IDS: _forest_landmark(c, key, at)
		else: _landmark(c, key, at)
		c.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	_compass(c, Vector2(96, 612))
	_cartouche(c)
	_scale_bar(c, Vector2(642, 676))
	var frame := PAPER.grow(-12)
	c.draw_rect(frame, INK_SOFT, false, 2.0)
	c.draw_rect(frame.grow(-5), Color(INK, .35), false, 1.0)

static func _oak(c: CanvasItem, p: Vector2, s: float) -> void:
	c.draw_line(p, p + Vector2(0, -6 * s), Color('4a3220'), 2.0)
	c.draw_circle(p + Vector2(-3.4 * s, -9 * s), 4.8 * s, Color('3f5a34'))
	c.draw_circle(p + Vector2(3.4 * s, -9.5 * s), 4.8 * s, Color('35502e'))
	c.draw_circle(p + Vector2(0, -13 * s), 5.4 * s, Color('4d6a3c'))
	c.draw_arc(p + Vector2(0, -11 * s), 8.2 * s, PI * 1.05, TAU * .98, 10, Color(INK, .55), 1.0, true)

static func _forest_landmark(c: CanvasItem, key: String, p: Vector2) -> void:
	var q := p + Vector2(0, -6)
	var wood := Color('6b4a2e')
	match key:
		'glade':
			# carved wooden gate between two old trees
			for s in [-1, 1]:
				c.draw_line(q + Vector2(s * 9, 2), q + Vector2(s * 9, -20), wood, 3.0)
				c.draw_circle(q + Vector2(s * 15, -22), 7, Color('3f5a34'))
			c.draw_rect(Rect2(q + Vector2(-13, -25), Vector2(26, 5)), Color('8a6440'))
			c.draw_rect(Rect2(q + Vector2(-13, -25), Vector2(26, 5)), INK, false, 1.0)
			c.draw_colored_polygon(PackedVector2Array([q + Vector2(-15, -25), q + Vector2(0, -32), q + Vector2(15, -25)]), Color('4a3324'))
			for k in 3: c.draw_circle(q + Vector2(-6 + k * 6, -22.5), 1.2, RED)
		'lodge':
			_house(c, q, 1.0, Color('8a6440'), Color('4a3324'))
			for k in 3: c.draw_line(q + Vector2(-6, -2 - k * 3), q + Vector2(6, -2 - k * 3), Color(INK, .5), 1.0)
			for s in [-1, 1]:
				c.draw_line(q + Vector2(0, -23), q + Vector2(s * 7, -29), Color('e9dcc0'), 1.6)
				c.draw_line(q + Vector2(s * 5, -27), q + Vector2(s * 4, -31), Color('e9dcc0'), 1.4)
		'ruin':
			# the village without smoke: broken walls, no roofs
			for k in 2:
				var o := q + Vector2(-9 + k * 16, k * 2)
				c.draw_colored_polygon(PackedVector2Array([o + Vector2(-6, 0), o + Vector2(-6, -12), o + Vector2(-2, -15), o + Vector2(1, -9), o + Vector2(5, -11), o + Vector2(6, 0)]), Color('b0a28a'))
				c.draw_polyline(PackedVector2Array([o + Vector2(-6, 0), o + Vector2(-6, -12), o + Vector2(-2, -15), o + Vector2(1, -9), o + Vector2(5, -11), o + Vector2(6, 0)]), INK, 1.2, true)
				c.draw_line(o + Vector2(-4, -6), o + Vector2(3, -6), Color('2a1712'), 2.0)
			c.draw_line(q + Vector2(-2, -2), q + Vector2(2, -18), Color('2a1712'), 1.4)
		'well':
			c.draw_rect(Rect2(q + Vector2(-8, -9), Vector2(16, 9)), Color('b5784a'))
			c.draw_arc(q + Vector2(0, -9), 8, PI, TAU, 10, Color('8a5432'), 3.0, true)
			c.draw_rect(Rect2(q + Vector2(-8, -9), Vector2(16, 9)), INK, false, 1.0)
			c.draw_line(q + Vector2(-10, 2), q + Vector2(-10, -26), wood, 2.2)
			c.draw_line(q + Vector2(-16, -20), q + Vector2(14, -28), wood, 2.0)
			c.draw_line(q + Vector2(12, -27), q + Vector2(12, -16), INK, 1.0)
			c.draw_rect(Rect2(q + Vector2(10, -16), Vector2(4, 4)), wood)
		'dance':
			# fairy ring of pale mushrooms with drifting lights
			for k in 9:
				var a := TAU * k / 9.0
				var m := q + Vector2(cos(a) * 13, sin(a) * 6 - 6)
				c.draw_line(m, m + Vector2(0, -3), Color('e9dcc0'), 1.6)
				c.draw_circle(m + Vector2(0, -4), 2.4, Color('f4ead6') if k % 3 else Color('d8323b'))
			for k in 3: c.draw_circle(q + Vector2(-6 + k * 6, -16 - (k % 2) * 5), 2.0, Color('bfe3e0'))
		'lake':
			for k in 4:
				var r := q + Vector2(-10 + k * 6, 0)
				c.draw_line(r, r + Vector2(-1 + k * .6, -12 - (k % 2) * 4), Color('4f6b48'), 1.6)
				c.draw_circle(r + Vector2(-1 + k * .6, -13 - (k % 2) * 4), 1.6, Color('6b4a2e'))
		'roots':
			# the covenant oak: broad crown, roots spread over the ground
			c.draw_rect(Rect2(q + Vector2(-3, -16), Vector2(6, 16)), Color('5a3d26'))
			for k in 5: c.draw_line(q + Vector2(0, 0), q + Vector2(-14 + k * 7, 4 + absf(k - 2)), Color('5a3d26'), 2.0)
			for o in [Vector2(-10, -20), Vector2(10, -20), Vector2(0, -28), Vector2(-5, -18), Vector2(6, -26)]:
				c.draw_circle(q + o, 8, Color('3f5a34'))
			c.draw_arc(q + Vector2(0, -22), 17, PI * 1.05, TAU * .97, 16, INK, 1.2, true)
			c.draw_circle(q + Vector2(0, -12), 2, GILT)
		'altar':
			for s in [-1, 1]:
				c.draw_colored_polygon(PackedVector2Array([q + Vector2(s * 9, 2), q + Vector2(s * 9.5, -20), q + Vector2(s * 13, -22), q + Vector2(s * 15, 2)]), Color('8c8478'))
				c.draw_polyline(PackedVector2Array([q + Vector2(s * 9, 2), q + Vector2(s * 9.5, -20), q + Vector2(s * 13, -22), q + Vector2(s * 15, 2)]), INK, 1.2, true)
			c.draw_rect(Rect2(q + Vector2(-8, -8), Vector2(16, 6)), Color('a39a8f'))
			c.draw_rect(Rect2(q + Vector2(-8, -8), Vector2(16, 6)), INK, false, 1.0)
			for s in [-1, 1]:
				c.draw_line(q + Vector2(s * 4, -8), q + Vector2(s * 4, -13), Color('f2e6c8'), 1.6)
				c.draw_circle(q + Vector2(s * 4, -14), 1.4, Color('ffc060'))
		_:
			_landmark(c, key, p)
