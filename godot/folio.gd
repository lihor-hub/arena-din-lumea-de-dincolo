extends CanvasLayer

const Title = preload('res://fonts/LiberationSerif-Bold.ttf')
const INK := Color('161426ed')
const GOLD := Color('f0bd71')
const BONE := Color('fff1d2')
const FADED := Color('d5c6b5')
const AQUA := Color('8fd4cc')
var page := Control.new()
var actions: Array[Button] = []
var compass: Polygon2D
var info: Label
var message: Label
var hint: Label
var stamina: ProgressBar
var toast_left := 0.0

func _ready() -> void:
	layer=4
	add_child(page)
	page.size=Vector2(1280,720)
	page.mouse_filter=Control.MOUSE_FILTER_IGNORE

func clear() -> void:
	actions.clear()
	for child in page.get_children():
		page.remove_child(child)
		child.queue_free()

func frame(color: Color, rim: Color, thick := 1) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color=color
	style.border_color=rim
	style.set_border_width_all(thick)
	style.set_corner_radius_all(5)
	return style

func put(node: Control, x: float,y: float,w: float,h: float) -> void:
	node.size=Vector2(w,h)
	node.position=Vector2(x,y)
	page.add_child(node)

func box(x: float,y: float,w: float,h: float, color := INK) -> void:
	var p := Panel.new()
	p.add_theme_stylebox_override('panel',frame(color,Color('a17143')))
	put(p,x,y,w,h)
	for side in [-1,1]:
		var stud := ColorRect.new()
		stud.color=GOLD
		put(stud,x+w*.5+side*(w*.5-12),y-5,7,7)
		stud.rotation=PI*.25

func text(value:String, x:float,y:float,w:float,h:float, size:=20, tint:=BONE, serif:=false, centered:=false) -> Label:
	var l := Label.new()
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
	l.size=Vector2(w,h)
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	if serif: l.add_theme_font_override('font',Title)
	l.add_theme_font_size_override('font_size',size)
	l.add_theme_color_override('font_color',tint)
	l.add_theme_color_override('font_outline_color',Color('110e1eba'))
	l.add_theme_constant_override('outline_size',3)
	put(l,x,y,w,h)
	l.text=value
	return l

func button(title:String, x:float,y:float,w:float, callback:Callable, primary:=false,h:=51) -> Button:
	var b := Button.new()
	b.text=title
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.add_theme_font_override('font',Title)
	b.add_theme_font_size_override('font_size',22)
	b.add_theme_color_override('font_color',BONE)
	b.add_theme_color_override('font_hover_color',Color.WHITE)
	b.add_theme_stylebox_override('normal',frame(Color('862f33') if primary else Color('282238'),Color('db9e59') if primary else Color('77563e')))
	b.add_theme_stylebox_override('hover',frame(Color('9b4732') if primary else Color('493343'),GOLD,2))
	b.add_theme_stylebox_override('pressed',frame(Color('5f202b'),GOLD,2))
	b.add_theme_stylebox_override('focus',frame(Color.TRANSPARENT,GOLD,2))
	b.pressed.connect(callback)
	put(b,x,y,w,h)
	actions.append(b)
	return b

func input_name(value: String) -> LineEdit:
	var field := LineEdit.new()
	field.text=value
	field.max_length=20
	field.placeholder_text='Numele eroului'
	field.add_theme_font_size_override('font_size',22)
	field.add_theme_stylebox_override('normal',frame(Color('100f20'),Color('825b45')))
	put(field,91,169,457,48)
	return field

func open_panel(title: String, kicker: String) -> void:
	clear()
	box(57,42,530,636)
	text(kicker.to_upper(),91,70,460,30,16,GOLD)
	text(title,90,100,474,60,39,BONE,true)

func play_hud(task: Dictionary, gold: int, pause: Callable, journal: Callable, atlas: Callable) -> void:
	clear()
	box(22,20,469,90,Color('121022df'))
	text(task.get('chapter','Jurământul celor Trei Clopote').to_upper(),42,29,433,26,15,GOLD)
	text(task.get('title','Sărbătoare în sat'),42,53,440,48,23,BONE,true)
	box(932,20,144,50)
	text('%d galbeni'%gold,935,20,138,50,19,GOLD,true,true)
	button('Jurnal  J',1086,20,114,journal,false,50)
	button('Hartă  M',802,20,117,atlas,false,50)
	button('II',1210,20,48,pause,false,50)
	box(492,22,295,58,Color('121022da'))
	compass=Polygon2D.new()
	compass.polygon=PackedVector2Array([Vector2(0,-15),Vector2(10,11),Vector2(0,6),Vector2(-10,11)])
	compass.color=GOLD
	compass.position=Vector2(519,51)
	page.add_child(compass)
	info=text('',542,25,237,50,18,BONE,true)
	box(22,639,1236,59,Color('121022df'))
	hint=text('',39,644,1202,48,19,BONE,false,true)
	make_toast()
	stamina=ProgressBar.new()
	stamina.show_percentage=false
	stamina.add_theme_stylebox_override('background',frame(INK,Color('705436')))
	stamina.add_theme_stylebox_override('fill',frame(Color('daa756'),GOLD))
	put(stamina,531,624,218,8)
	stamina.hide()

func make_toast() -> void:
	message=text('',226,569,828,51,21,GOLD,true,true)
	message.add_theme_stylebox_override('normal',frame(Color('121022df'),Color('735041')))
	message.hide()

func age_toast(dt:float) -> void:
	toast_left-=dt
	if toast_left<=0: message.hide()

func toast(value: String) -> void:
	message.show()
	message.text=value
	toast_left=3.0

func track(valley, place: String, near: String, dt:float) -> void:
	var direction: Vector3 = valley.marker.position-valley.hero.position
	direction.y=0
	compass.rotation=atan2(direction.x,-direction.z)+valley.yaw
	info.text='%s  ·  %d m'%[place,roundi(direction.length())]
	stamina.max_value=valley.endurance
	stamina.value=valley.sprint
	stamina.visible=valley.sprint<valley.endurance-.1
	age_toast(dt)
	if not near.is_empty():
		hint.text='E   •   %s          %s          J   •   Jurnal          M   •   Hartă'%[near,'F   •   Fierărie' if valley.nearby=='forge' else 'I   •   Echipament']
	elif not valley.route.is_empty():
		hint.text='Pe drum   •   WASD pentru a prelua mersul          Shift   •   Aleargă          J   •   Jurnal'
	else:
		hint.text='WASD · Mers     Shift · Aleargă     Alt · Cursor     R · Recentrează     Spațiu · Urmează drumul     I · Echipament'
