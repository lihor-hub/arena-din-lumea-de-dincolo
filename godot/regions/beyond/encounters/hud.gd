extends 'res://regions/court/encounters/hud.gd'

## Reserve the top band for status and the bottom band for instructions.
## The Beyond camera fits combatants and overhead warnings between the bands.
func _column(parent: Node, at: Vector2, dimensions: Vector2) -> VBoxContainer:
	if at.y>500.:
		return super._column(parent,Vector2(31,608),Vector2(1218,94))
	return super._column(parent,Vector2(at.x,12),Vector2(dimensions.x,112))

func refresh() -> void:
	var rig = bout.hero.rig
	var values := [rig.hp,rig.stamina,rig.mana]
	var limits := [rig.max_hp,rig.max_stamina,rig.max_mana]
	var names := ['Viață','Suflu','Mană']
	for i in 3:
		stats[i].text = '%s  %d / %d' % [names[i],roundi(values[i]),roundi(limits[i])]
		bars[i].max_value = limits[i]
		bars[i].value = values[i]
	var lines: Array[String] = []
	for foe in bout.foes:
		var icon := '◆' if foe == bout.focus else '◇'
		var alive: bool = foe.rig.hp > 0 and not bout.state == 'won'
		var vitals := '%d / %d' % [foe.rig.hp,foe.rig.max_hp] if alive else 'arma jos'
		lines.append('%s  %s  ·  %s' % [icon,foe.profile.name,vitals])
	match bout.key:
		'ledger': lines.append('File %d / 2' % (int(bout.secured[0])+int(bout.secured[1])))
		'sluice': lines.append('Cuie desprinse %d / 2' % (int(bout.secured[0])+int(bout.secured[1])))
		'zmeu': lines.append('Greutatea stă în %s' % ['pană','cumpănă','funie'][bout.phase-1])
	foe_status.text = '\n'.join(lines)
	feedback.text = bout.notice if bout.notice_time > 0. else ''
	objective.text = bout.objective_text()
	if last_state == bout.state: return
	last_state = bout.state
	overlay.visible = last_state in ['ready','pause','won','lost']
	leave.visible = true
	leave.text = 'Înapoi în Tărâm'
	match last_state:
		'ready': _panel(bout.spec.title,bout.spec.intro,'Intră   ·   Enter',bout.begin)
		'pause': _panel('Pauză','Te poți întoarce la luptă sau în satul uitat. La întoarcere reiei încercarea de la început.','Continuă   ·   Enter',_resume)
		'lost': _panel('Ai căzut','Încearcă din nou cu viața, suflul și mana refăcute. Poți reveni în satul uitat să schimbi arma.','Încearcă din nou   ·   R',bout.restart)
		'won':
			leave.hide()
			_panel('S-a lăsat liniștea',bout.spec.alternative if bout.result == 'counterplay' else bout.spec.arms,'Înapoi în Tărâm   ·   Enter',bout.exit)
