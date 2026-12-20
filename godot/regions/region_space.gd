extends Node3D

const CastHouse = preload("res://atelier/cast_house/layers.gd")
## A loaded floor. Static scenery, footing and camera occlusion use the same local metre coordinates.

const Personal = preload('res://atelier/portraits/encounters.gd')
const Catalog = preload('res://regions/catalog.gd')
const CopperCanon = preload('res://regions/copper/story/canon.gd')
const GlassCanon = preload('res://regions/glass/story/canon.gd')
const BeyondCanon = preload('res://regions/beyond/story/canon.gd')
const Folk = preload('res://folk.gd')
const Tailor = preload('res://tailor.gd')
const Form = preload('res://form.gd')
const CELL := .35
const RADIUS := .32

var spec: Dictionary
var region: String
var sites: Dictionary
var bounds: Rect2
var solids: Array[AABB] = []
var people: Dictionary = {}
var trail := AStarGrid2D.new()
var scenery := Node3D.new()
var environment := Environment.new()
var layout_state: Array = []

func build(data: Dictionary, frame_budget_usec := 0) -> void:
	region=data.bells.region
	spec=Catalog.floor_spec(region,data.bells.floor)
	sites=spec.sites
	bounds=spec.bounds
	environment.background_mode=Environment.BG_COLOR
	environment.background_color=Color(spec.sky)
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color=Color(spec.sky).lerp(Color.WHITE,.54)
	environment.ambient_light_energy=.75
	environment.fog_enabled=true
	environment.fog_light_color=Color(spec.sky)
	environment.fog_density=.028
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-43,-32,0)
	sun.light_energy=1.05
	sun.shadow_enabled=not OS.has_feature('web')
	sun.directional_shadow_max_distance=24
	add_child(sun)
	add_child(scenery)
	await restore(data,frame_budget_usec)

func restore(data: Dictionary, frame_budget_usec := 0) -> void:
	var slice_start := Time.get_ticks_usec()
	var visible_props: Array = []
	var rows: Array=spec.props
	if region=='copper': rows=rows+CopperCanon.PROPS
	if region=='glass': rows=rows+GlassCanon.PROPS
	if region=='beyond': rows=rows+BeyondCanon.PROPS
	for row in rows:
		if row.size()==4 and not data.bells.events.has(row[3]): continue
		if row.size()==5 and data.bells.events.get(row[3],-1)!=row[4]: continue
		visible_props.append(row)
	var exits: Array[String] = []
	for id in sites:
		if not Catalog.portal(data,id).is_empty(): exits.append(id)
	var actors: Script=Catalog.REGIONS[region].people
	var cast: Dictionary=actors.staged_cast(data) if region=='beyond' else actors.cast(data)
	if region=='copper': cast.merge(CopperCanon.cast(data))
	var state:=[visible_props,exits,cast]
	if state==layout_state: return
	layout_state=state
	for prop in scenery.get_children():
		prop.free()
		slice_start = await _next_slice(slice_start,frame_budget_usec)
	for actor in people.values():
		actor.free()
		slice_start = await _next_slice(slice_start,frame_budget_usec)
	people.clear()
	solids.clear()
	var center:=bounds.get_center()
	Form.box(scenery,Vector3(center.x,-.15,center.y),Vector3(bounds.size.x,.3,bounds.size.y),spec.ground)
	if spec.has('scene'):
		var room: PackedScene = load(spec.scene)
		if room: scenery.add_child(room.instantiate())
		slice_start = await _next_slice(slice_start,frame_budget_usec)
	for x in [bounds.position.x,bounds.end.x]:
		_box(Vector3(x,1.1,center.y),Vector3(.45,2.2,bounds.size.y+.45),spec.wall)
	for z in [bounds.position.y,bounds.end.y]:
		_box(Vector3(center.x,1.1,z),Vector3(bounds.size.x,2.2,.45),spec.wall)
	for shape in spec.get('collision',[]):
		solids.append(AABB(shape[0]-shape[1]*.5,shape[1]))
	for row in visible_props:
		_box(row[0],row[1],row[2])
		slice_start = await _next_slice(slice_start,frame_budget_usec)
	for id in sites:
		var linked:=exits.has(id)
		var p:=point(id)
		# Worn patches keep investigation points legible even with the objective marker hidden.
		Form.box(scenery,p+Vector3.UP*.009,Vector3(1.38,.018,1.07),'ad8157' if linked else spec.ground)
		if linked:
			for side in [-1,1]:
				_box(p+Vector3(1.15*side,.95,0),Vector3(.22,1.9,.26),spec.wall)
		slice_start = await _next_slice(slice_start,frame_budget_usec)
	for speaker in cast:
		var row: Array = cast[speaker]
		if not sites.has(row[1]): continue
		var person: Node3D=actors.create_actor(speaker,data) if region in ['court','copper','glass','beyond'] else null
		if person:
			add_child(person)
		else:
			person=Folk.new()
			add_child(person)
			person.build(row[0])
			Tailor.fit(person)
		person.position=point(row[1])+row[2]
		CastHouse.folk(person, Personal.speaker_id(speaker), region)
		people[speaker]=person
		solids.append(AABB(person.position-Vector3(.26,0,.26),Vector3(.52,1.68,.52)))
		slice_start = await _next_slice(slice_start,frame_budget_usec)
	_build_trail()

func _next_slice(start_usec: int, budget_usec: int) -> int:
	if budget_usec <= 0 or Time.get_ticks_usec()-start_usec < budget_usec:
		return start_usec
	await get_tree().process_frame
	return Time.get_ticks_usec()

func _box(p: Vector3, size: Vector3, color: String) -> void:
	Form.box(scenery,p,size,color)
	if size.y>=.28: solids.append(AABB(p-size*.5,size))

func point(id: String) -> Vector3:
	return sites[id][1]

func height(_p: Vector3) -> float:
	return 0.0

func can_stand(p: Vector3) -> bool:
	var planar:=Vector2(p.x,p.z)
	if not bounds.grow(-RADIUS).has_point(planar): return false
	for box in solids:
		if _blocks_feet(box) and _footprint(box).has_point(planar): return false
	return true

func _blocks_feet(box: AABB) -> bool:
	return box.position.y<1.6 and box.end.y>.18

func _footprint(box: AABB) -> Rect2:
	return Rect2(box.position.x,box.position.z,box.size.x,box.size.z).grow(RADIUS)

func clear_view(p: Vector3) -> bool:
	if p.y<0: return false
	for box in solids:
		if box.grow(.12).has_point(p): return false
	return true

func nearest(p: Vector3) -> String:
	var distance:=1.52
	var site:=''
	for id in sites:
		var gap:=p.distance_to(point(id))
		if gap<distance and _site_visible(p,point(id)):
			distance=gap
			site=id
	return site

func _site_visible(from: Vector3, to: Vector3) -> bool:
	var hand:=Vector3.UP*.9
	# Actors occupy the final entries, but only scenery can screen an interaction.
	for i in solids.size()-people.size():
		if solids[i].intersects_segment(from+hand,to+hand)!=null: return false
	return true

func _build_trail() -> void:
	var start:=Vector2i((bounds.position/CELL).floor())
	var end:=Vector2i((bounds.end/CELL).ceil())
	trail.region=Rect2i(start,end-start+Vector2i.ONE)
	trail.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	trail.update()
	# Reset every cell even when update() keeps the current grid after a story change.
	trail.fill_solid_region(trail.region)
	trail.fill_solid_region(_grid_rect(bounds.grow(-RADIUS)),false)
	for box in solids:
		if _blocks_feet(box):
			trail.fill_solid_region(_grid_rect(_footprint(box)))

func _grid_rect(rect: Rect2) -> Rect2i:
	var start:=Vector2i(_first_cell_at(rect.position.x),_first_cell_at(rect.position.y))
	var end:=Vector2i(_first_cell_at(rect.end.x),_first_cell_at(rect.end.y))
	# Both Rect2.has_point() and Rect2i exclude the right and bottom edges.
	return Rect2i(start,(end-start).max(Vector2i.ZERO))

func _first_cell_at(edge: float) -> int:
	var index:=ceili(edge/CELL)
	# Sample in the same vector precision as can_stand() received from the old scan.
	while Vector2((index-1)*CELL,0).x>=edge:
		index-=1
	while Vector2(index*CELL,0).x<edge:
		index+=1
	return index

func _cell(p: Vector3) -> Vector2i:
	var rounded:=Vector2i(roundi(p.x/CELL),roundi(p.z/CELL))
	var best:=rounded
	var gap:=INF
	for y in range(rounded.y-1,rounded.y+2):
		for x in range(rounded.x-1,rounded.x+2):
			var cell:=Vector2i(x,y)
			if not trail.is_in_boundsv(cell) or trail.is_point_solid(cell): continue
			var distance:=p.distance_squared_to(Vector3(x*CELL,0,y*CELL))
			if distance<gap:
				gap=distance
				best=cell
	return best

## Immediate recovery when a newly staged actor occupies the hero's old position.
## Loading a save still uses its arrival anchor.
func recover_position(position: Vector3, anchor: Vector3) -> Vector3:
	var centre := Vector2i(roundi(position.x/CELL),roundi(position.z/CELL))
	var landing := anchor
	var best := INF
	for y in range(centre.y-4,centre.y+5):
		for x in range(centre.x-4,centre.x+5):
			var candidate := Vector3(x*CELL,0,y*CELL)
			var distance := position.distance_squared_to(candidate)
			if distance<best and can_stand(candidate) and _site_visible(position,candidate):
				landing=candidate
				best=distance
	return landing

func path(start: Vector3, end: Vector3) -> Array[Vector3]:
	var points: Array[Vector3] = []
	if not can_stand(end): return points
	var a:=_cell(start)
	var b:=_cell(end)
	if not trail.is_in_boundsv(a) or not trail.is_in_boundsv(b): return points
	for cell in trail.get_id_path(a,b):
		points.append(Vector3(cell.x*CELL,0,cell.y*CELL))
	return points
