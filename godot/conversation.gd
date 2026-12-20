extends RefCounted

const Shot = preload('res://acting/shot.gd')
const HeroPerformance = preload('res://acting/hero_performance.gd')
const Folk = preload('res://folk.gd')
const Voice = preload('res://voice.gd')
const NAMES := {'Mărioara':'child','Bătrânul clopotar':'villager','Fierarul Manea':'forge','Ilinca':'ilinca','Judele Toader':'toader','Boierul Radu':'manor','Voievodul Mircea':'fort',
	'Morărița Safta':'mill','Vraciul Neagu':'spring','Păstorița Ana':'shrine','Străjerul Dinu':'watch',
	'Ciobănița Stana':'sheep','Pustnicul Onufrie':'hermit','Stareța Irina':'abbey',
	'Vătaful Costea':'costea','Grăjdarul conacului':'villager','Sânziana':'bells_sanziana','Vânătorul Petru':'lodge',
	'Dochia, țesătoarea':'hamlet','Sima, negustorul':'market','Oprea, străjerul':'bailey',
	'Ileana Ielelor':'dance','Luca':'luca','Ionuț, ucenicul morii':'ionut',
	'Grigore, grăjdarul':'calare_grajd'}

var actor: Node3D
var _partner: Folk
var _hero: HeroPerformance
var _was_speaking := false
var _heard := 0.0
var _staged := false
var _shot := {}
var _elapsed := 0.0
var _camera: Transform3D
var _hero_visible := true
var _body_visible := true
var _marker_visible := true
var _world_active := false
var _partner_yaw := 0.0

func begin(world, speaker: String, site: String) -> void:
	var role := Voice.role(speaker)
	if role.is_empty():
		finish(world)
		return
	var candidate: Node3D
	if world.region or world.room:
		var cast: Dictionary=world.region.people if world.region else world.residents
		candidate=cast.get(speaker)
		if not candidate:
			for caption in cast:
				if Voice.role(caption)==role:
					candidate=cast[caption]
					break
	elif role=='Mihai' and 'legend' in world:
		candidate=world.legend.mihai
	else:
		# An offstage person or a sign never borrows the actor stationed at the site.
		var key: String=NAMES.get(role,'')
		if role=='Străjerul Dinu' and site=='ruts': key='sanziana_father'
		candidate=world.villagers.get(key)
	begin_actor(world,candidate)

# Personal pages can pass the actual cast member even when their caption is an alias.
func begin_actor(world, candidate: Node3D) -> void:
	_begin(world,candidate as Folk,false)

# Only call for a hero line already present in the authored exchange.
func begin_hero(world, listener: Node3D) -> void:
	_begin(world,listener as Folk,true)

func _begin(world, partner: Folk, hero_line: bool) -> void:
	finish(world)
	if not is_instance_valid(partner) or not partner.is_visible_in_tree() or partner.get_tree().paused: return
	if not world.room and partner.global_position.distance_to(world.hero.global_position)>5.0: return
	if hero_line and not ('head' in world.hero.body): return
	_staged = true
	_camera = world.lens.global_transform
	_hero_visible = world.hero.visible
	_body_visible = world.hero.body.visible
	_marker_visible = world.marker.visible
	if 'active' in world:
		_world_active = world.active
		world.active = false
	_partner = partner
	_partner_yaw = partner.rotation.y
	actor = partner
	if 'head' in world.hero.body:
		_hero = HeroPerformance.new()
		world.hero.add_child(_hero)
		_hero.bind(world.hero)
		if hero_line: actor = _hero
	var hero_eyes: Vector3 = world.hero.global_position+Vector3.UP*1.65
	if _hero: hero_eyes = _hero.head.to_global(Vector3(.11,.12,0))
	var toward: Vector3 = hero_eyes-partner.global_position
	toward.y = 0.0
	if toward.length_squared()<.04: toward = partner.global_basis.z
	toward = toward.normalized()
	partner.listen_to(hero_eyes)
	var eyes := partner.eye_position()
	var distance := 1.48 if partner.look.get('kid',false) else 1.80
	if partner.look.hat in ['caciula','boyar','hunter','helm']: distance += .17
	if hero_line:
		_shot = Shot.find(world,hero_eyes,world.hero.global_basis.x.normalized(),1.72,world.hero)
	else:
		_shot = Shot.find(world,eyes,toward,distance,partner)
		# Keep the eyeline on the player while opening the body a little to the lens.
		var facing: Vector3 = toward.lerp(_shot.direction,.30).normalized() if not _shot.is_empty() else toward
		partner.global_rotation.y = atan2(facing.x,facing.z)
	if not _shot.is_empty():
		world.marker.hide()
		if hero_line or not Shot.hero_blocks(world.hero,eyes,_shot.origin):
			if _hero_visible: world.hero.body.show()
		else: world.hero.hide()
		update(world.lens,0.0)

func update(lens: Camera3D, dt: float) -> void:
	if not _staged or lens.get_tree().paused or not is_instance_valid(_partner): return
	if _hero:
		if _partner.speaking: _heard += dt
		var acknowledge := _was_speaking and not _partner.speaking and _heard>.24
		if not _partner.speaking: _heard = 0.0
		_was_speaking = _partner.speaking
		_hero.look_toward(_partner.eye_position(),acknowledge,dt)
	if _shot.is_empty(): return
	_elapsed += dt
	lens.global_position = _shot.origin.lerp(_shot.focus,.065*(1.0-exp(-_elapsed*.87)))
	lens.look_at(_shot.focus)

func finish(world) -> void:
	if not _staged: return
	if is_instance_valid(_partner):
		_partner.speak(false)
		_partner.end_listening()
		_partner.rotation.y = _partner_yaw
	if is_instance_valid(_hero):
		_hero.speak(false)
		_hero.restore()
		_hero.free()
	actor = null
	_partner = null
	_hero = null
	_staged = false
	_shot.clear()
	_elapsed = 0.0
	_heard = 0.0
	_was_speaking = false
	world.hero.visible = _hero_visible
	world.hero.body.visible = _body_visible
	world.marker.visible = _marker_visible
	world.lens.global_transform = _camera
	if 'active' in world: world.active = _world_active
