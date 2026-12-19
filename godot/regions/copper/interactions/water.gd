extends RefCounted
## One move is one marked rise on the gauge, never elapsed real time.

const CONVOY := 'copper.convoy'
const SLUICE := 'copper.sluice'
const CURRENTS := {CONVOY:[4,5,5,4], SLUICE:[4,5,5,4,4]}
const DITCH := [1,1,0,0,1]
const RACE := [3,3,2,3,3]
const CHANNELS := ['Vad', 'Stufăriș', 'Șanțul caselor']
const MAX_HEAD := 3

var id: String
var safe_reed_storage: bool
var plan := -1
var gate := Vector3i.ZERO
var states: Array[Vector4i] = [Vector4i.ZERO]
var warning := ''
# State: upstream water, water in reeds, crew/race progress, cargo strokes.

func _init(activity: String, baskets_moved := false) -> void:
	id=activity
	safe_reed_storage=baskets_moved

func reset() -> void:
	states.assign([Vector4i.ZERO])
	gate=Vector3i.ZERO
	warning=''

func choose_plan(answer: int) -> void:
	if id!=SLUICE or answer not in [0,1] or pulse()!=0: return
	plan=answer
	reset()

func pulse() -> int:
	return states.size()-1

func last() -> Vector4i:
	return states.back()

func waves() -> Array:
	return CURRENTS[id]

func incoming() -> int:
	return int(waves()[pulse()]) if pulse()<waves().size() else 0

func limits() -> Vector3i:
	if id==CONVOY: return Vector3i(2,3,1)
	if plan<0 or pulse()>=waves().size(): return Vector3i.ZERO
	return Vector3i(RACE[pulse()]-plan,3,DITCH[pulse()])

func reeds_limit() -> int:
	if id==CONVOY: return 8
	return (4 if plan==0 else 13)+(2 if safe_reed_storage else 0)

func change(channel: int, by: int, cycle: bool=false) -> void:
	if channel not in [0,1,2] or incoming()==0: return
	var max_setting := [2,3,1] if id==CONVOY else [3,3,1]
	var cap: int=max_setting[channel]
	gate[channel]=posmod(gate[channel]+by,cap+1) if cycle else clampi(gate[channel]+by,0,cap)
	warning=''

func projected() -> Vector4i:
	var before:=last()
	var next:=Vector4i(before.x+incoming()-gate.x-gate.y-gate.z,before.y+gate.y,before.z,before.w)
	if id==SLUICE:
		next.z+=gate.x
	elif before.z<2 and gate.x==1:
		next.z+=1
	elif before.z==2 and gate.x==2:
		next.w=mini(2,before.w+1)
	return next

func obstacle() -> String:
	if incoming()==0: return ''
	if id==SLUICE and plan<0: return 'Alege mai întâi cu ce lucrează echipa.'
	var cap:=limits()
	if gate.x>cap.x:
		return 'Vadul izbește carul. Mai mult de două măsuri nu încap.' if id==CONVOY else 'Pragul morii nu lasă să treacă atâta apă în bătaia asta.'
	if gate.y>cap.y: return 'Gura din stuf a ajuns la capăt.'
	if gate.z>cap.z: return 'Apa s-ar întoarce în case prin șanț. Ține-l închis la bătaia asta.'
	var next:=projected()
	if next.x<0: return 'Ai împărțit mai multă apă decât vine la stăvilar.'
	if next.x>MAX_HEAD: return 'Apa sare peste dig. Dă-i altă ieșire înainte să ridici zăvoarele.'
	if next.y>reeds_limit(): return 'Stuful nu mai ține. Apa ar lua-o peste curți.'
	return ''

func advance() -> bool:
	warning=''
	if incoming()==0: return false
	warning=obstacle()
	if not warning.is_empty(): return false
	states.append(projected())
	if incoming()==0 and answer()<0:
		if id==CONVOY: warning='Oamenii încă sunt pe grind. Întoarce o bătaie sau reia.'
		elif last().x>2: warning='A rămas prea multă apă în amonte. Întoarce bătaia și mai deschide un zăvor.'
		elif last().z<7: warning='Ține moara cu cel puțin șapte măsuri. Întoarce o bătaie și schimbă împărțirea.'
		else: warning='Gârla nu s-a umplut. Mai trebuie apă prin stuf ca să prindă cursul vechi.'
	return true

func undo() -> void:
	if pulse()>0: states.pop_back()
	warning=''

func answer() -> int:
	var measured:=last()
	if id==CONVOY:
		if measured.w==2: return 0
		return 1 if measured.z==2 else -1
	if incoming()!=0 or measured.x>2 or measured.z<7: return -1
	return plan if plan==0 or (plan==1 and measured.y>=9) else -1

func hint() -> String:
	if id==CONVOY:
		if last().z<2: return 'Dă vadului câte o măsură în două bătăi. Restul trece în stuf, șanț sau rămâne după dig.'
		if last().w<2: return 'Oamenii sunt sus. Două măsuri în vad, de două ori, împing carul până la rampă.'
		return 'Și oamenii, și carul au ajuns sus. Poți ridica zăvorul de legare.'
	if plan<0: return 'Probele nu consumă aramă. Poți schimba întărirea înainte de prima bătaie.'
	if pulse() in [2,3]: return 'La mijlocul viiturii șanțul bate înapoi. Închide-l; lasă loc în amonte și deschide stuful.'
	if plan==0: return 'Folosește pragul morii și șanțul când acesta e liber. Păstrează loc în stuf pentru vârf.'
	return 'Umple stufărișul ca apa să prindă vechea gârlă. Lasă totuși șapte măsuri spre moară.'
