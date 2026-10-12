class_name TestBase
extends RefCounted

var runner: SceneTree

func check(condition: bool, message := "") -> bool:
	runner.record_assertion(condition, message)
	return condition

func eq(actual: Variant, expected: Variant, message := "") -> bool:
	return check(actual == expected, "%s (got %s, expected %s)" % [message, actual, expected])

func make_temp_dir(name: String) -> String:
	var path := "user://tests/%s-%d" % [name, Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
	return path

func remove_tree(path: String) -> void:
	var absolute := ProjectSettings.globalize_path(path)
	if not DirAccess.dir_exists_absolute(absolute):
		return
	var dir := DirAccess.open(absolute)
	for file_name in dir.get_files():
		dir.remove(file_name)
	for child in dir.get_directories():
		remove_tree(path.path_join(child))
	DirAccess.remove_absolute(absolute)
