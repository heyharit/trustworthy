extends SceneTree
## TestAllLevels.gd — Verifies all 5 levels and Victory screen instantiate cleanly.

func _init() -> void:
	print("--- TESTING ALL 5 LEVELS ---")
	for i in range(1, 6):
		var path := "res://scenes/levels/Level%02d.tscn" % i
		var scn := load(path)
		assert(scn != null, "Failed to load " + path)
		var node = scn.instantiate()
		assert(node != null, "Failed to instantiate " + path)
		root.add_child(node)
		print("✔ Level %02d instantiated cleanly: %s" % [i, node.name])
		node.queue_free()
		await process_frame

	var vic_scn := load("res://scenes/levels/Victory.tscn")
	assert(vic_scn != null, "Victory scene failed to load")
	var vic_node = vic_scn.instantiate()
	root.add_child(vic_node)
	print("✔ Victory scene instantiated cleanly!")
	vic_node.queue_free()

	print("═══════════════════════════════════════════════════")
	print("ALL 5 LEVELS AND VICTORY SCREEN PASSED CLEANLY!")
	print("═══════════════════════════════════════════════════")
	quit(0)
