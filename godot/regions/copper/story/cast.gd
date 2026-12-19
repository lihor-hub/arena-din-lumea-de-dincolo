extends 'res://regions/copper/story/steps.gd'
## Two operations on the same piece of metal. Working it leaves a different
## heat and support for the next operation. Only the final E seals the story.

const F = preload('res://regions/copper/story/facts.gd')
const SUPPORTS := ['Pe nicovală','În tipar','Între fălci']

var fate := ''
var heat := 2
var support := 0
var work: Array = []

func _init(record: Dictionary={}) -> void:
	fate=F.plate_fate(record)
	brief='1 și 2 reglează jarul. 3 mută sprijinul. E lucrează arama, R reia, H dă un indiciu.'
	match fate:
		'bell':
			title='Placa pentru clopot'
			var bearer := 'Achim' if F.named_self(record) else 'Sandu'
			work=[
				['Bate numele ACHIM pe dosul plăcii.',3,0],
				['Prinde placa și învelește-o în lână udă.',1,2],
			]
			ending=bearer+' ridică placa învelită. Pavel a trimis vorbă să-i aștepte cineva la zidul Târgului.'
			action='E · Lasă placa să plece'
		'melted':
			title='Placa topită pentru case'
			work=[
				['Topește placa în tiparul pentru cuie.',4,1],
				['Prinde lingoul și scoate cuiele pentru pragurile caselor.',1,2],
			]
			ending='Achim stă lângă lingoul rece. Oana a adus de acasă un șorț în care să strângeți cuiele.'
			action='E · Împarte cuiele'
		_:
			title='Limba de strajă'
			var metal := 'turnătura lui Luca' if F.answer(record,'copper.forge')==1 else 'plăcuța Maicii'
			work=[
				['Pune arama cu '+metal+' în tiparul cu două urechi.',4,1],
				['Prinde limba și lasă urechile libere pentru funie.',2,2],
			]
			ending='În amurg, straja se așază lângă limba răcită. Din pridvor vine un răspuns scurt, ca o tocmeală bătută în palmă.'
			action='E · Cheamă primul schimb'

func reset() -> void:
	super.reset()
	heat=2
	support=0

func finished() -> bool:
	return phase==work.size()

func prompt() -> String:
	if finished(): return ending
	return '%s   Jar: %d / %d · %s / %s' % [work[phase][0],heat,work[phase][1],SUPPORTS[support],SUPPORTS[work[phase][2]]]

func options() -> Array:
	return [] if finished() else ['Trage de foale','Lasă jarul să scadă','Mută sprijinul']

func help() -> String:
	if finished(): return ''
	if heat!=work[phase][1]:
		return 'Trage de foale până la semnul cerut.' if heat<work[phase][1] else 'Lasă jarul să scadă înainte să lucrezi mai departe.'
	return 'Mută sprijinul până se potrivește cu lucrarea, apoi apasă E.'

func choose(index: int) -> bool:
	if finished(): return false
	warning=''
	match index:
		0: heat=mini(4,heat+1)
		1: heat=maxi(0,heat-1)
		2: support=(support+1)%SUPPORTS.size()
		_: return false
	return true

func action_visible() -> bool:
	return true

func action_label() -> String:
	return action if finished() else 'E · Lucrează arama'

func commit() -> bool:
	if finished(): return true
	if heat!=work[phase][1]:
		warning='Șerban te oprește. Jarul e prea slab.' if heat<work[phase][1] else 'Șerban te oprește. Lasă jarul mai jos.'
	elif support!=work[phase][2]:
		warning='Arama n-are sprijin pentru pasul ăsta.'
	else:
		phase+=1
		heat=maxi(0,heat-1)
		warning=''
	return false

func draw(canvas: Control, view: Control) -> void:
	canvas.draw_rect(Rect2(0,0,998,168),view.BACK)
	for i in 5:
		var color: Color = view.RUST if i<=heat else Color('493630')
		canvas.draw_rect(Rect2(112+i*68,70,53,28),color)
	for i in SUPPORTS.size():
		var color: Color = view.GOLD if support==i else view.ASH
		canvas.draw_rect(Rect2(585+i*115,105,86,8),color)
		canvas.draw_string(view.Folio.Title,Vector2(585+i*115,82),SUPPORTS[i],HORIZONTAL_ALIGNMENT_LEFT,110,18,color)
	if fate=='bell' and phase>=1:
		canvas.draw_string(view.Folio.Title,Vector2(116,56),'ACHIM',HORIZONTAL_ALIGNMENT_LEFT,-1,22,view.GOLD)
