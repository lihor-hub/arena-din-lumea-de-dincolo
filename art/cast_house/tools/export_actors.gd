extends SceneTree
## Builds the seven target actors exactly as gameplay dresses them and exports
## each to GLB (base + CastHouseOverlay layers) with socket transforms as JSON.
## usage: godot --headless --path <proj> --script export_actors.gd -- <outdir>
const Folk = preload("res://folk.gd")
const Tailor = preload("res://tailor.gd")
const CastHouse = preload("res://atelier/cast_house/layers.gd")

func _init() -> void:
	call_deferred("_run")

func _sockets(a) -> Dictionary:
	return {"head": a.head, "torso": a.torso, "hips": a.hips,
		"upper_r": a.arms[1], "elbow_r": a.elbows[1], "wrist_r": a.wrists[1],
		"upper_l": a.arms[0], "elbow_l": a.elbows[0], "wrist_l": a.wrists[0]}

func _xf(t: Transform3D) -> Array:
	var b := t.basis
	return [b.x.x, b.x.y, b.x.z, b.y.x, b.y.y, b.y.z, b.z.x, b.z.y, b.z.z, t.origin.x, t.origin.y, t.origin.z]

var times := [0.0]

func _dump(out: String, label: String, actor: Node3D, cid := "", form := "") -> void:
	root.add_child(actor)
	if cid != "": CastHouse.folk(actor, cid, form)
	actor.set_process(false)  # time is stepped explicitly below
	for i in 3: await process_frame
	var now := 0.0
	for t in times:
		while now < float(t) - 0.001:
			actor._process(0.05); now += 0.05
		await _snap(out, label if times.size() == 1 else "%s@%.1f" % [label, t], actor)
	actor.queue_free()
	await process_frame

func _snap(out: String, label: String, actor: Node3D) -> void:
	# Tag every mesh by socket + layer so Blender can split them
	var info := {"sockets": {}, "meshes": []}
	var inv := actor.global_transform.affine_inverse()
	var socks := _sockets(actor)
	for s in socks:
		info.sockets[s] = _xf(inv * (socks[s] as Node3D).global_transform)
	var k := 0
	for n in actor.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if not mi.is_visible_in_tree() or mi.mesh == null: continue
		var overlay := false
		var p: Node = mi
		while p and p != actor:
			if p.name == "CastHouseOverlay": overlay = true
			p = p.get_parent()
		var sock := ""
		p = mi
		while p and p != actor and sock == "":
			for s in socks:
				if socks[s] == p: sock = s
			p = p.get_parent()
		var nm := "%s|%s|%s|%d" % ["OV" if overlay else "BASE", sock, mi.name, k]
		k += 1
		info.meshes.append({"name": nm, "xf": _xf(inv * mi.global_transform)})
		mi.set_meta("geo_name", nm.replace("|", "__"))
	# Raw triangle soup per mesh in actor space (exact runtime geometry)
	var geo := {}
	var mis := actor.find_children("*", "MeshInstance3D", true, false)
	for n in mis:
		var mi := n as MeshInstance3D
		if not mi.is_visible_in_tree() or mi.mesh == null: continue
		var xf := inv * mi.global_transform
		var vs := PackedFloat32Array(); var ix := PackedInt32Array(); var base := 0
		for si in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(si)
			var pv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			for q in pv:
				var w := xf * q
				vs.append(w.x); vs.append(w.y); vs.append(w.z)
			var idx = arr[Mesh.ARRAY_INDEX]
			if idx == null or (idx as PackedInt32Array).is_empty():
				for i in pv.size(): ix.append(base + i)
			else:
				for i in idx: ix.append(base + i)
			base += pv.size()
		geo[String(mi.get_meta("geo_name", mi.name))] = {"v": Array(vs), "i": Array(ix)}
	var g := FileAccess.open(out + "/" + label + ".geo.json", FileAccess.WRITE)
	g.store_string(JSON.stringify(geo))
	var f := FileAccess.open(out + "/" + label + ".json", FileAccess.WRITE)
	f.store_string(JSON.stringify(info, " "))
	print("EXPORTED ", label, " meshes=", geo.size())

func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	if OS.get_cmdline_user_args().size() > 1: times = Array(OS.get_cmdline_user_args()[1].split(",")).map(func(x): return float(x))
	var CourtActor = load("res://regions/court/people/actor.gd")
	var CourtProfiles = load("res://regions/court/people/profiles.gd")
	var c1 = CourtActor.new(); c1.dress("Costea", CourtProfiles.PROFILES["Costea"], {"decisions": {"15": 0}})
	await _dump(out, "costea_custody", c1, "costea", "court")
	var c2 = CourtActor.new(); c2.dress("Costea", CourtProfiles.PROFILES["Costea"], {"decisions": {"15": 1}})
	await _dump(out, "costea_free", c2, "costea", "court")
	var toma = load("res://regions/beyond/people/actor.gd").new(); toma.dress("Toma", {})
	await _dump(out, "toma", toma, "toma", "beyond")
	var GP = load("res://regions/glass/people/profiles.gd")
	var gav = load("res://regions/glass/people/actor.gd").new(); gav.dress(GP.RESCUED, {})
	await _dump(out, "gavril", gav, "gavril", "glass")
	var CP = load("res://regions/copper/people/profiles.gd")
	var ser = load("res://regions/copper/people/actor.gd").new(); ser.dress(CP.SERBAN, {})
	await _dump(out, "serban", ser, "serban", "copper")
	for form in ["vale", "interior"]:
		var radu = Folk.new(); radu.build("boyar"); Tailor.fit(radu)
		await _dump(out, "radu_" + form, radu, "radu", form)
	var lg = Folk.new(); lg.build("logofat"); Tailor.fit(lg)
	await _dump(out, "logofat", lg, "logofat", "interior")
	quit(0)
