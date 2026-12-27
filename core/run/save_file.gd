class_name SaveFile
extends RefCounted
## Writes and reads one save without ever risking the last good one.
##
## A save is written to a temporary file and checked before it takes the place of the
## old one, which is kept as a backup. Each file starts with a checksum.

const TEMPORARY: String = ".new"
const BACKUP: String = ".old"


static func write(path: String, data: Dictionary) -> bool:
	var bytes: PackedByteArray = var_to_bytes(data)
	var file: FileAccess = FileAccess.open(path + TEMPORARY, FileAccess.WRITE)
	if file == null:
		return false
	file.store_buffer(_checksum(bytes))
	file.store_buffer(bytes)
	file.close()
	if _read_one(path + TEMPORARY).is_empty():
		return false
	if not _read_one(path).is_empty():
		DirAccess.rename_absolute(path, path + BACKUP)
	return DirAccess.rename_absolute(path + TEMPORARY, path) == OK


## The save, or its backup if it is damaged, or an empty dictionary.
## `migrations` holds, for each old version, a function that takes the data of that
## version and returns the data of the next one.
static func read(path: String, version: int = 1, migrations: Dictionary[int, Callable] = {}) -> Dictionary:
	for candidate: String in [path, path + BACKUP]:
		var data: Dictionary = _read_one(candidate)
		while not data.is_empty() and data.get("version", 0) < version:
			var from: int = data.get("version", 0)
			if not migrations.has(from):
				data = {}
				break
			data = migrations[from].call(data)
			data["version"] = from + 1
		if not data.is_empty() and data.get("version", 0) == version:
			return data
	return {}


static func remove(path: String) -> void:
	for candidate: String in [path, path + BACKUP, path + TEMPORARY]:
		if FileAccess.file_exists(candidate):
			DirAccess.remove_absolute(candidate)


static func _read_one(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var all: PackedByteArray = FileAccess.get_file_as_bytes(path)
	var bytes: PackedByteArray = all.slice(32)
	if all.size() <= 32 or all.slice(0, 32) != _checksum(bytes):
		return {}
	var data: Variant = bytes_to_var(bytes)
	return data if data is Dictionary else {}


static func _checksum(bytes: PackedByteArray) -> PackedByteArray:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(bytes)
	return context.finish()
