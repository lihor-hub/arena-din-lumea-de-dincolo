extends SceneTree

const Campaign = preload('res://campaign.gd')
const Journey = preload('res://journey.gd')
const Face = preload('res://expression.gd')
const Fighter = preload('res://fighter.gd')
const Outfit = preload('res://outfit.gd')
const DIR := 'user://customization-test'
const SLOTS := [DIR+'/juramant.json',DIR+'/juramant-2.json',DIR+'/juramant-3.json']
const LOOK_KEYS := ['coat','hair','skin','face_shape','hair_shape','beard_shape','cap_visible','mantle_visible']

var game := Campaign.new()
var checks := 0
var failures := 0
var captures := ''

func _initialize() -> void:
	call_deferred('run')

func check(ok: bool, label: String) -> void:
	checks+=1
	print(('PASS ' if ok else 'FAIL ')+label)
	if not ok: failures+=1

func mouse(at: Vector2, button: MouseButton, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position=root.get_stretch_transform()*at
	event.global_position=event.position
	event.button_index=button
	event.pressed=down
	if down and button==MOUSE_BUTTON_LEFT: event.button_mask=MOUSE_BUTTON_MASK_LEFT
	root.push_input(event)

func click(target: Control) -> void:
	var at := target.get_global_rect().get_center()
	var move := InputEventMouseMotion.new()
	move.position=root.get_stretch_transform()*at
	move.global_position=move.position
	root.push_input(move)
	mouse(at,MOUSE_BUTTON_LEFT,true)
	mouse(at,MOUSE_BUTTON_LEFT,false)

func shot(label: String) -> void:
	if captures.is_empty(): return
	for i in 3:
		await process_frame
		await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	check(image.get_size()==root.size and image.save_png(captures.path_join(label+'.png'))==OK,'capture '+label)

func weight(face: MeshInstance3D, channel: String) -> float:
	var index := face.find_blend_shape_by_name(channel)
	return face.get_blend_shape_value(index) if index>=0 else -1.0

func appearance(body: Node3D, scene: String) -> void:
	var driver := Face.attach(body)
	if driver==null:
		check(false,scene+' face driver')
		return
	var face := driver.face
	var kit := face.get_node_or_null('TomaGroom')
	check(weight(face,'ChipLat')==1.0 and weight(face,'CapOff')==1.0,scene+' sculpt and cap')
	check(kit!=null and kit.find_child('HairTied',true,false).visible,scene+' tied hair')
	check(driver.beard!=null and driver.beard.name=='BeardFull' and driver.beard.visible,scene+' full beard')
	check(not body.scarf.visible,scene+' mantle choice')
	var groom_dyed := false
	var skin_dyed := false
	for i in face.mesh.get_surface_count():
		var material := face.mesh.surface_get_material(i)
		if material.resource_name=='Copper skin':
			skin_dyed=face.get_surface_override_material(i).albedo_color.is_equal_approx(Color(Outfit.FEATURES['Copper skin'][1]))
		if material.resource_name=='Black walnut hair' and driver.beard:
			for j in driver.beard.mesh.get_surface_count():
				if driver.beard.mesh.surface_get_material(j).resource_name.get_slice('.',0)=='Black walnut hair':
					groom_dyed=driver.beard.get_surface_override_material(j)==face.get_surface_override_material(i)
	check(skin_dyed and groom_dyed,scene+' live complexion and groom dye')
	check(body.scarf.material_override.get_shader_parameter('cloth')==Color(Outfit.COATS[2]),scene+' coat dye')

func options(editor) -> void:
	editor.change('face_shape','lat')
	editor.change('hair_shape','prins')
	editor.change('beard_shape','deasa')
	editor.change('hair',2)
	editor.change('skin',1)
	editor.change('cap_visible',false)
	editor.change('mantle_visible',false)
	editor.change('coat',2)

func identity(data: Dictionary) -> Dictionary:
	var result := data.duplicate(true)
	for key in LOOK_KEYS: result.erase(key)
	return result

func run() -> void:
	if not OS.get_cmdline_user_args().is_empty(): captures=OS.get_cmdline_user_args()[0]
	if not captures.is_empty(): DirAccess.make_dir_recursive_absolute(captures)
	DirAccess.make_dir_recursive_absolute(DIR)
	for i in SLOTS.size():
		var fixture := Journey.new()
		fixture.create(['Mara','Rareș','Toma'][i],i,i)
		fixture.data.erase('hair')
		fixture.data.erase('skin')
		fixture.data.erase('dyes')
		check(fixture.save(Journey.START,SLOTS[i]),'write old-format slot %d'%(i+1))
	var first := FileAccess.get_file_as_string(SLOTS[0])
	var third := FileAccess.get_file_as_string(SLOTS[2])
	var old := Journey.new()
	check(old.resume(SLOTS[1]) and old.data.hair==0 and old.data.skin==0 and not old.data.has('face_shape'),'old save defaults')
	game.slot=SLOTS[1]
	root.add_child(game)
	game.muted=true
	game._apply_mute()
	game.free_cursor=true
	check(game.has_save and game.story.data.name=='Rareș','campaign loads selected slot')
	await shot('01-old-portrait')
	var original := FileAccess.get_file_as_string(SLOTS[1])
	game._create()
	game._appearance_editor().change('style',2)
	game._cancel_creation()
	check(game.mode=='title' and game.story.data.style==1 and FileAccess.get_file_as_string(SLOTS[1])==original,'cancelled creation leaves occupied slot intact')
	game._create()
	var editor := game._appearance_editor()
	await process_frame
	check(editor.get_global_rect().end==Vector2(1280,720),'creator fits the logical viewport')
	if DisplayServer.get_name()!='headless':
		click(editor.selectors.style.next)
		check(editor.draft.style==1,'mouse changes class')
		click(editor.swatches[2])
		check(editor.draft.coat==2,'mouse chooses coat swatch')
		editor.change('coat',0)
	editor.change('style',1)
	editor.name_field.text='Rareș de la Izvor'
	editor.name_field.text_changed.emit(editor.name_field.text)
	await shot('02-creator-full')
	var heading: float=editor.studio.heading
	var pos := Vector2(876,349)
	mouse(pos,MOUSE_BUTTON_LEFT,true)
	var drag := InputEventMouseMotion.new()
	drag.position=root.get_stretch_transform()*(pos+Vector2(145,20))
	drag.relative=root.get_stretch_transform().basis_xform(Vector2(145,20))
	drag.button_mask=MOUSE_BUTTON_MASK_LEFT
	root.push_input(drag)
	mouse(pos+Vector2(145,20),MOUSE_BUTTON_LEFT,false)
	check(absf(angle_difference(heading,editor.studio.heading))>.2,'mouse drags portrait')
	mouse(pos,MOUSE_BUTTON_WHEEL_UP,true)
	check(editor.studio.zoom>0,'wheel zooms portrait')
	var zoom: float=editor.studio.zoom
	var pinch := InputEventMagnifyGesture.new()
	pinch.position=root.get_stretch_transform()*pos
	pinch.factor=1.2
	root.push_input(pinch)
	check(editor.studio.zoom>zoom,'trackpad magnify reaches portrait')
	editor.studio.turn(heading-editor.studio.heading)
	options(editor)
	editor._frame_view(true)
	appearance(editor.studio.model.body,'creator')
	await shot('03-creator-face')
	game._begin()
	check(game.mode=='walk' and game.story.data.name=='Rareș de la Izvor' and game.story.data.style==1,'creator starts chosen identity')
	game.valley.set_physics_process(false)
	appearance(game.valley.hero.body,'valley')
	await shot('04-valley')
	var reload := Journey.new()
	check(reload.resume(SLOTS[1]) and reload.data.hair_shape=='prins' and reload.data.mantle_visible==false,'creator save round trip')
	check(FileAccess.get_file_as_string(SLOTS[0])==first and FileAccess.get_file_as_string(SLOTS[2])==third,'creation isolates the other two slots')

	# Use the Arcaș at the first story duel, already beyond the Sânziene prologue.
	game.story.data.eve=Journey.Midsummer.STEPS.size()
	game.story.data.vow=1
	game.story.data.q=1
	game.story.data.arc=Journey.Threads.ARCS.get(1,[]).size()
	game.story.data.dyes=1
	check(Journey.valid(game.story.data),'wardrobe fixture has a valid quest and inventory record')
	game.valley.set_task(game.story)
	game._inventory()
	if DisplayServer.get_name()=='headless':
		game._restyle()
	else:
		await process_frame
		for button in game.ui.actions:
			if button.text.begins_with('Garderobă'):
				click(button)
				break
		check(game.mode=='restyle','mouse opens wardrobe through equipment')
		if game.mode!='restyle': game._restyle()
	editor=game._appearance_editor()
	check(editor.name_field==null and not editor.selectors.has('style'),'wardrobe exposes cosmetics only')
	check(editor.swatches.has(4) and not editor.swatches.has(5),'wardrobe respects unlocked dyes')
	var pose := game.saved_pose
	var saved := game.story.data.duplicate(true)
	var disk := FileAccess.get_file_as_string(SLOTS[1])
	editor.change('hair_shape','scurt')
	editor.change('cap_visible',true)
	check(game.story.data==saved and FileAccess.get_file_as_string(SLOTS[1])==disk,'preview does not mutate live data or disk')
	var esc := InputEventKey.new()
	esc.keycode=KEY_ESCAPE
	esc.pressed=true
	root.push_input(esc)
	check(game.mode=='inventory' and game.story.data==saved,'Escape discards draft and returns to equipment')
	game._restyle()
	editor=game._appearance_editor()
	editor.change('face_shape','ascutit')
	editor.change('beard_shape','cioc')
	editor.change('coat',4)
	editor._frame_view(false)
	await shot('05-wardrobe')
	game.slot=DIR+'/missing/subdir/save.json'
	game._save_appearance()
	check(game.mode=='restyle' and game.story.data==saved and not editor.message.text.is_empty(),'failed write rolls back and retains editable draft')
	game.slot=SLOTS[1]
	game._save_appearance()
	check(game.mode=='inventory' and game.story.data.face_shape=='ascutit' and game.story.data.coat==4,'retry applies alternate face and earned dye')
	check(reload.resume(SLOTS[1]),'restyled save reloads')
	var before := identity(game.story.data)
	var after := identity(reload.data)
	var changed := []
	for key in before:
		if JSON.stringify(before[key])!=JSON.stringify(after.get(key)): changed.append(key)
	check(changed.is_empty(),'restyle round trip preserves identity and progression '+str(changed))
	check(FileAccess.get_file_as_string(SLOTS[0])==first and FileAccess.get_file_as_string(SLOTS[2])==third,'restyling isolates the other two slots')
	game._restyle()
	options(game._appearance_editor())
	game._save_appearance()
	appearance(game.valley.hero.body,'equipment portrait')
	game._close_inventory()
	check(game.valley.hero.transform==pose,'wardrobe returns to exact world pose')

	game.valley.enter('toader')
	game._room()
	appearance(game.valley.hero.body,'interior')
	await shot('06-interior')
	game.valley.hero.position=Vector3(1.02,0,-1.62)
	game._dialogue(Journey.Tale.STEPS[0],false)
	check(game.valley.conversation.actor!=null,'indoor conversation stages speaker')
	appearance(game.valley.hero.body,'dialogue')
	await shot('07-dialogue')
	game._leave()

	game._draw_weapon()
	check(game.mode=='hunt' and game.valley.hunt.held.sword.get_node('Sword').visible,'hunt enters with visible sword')
	appearance(game.valley.hunt.held,'drawn sword')
	await shot('08-hunt-sword')
	game._abandon()

	game._fight()
	var duel=game.duel
	duel.set_physics_process(false)
	check(duel.hero.bow!=null and duel.hero.strike_cost.x==13.0,'duel retains Arcaș kit and stats')
	appearance(duel.hero,'duel')
	for i in 32:
		duel.simulate(1.0/120.0,0,Fighter.SHOT if i==0 else 0,false,0,0,false)
	check(duel.hero.bow.visible and duel.hero.state=='draw','Arcaș draws bow in customized costume')
	appearance(duel.hero,'drawn bow')
	await shot('09-duel-bow')
	game._after_duel(false)
	game._title()
	appearance(game.valley.hero.body,'loaded title')
	await shot('10-loaded-portrait')

	# Sparse legacy saves can be written again. Unknown cosmetics remain round-trippable.
	var legacy := Journey.new()
	check(legacy.resume(SLOTS[0]),'another legacy slot still loads')
	legacy.data.face_shape='viitor'
	var forged_draft := legacy.data.duplicate(true)
	forged_draft.merge({'name':'Alt erou','style':2,'q':19,'weapon':1,'skills':[3,3,3],'coat':6},true)
	check(legacy.save_appearance(forged_draft,Journey.START,SLOTS[0]),'legacy slot re-saves')
	check(reload.resume(SLOTS[0]) and reload.data.face_shape=='viitor' and not reload.data.has('cap_visible'),'unknown cosmetic survives and missing keys stay optional')
	check(identity(reload.data)==identity(legacy.data) and reload.data.name=='Mara' and reload.data.style==0 and reload.data.q==0 and reload.data.weapon==0 and reload.data.skills==[0,0,0] and reload.data.coat==0,'save applies only permitted cosmetic changes')
	check(reload.resume(SLOTS[2]) and reload.data.style==2,'Descântător slot stays independent')
	root.remove_child(game)
	game.free()
	await process_frame
	print('Customization checks: %d, failures: %d'%[checks,failures])
	quit(failures)
