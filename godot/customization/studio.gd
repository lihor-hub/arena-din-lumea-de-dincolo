extends TextureRect

const Traveler = preload('res://traveler.gd')
const Outfit = preload('res://outfit.gd')
const Form = preload('res://form.gd')

var model := Traveler.new()
var camera := Camera3D.new()
var heading := .38
var pitch := .10
var zoom := 0.0
var dragging := false
var motion := Vector2.ZERO

func build(data: Dictionary) -> void:
	expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	mouse_default_cursor_shape=Control.CURSOR_DRAG
	var stage := SubViewport.new()
	stage.size=Vector2i(size)
	stage.world_3d=World3D.new()
	stage.transparent_bg=true
	stage.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	add_child(stage)
	texture=stage.get_texture()
	var floor_set := Node3D.new()
	stage.add_child(floor_set)

	var sky := WorldEnvironment.new()
	sky.environment=Environment.new()
	sky.environment.background_mode=Environment.BG_COLOR
	sky.environment.background_color=Color('283638')
	sky.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_color=Color('bfced6')
	sky.environment.ambient_light_energy=.76
	stage.add_child(sky)
	_light(stage,Vector3(-34,-24,0),Color('ffe0bb'),.79,true)
	_light(stage,Vector3(-26,140,0),Color('a8dadd'),.58,false)
	_plinth(floor_set,-.145,.13,1.10,'262d30')
	_plinth(floor_set,-.074,.020,1.105,'8e6e47')
	_plinth(floor_set,-.043,.065,1.065,'515351')
	_plinth(floor_set,-.017,.020,1.0,'3e4746')
	stage.add_child(model)
	model.build(data)
	model.rotation.y=-.94
	model.walk(Vector3.ZERO,0)
	stage.add_child(camera)
	camera.fov=34
	camera.near=.04
	_aim()

func redress(data: Dictionary) -> void:
	Outfit.dress(model.body,data)

func frame(face: bool) -> void:
	zoom=1.0 if face else 0.0
	pitch=.02 if face else .10
	_aim()

func turn(amount: float) -> void:
	heading=wrapf(heading+amount,-PI,PI)
	_aim()

func dolly(amount: float) -> void:
	zoom=clampf(zoom+amount,-.22,1.12)
	_aim()

func _aim() -> void:
	var progress := clampf(zoom,0,1.12)
	var target := Vector3.UP*lerpf(1.02,1.61,progress)
	var distance := lerpf(4.05,1.62,zoom)
	camera.position=target+Vector3(sin(heading)*cos(pitch),sin(pitch),cos(heading)*cos(pitch))*distance
	camera.look_at(target)

func _process(dt: float) -> void:
	model.walk(Vector3.ZERO,dt)

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		dragging=false

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT:
				dragging=event.pressed
				motion=Vector2.ZERO
			MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN:
				if event.pressed:
					var direction := 1.0 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -1.0
					dolly(direction*.12*(event.factor if event.factor>0 else 1.0))
			_: return
	elif event is InputEventMouseMotion and dragging:
		motion+=event.relative
		if motion.length_squared()>=4.0:
			pitch=clampf(pitch+motion.y*.004,-.18,.44)
			turn(-motion.x*.008)
			motion=Vector2.ZERO
	elif event is InputEventMagnifyGesture:
		if event.factor>0.0: dolly(log(event.factor)*1.3)
	elif event is InputEventPanGesture:
		dolly(-event.delta.y*.09)
	else:
		return
	accept_event()

func _light(stage: Node, angles: Vector3, tint: Color, energy: float, shadow: bool) -> void:
	var light := DirectionalLight3D.new()
	light.rotation_degrees=angles
	light.light_color=tint
	light.light_energy=energy
	light.shadow_enabled=shadow
	light.directional_shadow_max_distance=12
	stage.add_child(light)

func _plinth(stage: Node3D, y: float, height: float, radius: float, tint: String) -> void:
	var stone := CylinderMesh.new()
	stone.height=height
	stone.top_radius=radius
	stone.bottom_radius=radius
	stone.radial_segments=64
	Form.mesh(stage,stone,Vector3.UP*y,tint)
