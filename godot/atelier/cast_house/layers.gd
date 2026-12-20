extends RefCounted
## Straturi vizuale locale, pe articulațiile existente, fără coliziuni.

const Index = preload("res://atelier/cast_house/index.gd")
const TAG := &"cast_house_layers"
const BOSS_KEYS := ["zmeu_tanar", "strigoi", "muma", "", "zgrip", "zmeu_batran"]

static func story(id: String) -> Dictionary:
	return Index.ROLES.get(id, {}).get("story", {})

static func _load_scene(entry: Variant) -> PackedScene:
	if entry is PackedScene: return entry
	if entry is String and not (entry as String).is_empty():
		return ResourceLoader.load(entry) as PackedScene
	return null

static func folk(actor, id: String, form: String) -> void:
	var sockets := {
		"head": actor.head, "torso": actor.torso, "hips": actor.hips,
		"upper_l": actor.arms[0], "upper_r": actor.arms[1],
		"elbow_l": actor.elbows[0], "elbow_r": actor.elbows[1],
		"wrist_l": actor.wrists[0], "wrist_r": actor.wrists[1],
		"ankle_l": actor.ankles[0], "ankle_r": actor.ankles[1],
	}
	_apply(actor, id, form, sockets, "folk")

static func fighter(actor, id: String, form: String) -> void:
	_apply(actor, id, form, {"head": actor.head, "chest": actor.chest,
		"upper_l": actor.arms[0], "upper_r": actor.arms[3],
		"elbow_l": actor.arms[1], "elbow_r": actor.arms[4],
		"ankle_l": actor.legs[2], "ankle_r": actor.legs[5]})

static func trace(id: String) -> Node3D:
	var asset := _load_scene(Index.ROLES.get(id, {}).get("visual", {}).get("trace", {}).get("ground"))
	return asset.instantiate() as Node3D if asset else null

static func _apply(actor: Node3D, id: String, form: String, sockets: Dictionary, fallback := "") -> void:
	var visual: Dictionary = Index.ROLES.get(id, {}).get("visual", {})
	var pieces: Dictionary = visual.get(fallback, {}).merged(visual.get(form, {}), true)
	var previous: Array = actor.get_meta(TAG, ["", "", []])
	if previous[0] == id and previous[1] == form: return
	for layer in previous[2]:
		if is_instance_valid(layer): layer.free()
	var mounted := []
	for socket in pieces:
		var parent: Node3D = sockets.get(socket)
		if not parent: continue
		var asset := _load_scene(pieces[socket])
		if not asset: continue
		var layer := asset.instantiate() as Node3D
		layer.name = "CastHouseOverlay"
		parent.add_child(layer)
		mounted.append(layer)
	if not mounted.is_empty() or actor.has_meta(TAG):
		actor.set_meta(TAG, [id, form, mounted])
