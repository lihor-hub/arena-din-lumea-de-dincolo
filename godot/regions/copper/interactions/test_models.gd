extends SceneTree

const Water = preload('res://regions/copper/interactions/water.gd')
const Forge = preload('res://regions/copper/interactions/forge.gd')
var failures := 0
var checks := 0

func check(ok: bool, label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		push_error('FAIL '+label)

func trace(sim: Water) -> Dictionary:
	# Enumerate reachable states, not just a known winning sequence. Every gate
	# combination is attempted for each distinct hydraulic state at that tide.
	var layer: Dictionary={Vector4i.ZERO:[]}
	var endings := {}
	for pulse in sim.waves().size():
		var next := {}
		for state: Vector4i in layer:
			for x in 4:
				for y in 4:
					for z in 2:
						sim.states.resize(pulse+1)
						sim.states[pulse]=state
						sim.gate=Vector3i(x,y,z)
						if not sim.advance():
							check(sim.pulse()==pulse and sim.last()==state,'unsafe pulse does not commit')
							continue
						var reached:=sim.last()
						check(reached.x==state.x+sim.waves()[pulse]-x-y-z and reached.y==state.y+y,'water conserved')
						check(reached.x>=0 and reached.x<=3 and reached.y<=sim.reeds_limit(),'levee/reeds stay within limits')
						if sim.id==Water.SLUICE and pulse in [2,3]: check(z==0,'backflow cannot enter houses')
						var path: Array=layer[state]+[sim.gate]
						next[reached]=path
						if sim.answer()>=0: endings[sim.answer()]=path
		layer=next
	return endings

func incomplete() -> void:
	var convoy:=Water.new(Water.CONVOY)
	for i in 4:
		convoy.gate=Vector3i(2,1,1)
		check(convoy.advance(),'a safe but unhelpful current')
	check(convoy.answer()<0 and convoy.warning.contains('pe grind'),'no rescue with the crew still stranded')
	convoy.reset()
	check(convoy.pulse()==0 and convoy.last()==Vector4i.ZERO,'reset after missed rescue')
	var sluice:=Water.new(Water.SLUICE)
	sluice.choose_plan(1)
	for gates in [Vector3i(2,1,1),Vector3i(2,2,1),Vector3i(1,3,0),Vector3i(2,1,0),Vector3i(2,1,1)]:
		sluice.gate=gates
		check(sluice.advance(),'late failure can be hydrologically safe')
	check(sluice.answer()<0 and sluice.warning.contains('nu s-a umplut'),'insufficient diversion rejects the repair at the end')
	sluice.undo()
	sluice.gate=Vector3i(2,2,1)
	check(sluice.advance() and sluice.answer()==1,'one corrected wave can recover a late failure')

func move(sim: Forge, tile: Vector2i) -> void:
	check(sim.move(tile),'move to '+str(tile))

func prep(sim: Forge) -> void:
	check(not sim.move(Forge.DIE) and sim.current.at==Forge.START,'mouse cannot teleport the trolley')
	move(sim,Forge.SHEET)
	check(not sim.work() and sim.current.cargo=='','workers prevent unbalanced lift')
	move(sim,Forge.START)
	move(sim,Forge.JET)
	check(sim.work() and sim.current.closed,'close the chute')
	move(sim,Forge.RACK)
	check(sim.work(),'lift weight from rack')
	move(sim,Forge.FIRST_NOTCH)
	check(sim.work() and not sim.balanced(),'wrong notch still pulls')
	check(sim.work() and sim.current.cargo=='weight','recover wrong notch')
	move(sim,Vector2i(2,0))
	check(sim.work() and sim.balanced(),'calibrate lever')

func sheets(wet: bool) -> void:
	var sim:=Forge.new(wet)
	prep(sim)
	move(sim,Forge.SHEET)
	check(sim.work() and sim.current.cargo=='sheet','lift sheet')
	check(not sim.move(Forge.CRUCIBLE),'sheet cannot enter direct heat')
	move(sim,Forge.PRESS)
	check(sim.work() and sim.notice.contains('Rada'),'read the raised back of the sheet')
	if wet:
		check(not sim.move(Forge.BRIDGE),'wet rail rejects hot load')
		# Undo only the unsafe approach's setup, then prepare the dry crossing.
		for i in 4: sim.undo()
		move(sim,Forge.FIRST_NOTCH)
		move(sim,Forge.START)
		move(sim,Forge.BRIDGE)
		check(sim.work() and sim.current.bridged,'hook bridge above wet rail')
		move(sim,Forge.START)
		move(sim,Forge.SHEET)
		check(sim.work(),'retrieve sheet after fixing rail')
		move(sim,Forge.PRESS)
		check(sim.work(),'flatten sheet')
	move(sim,Forge.BRIDGE)
	move(sim,Forge.FRAME)
	check(sim.work() and sim.current.result==0,'sheet preserves legacy answer 0')
	sim.undo()
	check(sim.current.result==-1,'undo the unsealed placement')

func casting() -> void:
	var sim:=Forge.new()
	prep(sim)
	move(sim,Vector2i(3,0))
	move(sim,Forge.DIE)
	move(sim,Forge.SLAG)
	check(sim.work() and sim.current.clear,'clear slag dry')
	move(sim,Forge.CRUCIBLE)
	check(not sim.work(),'no lift before brake is fastened')
	move(sim,Forge.SLAG)
	move(sim,Forge.BRACE)
	check(sim.work() and sim.current.brace,'fasten brake')
	move(sim,Forge.SLAG)
	move(sim,Forge.CRUCIBLE)
	check(sim.work() and sim.current.heat==5,'lift hot metal')
	check(not sim.move(Forge.SLAG) and sim.current.heat==5,'blocked rail consumes no heat')
	move(sim,Forge.SHEET)
	move(sim,Vector2i(2,0))
	move(sim,Vector2i(3,0))
	move(sim,Forge.DIE)
	check(not sim.work() and sim.current.heat<Forge.MIN_POUR,'lengthy route cools before the die')
	move(sim,Vector2i(3,0))
	move(sim,Forge.CRUCIBLE)
	check(sim.work() and sim.current.heat==5,'reheat without restarting')
	move(sim,Vector2i(3,0))
	move(sim,Forge.DIE)
	check(sim.work() and sim.current.result==1,'casting preserves legacy answer 1')

func _initialize() -> void:
	var convoy:=trace(Water.new(Water.CONVOY))
	check(convoy.size()==2,'both convoy outcomes reachable')
	print('Convoy paths: ',convoy)
	for plan in [0,1]:
		var sluice:=Water.new(Water.SLUICE)
		sluice.choose_plan(plan)
		var paths:=trace(sluice)
		check(paths.size()==1 and paths.has(plan),'sluice has an honest solution for plan '+str(plan))
		print('Sluice ',plan,': ',paths)
	incomplete()
	sheets(false)
	sheets(true)
	casting()
	print('%d rules checks, %d failures'%[checks,failures])
	quit(int(failures>0))
