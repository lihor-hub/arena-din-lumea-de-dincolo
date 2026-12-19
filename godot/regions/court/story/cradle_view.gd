extends Control
## The empty stitches are legible only when the cloth is held against the window.

var lit := false
var ui: CanvasLayer
var caption: Label
var action: Button
var resolved: Callable
var closed: Callable

func build(folio: CanvasLayer, finish: Callable, leave: Callable) -> void:
	ui=folio
	resolved=finish
	closed=leave
	ui.box(217,82,846,553)
	ui.text('Leagănul din casa lui Dinu',254,104,772,57,38,ui.GOLD,true)
	ui.put(self,254,178,772,249)
	mouse_filter=MOUSE_FILTER_IGNORE
	caption=ui.text('Sub surcele e un scutec cu flori cusute la colțuri. În mijloc au rămas numai găurile acului.',272,446,730,76,23,ui.BONE,true)
	action=ui.button('Ține pânza spre fereastră   ·   E',540,545,468,advance,true)
	ui.button('Înapoi   ·   Esc',272,545,249,closed)

func advance() -> void:
	if lit:
		resolved.call()
		return
	lit=true
	caption.text='SÂNZIANA. Avea trei zile când a luat-o clopotul. Acum ar avea șapte ani. Vochița, mama ei, încă leagănă noaptea o ladă la bolniță.'
	action.text='Du-i scutecul Vochiței   ·   E'
	queue_redraw()

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo: return
	if event.keycode in [KEY_E,KEY_ENTER,KEY_KP_ENTER]: advance()
	elif event.keycode==KEY_ESCAPE: closed.call()
	else: return
	ui.get_viewport().set_input_as_handled()

func _draw() -> void:
	draw_rect(Rect2(7,4,758,242),Color('6b5c55') if lit else Color('36303a'))
	if lit:
		for x in [220,385,550]: draw_rect(Rect2(x-75,5,150,240),Color('c0b9a2'))
	var cloth := PackedVector2Array([Vector2(103,21),Vector2(665,32),Vector2(679,220),Vector2(115,230)])
	draw_colored_polygon(cloth,Color('c5a77f') if lit else Color('716251'))
	for x in range(127,658,8):
		for y in [49.0,200.0]: draw_line(Vector2(x,y),Vector2(x+4,y+.12*(x%4)),Color('592b32'),1.8,true)
	for x in [155,615]:
		for y in [74,174]:
			for i in 5: draw_circle(Vector2(x,y)+Vector2.from_angle(i*TAU/5)*7,4,Color('91434a'))
			draw_circle(Vector2(x,y),3,Color('e1af5d'))
	if lit:
		var font: Font=ui.Title
		var width:=font.get_string_size('SÂNZIANA',HORIZONTAL_ALIGNMENT_LEFT,-1,50).x
		draw_string(font,Vector2((size.x-width)*.5,145),'SÂNZIANA',HORIZONTAL_ALIGNMENT_LEFT,-1,50,Color('593931'))
	else:
		for x in range(218,555,12): draw_circle(Vector2(x,126+(x%7)*2),1.2,Color('574c43'))
