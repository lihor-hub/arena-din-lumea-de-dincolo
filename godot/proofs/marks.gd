extends Control
## Original line drawings in board coordinates. All meaningful marks also have text.

const PARCHMENT := Color("#ebd5a5")
const INK := Color("#443323")
const WHITE := Color("#fff3d4")
const WATER := Color("#527f88")
const COPPER := Color("#a25432")
const STEEL := Color("#5b5550")
var mark := ""

func _ready() -> void:
	mouse_filter=MOUSE_FILTER_IGNORE

func _draw() -> void:
	var factor := minf(size.x,size.y)/96.0
	draw_set_transform((size-Vector2.ONE*96*factor)*.5,0,Vector2.ONE*factor)
	draw_rect(Rect2(1,1,94,94),PARCHMENT)
	draw_rect(Rect2(3,3,90,90),COPPER,false,2)
	match mark:
		"flour", "flour_gate":
			if mark=="flour_gate":
				for y in [28,48,68]: _line(8,y,88,y,WATER,2)
				_line(22,12,22,82,INK,4)
				_line(75,12,75,82,INK,4)
			_foot()
		"boot", "boot_well":
			if mark=="boot_well":
				draw_circle(Vector2(49,44),33,STEEL,true,-1,true)
				draw_circle(Vector2(49,44),27,WATER,true,-1,true)
			_boot()
		"eagle", "eagle_seal", "scales", "dragon_rim":
			_coin()
		"rain", "mud", "eaves", "cross_base":
			_shrine()
		"fir", "wax", "white_smoke", "yellow_smoke":
			_fire()
		"wagon", "hoof", "ruts":
			_road()
		"feathers_sun", "sun", "towers":
			_stone()
		"hands", "ford", "command":
			_crossing()
		"tally_full", "tally_cut", "chisel", "plane":
			_tally()
		"sister_one", "sister_two", "sister_three":
			_sister()


func _line(x: float, y: float, end_x: float, end_y: float, ink := INK, width := 3.0) -> void:
	draw_line(Vector2(x,y),Vector2(end_x,end_y),ink,width,true)

func _shape(points: Array, color: Color) -> void:
	var polygon := PackedVector2Array()
	for point in points: polygon.append(Vector2(point[0],point[1]))
	draw_colored_polygon(polygon,color)

func _foot() -> void:
	_shape([[38,74],[31,63],[35,52],[34,41],[40,31],[51,30],[62,38],[60,51],[51,60],[49,74],[45,82]],INK)
	_shape([[40,73],[36,63],[40,52],[39,41],[43,35],[52,35],[57,39],[55,49],[47,59],[44,74]],WHITE)
	for row in [[39,23,5],[49,19,4],[58,21,3.8],[65,25,3.1],[69,32,2.4]]:
		draw_circle(Vector2(row[0],row[1]),row[2],WHITE,true,-1,true)
		draw_arc(Vector2(row[0],row[1]),row[2],0,TAU,18,INK,1.3,true)

func _boot() -> void:
	draw_rect(Rect2(32,43,33,27),INK)
	draw_rect(Rect2(35,47,27,19),STEEL)
	for x in [39,48,57]: draw_circle(Vector2(x,61),2.6,WHITE,true,-1,true)

func _coin() -> void:
	draw_circle(Vector2(48,48),34,COPPER,true,-1,true)
	draw_arc(Vector2(48,48),29,0,TAU,48,INK,2,true)
	if mark in ["eagle","eagle_seal"]:
		_shape([[20,30],[36,38],[42,47],[43,34],[49,29],[57,33],[51,37],[54,46],
			[61,39],[76,30],[73,50],[62,58],[53,57],[56,69],[48,64],[40,69],
			[43,57],[34,58],[23,50]],WHITE)
		for y in [40,46,52]:
			_line(25,y,36,y+4,INK,1)
			_line(71,y,60,y+4,INK,1)
	else:
		for i in 12:
			var at := Vector2(48,48)+Vector2(0,-29).rotated(i*TAU/12)
			draw_arc(at,6,i*TAU/12,i*TAU/12+PI,12,WHITE,1.8,true)
		if mark=="dragon_rim":
			_shape([[30,58],[33,40],[43,34],[48,26],[51,36],[58,29],[62,44],
				[73,48],[68,57],[54,53],[51,67],[41,65]],INK)
			draw_circle(Vector2(57,44),2,WHITE,true,-1,true)
		else:
			_line(31,52,55,42,INK,2)
			_line(47,64,62,54,INK,2)

func _shrine() -> void:
	draw_rect(Rect2(44,26,10,49),INK)
	draw_rect(Rect2(29,36,39,9),INK)
	_shape([[16,34],[48,13],[80,34],[76,39],[48,25],[20,39]],COPPER)
	if mark in ["rain","eaves"]:
		for x in [17,27,64,74,83]: _line(x,18,x-4,47,WATER,2)
		if mark=="eaves": draw_rect(Rect2(43,29,25,5),WHITE)
	else:
		_shape([[14,76],[25,70],[45,73],[57,66],[76,71],[85,78],[22,83]],WATER)
		for x in [26,35,55,64]: draw_circle(Vector2(x,62+x%5),2,INK,true,-1,true)

func _fire() -> void:
	if mark=="fir":
		_shape([[15,67],[73,25],[83,44],[22,78]],COPPER)
		for i in 4: _line(25+i*9,67-i*6,56+i*6,39-i*2,INK,2)
		draw_circle(Vector2(64,39),6,Color("#dca037"),true,-1,true)
	elif mark=="wax":
		_shape([[13,29],[77,21],[84,71],[23,79]],WHITE)
		draw_circle(Vector2(48,49),22,INK,true,-1,true)
		_grains(Vector2(35,42),Color("#e2af3e"))
	else:
		var pale := mark=="white_smoke"
		var ink := WHITE if pale else Color("#bc861b")
		draw_arc(Vector2(50,41),18,-TAU*.6,TAU*.13,24,ink,8,true)
		draw_arc(Vector2(37,25),11,-PI,PI*.3,22,ink,6,true)
		_line(19,77,75,77,INK,5)
		_line(34,68,65,82,COPPER,5)
		_line(32,82,62,67,COPPER,5)
		if not pale: _grains(Vector2(32,70),Color("#e2af3e"))

func _grains(origin: Vector2, color: Color) -> void:
	for offset in [Vector2(2,1),Vector2(11,14),Vector2(21,5),Vector2(29,14),Vector2(14,3)]:
		draw_circle(origin+offset,2.4,color,true,-1,true)

func _road() -> void:
	match mark:
		"wagon":
			_shape([[18,28],[78,28],[69,57],[27,57]],COPPER)
			_line(16,66,79,66,INK,5)
			for x in [25,72]: draw_rect(Rect2(x-5,56,10,23),INK)
			_grains(Vector2(31,34),WHITE)
		"hoof":
			for i in 2:
				var p := Vector2(28+i*28,22+i*33)
				for x in [0,11]: _shape([[p.x+x,p.y],[p.x+x+9,p.y-4],
					[p.x+x+8,p.y+15],[p.x+x+2,p.y+17]],INK)
		"ruts":
			for x in [21,65]:
				_shape([[x+5,9],[x+14,11],[x+10,47],[x+15,83],[x,85],[x+1,47]],INK)
				_line(x+7,20,x+5,67,COPPER,2)
			_grains(Vector2(34,50),COPPER)

func _stone() -> void:
	_shape([[14,78],[19,27],[38,16],[74,17],[83,40],[80,78]],STEEL)
	if mark=="towers":
		for x in [29,46,63]:
			draw_rect(Rect2(x,34,8,29),WHITE)
			_line(x-2,34,x+10,34,WHITE,4)
		_line(25,62,76,62,WHITE,5)
	else:
		draw_circle(Vector2(49,39),9,WHITE,true,-1,true)
		for i in 8:
			var ray := Vector2.RIGHT.rotated(i*TAU/8)
			draw_line(Vector2(49,39)+ray*13,Vector2(49,39)+ray*18,WHITE,2,true)
		if mark=="feathers_sun":
			for x in [31,46,61]:
				_shape([[x,68],[x+3,56],[x+10,52],[x+8,62]],WHITE)
				_line(x-2,72,x+9,55,WHITE,1)

func _crossing() -> void:
	if mark=="ford":
		for x in [21,43,66]: _stepping_stone(Vector2(x,48))
		for y in [33,69]: _line(12,y,84,y,WATER,4)
		return
	draw_circle(Vector2(31,41),12,COPPER,false,4,true)
	_line(42,41,70,41,COPPER,5)
	_line(66,41,66,49,COPPER,4)
	_line(57,41,57,48,COPPER,4)
	if mark=="hands":
		for x in [24,59]:
			_shape([[x,79],[x-8,66],[x-8,54],[x-3,58],[x,65],[x+7,54],[x+12,57],[x+13,68],[x+8,79]],INK)
	else:
		_line(39,70,72,70,INK,5)
		_shape([[72,61],[84,70],[72,79]],INK)

func _stepping_stone(at: Vector2) -> void:
	_shape([[at.x-10,at.y+4],[at.x-6,at.y-6],[at.x+7,at.y-6],[at.x+12,at.y+3]],STEEL)

func _tally() -> void:
	if mark in ["tally_full","tally_cut"]:
		var cut := mark=="tally_cut"
		var top := 42 if cut else 34
		_shape([[10,34],[30,34],[37,top],[63,top],[70,34],[86,34],[86,64],[10,64]],COPPER)
		for i in 12:
			if cut and i>=4 and i<8: continue
			var x := 15+i*6
			_line(x,39,x+3,48,INK,2)
		if cut: _grains(Vector2(36,47),WHITE)
	elif mark=="plane":
		_shape([[12,58],[27,39],[45,38],[49,54],[81,53],[82,70],[12,70]],COPPER)
		_shape([[51,61],[44,32],[56,29],[63,61]],STEEL)
		draw_arc(Vector2(70,36),9,-PI,PI*.6,24,INK,2,true)
	else:
		_shape([[23,29],[31,22],[69,53],[59,66]],COPPER)
		_shape([[58,53],[69,48],[79,61],[69,72]],STEEL)

func _sister() -> void:
	draw_circle(Vector2(47,44),18,INK,true,-1,true)
	_shape([[21,76],[28,62],[36,58],[59,58],[67,62],[75,76]],INK)
	var amount := ["sister_one","sister_two","sister_three"].find(mark)+1
	for i in amount:
		_shape([[41+i*8,30],[39+i*8,21],[44+i*8,15],[47+i*8,24]],WATER)
