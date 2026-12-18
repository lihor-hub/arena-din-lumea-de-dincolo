extends Node3D

const Fighter = preload('res://fighter.gd')
const Bridge = preload('res://bridge.gd')
const F = preload('res://form.gd')
const MIN_SPACE := 1.17
const BLADE_RADIUS := .034
var hero: Fighter
var foe: Fighter
var camera := Camera3D.new()
var finished := false
var ai_time := 0.0
var ai_mode := 0
var attack_number := 0
var queued := 0
var banner := Label.new()
var guide := Label.new()
var challenge := Label.new()
var marks: Array[Polygon2D] = []
var elapsed := 0.0

func _ready() -> void:
	add_child(Bridge.new())
	add_child(camera)
	camera.fov=42
	_interface()
	restart()
	challenge.show()
	guide.text = 'ENTER   •   Începe duelul'

func restart() -> void:
	for old in [hero,foe]:
		if old: old.queue_free()
	hero = Fighter.new()
	foe = Fighter.new()
	add_child(hero)
	add_child(foe)
	hero.position.x = -1.87
	foe.position.x = 1.87
	hero.build(false)
	foe.build(true)
	challenge.hide()
	finished = false
	ai_time = 1.12
	attack_number = 0
	ai_mode = 0
	queued = 0
	elapsed = 0
	banner.text = ''
	_show_controls()
	_health()
	_camera(1)

func _show_controls() -> void:
	guide.text = 'A / D   •   Pași        J   •   Tăietură        K   •   Lovitură grea        L   •   Gardă'

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo(): return
	if challenge.visible:
		if event.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
			challenge.hide()
			_show_controls()
		return
	if finished:
		if event.keycode == KEY_R: restart()
	elif hero.state in ['ready','guard']:
		if event.keycode == KEY_J: queued = Fighter.QUICK
		if event.keycode == KEY_K: queued = Fighter.COMMITTED

func _physics_process(dt: float) -> void:
	if challenge.visible:
		hero.pose(dt)
		foe.pose(dt)
		return
	var step := float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	var command := queued
	queued = 0
	var ai := _opponent(dt)
	simulate(dt,step,command,Input.is_key_pressed(KEY_L),ai.x,ai.y,ai.z==1)
	_camera(dt)

# Only spacing, its own state and its own timer inform the zmeu's decisions.
func _opponent(dt: float) -> Vector3i:
	if finished or foe.state not in ['guard','ready']: return Vector3i.ZERO
	ai_time -= dt
	var distance := foe.position.x-hero.position.x
	if ai_time>0: return Vector3i(0,0,ai_mode)
	if distance>2.04:
		ai_mode = 0
		return Vector3i(-1,0,0)
	if ai_mode==0 and attack_number%3==1:
		ai_mode = 1
		ai_time = .48
		return Vector3i(0,0,1)
	ai_mode = 0
	attack_number += 1
	ai_time = .27 if attack_number%3 else .54
	return Vector3i(0,Fighter.COMMITTED if attack_number%2 else Fighter.QUICK,0)

func simulate(dt: float, move: float, strike: int, guard: bool, rival_move: float, rival_strike: int, rival_guard: bool) -> void:
	elapsed += dt
	if finished:
		for f in [hero,foe]:
			f.clock += dt
			f.pose(dt)
		if elapsed > .8:
			banner.text = 'Amândoi ați căzut' if not hero.hp and not foe.hp else ('Victorie!' if hero.hp else 'Ai fost învins')
			guide.text = 'Luca e liber.    •    R   Reia duelul' if hero.hp else 'R   •   Încearcă din nou'
		return
	hero.update(dt,move,strike,guard)
	foe.update(dt,rival_move,rival_strike,rival_guard)
	var overlap := MIN_SPACE-(foe.position.x-hero.position.x)
	if overlap>0:
		var closing := maxf(hero.speed,0)+maxf(-foe.speed,0)
		var share := maxf(hero.speed,0)/closing if closing>0 else .5
		hero.position.x -= overlap*share
		foe.position.x += overlap*(1-share)
	hero.pose(dt)
	foe.pose(dt)
	# Evaluate both trajectories before reacting: a simultaneous cut can be a draw.
	var first := contact(hero,foe)
	var second := contact(foe,hero)
	if first: resolve(hero,foe,first)
	if second: resolve(foe,hero,second)
	if not hero.hp or not foe.hp:
		finished = true
		elapsed = 0
		for f in [hero,foe]:
			f.begin('won' if f.hp else 'dead')

static func near_segment(a: Vector3,b: Vector3,c: Vector3,d: Vector3,r: float) -> Variant:
	var pair := Geometry3D.get_closest_points_between_segments(a,b,c,d)
	if pair[0].distance_squared_to(pair[1]) <= r*r: return pair[0]
	return null

# Sweep both moving segments. The maximum relative substep is smaller than the
# thinnest contact diameter, even during the middle of an overhead cut.
static func contact(a: Fighter, b: Fighter) -> Dictionary:
	if not a.live(): return {}
	var travel := maxf(a.last_edge[0].distance_to(a.edge[0]),a.last_edge[1].distance_to(a.edge[1]))
	var drift := 0.0
	for j in b.hurt.size(): drift = maxf(drift,b.last_hurt[j].distance_to(b.hurt[j]))
	if b.blocking():
		for j in 2: drift = maxf(drift,b.last_edge[j].distance_to(b.edge[j]))
	var count := maxi(1,ceili((travel+drift)/.025))
	for i in range(1,count+1):
		var t := float(i)/count
		var h := a.last_edge[0].lerp(a.edge[0],t)
		var p := a.last_edge[1].lerp(a.edge[1],t)
		if b.blocking():
			var block = near_segment(h,p,b.last_edge[0].lerp(b.edge[0],t),b.last_edge[1].lerp(b.edge[1],t),BLADE_RADIUS*2)
			if block != null: return {'at':block,'guard':true}
		for j in Fighter.RADII.size():
			var k := j*2
			var hit = near_segment(h,p,b.last_hurt[k].lerp(b.hurt[k],t),b.last_hurt[k+1].lerp(b.hurt[k+1],t),Fighter.RADII[j]+BLADE_RADIUS)
			if hit != null: return {'at':hit,'guard':false}
	return {}

func resolve(attacker: Fighter, defender: Fighter, hit: Dictionary) -> void:
	attacker.spent = true
	_sparks(hit.at,hit.guard)
	if hit.guard:
		defender.block_kick = 1
		attacker.begin('parried')
	else:
		defender.hp = maxi(0,defender.hp-attacker.attack)
		defender.begin('stun')
		_health()

func _camera(dt: float) -> void:
	var mid := (hero.position.x+foe.position.x)*.5
	var z := maxf(4.98,(foe.position.x-hero.position.x+2.55)/1.21)
	var target := Vector3(mid+.31,1.76,z)
	camera.position = camera.position.lerp(target,clampf(dt*9,0,1))
	camera.look_at(Vector3(camera.position.x-.31,1.33,0))

func _sparks(p: Vector3,blocked: bool) -> void:
	for i in 9:
		var angle := TAU*i/9
		var d := Vector3(cos(angle),sin(angle),.15)
		var spark := F.box(self,p,Vector3(.095,.018,.02),'ffe998' if blocked else 'ff614a',true)
		spark.rotation.z = angle
		var anim := spark.create_tween()
		anim.tween_property(spark,'position',p+d*(.25+.06*(i%4)),.16)
		anim.parallel().tween_property(spark,'scale',Vector3.ONE*.01,.18)
		anim.tween_callback(spark.queue_free)

func _label(canvas: CanvasLayer,l: Label, rect: Rect2, size: int,font_color: Color) -> void:
	canvas.add_child(l)
	l.position = rect.position
	l.size = rect.size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override('font_size',size)
	l.add_theme_color_override('font_color',font_color)
	l.add_theme_constant_override('outline_size',6)
	l.add_theme_color_override('font_outline_color',Color('211828'))

func _interface() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)
	var shade := ColorRect.new()
	shade.size = Vector2(1280,720)
	var ink := ShaderMaterial.new()
	ink.shader = Shader.new()
	ink.shader.code = '''shader_type canvas_item;
	void fragment(){
		vec2 uv=UV*2.0-1.0;
		float fade=0.46*smoothstep(0.44,1.9,dot(uv,uv));
		float border=0.39*smoothstep(0.74,1.0,abs(uv.y));
		COLOR=vec4(0.028,0.015,0.072,fade+border);
	}'''
	shade.material = ink
	canvas.add_child(shade)
	for i in 2:
		for side in [-1,1]:
			var rule := ColorRect.new()
			rule.color = Color('d49358')
			rule.size = Vector2(73,2)
			rule.position = Vector2(159+i*962+side*89-36,63)
			canvas.add_child(rule)
			var stud := ColorRect.new()
			stud.size = Vector2(8,8)
			stud.rotation = PI/4
			stud.position = Vector2(159+i*962+side*127,58)
			stud.color = Color('ffd590')
			canvas.add_child(stud)
		var nameplate := Label.new()
		nameplate.text = 'VOINICUL' if i==0 else 'ZMEUL CEL TÂNĂR'
		_label(canvas,nameplate,Rect2(34+i*962,18,250,42),22,Color('fff1d2'))
		for side in [-1,1]:
			var gem := Polygon2D.new()
			gem.polygon = PackedVector2Array([Vector2(0,-10),Vector2(11,0),Vector2(0,10),Vector2(-11,0)])
			gem.position = Vector2(159+i*962+side*19,64)
			gem.color = Color('ffce77')
			canvas.add_child(gem)
			var inset := Polygon2D.new()
			inset.polygon = gem.polygon
			inset.scale = Vector2.ONE*.8
			gem.add_child(inset)
			marks.append(inset)
	var place := Label.new()
	place.text = 'P O D U L    D E    P I A T R Ă'
	_label(canvas,place,Rect2(415,24,450,50),17,Color('ffda95'))
	_label(canvas,banner,Rect2(220,108,840,80),48,Color('fff0bd'))
	challenge.text = 'Zmeul cel Tânăr:  „Băiatul a văzut cine a trecut. Dacă-l vrei, încrucișăm fierul!”'
	_label(canvas,challenge,Rect2(20,620,1240,42),22,Color('ffedcb'))
	_label(canvas,guide,Rect2(20,663,1240,50),20,Color('ffcf82'))

func _health() -> void:
	for i in 2:
		var health := hero.hp if i==0 else foe.hp
		for j in 2:
			marks[2*i+j].color = Color('ff971c' if j<health else '23162c')
