extends SceneTree
## Loads every script so parse errors show up without starting the game.
func _process(_d: float) -> bool:
	var todo := ["res://scripts", "res://tests"]; var n := 0
	while not todo.is_empty():
		var d: String = todo.pop_back()
		for s in DirAccess.get_directories_at(d): todo.append(d + "/" + s)
		for f in DirAccess.get_files_at(d):
			if f.ends_with(".gd"): load(d + "/" + f); n += 1
	print("checked ", n, " scripts"); return true
