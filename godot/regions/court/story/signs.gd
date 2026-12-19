extends RefCounted
## Semnele pomelnicului: pin each sign from the register margin to the person whose habit it explains.
## Checking reports only how many pins are right. After two checks it marks the wrong ones; after
## three, Iana can say it plainly. No timer, no penalty, nothing saved until the board is solved.

## [who, what they do from habit, deeper hint]. The index of the right sign equals the row index.
const PEOPLE := [
	['Femeia cu fusul','Desface mereu același fir și zice „noi”, deși torce singură.','Cine torcea cu ea? Semnul uneltei de tors.'],
	['Femeia cu strofa lipsă','Cântă cântecul străjerilor de la poartă și tace înainte de „deschide-ne”.','Fratele ei ținea porțile. Ce poartă la brâu un portar?'],
	['Bătrânul de la ușa zidită','Bate seara în ușa zidită: de două ori rar și o dată repede, ca pe nicovală.','Ritmul e de fierărie. Unealta fierarului.'],
	['Patul gol al Ianei','Iana îl ține liber pentru cineva care cânta la roată. Banii lui Costea îi țin minte cântecul.','Roata olarului. Ce iese de pe roata olarului?'],
	['Vochița','Leagănă noaptea o ladă de lemne, cum legeni un prunc de câteva zile.','Pentru anul ei, Mircea n-a scris nimic.'],
]
const SIGNS := [
	['Fusul','Un fus mic, desenat pe margine.'],
	['Cheia','O cheie de poartă, cu barba ruptă.'],
	['Ciocanul','Un ciocan de fierar, apăsat cu peniță groasă.'],
	['Ulciorul','Un ulcior cu toartă, lângă un rând răzuit adânc.'],
	['Anul fără nume','„N-am scris. A ales clopotul.”'],
]
const HELP_AFTER := 3
const MARK_AFTER := 2

var pins: Array = [-1,-1,-1,-1,-1]
var checks := 0
var solved := false
var last_right := -1

func pin(person: int, sign: int) -> void:
	if solved or person<0 or person>=PEOPLE.size() or sign<0 or sign>=SIGNS.size(): return
	var held:=pins.find(sign)
	if held>=0: pins[held]=pins[person]
	pins[person]=sign

func complete() -> bool:
	return not -1 in pins

func right() -> int:
	var count:=0
	for i in pins.size(): count+=int(pins[i]==i)
	return count

## Returns the number of right pins and counts the attempt; solved when all are right.
func check() -> int:
	if not complete(): return -1
	checks+=1
	last_right=right()
	solved=last_right==PEOPLE.size()
	return last_right

func marks_wrong() -> bool:
	return checks>=MARK_AFTER and not solved

func wrong(person: int) -> bool:
	return pins[person]>=0 and pins[person]!=person

func can_ask_iana() -> bool:
	return checks>=HELP_AFTER and not solved

func ask_iana() -> void:
	if not can_ask_iana(): return
	for i in pins.size(): pins[i]=i
	solved=true

func reset() -> void:
	pins=[-1,-1,-1,-1,-1]
	last_right=-1
