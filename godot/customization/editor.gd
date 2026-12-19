extends Control

const Studio = preload('res://customization/studio.gd')
const Backdrop = preload('res://customization/backdrop.gdshader')
const Appearance = preload('res://hero_face/appearance.gd')
const Outfit = preload('res://outfit.gd')
const Title = preload('res://fonts/LiberationSerif-Bold.ttf')
const BONE := Color('f6e8cd')
const LIGHT := Color('aaa8a1')
const GOLD := Color('edbb79')
const RIM := Color('786147')
const FIELD := Color('242b2a')

var draft: Dictionary
var creating: bool
var studio := Studio.new()
var name_field: LineEdit
var message: Label
var selectors: Dictionary = {}
var swatches: Dictionary = {}
var dye_name: Label
var class_hint: Label
var class_descriptions: Array
var face_view := false
var cancel: Callable

func build(data: Dictionary, new_hero: bool, descriptions: Array, apply: Callable, back: Callable) -> void:
	draft=data
	creating=new_hero
	class_descriptions=descriptions
	cancel=back
	size=Vector2(1280,720)
	var background := ColorRect.new()
	background.color=Color('131917')
	background.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_place(background,Rect2(Vector2.ZERO,size))
	_panel(Rect2(34,28,490,664),Color('1d2220'),RIM)
	_panel(Rect2(548,28,698,606),Color('0e1716'),RIM)
	var backdrop := ColorRect.new()
	var material := ShaderMaterial.new()
	material.shader=Backdrop
	backdrop.material=material
	backdrop.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_place(backdrop,Rect2(551,31,692,600))
	_place(studio,Rect2(551,31,692,600))
	studio.build(data)

	_text('Alege-ți eroul' if creating else 'Garderobă',Rect2(58,45,437,55),43,BONE,true)
	if creating:
		_field_label('Numele eroului',58,112)
		name_field=LineEdit.new()
		name_field.text=data.name
		name_field.max_length=20
		name_field.placeholder_text='Toma'
		var field_style := _frame(FIELD,RIM)
		field_style.content_margin_left=10
		name_field.add_theme_stylebox_override('normal',field_style)
		name_field.add_theme_stylebox_override('focus',_frame(Color.TRANSPARENT,GOLD,2))
		name_field.add_theme_color_override('font_color',BONE)
		name_field.text_changed.connect(func(value): draft.name=value)
		name_field.text_submitted.connect(func(_value): apply.call())
		_place(name_field,Rect2(58,137,206,40))
		_select('style','Meșteșug',_indexed(Outfit.STYLES),294,112)
		class_hint=_text('',Rect2(58,180,437,35),14,LIGHT)
		_refresh_class_hint()
	else:
		var hero_name := _text(data.name,Rect2(58,117,434,40),25,GOLD,true)
		hero_name.autowrap_mode=TextServer.AUTOWRAP_OFF
		hero_name.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		_text(Outfit.STYLES[data.style],Rect2(58,156,434,34),18,LIGHT)
	_rule(220)
	_select('face_shape','Forma chipului',Appearance.FACES,58,231)
	_select('skin','Ten',_indexed(Outfit.SKIN),294,231)
	_select('hair_shape','Tunsoare',Appearance.HAIR,58,299)
	_select('hair','Culoarea părului',_indexed(Outfit.HAIR),294,299)
	_select('beard_shape','Barbă',Appearance.BEARDS,58,367)
	_select('cap_visible','Căciulă',{true:'Cu căciulă',false:'Fără căciulă'},294,367)
	_rule(440)
	_select('mantle_visible','Mantie',{true:'Cu mantie',false:'Fără mantie'},58,451)
	dye_name=_text('',Rect2(294,451,218,25),14,GOLD)
	var colors := Outfit.coat_choices(data.dyes)
	for i in colors.size():
		var dye := colors[i]
		var swatch := _button('',Rect2(294+i*29,480,26,34),change.bind('coat',dye))
		swatch.tooltip_text=Outfit.COLORS[dye]
		swatch.accessibility_name=Outfit.COLORS[dye]
		swatches[dye]=swatch
	_refresh_dyes()
	message=_text('',Rect2(58,532,435,71),17,GOLD)
	_button('Înapoi' if creating else 'Renunță',Rect2(58,618,138,48),back)
	_button('Mergi la hora de Sânziene' if creating else 'Salvează aspectul',Rect2(210,618,290,48),apply,true)

	_button('‹  Rotește',Rect2(548,650,150,42),studio.turn.bind(-.42)).accessibility_name='Rotește la stânga'
	_button('Rotește  ›',Rect2(704,650,151,42),studio.turn.bind(.42)).accessibility_name='Rotește la dreapta'
	_button('−',Rect2(861,650,42,42),studio.dolly.bind(-.16)).accessibility_name='Depărtează'
	_button('+',Rect2(909,650,42,42),studio.dolly.bind(.16)).accessibility_name='Apropie'
	_button('Chip',Rect2(970,650,129,42),_frame_view.bind(true))
	_button('Ținută',Rect2(1105,650,141,42),_frame_view.bind(false))
	_text('Trage pentru rotire  ·  Rotiță pentru zoom',Rect2(572,43,648,32),15,BONE).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER

func change(key: String, value: Variant) -> void:
	draft[key]=value
	if selectors.has(key):
		var entry: Dictionary=selectors[key]
		entry.value.text=entry.labels[value]
	if key=='coat': _refresh_dyes()
	if key=='style': _refresh_class_hint()
	var face := key not in ['coat','style','mantle_visible']
	if face!=face_view: _frame_view(face)
	studio.redress(draft)

func _frame_view(face: bool) -> void:
	face_view=face
	studio.frame(face)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode==KEY_ESCAPE and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		cancel.call()

func _select(key: String, title: String, labels: Dictionary, x: int, y: int) -> void:
	_field_label(title,x,y)
	var top := y+25
	_panel(Rect2(x,top,206,40),FIELD,RIM)
	var value := _text(labels.get(draft.get(key),labels.values()[0]),Rect2(x+34,top,138,40),16,BONE)
	value.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var previous := _button('‹',Rect2(x,top,33,40),_step.bind(key,-1))
	var next := _button('›',Rect2(x+173,top,33,40),_step.bind(key,1))
	previous.accessibility_name=title+' — opțiunea precedentă'
	next.accessibility_name=title+' — opțiunea următoare'
	selectors[key]={'value':value,'labels':labels,'next':next}

func _step(key: String, direction: int) -> void:
	var labels: Dictionary=selectors[key].labels
	var values := labels.keys()
	var current := maxi(0,values.find(draft.get(key)))
	change(key,values[posmod(current+direction,values.size())])

func _indexed(labels: Array) -> Dictionary:
	var choices := {}
	for i in labels.size(): choices[i]=labels[i]
	return choices

func _refresh_class_hint() -> void:
	class_hint.text=class_descriptions[draft.style]

func _refresh_dyes() -> void:
	dye_name.text='Vopsea  ·  '+Outfit.COLORS[draft.coat]
	for dye in swatches:
		var swatch: Button=swatches[dye]
		var tint := Color(Outfit.COATS[dye])
		var selected: bool=draft.coat==dye
		swatch.add_theme_stylebox_override('normal',_frame(tint,GOLD if selected else RIM,3 if selected else 1))
		swatch.add_theme_stylebox_override('hover',_frame(tint.lightened(.18),GOLD,2))
		swatch.add_theme_stylebox_override('pressed',_frame(tint.darkened(.18),GOLD,3))

func _field_label(value: String, x: int, y: int) -> void:
	_text(value,Rect2(x,y,206,25),14,GOLD)

func _rule(y: int) -> void:
	_panel(Rect2(58,y,442,1),RIM,Color.TRANSPARENT)

func _place(node: Control, rect: Rect2) -> void:
	node.position=rect.position
	node.size=rect.size
	add_child(node)

func _panel(rect: Rect2, color: Color, rim: Color) -> void:
	var panel := Panel.new()
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override('panel',_frame(color,rim))
	_place(panel,rect)

func _frame(color: Color, edge: Color, width := 1) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color=color
	box.border_color=edge
	box.set_border_width_all(width)
	box.set_corner_radius_all(3)
	return box

func _text(value: String, rect: Rect2, pixels: int, color: Color, serif := false) -> Label:
	var label := Label.new()
	label.text=value
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	if serif: label.add_theme_font_override('font',Title)
	label.add_theme_font_size_override('font_size',pixels)
	label.add_theme_color_override('font_color',color)
	_place(label,rect)
	return label

func _style_button(button: Button, primary := false) -> void:
	button.add_theme_font_size_override('font_size',17)
	button.add_theme_color_override('font_color',BONE)
	button.add_theme_stylebox_override('normal',_frame(Color('65382c') if primary else FIELD,RIM))
	button.add_theme_stylebox_override('hover',_frame(Color('754434') if primary else Color('3b4137'),GOLD))
	button.add_theme_stylebox_override('pressed',_frame(Color('523127'),GOLD))
	button.add_theme_stylebox_override('focus',_frame(Color.TRANSPARENT,GOLD,2))

func _button(title: String, rect: Rect2, action: Callable, primary := false) -> Button:
	var button := Button.new()
	button.text=title
	button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	button.pressed.connect(action)
	_style_button(button,primary)
	_place(button,rect)
	return button
