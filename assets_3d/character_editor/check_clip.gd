extends SceneTree
## Validate one or more JSON clips without starting the UI.
const Motion = preload("res://motion.gd")

func _initialize() -> void:
	var paths := OS.get_cmdline_user_args()
	if paths.is_empty():
		printerr("Supply animation JSON paths after --")
		quit(2)
		return
	var failed := false
	for path in paths:
		var json := JSON.new()
		var error := ""
		if not FileAccess.file_exists(path):
			error = "No such file"
		elif json.parse(FileAccess.get_file_as_string(path)) != OK:
			error = "Line %d: %s" % [json.get_error_line(),json.get_error_message()]
		else:
			if json.data is Dictionary and json.data.get("format")=="wayward-interaction-1":
				error = preload("res://interactions.gd").validate(json.data)
				if not error:
					print(path,"  OK  ",json.data.asset,"  ",json.data.actions.size()," actions")
					continue
			else:
				error = Motion.validate(json.data)
		if error:
			printerr(path, "  ", error)
			failed = true
		else:
			print(path,"  OK  ",json.data.name,"  ",json.data.tracks.size()," tracks")
	quit(1 if failed else 0)
