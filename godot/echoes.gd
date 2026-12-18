extends Node2D

# An untimed response follows a short call. The same cues work with the sound off.
signal solved
signal note(event:String)
const TITLES := {'iele':'Cântecul de trezire','wheel':'Zăvoarele morii','water':'Picurii izvorului','bells':'Talăngile turmei','fire':'Focurile de pace'}
const LENGTHS := {'iele':5,'wheel':3,'water':4,'bells':5,'fire':6}
const TINT := {'iele':'8cf5de','wheel':'efb560','water':'71d6f1','bells':'ffdf89','fire':'ff8250'}
const INK := Color('140f22')
var kind := ''
var sequence: Array[int]=[]
var status: Label
var progress := 0
var shown := 0
var lit := 0
var rest := 0.0
var playing := false
var buttons: Array[Button]=[]
var solved_already := false
var guide := false
var clue_label: Label
var back: Button

func build(ui, id:String, leave:Callable) -> void:
	kind=id
	var count:=3 if id in ['wheel','water'] else 4
	for i in LENGTHS[id]:
		var n:=randi_range(1,count)
		if i and sequence.back()==n: n=n%count+1
		sequence.append(n)
	ui.box(204,107,872,501)
	ui.text(TITLES[kind],235,129,810,58,43,ui.GOLD,true,true)
	status=ui.text('',224,193,832,44,21,ui.BONE,false,true)
	for i in count:
		var x:=640+(i-(count-1)*.5)*181
		var b:Button=ui.button(str(i+1),x-77,253,154,press.bind(i+1),false,143)
		b.add_theme_constant_override('outline_size',4)
		b.add_theme_font_size_override('font_size',24)
		b.add_theme_stylebox_override('disabled',ui.frame(Color('282238'),Color('886548')))
		b.add_theme_color_override('font_disabled_color',ui.BONE)
		b.text='\n\n'+str(i+1)
		buttons.append(b)
	clue_label=ui.text('',228,440,824,54,19,ui.AQUA,false,true)
	ui.button('Repetă   ·   R',253,521,231,replay)
	ui.button('Arată șirul   ·   H',502,521,273,reveal)
	back=ui.button('Înapoi   ·   Esc',793,521,231,leave)
	ui.page.add_child(self)
	replay()

func replay() -> void:
	if solved_already: return
	lit=0
	shown=0
	progress=0
	rest=.39
	playing=true
	status.text='Privește și ascultă. Ține minte ordinea.'
	for b in buttons: b.disabled=true
	_refresh()

func _refresh() -> void:
	var keys := '1 – 3' if buttons.size()==3 else '1 – 4'
	clue_label.text='Șirul:   '+'    ·    '.join(sequence.map(func(i):return str(i))) if guide else 'După semnal, apasă tastele '+keys+' sau alege semnele cu mouse-ul.'
	for i in buttons.size():
		buttons[i].modulate=Color.WHITE if not lit or lit==i+1 else Color('a7a5bf')
	queue_redraw()

func reveal() -> void:
	guide=not guide
	_refresh()

func press(n:int) -> void:
	if playing or solved_already or n<1 or n>buttons.size(): return
	lit=n
	rest=.26
	note.emit('tone'+str(n))
	if sequence[progress]!=n:
		progress=0
		status.text='Nu e același șir. Încearcă de la început sau apasă R.'
	else:
		progress+=1
		if progress==sequence.size():
			solved_already=true
			back.disabled=true
			status.text='Ai găsit rânduiala!'
			rest=.68
		else: status.text='Așa e! Mai departe…'
	_refresh()

func _process(dt:float) -> void:
	rest-=dt
	if rest>0: return
	if solved_already:
		set_process(false)
		solved.emit()
	elif lit:
		lit=0
		rest=.17
		_refresh()
	elif playing:
		if shown<sequence.size():
			lit=sequence[shown]
			shown+=1
			note.emit('tone'+str(lit))
			rest=.55
		else:
			playing=false
			status.text='Acum e rândul tău. Repetă șirul.'
			for b in buttons: b.disabled=false
		_refresh()

func _draw() -> void:
	var tint:=Color(TINT[kind])
	for i in sequence.size():
		var p:=Vector2(640+(i-(sequence.size()-1)*.5)*38,424)
		draw_set_transform(p,PI*.25)
		draw_rect(Rect2(-8,-8,16,16),tint if i<(shown if playing else progress) else Color('534359'))
		draw_rect(Rect2(-8,-8,16,16),Color('e3b073'),false,1.5)
	for i in buttons.size():
		var center:=buttons[i].position+Vector2(77,51)
		var hot:=lit==i+1
		draw_set_transform(center,0)
		var col:=Color('fff5cc') if hot else tint.darkened(.21)
		if hot:
			draw_rect(Rect2(-76,-50,152,141),tint,false,4)
			for j in 12: draw_circle(Vector2.ZERO,50-j*2,Color(tint,.073))
		match kind:
			'iele':
				for k in 6:
					var petal:=Vector2.from_angle(k*PI/3+(.25 if hot else 0))
					draw_circle(petal*23,10,col)
				draw_circle(Vector2.ZERO,11,Color('ffcf72'))
			'wheel':
				draw_arc(Vector2.ZERO,29,0,TAU,32,col,6,true)
				for j in 8:
					var spoke:=Vector2.from_angle(PI*j/4+(.29 if hot else 0))
					draw_line(spoke*5,spoke*35,col,4,true)
				draw_circle(Vector2.ZERO,8,col)
			'water':
				draw_colored_polygon(PackedVector2Array([Vector2(0,-37),Vector2(18,-2),Vector2(-18,-2)]),col)
				draw_circle(Vector2(0,4),19,col)
				draw_circle(Vector2(-6,4),5,Color.WHITE)
				draw_line(Vector2(-28,29),Vector2(28,29),col,3)
			'bells':
				draw_arc(Vector2(0,-21),8,0,TAU,16,col,3)
				draw_circle(Vector2(0,-6),19,col)
				draw_colored_polygon(PackedVector2Array([Vector2(-19,-8),Vector2(19,-8),Vector2(27,18),Vector2(-27,18)]),col)
				draw_line(Vector2(-28,19),Vector2(28,19),col,5)
				draw_circle(Vector2(0,26),6,col)
			'fire':
				draw_colored_polygon(PackedVector2Array([Vector2(-12,23),Vector2(-24,4),Vector2(-15,-20),Vector2(-10,-5),Vector2(3,-39),Vector2(24,5),Vector2(13,23)]),col)
				draw_line(Vector2(-32,30),Vector2(32,30),col,6)
		draw_circle(Vector2.ZERO,3,INK)
