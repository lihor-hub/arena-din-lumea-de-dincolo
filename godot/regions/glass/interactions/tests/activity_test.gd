extends SceneTree
## In a private imported copy: godot --headless -s regions/glass/interactions/tests/activity_test.gd

const Climb = preload('res://regions/glass/interactions/ascent.gd')
const Lamps = preload('res://regions/glass/interactions/light.gd')
const ClimbView = preload('res://regions/glass/interactions/ascent_view.gd')
const LampView = preload('res://regions/glass/interactions/light_view.gd')
const Folio = preload('res://folio.gd')
const RESCUE := [
	{Vector2i(1,1):2,Vector2i(5,1):1,Vector2i(5,4):0},
	{Vector2i(1,1):2,Vector2i(5,1):2,Vector2i(7,1):1,Vector2i(5,3):1,Vector2i(3,4):1,Vector2i(7,4):0},
	{Vector2i(1,1):2,Vector2i(3,1):2,Vector2i(6,1):1,Vector2i(3,2):1,Vector2i(6,2):2,
		Vector2i(3,3):0,Vector2i(6,3):2,Vector2i(6,4):1},
]
const HOSPICE := [
	{Vector2i(3,0):1,Vector2i(3,3):1,Vector2i(5,2):1},
	{Vector2i(3,1):2,Vector2i(6,1):1,Vector2i(4,2):1,Vector2i(4,3):0,Vector2i(6,4):1},
]

var ui := Folio.new()
var answers: Array[int]=[]
var exits:=0
var checks:=0
var failures:=0

func _initialize() -> void:
	call_deferred('run')

func check(ok: bool, label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		push_error('FAIL '+label)

func push(key: Key) -> void:
	var input:=InputEventKey.new()
	input.keycode=key
	input.pressed=true
	root.push_input(input,true)
	input.pressed=false
	root.push_input(input,true)

func click(button: Button) -> void:
	var input:=InputEventMouseButton.new()
	input.button_index=MOUSE_BUTTON_LEFT
	input.position=button.get_global_rect().get_center()
	input.pressed=true
	root.push_input(input,true)
	input.pressed=false
	root.push_input(input,true)

func mount(view: Control) -> void:
	ui.clear()
	view.intro={'speaker':'Probă','words':'O lucrare înaintea ieșirii.'}
	view.build(ui,func(answer: int): answers.append(answer); ui.clear(),func(): exits+=1; ui.clear(),'Muchia oglinzilor')
	push(KEY_E)

func angles(sim: RefCounted, solution: Dictionary) -> void:
	check(sim.dirs.size()==solution.size(),'solution lists all the devices in the room')
	for cell: Vector2i in solution:
		check(sim.dirs.has(cell),'authored device at %s'%str(cell))
		for turn in 3:
			if sim.dirs.get(cell)==solution[cell]: break
			sim.manipulate(cell)
	check(sim.ready(),'all terminals lit before using confirmation')

func optics() -> void:
	for route in [-1,0,1]:
		for lit in [false,true]:
			var sim:=Lamps.new(false,route,lit)
			for solution in RESCUE:
				check(not sim.ready() and not sim.try_light() and not sim.message.is_empty(),'misaligned room stays open with feedback')
				angles(sim,solution)
				if sim.phase==2:
					# Send the lamp straight past the exit turn and into the decoy.
					sim.manipulate(Vector2i(6,1))
					check(sim.tracks.any(func(ray: Dictionary): return ray.ending=='!') and not sim.try_light(),'false reflection cannot pass as Luca')
					angles(sim,solution)
				check(not sim.try_light(),'testing the last room does not save yet')
			check(sim.finished and sim.try_light(),'only final seal commits the rescue')
	var sim:=Lamps.new(true)
	for solution in HOSPICE:
		angles(sim,solution)
		check(not sim.try_light(),'hospice trial remains provisional')
	check(sim.finished and sim.try_light(),'both hospice rooms necessary for the shutter')
	var dark:=Climb.new(false)
	var lit:=Climb.new(true)
	check(not dark.sheltered(Vector2i(2,3)) and lit.sheltered(Vector2i(2,3)),'optional shutter creates a recoverable ledge')
	check(Lamps.new(false,0).dirs==Lamps.new().dirs,'old route variants do not change the first room')

func climb_model() -> void:
	var sim:=Climb.new()
	sim.step(Vector2i(3,4))
	sim.step(Climb.JOIN)
	check(sim.wind()==2 and sim.verdict(Vector2i(3,2)).contains('aluneci'),'forecast warns before the slip')
	sim.step(Vector2i(3,2))
	check(sim.at==Climb.START and sim.grip==Climb.MAX_GRIP and sim.slips==1 and sim.result()<0,'slip recovers at shelter without resolving')
	sim.reset()
	for cell in [Vector2i(3,4),Climb.JOIN]: sim.step(cell)
	sim.brace()
	for cell in [Vector2i(3,2),Climb.UPPER_RING]: sim.step(cell)
	var turn:=sim.beat
	sim.step(Climb.HIGH)
	check(sim.result()==-1 and sim.beat==turn,'high exit needs a final secure knot')
	sim.brace()
	sim.step(Climb.HIGH)
	check(sim.result()==0 and sim.slips==0,'forecast and rings make high approach safe')
	for memory in 3:
		var guided := Climb.new(true,true,true,memory)
		for cell in [Vector2i(3,4),Climb.JOIN]: guided.step(cell)
		check(guided.in_fog() and guided.sheltered(Vector2i(4,3)),'memory veils the fork and the guide marks the lee shelter')
		guided.recognize((memory+1)%3)
		check(guided.in_fog(),'a mismatched clue does not recover the memory')
		guided.recognize(memory)
		guided.step(Vector2i(4,3))
		check(guided.at==Climb.JOIN and guided.owes_knot(Vector2i(4,3)),'the guide collects a knot from the climber')
		guided.brace()
		check(guided.reach==1 and guided.rope_hold()==3,'Veta’s shorter rope steadies one foothold')
		guided.step(Vector2i(4,3))
		check(guided.at==Vector2i(4,3),'the secured fork opens the lee route')

func test_climb_view() -> void:
	var view:=ClimbView.new()
	view.sim=Climb.new(true)
	mount(view)
	push(KEY_C)
	check(answers.is_empty(),'cannot seal at the summit before climbing')
	for key in [KEY_A,KEY_A,KEY_E,KEY_W,KEY_W]: push(key)
	check(view.sim.at==Climb.HOSPICE and view.sim.saw_niche,'side route reveals a hand-written note')
	for key in [KEY_D,KEY_D,KEY_D,KEY_D,KEY_E,KEY_W,KEY_W]: push(key)
	check(view.sim.result()==1 and view.sim.slips==0,'lee exit reached by keyboard')
	push(KEY_ESCAPE)
	check(exits==1 and answers.is_empty(),'leaving an eligible board still writes nothing')
	view=ClimbView.new()
	view.sim=Climb.new()
	mount(view)
	for cell: Vector2i in [Vector2i(3,4),Climb.JOIN,Vector2i(3,2),Climb.UPPER_RING,Climb.HIGH]:
		if cell in [Vector2i(3,2),Climb.HIGH]: click(view.brace_button)
		click(view.tiles[cell])
	check(view.sim.result()==0 and answers.is_empty(),'mouse-only route leaves an unsealed high exit')
	click(view.action)
	check(answers==[0],'mouse confirms exactly the high route')

func test_light_view() -> void:
	var view:=LampView.new()
	view.sim=Lamps.new(true)
	mount(view)
	var initial: Vector2i=view.cursor
	push(KEY_SPACE)
	check(view.sim.dirs[initial]==1,'keyboard rotates the selected mirror')
	push(KEY_R)
	check(view.sim.dirs[initial]==0,'reset restores the room')
	for solution in HOSPICE:
		for cell: Vector2i in solution:
			for turn in 3:
				if view.sim.dirs[cell]==solution[cell]: break
				click(view.devices[cell])
		click(view.action)
	check(view.sim.finished and answers==[0],'mouse solves hospice without implicit confirmation')
	push(KEY_E)
	check(answers==[0,0],'explicit keyboard seal completes hospice')

func run() -> void:
	root.size=Vector2i(1280,720)
	root.add_child(ui)
	await process_frame
	climb_model()
	optics()
	test_climb_view()
	test_light_view()
	await process_frame
	print('Glass activities: %d checks, %d failures'%[checks,failures])
	quit(int(failures!=0))
