extends RefCounted
## Derived court facts. Characters decide from what they lived through, not from a menu.

static func answer(data: Dictionary, id: String) -> int:
	return int(data.bells.events.get(id,-1))

static func done(data: Dictionary, id: String) -> bool:
	return data.bells.events.has(id)

static func choice(data: Dictionary, key: String) -> int:
	return int(data.choices.get(key,0))

static func decision(data: Dictionary, key: String) -> int:
	return int(data.decisions.get(key,0))

## Dinu lit the peace fires with the hero on the first-year ridge (side arc 15, either answer).
static func knew_fires(data: Dictionary) -> bool:
	return data.get('decisions',{}).has('15')

## Ilinca chooses her place at the trial on her own.
## 'father': she climbed alone and brought him down herself.
## 'apart': the hero kept Costea's bargain from her, so she stands with the families only.
## 'breaks': she swears to break the pen if it ever passes to her.
static func ilinca(data: Dictionary) -> String:
	if answer(data,'court.belfry')==2: return 'father'
	if answer(data,'court.ilinca')==1: return 'apart'
	return 'breaks'

## Mircea speaks the scraped names aloud when he was trusted or spared, never when beaten and disarmed.
static func confesses(data: Dictionary) -> bool:
	return answer(data,'court.pen')==1 or answer(data,'court.belfry') in [1,2]

## A weak case sends Mircea to wait for the assembly in Costea's old cell, whatever the pen verdict.
static func jailed(data: Dictionary) -> bool:
	return answer(data,'court.rebuttal')==2 and (answer(data,'court.testimony')==1 or not confesses(data))

## Stroe after the verdict: he draws open lots, keeps the gate, or carries his case to the assembly.
static func stroe(data: Dictionary) -> String:
	if not done(data,'court.verdict'): return ''
	if answer(data,'court.verdict')==1: return 'lots'
	return 'gate' if answer(data,'court.testimony')==0 else 'assembly'

static func echoes(data: Dictionary) -> Dictionary:
	if not done(data,'court.verdict'): return {}
	return {
		'pen': ['mircea','stroe','none'][answer(data,'court.verdict')],
		'ilinca': ilinca(data),
		'mircea_confessed': confesses(data),
		'mircea_jailed': jailed(data),
		'rebuttal_held': answer(data,'court.rebuttal')!=2,
		'stroe': stroe(data),
		'sanziana_spoken_at_trial': answer(data,'court.vochita')==1,
		'smaranda_before_trial': answer(data,'court.bargain')==0,
		'iovan_named': answer(data,'court.belfry')==1,
		'stroe_caught_hero': answer(data,'court.passage')==1,
		'copies_public': answer(data,'court.watch')==0 if done(data,'court.watch') else null,
	}
