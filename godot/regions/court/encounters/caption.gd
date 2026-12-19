extends Label3D
## Fit in screen pixels and stack captions whose anchors overlap. Tells keep their anchor before stations.

const GROUP := 'regional_combat_captions'
const MIN_SCREEN_EM := 15.0
var world_em := .126
var tell := false
var anchor: Vector3

func _ready() -> void:
	anchor=position
	add_to_group(GROUP)

func _process(_delta: float) -> void:
	var viewport := get_viewport()
	var captions := get_tree().get_nodes_in_group(GROUP)
	for caption in captions:
		if caption.get_viewport()!=viewport: continue
		if caption!=self: return
		break
	var camera := viewport.get_camera_3d()
	if not camera: return
	var screen := viewport.get_screen_transform()
	var occupied: Array[Rect2]=[]
	for priority in [true,false]:
		for caption in captions:
			if caption.get_viewport()==viewport and caption.tell==priority and caption.is_visible_in_tree() and not caption.text.is_empty():
				caption.fit(camera,screen,occupied)

func fit(camera: Camera3D, screen: Transform2D, occupied: Array[Rect2]) -> void:
	var parent:=get_parent_node_3d()
	var at:=parent.to_global(anchor)
	if camera.is_position_behind(at): return
	var up:=camera.global_basis.y.normalized()
	var point:=screen * camera.unproject_position(at)
	var pixels_per_meter:=(screen * camera.unproject_position(at+up)).distance_to(point)
	if pixels_per_meter<=0.0: return
	var em:=maxf(world_em*pixels_per_meter,MIN_SCREEN_EM)
	var fitted:=em/(font_size*pixels_per_meter)
	if not is_equal_approx(pixel_size,fitted): pixel_size=fitted
	var ink:=font if font else ThemeDB.fallback_font
	var width:=ink.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x*(em/font_size)+6.0
	var box:=Rect2(point-Vector2(width,em+4.0)*.5,Vector2(width,em+4.0))
	while occupied.any(func(other: Rect2): return other.intersects(box)):
		box.position.y-=box.size.y
	position=anchor+parent.global_basis.inverse()*up*((point.y-box.get_center().y)/pixels_per_meter)
	occupied.append(box)
