extends RefCounted
## The editor is the only writer. Keep a revision of the exact bytes we opened
## so a second editor (or a checkout) can't silently overwrite newer work.

static func inspect(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if not file:
		return {"error": "Cannot open %s (%s)." % [path, error_string(FileAccess.get_open_error())]}
	var source := file.get_as_text()
	var parser := JSON.new()
	if parser.parse(source) != OK:
		return {"error": "%s, line %d — %s" % [path, parser.get_error_line(), parser.get_error_message()]}
	if not parser.data is Dictionary:
		return {"error": "%s must contain a JSON object." % path}
	return {"data": parser.data, "revision": source.sha256_text(), "error": ""}

static func read(path: String) -> Dictionary:
	var result := inspect(path)
	if result.error:
		push_warning(result.error)
		return {}
	return result.data

static func save(path: String, data: Dictionary, revision: String) -> Dictionary:
	var source := JSON.stringify(data, "\t", false) + "\n"
	var temp := "%s.%s.tmp" % [path, OS.get_process_id()]
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if not file:
		return {"error": "Cannot write %s. Check project folder permissions." % path}
	file.store_string(source)
	file.close()
	var check := inspect(temp)
	var current := inspect(path)
	var problem := ""
	if check.get("revision") != source.sha256_text():
		problem = "Could not verify the new file. Check available disk space."
	elif current.get("revision") != revision:
		problem = "%s changed on disk. Copy any edits you need, then reload." % path
	else:
		var result := DirAccess.rename_absolute(temp, path)
		if result == OK:
			return check
		problem = "Could not replace %s (%s)." % [path, error_string(result)]
	DirAccess.remove_absolute(temp)
	return {"error": problem}
