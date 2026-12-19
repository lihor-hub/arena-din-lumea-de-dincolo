extends 'res://regions/court/encounters/hud.gd'

func refresh() -> void:
	var rig = bout.hero.rig
	var values := [rig.hp, rig.stamina, rig.mana]
	var limits := [rig.max_hp, rig.max_stamina, rig.max_mana]
	var names := ['Viață', 'Suflu', 'Mană']
	for i in 3:
		stats[i].text = '%s  %d / %d' % [names[i],roundi(values[i]),roundi(limits[i])]
		bars[i].max_value = limits[i]
		bars[i].value = values[i]
	var lines: Array[String] = []
	for foe in bout.foes:
		var namesign := '◆' if foe == bout.focus else '◇'
		var name_text: String = foe.profile.name
		var vitals := '%d / %d' % [foe.rig.hp,foe.rig.max_hp] if foe.rig.hp else 'arma jos'
		lines.append('%s  %s   ·   %s' % [namesign,name_text,vitals])
	if bout.key == 'guardian':
		lines.append('Presiune %d / 3   ·   Clapete %d / 3' % [bout.phase,bout.secured.count(true)])
	foe_status.text = '\n'.join(lines)
	feedback.text = bout.notice if bout.notice_time > 0 else ''
	objective.text = bout.objective_text()
	if last_state == bout.state: return
	last_state = bout.state
	overlay.visible = last_state in ['ready','pause','won','lost']
	leave.visible = true
	leave.text = 'Înapoi în Câmpie'
	match last_state:
		'ready':
			_panel(bout.spec.title,bout.spec.intro,'Intră   ·   Enter',bout.begin)
		'pause':
			_panel('Pauză','Poți continua sau te poți întoarce în Câmpie. O luptă părăsită se reia de la început.','Continuă   ·   Enter',_resume)
		'lost':
			_panel('Ai căzut','Poți reveni cu viața, suflul și mana refăcute. Echipamentul poate fi schimbat din nou în Câmpie.','Încearcă din nou   ·   R',bout.restart)
		'won':
			leave.hide()
			_panel(bout.spec.title,bout.spec.alternative if bout.result == 'counterplay' else bout.spec.arms,'Înapoi în Câmpie   ·   Enter',bout.exit)
