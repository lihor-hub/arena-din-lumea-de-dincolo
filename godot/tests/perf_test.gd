extends SceneTree
## Run from a private imported project with --headless -s res://tests/perf_test.gd.

const Catalog = preload('res://regions/catalog.gd')
const Journey = preload('res://journey.gd')
const RegionSpace = preload('res://regions/region_space.gd')

var checked_cells := 0
var checked_layouts := 0
var failures := 0

func _initialize() -> void:
	call_deferred('_run')

func _run() -> void:
	var floor := RegionSpace.new()
	floor.bounds=Rect2(-7.3,-4.32,14.6,8.64)
	floor.solids.assign([
		AABB(Vector3(-2.1,0,-1.05),Vector3(.32,1.68,.73)),
		AABB(Vector3(.32,-.1,.32),Vector3(.73,.65,.73)),
		AABB(Vector3(-3,-.4,-3),Vector3(6,.5,6)),
		AABB(Vector3(-3,1.7,-3),Vector3(6,.5,6)),
		AABB(Vector3(-20,0,-20),Vector3(41,1,.5)),
	])
	floor._build_trail()
	_compare(floor,'synthetic boundary and height cases')
	floor.solids.clear()
	floor._build_trail()
	_compare(floor,'removed blockers on the same grid')
	floor.bounds=Rect2(-.17,-.17,.65,.65)
	floor._build_trail()
	_compare(floor,'no samples inside the margin')
	floor.scenery.free()
	floor.free()

	var data := Journey.new().data
	data.bells.active=true
	for region in Catalog.REGIONS:
		data.bells.region=region
		for floor_id in Catalog.REGIONS[region].world.FLOORS:
			data.bells.floor=floor_id
			data.bells.events={}
			var label := '%s/%s' % [region,floor_id]
			floor=RegionSpace.new()
			root.add_child(floor)
			floor.build(data)
			_compare(floor,label+' initial')
			for chapter in Catalog.events_by_region:
				for id in Catalog.events(chapter):
					data.bells.events[id]=0
			floor.restore(data)
			_compare(floor,label+' staged')
			data.bells.events={}
			floor.restore(data)
			_compare(floor,label+' restored to initial state')
			floor.free()

	print('Navigation raster: %d layouts, %d cells, %d failures' % [checked_layouts,checked_cells,failures])
	quit(int(failures>0))

func _compare(floor: Node3D, label: String) -> void:
	var grid: AStarGrid2D=floor.trail
	var bounds: Rect2=floor.bounds
	var cell_size := RegionSpace.CELL
	var start := Vector2i((bounds.position/cell_size).floor())
	var end := Vector2i((bounds.end/cell_size).ceil())
	var region := Rect2i(start,end-start+Vector2i.ONE)
	if grid.region!=region or grid.diagonal_mode!=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES:
		failures+=1
		push_error('%s: grid extent or diagonal mode changed' % label)
		return
	checked_layouts+=1
	for y in range(start.y,end.y+1):
		for x in range(start.x,end.x+1):
			var point := Vector3(x*cell_size,0,y*cell_size)
			var blocked := _legacy_blocked(point,bounds,floor.solids)
			checked_cells+=1
			if grid.is_point_solid(Vector2i(x,y))!=blocked or floor.can_stand(point)==blocked:
				failures+=1
				push_error('%s: blocked cell %s should be %s' % [label,Vector2i(x,y),blocked])
				return

func _legacy_blocked(point: Vector3, bounds: Rect2, solids: Array[AABB]) -> bool:
	var planar := Vector2(point.x,point.z)
	if not bounds.grow(-.32).has_point(planar): return true
	for box in solids:
		var footprint := Rect2(box.position.x,box.position.z,box.size.x,box.size.z).grow(.32)
		if box.position.y<1.6 and box.end.y>.18 and footprint.has_point(planar): return true
	return false
