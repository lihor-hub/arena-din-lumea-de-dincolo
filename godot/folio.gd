extends CanvasLayer

const Title = preload('res://fonts/LiberationSerif-Bold.ttf')
const Symbols = preload('res://fonts/ArenaSymbols.ttf')
const INK := Color('161426ed')
const GOLD := Color('f0bd71')
const BONE := Color('fff1d2')
const FADED := Color('d5c6b5')
const AQUA := Color('8fd4cc')
signal board_intro(page: Dictionary)
signal board_opened

var page := Control.new()
var actions: Array[Button] = []
var compass: Polygon2D
var info: Label
var message: Label
var hint: Label
var stamina: ProgressBar
var toast_left := 0.0
var gauges:Array[ColorRect]=[]
var readings:Array[Label]=[]
var quarry:Label
var tell:Label

func _ready() -> void:
	# Web exports have no system font fallback for board and HUD symbols.
	for font: Font in [Title,ThemeDB.get_default_theme().get_font('font','Label'),ThemeDB.fallback_font]:
		if Symbols not in font.fallbacks: font.fallbacks=font.fallbacks+[Symbols]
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

func hunt_hud(weapon:String) -> void:
	box(22,20,356,147)
	text(weapon,38,27,320,36,23,GOLD,true,true)
	box(902,20,356,116)
	quarry=text('',914,25,332,36,22,GOLD,true,true)
	tell=text('',915,92,330,37,17,AQUA,false,true)
	gauges.clear()
	readings.clear()
	for i in 4:
		var x:=925 if i==3 else 45
		var y:=68 if i==3 else 68+i*30
		var track_bar:=ColorRect.new()
		track_bar.color=Color('100f19')
		put(track_bar,x,y,310,21)
		var fill:=ColorRect.new()
		fill.color=[Color('a83342'),Color('9a7137'),Color('315785'),Color('9e3044')][i]
		put(fill,x,y,310,21)
		gauges.append(fill)
		readings.append(text('',x,y-4,310,29,16,BONE,false,true))
	box(22,637,1236,61,Color('121022df'))
	text('R · Țintește    J / clic · Taie    K · Greu    U / O · Sus / jos    L / clic dreapta · Gardă    Shift · Eschivă    I · Scut    X · Teacă',33,641,1214,51,17,BONE,false,true)
	hint=text('',225,515,830,44,22,GOLD,true,true)
	make_toast()

func track_hunt(world,dt:float) -> void:
	var hunt=world.hunt
	var f=hunt.held
	var target=hunt.target()
	var values:=[f.hp,f.stamina,f.mana,0]
	var caps:=[f.max_hp,f.max_stamina,f.max_mana,1]
	if target:
		values[3]=target.hp
		caps[3]=target.max_hp
		var delta:Vector3=target.global_position-world.hero.global_position
		var side:=delta.rotated(Vector3.UP,-world.yaw)
		var dir:='în spate' if side.z>absf(side.x) else ('stânga' if side.x<0 else 'dreapta') if absf(side.x)>absf(side.z) else 'în față'
		quarry.text='%s   ·   %.1f m'%[target.title,delta.length()]
		tell.text=target.hint if not target.hint.is_empty() else dir
	else:
		quarry.text='Nicio fiară în apropiere'
		tell.text='Caută lângă ruine, stejar sau altar.'
	for i in 4:
		gauges[i].size.x=310.0*clampf(float(values[i])/caps[i],0,1)
		readings[i].text='' if i==3 and not target else '%s    %d / %d'%[['Viață','Suflu','Mană','Viață'][i],values[i],caps[i]]
	hint.text=hunt.notice
	age_toast(dt)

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
	compass.visible=not place.is_empty()
	info.text='%s  ·  %d m'%[place,roundi(direction.length())] if compass.visible else ''
	stamina.max_value=valley.endurance
	stamina.value=valley.sprint
	stamina.visible=valley.sprint<valley.endurance-.1
	age_toast(dt)
	if not near.is_empty():
		hint.text='E   •   %s          %s          J   •   Jurnal          M   •   Hartă'%[near,'F   •   Fierărie' if valley.nearby=='forge' else 'I   •   Echipament']
	elif valley.region and valley.route.is_empty():
		hint.text='WASD · Mers    Alt · Cursor    Spațiu · Urmează drumul    I · Echipament'
	elif not valley.route.is_empty():
		hint.text='Pe drum   •   WASD pentru a prelua mersul          Shift   •   Aleargă          J   •   Jurnal'
	else:
		hint.text='WASD · Mers    Shift · Aleargă    X · Armă    G · Observă    Alt · Cursor    Spațiu · Urmează drumul    I · Echipament'
