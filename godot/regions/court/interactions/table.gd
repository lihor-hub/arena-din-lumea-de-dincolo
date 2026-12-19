extends Control
## Static layout in the campaign's 1280×720 canvas. No other input context or save slot.

const Folio = preload('res://folio.gd')
const GOLD := Color('f0bd71')
const BONE := Color('fff1d2')
const AQUA := Color('9bdfd2')
const ASH := Color('cec0a8')
const RUST := Color('ffb98e')
const BACK := Color('201a22')

var ui: CanvasLayer
var complete: Callable
var leave: Callable
var heading: Label
var brief: Label
var notice: Label
var action: Button
var utilities: Array[Button] = []
var help_on := false
var intro: Dictionary
var start_board: Callable
var surface := Control.new()

func build(folio: CanvasLayer, resolved: Callable, closed: Callable, kicker: String) -> void:
	ui=folio
	complete=resolved
	leave=closed
	ui.put(self,0,0,1280,720)
	var frame:=Panel.new()
	frame.add_theme_stylebox_override('panel',ui.frame(Color('171421f5'),Color('996a47'),2))
	place(self,frame,28,21,1224,678)
	frame.mouse_filter=Control.MOUSE_FILTER_IGNORE
	label(self,kicker.to_upper(),56,40,890,25,16,GOLD)
	heading=label(self,'',56,66,1168,47,38,BONE,true)
	brief=label(self,'',56,118,1168,55,18)
	place(self,surface,56,183,1168,395)
	surface.mouse_filter=Control.MOUSE_FILTER_IGNORE
	notice=label(self,'',56,588,1168,40,17,AQUA)
	button(self,'Esc · Înapoi',56,638,155,42,exit)
	utilities.append(button(self,'R · Reia',222,638,133,42,reset_current))
	utilities.append(button(self,'H · Indiciu',366,638,160,42,toggle_help))
	action=button(self,'',703,638,520,42,confirm,true)
	refresh()

func open(start: Callable) -> void:
	if intro.is_empty():
		start.call()
		return
	start_board=start
	for item in utilities: item.hide()
	heading.text=intro.speaker
	label(surface,intro.words,65,21,1038,335,26,BONE,true)
	action.text='E · Deschide planșa'
	ui.board_intro.emit(intro)

func confirm() -> void:
	if intro.is_empty():
		act()
		return
	intro={}
	ui.board_opened.emit()
	for item in utilities: item.show()
	start_board.call()

func place(parent: Control, node: Control, x: float,y: float,w: float,h: float) -> void:
	node.position=Vector2(x,y)
	node.size=Vector2(w,h)
	parent.add_child(node)

func label(parent: Control, value: String, x: float,y: float,w: float,h: float, font_size := 19, color := BONE, serif := false) -> Label:
	var text:=Label.new()
	text.text=value
	text.mouse_filter=Control.MOUSE_FILTER_IGNORE
	text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	text.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	text.add_theme_font_size_override('font_size',font_size)
	text.add_theme_color_override('font_color',color)
	if serif: text.add_theme_font_override('font',Folio.Title)
	place(parent,text,x,y,w,h)
	return text

func button(parent: Control, value: String, x: float,y: float,w: float,h: float, pressed: Callable, primary := false) -> Button:
	var item:=Button.new()
	item.text=value
	item.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	item.add_theme_font_size_override('font_size',17)
	item.add_theme_color_override('font_color',BONE)
	item.add_theme_color_override('font_disabled_color',ASH)
	item.add_theme_stylebox_override('normal',ui.frame(Color('793630') if primary else BACK,Color('967156')))
	item.add_theme_stylebox_override('disabled',ui.frame(BACK,Color('55434a')))
	item.add_theme_stylebox_override('hover',ui.frame(Color('563c3b'),GOLD,2))
	item.add_theme_stylebox_override('pressed',ui.frame(Color('633832'),GOLD,2))
	item.add_theme_stylebox_override('focus',ui.frame(Color.TRANSPARENT,AQUA,2))
	item.pressed.connect(pressed)
	place(parent,item,x,y,w,h)
	return item

func clear_surface() -> void:
	for child in surface.get_children():
		surface.remove_child(child)
		child.queue_free()

func toggle_help() -> void:
	help_on=not help_on
	refresh()

func refresh() -> void: pass
func act() -> void: pass
func reset_current() -> void: pass
func key_action(_key: Key) -> bool: return false

func exit() -> void:
	if not is_inside_tree() or not visible: return
	hide()
	leave.call()

func resolve(answer: int) -> void:
	if not is_inside_tree() or not visible: return
	complete.call(answer)

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event is InputEventKey or not event.pressed or event.echo: return
	var viewport:=get_viewport()
	var key: Key=event.keycode
	if not intro.is_empty():
		match key:
			KEY_ESCAPE: exit()
			KEY_E: confirm()
			_: return
	else:
		match key:
			KEY_ESCAPE: exit()
			KEY_R: reset_current()
			KEY_H: toggle_help()
			_: if not key_action(key): return
	viewport.set_input_as_handled()
