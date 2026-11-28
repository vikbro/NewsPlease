extends Node
## PersistenceManager (Autoload) - a *service* that only reads and writes the
## save file. It holds no gameplay state.
##
## Best practice (Ch. 12 "Persistence Manager"): the file manager is a global
## service; the gameplay context hands it a pure-data Dictionary.
## Best practice (Ch. 11 "Zero-Trust"): anything read from disk is validated
## before it touches game logic.

const BASE_SAVE_DIR: String = "user://saves/"
const SAVE_FILE_NAME: String = "newsplease_save.json"


func _ready() -> void:
	if not DirAccess.dir_exists_absolute(BASE_SAVE_DIR):
		DirAccess.make_dir_recursive_absolute(BASE_SAVE_DIR)


func get_save_path() -> String:
	return BASE_SAVE_DIR + SAVE_FILE_NAME


func has_save() -> bool:
	return FileAccess.file_exists(get_save_path())


func write_save_data(save_dict: Dictionary) -> bool:
	var file: FileAccess = FileAccess.open(get_save_path(), FileAccess.WRITE)
	if file == null:
		push_error("Could not open save file for writing: %s" % get_save_path())
		return false
	file.store_string(JSON.stringify(save_dict, "\t"))
	file.close()
	return true


## Returns {} when there is no save or the file is invalid.
func read_save_data() -> Dictionary:
	if not has_save():
		return {}
	var file: FileAccess = FileAccess.open(get_save_path(), FileAccess.READ)
	if file == null:
		return {}
	var json: JSON = JSON.new()
	if json.parse(file.get_as_text()) != OK:
		push_warning("Save file is corrupt (line %d): %s" % [json.get_error_line(), json.get_error_message()])
		return {}
	var data: Variant = json.get_data()
	if typeof(data) != TYPE_DICTIONARY:
		push_warning("Save file has an unexpected format.")
		return {}
	return data


func delete_save() -> void:
	if has_save():
		DirAccess.remove_absolute(get_save_path())
