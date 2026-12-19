extends 'res://regions/court/interactions/table.gd'

const Light = preload('res://regions/glass/interactions/light.gd')
const SILVER := Color('a7dcee')
const SABLE := Color('18232e')
const CELL := Vector2(76,68)
const EDGE := Vector2(15,26)

var sim: RefCounted
var work_title := ''
var work_finished := ''
var drawing: Control
var devices := {}
var status: Label
var detail: Label
var cursor := Vector2i.ZERO

func build(folio: CanvasLayer, resolved: Callable, closed: Callable, kicker: String) -> void:
	super.build(folio,resolved,closed,kicker)
	open(lay_room)

func lay_room() -> void:
	clear_surface()
	devices.clear()
	drawing=Control.new()
	drawing.mouse_filter=Control.MOUSE_FILTER_IGNORE
	place(surface,drawing,0,0,718,395)
	drawing.draw.connect(draw_light)
	cursor=sim.dirs.keys()[0]
	for cell: Vector2i in sim.dirs:
		var pos:=point(cell)
		var device:=button(surface,'',pos.x-22,pos.y-22,44,44,turn_at.bind(cell))
		device.add_theme_stylebox_override('normal',ui.frame(Color('203345e6'),Color('8fb2c4'),2))
		device.add_theme_font_size_override('font_size',24)
		devices[cell]=device
	status=label(surface,'',743,5,423,162,22,BONE,true)
	detail=label(surface,'',743,173,423,126,17,ASH)
	button(surface,'Spațiu · Întoarce rama / mișcă oblonul',743,324,423,49,turn_at_cursor)
	refresh()

func point(cell: Vector2i) -> Vector2:
	return EDGE+(Vector2(cell)+Vector2(.5,.5))*CELL

func draw_light() -> void:
	drawing.draw_rect(Rect2(0,0,718,395),SABLE)
	drawing.draw_rect(Rect2(7,18,702,356),Color('9a7661'),false,3)
	for y in 5:
		for x in 9:
			var cell:=Vector2i(x,y)
			var p:=point(cell)
			draw_slab(Rect2(p-CELL/2,CELL),cell)
	for ray: Dictionary in sim.tracks:
		var path: Array[Vector2i]=ray.path
		var warm: bool=ray.hue==Light.A
		var pigment:=GOLD if warm else SILVER
		for i in range(1,path.size()):
			var a:=point(path[i-1])
			var b:=point(path[i])
			drawing.draw_line(a,b,Color(pigment,.24),12,true)
			if warm: drawing.draw_line(a,b,pigment,4,true)
			else: drawing.draw_dashed_line(a,b,pigment,4,9,true)
			var c:=a.lerp(b,.68)
			var v:=(b-a).normalized()
			drawing.draw_polyline(PackedVector2Array([c-v*5+v.orthogonal()*5,c,c-v*5-v.orthogonal()*5]),BONE,1.3,true)
		var end:=point(path.back())
		if ray.ending=='lit': drawing.draw_circle(end,14,pigment,false,3,true)
		elif ray.ending=='!': drawing.draw_arc(end,17,0,TAU,36,RUST,3,true)
	for y in 5:
		for x in 9:
			var cell:=Vector2i(x,y)
			draw_mark(point(cell),sim.tile(cell))
	if not sim.finished:
		var pin:=point(cursor)
		drawing.draw_rect(Rect2(pin-CELL/2+Vector2(3,3),CELL-Vector2(6,6)),BONE,false,2)

func draw_slab(rect: Rect2, cell: Vector2i) -> void:
	var hue:=Color('293e47') if (cell.x+cell.y)%2==0 else Color('233542')
	drawing.draw_rect(rect.grow(-1),hue)
	var p:=rect.position
	drawing.draw_polyline(PackedVector2Array([p+Vector2(7,22),p+Vector2(21,8),p+Vector2(54,4)]),Color('7bc2d640'),1,true)
	if sim.tile(cell)=='#':
		drawing.draw_colored_polygon(PackedVector2Array([p+Vector2(8,11),p+Vector2(51,4),p+Vector2(70,23),p+Vector2(61,56),p+Vector2(12,65)]),Color('506775'))

func draw_mark(p: Vector2, symbol: String) -> void:
	match symbol:
		'A','B':
			var warm:=symbol=='A'
			var hue:=GOLD if warm else SILVER
			if warm: drawing.draw_circle(p,12,hue,true,-1,true)
			else: drawing.draw_colored_polygon(PackedVector2Array([p+Vector2(0,-12),p+Vector2(12,0),p+Vector2(0,12),p+Vector2(-12,0)]),hue)
			drawing.draw_string(ThemeDB.fallback_font,p+Vector2(-22,29),'LAMPĂ' if warm else 'GEAM',HORIZONTAL_ALIGNMENT_LEFT,48,13,BONE)
		'a','b':
			var hue:=GOLD if symbol=='a' else SILVER
			drawing.draw_circle(p-Vector2(0,4),6,hue)
			drawing.draw_line(p-Vector2(0,1),p+Vector2(0,9),hue,4,true)
			drawing.draw_string(ThemeDB.fallback_font,p+Vector2(-20,25),'URMĂ',HORIZONTAL_ALIGNMENT_LEFT,48,13,BONE)
		'/': drawing.draw_line(p+Vector2(-14,14),p+Vector2(14,-14),ASH,4,true)
		'!':
			drawing.draw_circle(p-Vector2(0,5),10,ASH,false,2,true)
			drawing.draw_arc(p+Vector2(0,25),18,PI+.5,TAU-.5,20,ASH,2,true)
			drawing.draw_string(ThemeDB.fallback_font,p+Vector2(-16,30),'CHIP',HORIZONTAL_ALIGNMENT_LEFT,42,13,BONE)

func refresh() -> void:
	if not is_instance_valid(status): return
	var room: Dictionary=sim.rooms[sim.phase]
	var title := work_title if not work_title.is_empty() else ('Lumina din bolniță' if sim.cabinet else 'Oglinda lui Luca')
	heading.text='%s  ·  %s  %d/%d'%[title,room.name,sim.phase+1,sim.rooms.size()]
	brief.text='Cu WASD sau săgeți alegi o ramă; Spațiu o întoarce. Poți lucra direct cu clic. E încearcă lumina. R reia numai încăperea de acum.'
	if sim.finished and not work_title.is_empty(): status.text=work_finished
	elif sim.finished:
		status.text='În lumina celor două semne se vede zăvorul. Îl ridici și găsești cerdacul uscat sub streașină.' if sim.cabinet else 'Luca lasă suveica la locul ei, îți prinde încheietura și pune singur piciorul pe piatră. „Ține-mă până calc cu amândouă.”'
	else: status.text=room.voice
	var marks := PackedStringArray()
	for ray: Dictionary in sim.tracks:
		marks.append(('Lampa (rază plină)' if ray.hue==Light.A else 'Geamul (rază întreruptă)')+' · '+('urmează semnul' if ray.ending=='lit' else 'nu ajunge la semn'))
	var symbol: String=sim.tile(cursor)
	marks.append('Sub deget: '+('oglindă mobilă' if symbol=='m' else ('oblon' if symbol=='s' else 'piatră')))
	detail.text='\n'.join(marks)
	for cell: Vector2i in devices:
		var device: Button=devices[cell]
		var mirror: bool=sim.tile(cell)=='m'
		var setting: int=sim.dirs[cell]
		device.text=Light.MIRRORS[setting] if mirror else ('▰' if setting==0 else '◫')
		device.tooltip_text=('Oglindă deschisă (trecere dreaptă)' if setting==2 else 'Oglindă întoarsă') if mirror else ('Oblon închis' if setting==0 else 'Oblon deschis')
		device.disabled=sim.finished
	notice.text=sim.message
	if help_on and not sim.finished:
		if not notice.text.is_empty(): notice.text+='\n'
		notice.text+=room.hint
	if sim.finished: action.text='E · Ia semnul' if not work_title.is_empty() else ('E · Lasă lampa aprinsă' if sim.cabinet else 'E · Întoarce-te cu Luca')
	else: action.text='E · '+room.seal
	drawing.queue_redraw()

func turn_at(cell: Vector2i) -> void:
	cursor=cell
	sim.manipulate(cell)
	refresh()

func turn_at_cursor() -> void:
	turn_at(cursor)

func move_cursor(delta: Vector2i) -> void:
	if sim.finished: return
	var next:=cursor+delta
	if not sim.tile(next).is_empty(): cursor=next
	refresh()

func act() -> void:
	var before: int=sim.phase
	if sim.try_light():
		resolve(0)
		return
	if sim.phase!=before: lay_room()
	else: refresh()

func reset_current() -> void:
	sim.reset_room()
	lay_room()

func key_action(key: Key) -> bool:
	match key:
		KEY_W,KEY_UP: move_cursor(Vector2i.UP)
		KEY_A,KEY_LEFT: move_cursor(Vector2i.LEFT)
		KEY_S,KEY_DOWN: move_cursor(Vector2i.DOWN)
		KEY_D,KEY_RIGHT: move_cursor(Vector2i.RIGHT)
		KEY_SPACE: turn_at_cursor()
		KEY_E: act()
		_: return false
	return true
