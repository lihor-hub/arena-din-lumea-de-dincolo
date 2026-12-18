extends RefCounted

const Arsenal=preload('res://arsenal.gd')
const Smith=preload('res://smith.gd')
const Journey=preload('res://journey.gd')

static func weapons(g,i:int) -> void:
	g._screen('weapons')
	var ui=g.ui
	var d:Dictionary=g.story.data
	var owned:bool=bool(d.forged & (1<<i))
	ui.open_panel('Arme','Fier pentru făurit   ·   %d'%Smith.iron(d))
	for j in Smith.NAMES.size():
		var status:String='Purtată' if j==d.arm else ('În traistă' if d.forged & (1<<j) else '%d fier'%Smith.COST[j])
		ui.button(Smith.NAMES[j]+'   ·   '+status,91,166+j*62,456,weapons.bind(g,j),i==j)
	ui.text('Primești fier pe drum și la fiecare vânătoare. La fierăria lui Manea (F) îl poți preface în arme. Oțelul cumpărat întărește orice armă.',91,477,456,92,17,ui.FADED)
	ui.button('Înapoi',91,583,456,g._back_to_gear)
	ui.box(625,53,605,602,Color('151524f7'))
	ui.text(Smith.NAMES[i],649,73,556,45,32,ui.GOLD,true,true)
	ui.text('De la mâner la vârf   ·   %d cm'%roundi(100*Arsenal.LENGTHS[i]),650,121,556,28,17,ui.FADED,false,true)
	_show_weapon(g,i)
	ui.text(Smith.NOTES[i],670,440,515,102,19,ui.BONE,false,true)
	var label:='Echipează' if owned else ('Făurește și echipează' if g.forging else 'Se făurește la Manea')
	var button=ui.button('Echipată' if d.arm==i else label,695,568,460,_choose.bind(g,i),true)
	button.disabled=d.arm==i or (not owned and (not g.forging or Smith.iron(d)<Smith.COST[i]))

static func _show_weapon(g,i:int) -> void:
	var pane:=SubViewportContainer.new()
	pane.mouse_filter=Control.MOUSE_FILTER_IGNORE
	g.ui.put(pane,645,152,565,282)
	var view:=SubViewport.new()
	view.size=Vector2i(565,282)
	view.transparent_bg=true
	view.own_world_3d=true
	pane.add_child(view)
	var camera:=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.position.z=3
	view.add_child(camera)
	var pivot:=Node3D.new()
	view.add_child(pivot)
	pivot.rotation.z=-1.24
	var spindle:=Node3D.new()
	pivot.add_child(spindle)
	var item:=Arsenal.preview(i)
	if not item:
		var original:MeshInstance3D=g.valley.hero.body.sword.get_node('Sword')
		item=MeshInstance3D.new()
		item.mesh=original.mesh
		item.transform=original.transform
	spindle.add_child(item)
	var bounds:=item.transform*item.get_aabb()
	camera.size=maxf(.67,bounds.size.y*.61)
	item.position-=bounds.get_center()
	for side in [-1,1]:
		var key:=DirectionalLight3D.new()
		key.rotation=Vector3(-.6*side,.7*side,0)
		key.light_color=Color('ffda99') if side==1 else Color('a3d8ff')
		key.light_energy=1.6
		view.add_child(key)
	var spin:=pivot.create_tween().set_loops()
	spin.tween_property(spindle,'rotation:y',TAU,11.0).from(0.0)

static func _choose(g,i:int) -> void:
	if not Smith.choose(g.story.data,i,g.forging): return
	g.audio.cue('coin')
	preload('res://outfit.gd').equip_arm(g.valley.hero.body,g.story.data)
	weapons(g,i)
	if not g.story.save(g.saved_pose.origin,g.slot): g.ui.text('Nu am putut salva.',650,527,540,36,17,g.ui.GOLD,false,true)

static func skills(g) -> void:
	g._screen('skills')
	var ui=g.ui
	var d:Dictionary=g.story.data
	var xp:=Journey.experience(d)
	var left:=Smith.points(d,xp)
	ui.box(49,51,1182,611,Color('151324f9'))
	ui.text('Învățăturile drumului',80,72,1120,66,39,ui.GOLD,true,true)
	ui.text('%d XP    ·    Puncte libere: %d    ·    Un punct la fiecare 45 XP, până la șapte.'%[xp,left],80,139,1120,45,20,ui.BONE,false,true)
	for branch in 3:
		var x:=78+branch*380
		var rank:int=d.skills[branch]
		ui.text(Smith.BRANCHES[branch]+'    %d / 3'%rank,x,204,355,50,27,ui.GOLD,true,true)
		for level in 3:
			var learned:=level<rank
			ui.box(x,267+level*67,355,56,Color('234447') if learned else Color('282238'))
			ui.text(Smith.TRAINING[branch][level],x+5,267+level*67,345,56,16,ui.AQUA if learned else ui.BONE,false,true)
		var b=ui.button('Învață' if rank<3 else 'Desăvârșit',x,475,355,_learn.bind(g,branch),true)
		b.disabled=left<=0 or rank>=3
	ui.button('Împarte din nou punctele',271,573,365,_learn.bind(g,-1))
	ui.button('Înapoi',654,573,355,g._back_to_gear)

static func _learn(g,branch:int) -> void:
	var d:Dictionary=g.story.data
	if branch==-1: d.skills=[0,0,0]
	elif Smith.points(d,Journey.experience(d))>0 and d.skills[branch]<3: d.skills[branch]+=1
	else: return
	g.audio.cue('select')
	skills(g)
	if not g.story.save(g.saved_pose.origin,g.slot): g.ui.text('Nu am putut salva.',80,531,1120,36,17,g.ui.GOLD,false,true)
