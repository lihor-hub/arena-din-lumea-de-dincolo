extends RefCounted

# The forge uses a separate ledger: old coin purchases remain valid.
const NAMES := ['Sabia din vale','Sabie de brâu','Bardă de hotar','Buzdugan cu aripi','Paloș de strajă']
const COST := [0,2,3,4,5]
const NOTES := [
	'Arma cu care ai pornit la drum. Tăieturi cumpănite, fără costuri în plus.',
	'Ataci cu 17% mai repede și cruți 3 suflu la tăietura scurtă, dar pierzi 2 din puterea ei.',
	'Loviturile fac cu 4 sau 9 mai mult rău, dar cer încă 3 sau 5 suflu. Ai nevoie de 12% mai mult timp să ridici securea.',
	'Lovitura grea capătă 13 putere. Garda costă cu 20% mai puțin, dar după atac îți revii cu 18% mai încet.',
	'Câștigi 5 putere la tăietura scurtă și 7 la cea grea. Arma lungă cere încă 5 suflu și 14% mai mult timp de pregătire.'
]
const BRANCHES := ['Fier','Pas','Descântec']
const TRAINING := [
	['Tăiș   ·   +2 putere','Lovitură grea   ·   încă +5','Răspuns   ·   revenire cu 12% mai iute'],
	['Respirație   ·   +4 suflu pe secundă','Strajă   ·   gardă cu 15% mai ieftină','Economie   ·   −3 suflu la fiecare tăietură'],
	['Izvor   ·   +2 mană pe secundă','Pavăză   ·   scut cu 6 mană mai ieftin','Har   ·   încă +3 mană pe secundă']
]

static func iron(d:Dictionary) -> int:
	var stock:int=2+int(d.q/2.0)+int(d.mountain/3.0)+int(d.forest/3.0)+2*d.hunts.size()
	for i in range(1,COST.size()):
		if d.forged & (1<<i): stock-=COST[i]
	return stock

static func points(d:Dictionary,xp:int) -> int:
	return mini(7,int(xp/45.0))-d.skills[0]-d.skills[1]-d.skills[2]

static func choose(d:Dictionary,i:int,at_forge:bool) -> bool:
	if i<0 or i>=COST.size(): return false
	if not (d.forged & (1<<i)):
		if not at_forge or iron(d)<COST[i]: return false
		d.forged |= 1<<i
	d.arm=i
	return true

static func valid(d:Dictionary,xp:int) -> bool:
	for key in ['arm','forged']:
		if typeof(d.get(key)) not in [TYPE_INT,TYPE_FLOAT] or d[key]!=int(d[key]): return false
		d[key]=int(d[key])
	if d.arm<0 or d.arm>=COST.size() or d.forged<1 or d.forged>=1<<COST.size(): return false
	if not (d.forged & 1) or not (d.forged & (1<<d.arm)) or iron(d)<0: return false
	if not d.get('skills') is Array or d.skills.size()!=3: return false
	for i in 3:
		var rank=d.skills[i]
		if typeof(rank) not in [TYPE_INT,TYPE_FLOAT] or rank!=int(rank) or rank<0 or rank>3: return false
		d.skills[i]=int(rank)
	return points(d,xp)>=0

static func apply(f,d:Dictionary) -> void:
	match int(d.get('arm',0)):
		1:
			f.wind_scale*=.83
			f.strike_cost.x-=3
			f.damage.x-=2
		2:
			f.damage+=Vector2i(4,9)
			f.strike_cost+=Vector2(3,5)
			f.wind_scale*=1.12
		3:
			f.damage.y+=13
			f.guard_cost_scale*=.8
			f.recovery_scale*=1.18
		4:
			f.damage+=Vector2i(5,7)
			f.strike_cost+=Vector2(5,5)
			f.wind_scale*=1.14
	var ranks:Array=d.get('skills',[0,0,0])
	if ranks[0]>=1: f.damage+=Vector2i(2,2)
	if ranks[0]>=2: f.damage.y+=5
	if ranks[0]>=3: f.recovery_scale*=.88
	if ranks[1]>=1: f.stamina_rate+=4
	if ranks[1]>=2: f.guard_cost_scale*=.85
	if ranks[1]>=3: f.strike_cost-=Vector2(3,3)
	if ranks[2]>=1: f.mana_rate+=2
	if ranks[2]>=2: f.ward_cost-=6
	if ranks[2]>=3: f.mana_rate+=3
