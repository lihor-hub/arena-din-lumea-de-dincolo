extends CanvasLayer

const GOLD := Color('f0c992')
const INK := Color('fff1d9')
const FULL := [Color('dc6b72'),Color('d7b462'),Color('72bfd5')]
var bout: Node3D
var overlay: PanelContainer
var title: Label
var copy: Label
var button_row: HBoxContainer
var main: Button
var leave: Button
var stats: Array[Label] = []
var bars: Array[ProgressBar] = []
var foe_status: Label
var objective: Label
var feedback: Label
var last_state := ''
var main_action: Callable

func build(owner_bout: Node3D) -> void:
	bout = owner_bout
	layer = 8
	var frame := Control.new()
	add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var left := _column(frame, Vector2(26,22), Vector2(275, 136))
	_label(left, bout.spec.title, 20, GOLD)
	for i in 3:
		stats.append(_label(left,'',15,INK))
		var bar := ProgressBar.new()
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(225, 7)
		bar.add_theme_stylebox_override('fill', _box(FULL[i],Color.TRANSPARENT,2))
		bar.add_theme_stylebox_override('background', _box(Color('312731'),Color.TRANSPARENT,2))
		left.add_child(bar)
		bars.append(bar)
	var right := _column(frame, Vector2(908,23), Vector2(325,150))
	foe_status = _label(right,'',18,INK)
	var foot := _column(frame, Vector2(31,568), Vector2(1218,112))
	feedback = _label(foot,'',23,GOLD)
	objective = _label(foot,'',18,INK)
	var high := 'U arc · Y sus' if bout.style == 1 else 'U sus'
	_label(foot,'WASD mers · Shift eschivă · J scurt / K greu · '+high+' / O jos · L gardă · I pavăză · Q dar · Tab țintă · E acțiune · Esc pauză',16,INK)
	overlay = PanelContainer.new()
	frame.add_child(overlay)
	overlay.position = Vector2(350, 205)
	overlay.custom_minimum_size = Vector2(580, 248)
	var panel := _box(Color('201921'),Color('9a774e'),9)
	panel.content_margin_left = 24
	panel.content_margin_right = 24
	panel.content_margin_top = 18
	panel.content_margin_bottom = 18
	overlay.add_theme_stylebox_override('panel',panel)
	var body := VBoxContainer.new()
	body.add_theme_constant_override('separation',10)
	overlay.add_child(body)
	title = _label(body,'',29,GOLD)
	copy = _label(body,'',20,INK)
	copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	copy.custom_minimum_size = Vector2(530,104)
	button_row = HBoxContainer.new()
	button_row.add_theme_constant_override('separation',12)
	body.add_child(button_row)
	main = _option()
	main.pressed.connect(func() -> void: main_action.call())
	leave = _option()
	leave.pressed.connect(bout.exit)

func _option() -> Button:
	var button := Button.new()
	button_row.add_child(button)
	button.custom_minimum_size = Vector2(240,42)
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override('font_size',18)
	button.add_theme_color_override('font_color',INK)
	for setting in ['normal','hover','pressed']:
		button.add_theme_stylebox_override(setting,_box(Color('513848') if setting == 'normal' else Color('6b4c57'),Color('ad8258'),4))
	return button

func _column(parent: Node, at: Vector2, dimensions: Vector2) -> VBoxContainer:
	var panel := PanelContainer.new()
	parent.add_child(panel)
	panel.position = at
	panel.custom_minimum_size = dimensions
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var background := _box(Color('251d26ed'),Color('776056'),5)
	background.content_margin_left = 12
	background.content_margin_right = 12
	background.content_margin_top = 7
	background.content_margin_bottom = 7
	panel.add_theme_stylebox_override('panel',background)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(column)
	return column

func _label(parent: Node, words: String, height: int, color: Color) -> Label:
	var label := Label.new()
	label.text = words
	label.add_theme_font_size_override('font_size',height)
	label.add_theme_color_override('font_color',color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func _box(fill: Color, edge: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	return style

func refresh() -> void:
	var rig = bout.hero.rig
	var values := [rig.hp, rig.stamina, rig.mana]
	var limits := [rig.max_hp, rig.max_stamina, rig.max_mana]
	var names := ['Viață','Suflu','Mană']
	for i in 3:
		stats[i].text = '%s  %d / %d' % [names[i],roundi(values[i]),roundi(limits[i])]
		bars[i].max_value = limits[i]
		bars[i].value = values[i]
	var lines: Array[String] = []
	for foe in bout.foes:
		var name_text: String = bout.ROLES[foe.role].name
		var vitals := '%d / %d' % [foe.rig.hp,foe.rig.max_hp] if foe.rig.hp else 'arma jos'
		lines.append(('%s  ' % ('◆' if foe == bout.focus else '◇'))+name_text+'\n      '+vitals)
	if bout.key == 'bell': lines.append('Rândul %d   ·   Zăvoare %d/2' % [bout.phase,bout.secured.count(true)])
	foe_status.text = '\n'.join(lines)
	feedback.text = bout.notice if bout.notice_time > 0 else ''
	objective.text = bout.spec.objective
	if bout.key != 'bell':
		objective.text += '   ·   Adunate %d/2' % bout.secured.count(true)
	if bout.handoff and bout.handoff.visible:
		objective.text = 'E la lăcaș · coboară funia.' if bout.key == 'bell' else 'E la ușă · încredințează foile Ilincăi.'
	var approach: String = bout.approach_hint()
	if not approach.is_empty(): objective.text = approach
	if last_state == bout.state: return
	last_state = bout.state
	overlay.visible = last_state in ['ready','pause','won','lost']
	leave.visible = true
	leave.text = 'Înapoi la târg'
	match last_state:
		'ready':
			_panel(bout.spec.title,bout.spec.intro,'Intră   ·   Enter',bout.begin)
		'pause':
			_panel('Pauză','Te poți întoarce la luptă sau te poți retrage în târg. Dacă te retragi, poți reveni oricând.','Continuă   ·   Enter',_resume)
		'lost':
			if bout.key=='bell':
				leave.text='Las-o pe Ilinca să urce'
				_panel('Ai căzut pe trepte','Ilinca te trage deoparte. Poți încerca din nou sau o poți lăsa să urce singură.','Încearcă din nou   ·   R',bout.restart)
			else:
				_panel('Te-au scos din curte','Încearcă din nou cu viața, suflul și mana refăcute. Poți reveni în târg ca să schimbi arma.','Încearcă din nou   ·   R',bout.restart)
		'won':
			leave.hide()
			var words: String = bout.spec.alternative if bout.result == 'counterplay' else 'Ultimul adversar a lăsat arma. Drumul e liber.'
			_panel('Drumul s-a deschis',words,'Înapoi la târg   ·   Enter',bout.exit)

func _panel(heading: String, words: String, action: String, callback: Callable) -> void:
	title.text = heading
	copy.text = words
	main.text = action
	main_action = callback

func _resume() -> void:
	bout.state = 'play'
	refresh()
