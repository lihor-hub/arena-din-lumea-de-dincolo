extends 'res://regions/copper/story/steps.gd'
## Compare the bed marks and two dated pages before revealing the mirrored name.

const INK := Color('2c2420')
const PAPER := Color('d9c9a5')
const DROP := Color('6f9fb5')

func _init() -> void:
	title='Condica bolniței'
	brief='Lucrează cu Ilinca, pas cu pas. Alege cu 1–3 sau cu clic. R reia, H arată indiciul, Esc lasă condica deschisă.'
	steps=[
		['La ce pat ajunge picurul? Leagă tăblia de semnul folosit în condică.',
			['Lingura','Cheia','Peștele'], 1,
			'Lingura e lângă sobă. Peștele e lângă tindă. Urmărește picurul până la tăblie.',
			'Pata de apă e la patul de sub fereastră.'],
		['Două mâini au scris pe aceeași filă. Ce rând din stânga are aceeași ordine ca rândul de la patul cu cheia?',
			['3 iunie | Oprea','Mara | 11 iunie','Lemne | 6 snopi'], 0,
			'La cheia din dreapta vine întâi ziua. Găsește un rând care începe la fel.',
			'Citește de la stânga la dreapta, până la prima linie.'],
		['Caută intrarea neterminată din săptămâna plății de acum paisprezece ani. Care îi lipsește din pomelnic?',
			['Iunie | Furca','Iulie | Cheia','Iunie | Cheia'], 2,
			'În iulie cheia apare iar, dar e alt an. Firul din condica Târgului se oprește în iunie.',
			'La Sânziene. Citește și data, și semnul.'],
		['Sub rândul neterminat e o semnătură întoarsă. Ce păstrează slovele întregi?',
			['Ciobul de pe stinghie','Flacăra lămpii','Vârful cuțitului'], 0,
			'Flacăra arde fila. Cuțitul ia cerneala. Ciobul păstrează fiecare slovă.',
			'Pune sticla în fața rândului.'],
	]
	ending='În ciob se citește VETA. Ilinca însemnează în copia din Târg cheia și anul, apoi lasă lângă nume locul unei picături.'
	action='E · Copiază rândul'

func draw(canvas: Control, _view: Control) -> void:
	var size := canvas.size
	canvas.draw_rect(Rect2(Vector2.ZERO,size),Color('201a22'))
	var page := Rect2(size.x*.5-300,8,600,size.y-16)
	canvas.draw_rect(page,PAPER)
	canvas.draw_line(Vector2(page.position.x+300,page.position.y),Vector2(page.position.x+300,page.end.y),Color('a08a66'),2)
	var font := ThemeDB.fallback_font
	var marks := ['Lingură','Furcă','Cruce','Fus','Cheie','Ulcior','Pește']
	for i in marks.size():
		var x := page.position.x+22+i*82.0
		var tint := Color('a07153') if phase>0 and i==4 else Color('795940')
		canvas.draw_rect(Rect2(x,page.position.y+7,70,25),tint)
		canvas.draw_string(font,Vector2(x+5,page.position.y+25),marks[i],HORIZONTAL_ALIGNMENT_LEFT,65,13,Color('fff1d2'))
		if i==4: canvas.draw_circle(Vector2(x+35,page.position.y+39),4,DROP)
	var entries := [
		['Foaie întreagă', 'Fila de acum paisprezece ani'],
		['3 iunie | Oprea | Furcă', '24 iunie | ········ | Cheie'],
		['Mara | 11 iunie | Pește', '2 iulie | Anul următor | Cheie'],
		['Lemne | 6 snopi', '––––––––' if phase<4 else 'VETA'],
	]
	for row in entries.size():
		var y := page.position.y+63+row*24.0
		for side in 2:
			var x := page.position.x+18+side*300
			canvas.draw_string(font,Vector2(x,y),entries[row][side],HORIZONTAL_ALIGNMENT_LEFT,276,15,INK)
		if row==1: canvas.draw_circle(Vector2(page.position.x+259,y-5),3,DROP)
