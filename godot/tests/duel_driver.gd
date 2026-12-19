extends RefCounted
## Known-answer driver for class and weapon regressions.
const Duel = preload('res://duel.gd')
const Fighter = preload('res://fighter.gd')
const DT := 1.0/120.0

static func play(duel: Duel, reach: float, read_tells := true) -> int:
	var parries:=0
	var counter_bout:=Duel.RIPOSTE_TELLS.has(duel.boss)
	for _tick in 10800:
		if duel.finished: break
		var ai:=duel._opponent(DT)
		var gap:=duel.foe.position.x-duel.hero.position.x
		var move:=1.0 if gap>reach else 0.0
		var command:=0
		var guard:=false
		if read_tells and counter_bout and (duel._riposte_due() or duel.riposte):
			var danger:=ai.y==Duel.RIPOSTE or duel.riposte
			# Parry in the graveyard, make the longer overhead cuts land short elsewhere.
			guard=danger and duel.boss==1 and duel.hero.stamina>=38
			if danger:
				move=0.0 if guard else -1.0
				if not guard and ai.y==Duel.RIPOSTE and duel.hero.can_act(DT) and duel.hero.stamina>=Fighter.STEP_COST: command=Fighter.STEP
		elif duel.hero.can_act(DT):
			if read_tells and duel.discipline==2 and duel.hero.hp<=duel.hero.max_hp-30 and duel.hero.mana>=Duel.GIFT_COST and duel.gift_cooldown<=0.0:
				duel.invoke_gift()
			if read_tells and duel.discipline==1 and gap>2.25 and gap<4.25 and duel.hero.bow_cooldown<=0.0 and duel.hero.stamina>=Fighter.BOW_COST:
				command=Fighter.SHOT
			elif duel.hero.mana>=duel.hero.ward_cost and duel.hero.ward_left<=0.0:
				command=Fighter.WARD
			elif gap<=reach+.23:
				var cut:=Fighter.LOW if read_tells and duel.foe.state=='guard' else Fighter.QUICK
				if duel.hero.stamina>=duel.hero.cut_cost(cut): command=cut
		var prior:=duel.foe.state
		duel.simulate(DT,move,command,guard,ai.x,ai.y,ai.z==1)
		if prior!='parried' and guard and duel.foe.state=='parried': parries+=1
	return parries
