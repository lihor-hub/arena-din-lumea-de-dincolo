extends SceneTree

# godot --headless --path godot --script res://folk/test_folk.gd
const Folk = preload('res://folk.gd')
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, role: String, message: String) -> void:
	if ok: return
	failures += 1
	push_error('%s: %s' % [role,message])

func _run() -> void:
	var roles := {'mill':'sieve','spring':'flask','shrine':'crook','watch':'lantern'}
	for role: String in roles:
		var folk := Folk.new()
		root.add_child(folk)
		folk.build(role)
		folk.set_process(false)
		_check(folk.id == role and folk.look.prop == roles[role],role,'role falls back to another costume')
		_check(folk.eyes.size() == 2 and folk.prop.get_child_count() > 0,role,'missing eyes or prop')
		folk._process(.15)
		var idle := folk.prop.global_transform
		folk.react(true)
		for i in 12: folk._process(.06)
		_check(folk.warmth > .99 and not idle.is_equal_approx(folk.prop.global_transform),role,'prop does not respond to approach')
		folk.react(false)
		for i in 12: folk._process(.06)
		_check(is_zero_approx(folk.warmth),role,'does not return to idle')
		folk.free()
	if failures == 0: print('PASS: Four folk costumes, props and approach reactions')
	quit(1 if failures else 0)
