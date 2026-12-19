extends RefCounted

var cloth: MeshInstance3D
var material: ShaderMaterial
var previous_position := Vector3.ZERO
var previous_heading := Vector3.RIGHT
var air_velocity := Vector3.ZERO
var angular_velocity := 0.0
var hem := Vector3.ZERO
var hem_velocity := Vector3.ZERO
var gust_time := 0.0
var sampled := false

func bind(fighter: Node3D) -> void:
	cloth = fighter.get('scarf')
	material = cloth.material_override
	material.set_shader_parameter('shoulder_mantle',true)
	cloth.position = Vector3.ZERO
	cloth.extra_cull_margin = 1.5

func dress(style: int) -> void:
	material.set_shader_parameter('quiver',style == 1)

func update(fighter: Node3D, dt: float) -> void:
	cloth.rotation = Vector3.ZERO
	var at := fighter.global_position
	var heading := fighter.global_basis.x
	var movement := at-previous_position
	movement.y = 0.0
	if not sampled or movement.length()>dt*13.0+.12:
		air_velocity = Vector3.ZERO
		angular_velocity = 0.0
		hem = Vector3.ZERO
		hem_velocity = Vector3.ZERO
		sampled = true
	elif dt>0.0:
		gust_time += dt
		# Average samples before clamping. Physics can tick less often than rendering.
		var sample_weight := 1.0-exp(-dt*22.0)
		air_velocity = air_velocity.lerp(-movement/dt,sample_weight)
		var heading_change := previous_heading.signed_angle_to(heading,Vector3.UP)
		angular_velocity = lerpf(angular_velocity,heading_change/dt,sample_weight)
		var wind := Vector3(.43*sin(1.27*gust_time),0,.38+.39*sin(.71*gust_time))
		var local_flow := cloth.global_basis.inverse()*(air_velocity+wind)
		var target := Vector3(clampf(-local_flow.x*.052,0,.33),
			clampf(-local_flow.x*.023,0,.14),
			clampf(local_flow.z*.045+angular_velocity*.026,-.16,.16))
		# Critically damped under a held input. The shoulders move now, the hem follows.
		const RESPONSE := 8.0
		var error := hem-target
		var rate := hem_velocity+RESPONSE*error
		var decay := exp(-RESPONSE*dt)
		hem = target+(error+rate*dt)*decay
		hem_velocity = (hem_velocity-RESPONSE*rate*dt)*decay
	previous_position = at
	previous_heading = heading
	material.set_shader_parameter('hem_motion',hem)
	material.set_shader_parameter('cloth_time',gust_time)
