extends RefCounted
## Reads key-value pairs safely from .env (repo root, executable dir, or user://) and OS env.

static var _loaded: bool = false
static var _vars: Dictionary = {}


static func get_var(key: String, default_val: String = "") -> String:
	var os_val: String = OS.get_environment(key)
	if os_val != "":
		return os_val
	if not _loaded:
		_load_env_files()
	return String(_vars.get(key, default_val))


static func _load_env_files() -> void:
	_loaded = true
	var res_dir: String = ProjectSettings.globalize_path("res://").simplify_path()
	var parent_dir: String = res_dir.path_join("..").simplify_path()
	var candidates: Array[String] = [
		parent_dir.path_join(".env"),
		res_dir.path_join(".env"),
		OS.get_executable_path().get_base_dir().path_join(".env"),
		ProjectSettings.globalize_path("user://.env").simplify_path(),
	]
	for path_str: String in candidates:
		if not FileAccess.file_exists(path_str):
			continue
		var f := FileAccess.open(path_str, FileAccess.READ)
		if f == null:
			continue
		while not f.eof_reached():
			var line: String = f.get_line().strip_edges()
			if line == "" or line.begins_with("#"):
				continue
			var eq: int = line.find("=")
			if eq <= 0:
				continue
			var k: String = line.substr(0, eq).strip_edges()
			var v: String = line.substr(eq + 1).strip_edges()
			if (v.begins_with("\"") and v.ends_with("\"")) or (v.begins_with("'") and v.ends_with("'")):
				v = v.substr(1, v.length() - 2)
			if v != "" and not _vars.has(k):
				_vars[k] = v
		f.close()
