extends 'res://regions/court/interactions/table.gd'

const Forge = preload('res://regions/copper/interactions/forge.gd')
const DIRECTIONS := {
	KEY_A:Vector2i.LEFT, KEY_LEFT:Vector2i.LEFT, KEY_D:Vector2i.RIGHT, KEY_RIGHT:Vector2i.RIGHT,
	KEY_W:Vector2i.UP, KEY_UP:Vector2i.UP, KEY_S:Vector2i.DOWN, KEY_DOWN:Vector2i.DOWN,
}
const STATUS := {'':'gol','weight':'greutate · 2 ocale','sheet':'foaia cu nume','cast':'creuzet'}

var sim: Forge
var tiles: Dictionary
var map: Control
var gauge: Label
var report: Label
var read_mark: Button

func build(folio: CanvasLayer, resolved: Callable, closed: Callable, kicker: String) -> void:
	super.build(folio,resolved,closed,kicker)
	utilities.append(button(self,'U · Desfă pasul',536,638,162,42,undo))
	open(lay_board)

func lay_board() -> void:
	clear_surface()
	map=Control.new()
	map.mouse_filter=Control.MOUSE_FILTER_IGNORE
	place(surface,map,20,5,1128,258)
	map.draw.connect(draw_rails)
	for y in 3:
		for x in 5:
			var tile:=Vector2i(x,y)
			tiles[tile]=button(surface,'',20+228*x,11+86*y,216,62,touch.bind(tile))
	gauge=label(surface,'',20,266,1128,44,19,ASH)
	report=label(surface,'',20,312,827,77,20,BONE,true)
	read_mark=button(surface,'F · Cercetează locul',864,332,284,43,inspect_mark)
	refresh()

func draw_rails() -> void:
	map.draw_rect(Rect2(0,0,1128,258),BACK)
	for y in 3:
		map.draw_line(Vector2(15,37+86*y),Vector2(1113,37+86*y),GOLD,3,true)
	for x in 5:
		map.draw_line(Vector2(108+228*x,37),Vector2(108+228*x,210),GOLD,3,true)

func caption(tile: Vector2i) -> String:
	var state:=sim.current
	var title: String = Forge.TITLES[tile.y][tile.x]
	var tag := ''
	match tile:
		Forge.RACK: tag='2 ocale' if state.notch==0 and state.cargo!='weight' else 'rastel gol'
		Forge.JET: tag='închis' if state.closed else 'deschis'
		Forge.BRACE: tag='sprijinit' if state.brace else 'fără frână'
		Forge.SLAG: tag='curat' if state.clear else 'înfundat'
		Forge.PRESS: tag='urma e lizibilă' if state.flat else 'uscată'
		Forge.BRIDGE: tag='ud' if sim.wet and not state.bridged else 'liber'
		Forge.SHEET,Forge.CRUCIBLE: tag='dogoare'
	if tile.y==0 and tile.x in [1,2,3]: tag='greutate aici' if state.notch==tile.x else '%d degete'%tile.x
	if state.at==tile: title='◆ '+title
	return title+'\n'+tag if not tag.is_empty() else title

func refresh() -> void:
	if not is_instance_valid(gauge): return
	var state:=sim.current
	heading.text='Șina de deasupra focului'
	brief.text='WASD / săgeți sau clic pe o șină vecină · E lucrează cu cârligul · U întoarce pasul.\nF cercetează locul ales. Lucrezi fără cronometru; se salvează doar lucrarea încheiată.'
	for tile: Vector2i in tiles:
		var cell: Button=tiles[tile]
		cell.text=caption(tile)
		cell.modulate=AQUA if state.at==tile else Color.WHITE
		cell.disabled=state.result>=0
	gauge.text='Cârlig: %s    ·    Cumpănă: %s'%[STATUS[state.cargo],'dreaptă' if sim.balanced() else 'înclinată']
	if state.cargo=='cast': gauge.text+='    ·    Căldură: %d / minim %d la turnare'%[state.heat,Forge.MIN_POUR]
	var tool:=sim.tool()
	action.text='E · '+tool if not tool.is_empty() else 'Mută cârligul la o unealtă'
	action.disabled=tool.is_empty()
	read_mark.disabled=state.result>=0
	if state.result>=0:
		action.disabled=false
		action.text='E · Lasă foaia în ramă' if state.result==0 else 'E · Lasă turnătura să se așeze'
		report.text='Numele Radei rămâne lizibil. Șerban lasă restul aramei să se scurgă în nisip.' if state.result==0 else 'Limba lui Luca a ieșit întreagă. Șerban își ia basca din cap când focul ajunge la foaie.'
	else:
		report.text=sim.notice if not sim.notice.is_empty() else 'Foaia și turnătura trag din același foc. Pregătește locul unde vrei să duci cârligul.'
	notice.text=sim.hint() if help_on and state.result<0 else ''

func inspect_mark() -> void:
	sim.inspect()
	refresh()

func step(tile: Vector2i) -> void:
	sim.move(tile)
	refresh()

func touch(tile: Vector2i) -> void:
	if sim.current.at==tile: act()
	else: step(tile)

func undo() -> void:
	sim.undo()
	refresh()

func act() -> void:
	if sim.current.result>=0:
		resolve(sim.current.result)
		return
	if sim.tool().is_empty(): sim.inspect()
	else: sim.work()
	refresh()

func reset_current() -> void:
	sim.reset()
	refresh()

func key_action(key: Key) -> bool:
	if DIRECTIONS.has(key):
		step(Vector2i(sim.current.at)+Vector2i(DIRECTIONS[key]))
		return true
	match key:
		KEY_E: act()
		KEY_F: inspect_mark()
		KEY_U: undo()
		_: return false
	return true
