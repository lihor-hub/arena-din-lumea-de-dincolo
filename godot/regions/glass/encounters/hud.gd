extends 'res://regions/court/encounters/hud.gd'

func refresh() -> void:
	var rig = bout.hero.rig
	var values := [rig.hp, rig.stamina, rig.mana]
	var limits := [rig.max_hp, rig.max_stamina, rig.max_mana]
	var names := ['Viață', 'Suflu', 'Mană']
	for i in 3:
		stats[i].text = '%s  %d / %d' % [names[i], roundi(values[i]), roundi(limits[i])]
		bars[i].max_value = limits[i]
		bars[i].value = values[i]
	var lines: Array[String] = []
	for foe in bout.foes:
		var sign_text := '◆' if foe == bout.focus else '◇'
		var vitals := '%d / %d' % [foe.rig.hp, foe.rig.max_hp] if foe.rig.hp else 'arma jos'
		lines.append('%s  %s  ·  %s' % [sign_text, foe.profile.name, vitals])
	if bout.rays: lines.append('Bătaia %d din 3' % bout.phase)
	foe_status.text = '\n'.join(lines)
	feedback.text = bout.notice if bout.notice_time > 0 else ''
	objective.text = bout.objective_text()
	if last_state == bout.state: return
	last_state = bout.state
	overlay.visible = last_state in ['ready','pause','won','lost']
	leave.visible = true
	leave.text = 'Înapoi pe potecă'
	match last_state:
		'ready':
			_panel(bout.spec.title,bout.introduction(),'Intră   ·   Enter',bout.begin)
		'pause':
			_panel('Pauză','Poți continua sau te poți întoarce pe potecă. Dacă pleci, lupta se reia de la început.','Continuă   ·   Enter',_resume)
		'lost':
			_panel('Ai căzut','Te poți ridica din nou cu viața, suflul și mana refăcute. Pe potecă poți schimba echipamentul.','Încearcă din nou   ·   R',bout.restart)
		'won':
			leave.hide()
			_panel(bout.spec.title,bout.farewell(),'Înapoi pe potecă   ·   Enter',bout.exit)
