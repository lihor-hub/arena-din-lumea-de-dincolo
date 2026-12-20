extends RefCounted
## Known-answer driver for class and weapon regressions.
const Duel = preload('res://duel.gd')
const Fighter = preload('res://fighter.gd')
const DT := 1.0/120.0

static func play(duel: Duel, reach: float) -> void:
	for _tick in 10800:
		if duel.finished: break
		var ai := duel._opponent(DT)
		var gap := duel.foe.position.x-duel.hero.position.x
		var move := 1.0 if gap>reach else 0.0
		var command := 0
		if duel.hero.can_act(DT):
			if duel.discipline==2 and duel.hero.hp<=duel.hero.max_hp-30 and duel.hero.mana>=Duel.GIFT_COST and duel.gift_cooldown<=0.0:
				duel.invoke_gift()
			if duel.discipline==1 and gap>2.25 and gap<4.10 and duel.hero.bow_cooldown<=0.0 and duel.hero.stamina>=Fighter.BOW_COST:
				command=Fighter.SHOT
			elif duel.hero.mana>=duel.hero.ward_cost and duel.hero.ward_left<=0.0:
				command=Fighter.WARD
			elif gap<=reach+.12 and duel.hero.stamina>=duel.hero.cut_cost(Fighter.QUICK):
				command=Fighter.QUICK
		duel.simulate(DT,move,command,false,ai.x,ai.y,ai.z==1)
