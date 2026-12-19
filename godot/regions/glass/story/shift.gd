extends 'res://regions/copper/story/steps.gd'
## The wooden pegs still sit in the slots where each shift left them.

const WOOD := Color('3b2c22')
const PEG := Color('c59a62')
const IRON := Color('8c949c')
const ROWS := [[0,16],[0,12],[24,0],[0,0]] # [in, out] per day; the third day never came out

func _init() -> void:
	title='Tabla schimburilor'
	brief='Cuiele de lemn sunt mâini. Alege cu 1–3 sau cu clic. R reia, H arată indiciul, Esc lasă tabla cum e.'
	steps=[
		['Caută o zi în care a intrat cineva, dar n-a mai ajuns nimeni la numărătoarea de seară.',
			['Prima','A doua','A treia'], 2,
			'La primele două zile, toate cuiele se află la Ieșire. Caută rândul cu Intrare plină și Ieșire goală.',
			'Compară cele două jumătăți ale fiecărui rând.'],
		['Numără oamenii din ziua pierdută după perechile de cuie.',
			['Doisprezece','Douăzeci și patru','Șase'], 0,
			'Cele două cuie din fiecare pereche sunt mâinile aceluiași om.',
			'La intrare se numărau câte două mâini de om.'],
		['Urma de peste cele două jumătăți a apărut înainte sau după schimbul pierdut?',
			['Înainte: oamenii au trecut peste ea','După: fierul acoperă capătul rândului','În acea zi: fierul ținea loc de cuie'], 1,
			'Fierul trece peste muchia găurilor. Uită-te care urmă întrerupe șirul celeilalte.',
			'Unde se ating, urmărește ce lemn sau fier se vede deasupra.'],
		['Semnele de lângă fier sunt o palmă și un pumn, ca la piatra din vârf. Cine își asumă schimbarea?',
			['Zmeul și Maica de Aramă','Nistor și tatăl lui','Fârtatul și Nefârtatul'], 2,
			'Semnul Zmeului e un solz, lângă rândurile de lemn. Palma și pumnul sunt pe piatra fraților.',
			'Citește cele două semne de lângă cui, nu solzul din lemn.'],
	]
	ending='Din sticla răsuflătorii vine glasul Zmeului, fără mânie: „Am cerut mâini, și mâinile se întorceau seara. Atunci nu s-au întors. Am ținut ce n-am cerut. Frații au bătut cuiul ca să nu mai ceară nimeni mâini. Spune-le la masă că eu știu câți au fost. Doisprezece.”'
	action='E · Ține minte rândul'

func draw(canvas: Control, _view: Control) -> void:
	var size := canvas.size
	canvas.draw_rect(Rect2(Vector2.ZERO,size),Color('201a22'))
	var board := Rect2(size.x*.5-330,6,660,size.y-12)
	canvas.draw_rect(board,WOOD)
	canvas.draw_line(Vector2(board.position.x+330,board.position.y+6),Vector2(board.position.x+330,board.end.y-6),Color('6a5444'),2)
	var font := ThemeDB.fallback_font
	var tint := Color('e6ceb1')
	canvas.draw_string(font,board.position+Vector2(45,18),'Intrare',HORIZONTAL_ALIGNMENT_LEFT,-1,14,tint)
	canvas.draw_string(font,board.position+Vector2(382,18),'Ieșire',HORIZONTAL_ALIGNMENT_LEFT,-1,14,tint)
	for row in ROWS.size():
		var y := board.position.y+39+row*27.0
		var counts: Array = ROWS[row]
		var lost := row==2 and phase>0
		canvas.draw_string(font,Vector2(board.position.x+9,y+8),str(row+1),HORIZONTAL_ALIGNMENT_LEFT,-1,13,tint)
		for side in 2:
			var start := board.position.x+45.0+side*337.0
			for i in 12:
				var x := start+i*23.0
				canvas.draw_rect(Rect2(x,y-8,10,19),Color('272019'))
			for i in counts[side]:
				var x := start+floori(i/2.0)*23.0
				var dy := -6.0 if i%2==0 else 2.0
				canvas.draw_rect(Rect2(x,y+dy,10,6),Color('e07a5f') if lost else PEG)
	if phase>=2:
		canvas.draw_line(board.position+Vector2(301,42),board.position+Vector2(301,127),IRON,6)
		canvas.draw_line(board.position+Vector2(301,127),board.position+Vector2(356,127),IRON,6)
		canvas.draw_string(font,board.position+Vector2(45,146),'Solz',HORIZONTAL_ALIGNMENT_LEFT,-1,13,tint)
		canvas.draw_string(font,board.position+Vector2(375,146),'Palmă | Pumn',HORIZONTAL_ALIGNMENT_LEFT,-1,13,tint)
