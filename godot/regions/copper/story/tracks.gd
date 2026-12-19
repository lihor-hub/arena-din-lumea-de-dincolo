extends 'res://regions/copper/story/steps.gd'
## Urmele convoiului: reading the convoy's tracks from the broken dike.

func _init() -> void:
	title='Urmele convoiului'
	brief='Citește urmele pas cu pas. Alege cu 1–3 sau cu clic. R reia, H dă un indiciu.'
	steps=[
		['Pe drumul turnătoriei, lângă ruptura din dig, se despart trei urme. Care e a convoiului cu placa și scoabele?',
			['Făgașe adânci, copite în perechi','Făgașe late, cu fân scuturat','Cizme multe și o dâră de ciocan'], 0,
			'Un car gol abia zgârie pământul, iar oamenii pe jos nu lasă făgașe. Placa și scoabele cântăresc cât patru oameni.',
			'Caută urma care a tăiat pământul cel mai adânc.'],
		['Pe făgașele adânci, copitele se schimbă la cotul cu salcia. Unde a încetat cineva să mâne boii? Uită-te cum calcă.',
			['Unde merg drept, două câte două','Unde se rup din pas, spre iarbă','Unde sunt adânci și sărite'], 1,
			'Boii mânați țin pasul. Boii speriați fug drept înainte. Boii lăsați în voia lor se opresc să pască.',
			'Un bou fără căruțaș nu fuge. Se uită după iarbă.'],
		['De la salcie carul a mers singur. Încotro l-au dus boii?',
			['Spre vad, pe drumul nou','Spre Digul Rupt, pe drumul vechi','Spre stuf, spre casele din Trestieni'], 1,
			'Pe drumul nou boii n-au mers niciodată: e de anul trecut. Iar spre case ar fi tras doar cu omul pe capră.',
			'Boii bătrâni țin minte drumul de dinainte de ruptură.'],
	]
	ending='Pe drumul vechi, făgașele coboară pe grind, la Digul Rupt. Acolo li se alătură cizmele și dâra ciocanului: vameșii au oprit carul. Pe un smoc de trestie a rămas un fir de lână roșie, de la un brâu de căruțaș.'
	action='E · Mergi după făgașe'

func draw(canvas: Control, view: Control) -> void:
	var mud := Color('5a4636')
	canvas.draw_rect(Rect2(0,0,998,168),view.BACK)
	canvas.draw_rect(Rect2(40,20,918,128),mud)
	# Three tracks fanning out from the dike on the left.
	var origin := Vector2(90,84)
	var ends := [Vector2(930,40),Vector2(930,84),Vector2(930,128)]
	for i in 3:
		var lit: bool = phase>0 and i==0
		var color: Color = view.GOLD if lit else view.ASH
		canvas.draw_line(origin,ends[i],color,4.0 if i==0 else 2.0,true)
	if phase>=1:
		var willow := Vector2(480,62)
		canvas.draw_circle(willow,12,Color('6d8a5a'))
		for k in 6:
			var x := 520.0+k*55.0
			var wobble := 0.0 if phase>=2 else float((k%2)*14-7)
			canvas.draw_circle(Vector2(x,62+wobble),4,view.BONE)
	if phase>=2:
		canvas.draw_line(Vector2(480,62),Vector2(930,128),view.RUST,3,true)
		canvas.draw_string(view.Folio.Title,Vector2(800,122),'Digul Rupt',HORIZONTAL_ALIGNMENT_LEFT,-1,18,view.BONE)
