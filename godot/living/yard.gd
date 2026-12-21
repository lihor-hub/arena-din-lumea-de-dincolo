extends Node3D

const Work = preload('res://living/work.gd')
const Smithy = preload('res://living/smithy.gd')
const WAKE_SQ := 18.0 * 18.0
const SLEEP_SQ := 22.0 * 22.0

var yards: Array[Node3D] = []
var open := [false, false]
var smithy: Smithy

func build(world, dress: Callable) -> void:
	name = 'MuncaDeZiCuZi'
	for market in [false, true]:
		var yard := Work.new()
		add_child(yard)
		yard.position = world.ground.surface(Vector3(18.35,0,8.65) if market else Vector3(-3.59,0,.62))
		yard.build(market,dress)
		yards.append(yard)
	# Manea keeps his anchor; the stump anvil stands on his free-hand side.
	var manea: Node3D = world.villagers.forge
	smithy = Smithy.new()
	add_child(smithy)
	smithy.build(manea, manea.position)

func restore(phase: String, bells: Dictionary) -> void:
	var day := phase in ['normal','ending']
	var events: Dictionary = bells.events
	var home: bool = day and (not bells.active or events.has('valley.after'))
	var next := [home and (not bells.active or events.get('valley.oath',-1) != 1), home]
	for i in yards.size():
		if open[i] != next[i]: yards[i].set_open(next[i])
	open = next
	smithy.set_open(open[0])

func step(dt: float, hero: Vector3, camera: Vector3, enabled: bool) -> void:
	if not enabled or not is_visible_in_tree(): return
	smithy.advance(dt,hero)
	for i in yards.size():
		if not open[i]: continue
		var yard = yards[i]
		var distance: float = yard.position.distance_squared_to(hero)
		if yard.awake and distance >= SLEEP_SQ: yard.set_open(true)
		if distance < (SLEEP_SQ if yard.awake else WAKE_SQ):
			yard.awake = true
			yard.advance(dt,hero,camera)

func mute(off: bool) -> void:
	smithy.mute(off)

func blocks(p: Vector3) -> bool:
	return smithy.blocks(p)
