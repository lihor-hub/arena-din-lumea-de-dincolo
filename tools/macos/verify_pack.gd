extends SceneTree

var failures := 0
var assets := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1

func verify_files(source: String, folder: String, suffix: String) -> int:
	var count := 0
	for file in DirAccess.get_files_at(source.path_join(folder)):
		if file.ends_with(suffix):
			var path := folder.path_join(file)
			var packed := "res://" + path
			check(FileAccess.file_exists(packed) and FileAccess.get_sha256(packed) ==
					FileAccess.get_sha256(source.path_join(path)), "Missing or changed: " + packed)
			count += 1
	return count

func verify_assets(source: String, folder: String) -> void:
	var dir := source.path_join(folder)
	for file in DirAccess.get_files_at(dir):
		var path := "res://" + folder.path_join(file)
		if file.ends_with(".import"):
			var metadata := ConfigFile.new()
			var original := path.trim_suffix(".import")
			check(metadata.load(dir.path_join(file)) == OK, "Missing import metadata: " + original)
			var uid := ResourceUID.text_to_id(metadata.get_value("remap", "uid", ""))
			check(ResourceUID.has_id(uid) and ResourceUID.get_id_path(uid) == original,
					"Wrong packed UID for " + original)
			check(ResourceLoader.load(original) != null, "Cannot load " + original)
			assets += 1
		elif file.ends_with(".tscn"):
			check(ResourceLoader.load(path) is PackedScene, "Cannot load " + path)
			assets += 1
	for child in DirAccess.get_directories_at(dir):
		if not child.begins_with(".") and child != "tests":
			verify_assets(source, folder.path_join(child))

func _initialize() -> void:
	var source := OS.get_cmdline_user_args()[0]
	var banks := verify_files(source, "sounds", ".bank")
	var notices := verify_files(source, "fonts", ".txt")
	check(banks > 0 and FileAccess.file_exists("res://sounds/ro.bank"), "No voice banks")
	check(notices > 0, "No font notices")
	check(ProjectSettings.get_setting("application/config/use_custom_user_dir") == true and
			ProjectSettings.get_setting("application/config/custom_user_dir_name") == "ArenaDincolo",
			"Unexpected save directory settings")
	verify_assets(source, "")
	check(assets > 0, "No assets checked")
	print("Pack check: %d banks, %d font notices, %d assets/scenes, %d failures" %
			[banks, notices, assets, failures])
	quit(int(failures > 0))
