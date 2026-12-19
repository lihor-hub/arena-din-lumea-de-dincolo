extends "res://campaign.gd"
## Substitute this script in campaign.tscn only in the private QA export.

var qa_callback: JavaScriptObject

func _ready() -> void:
	super._ready()
	if not OS.has_feature('web'): return
	qa_callback=JavaScriptBridge.create_callback(_probe)
	JavaScriptBridge.get_interface('window').arenaQA=qa_callback

func _process(dt: float) -> void:
	super._process(dt)
	if not OS.has_feature('web'): return
	var hunt:=valley.hunt
	var state:=JSON.stringify({
		'mode':mode,'yaw':valley.yaw,'zoom':valley.zoom,'position':valley.hero.position,
		'guard':hunt.controls.mouse_guard,'fighter':hunt.held.state if hunt.held else '',
		'free':free_cursor,'muted':muted,
	})
	JavaScriptBridge.eval('window.qaState = '+state)

func _probe(args: Array) -> void:
	match args[0]:
		'hunt':
			if valley.hunt.set_drawn(true,story.data): _hunt_screen()
		'pan':
			var event:=InputEventPanGesture.new()
			event.position=get_viewport().get_mouse_position()
			event.delta=Vector2(args[1],args[2])
			Input.parse_input_event(event)
