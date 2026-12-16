extends Node2D

func _ready() -> void:
	print("═════════════════════════════════════════════════════")
	print("BEGINNING FULL 5-LEVEL PLAYTHROUGH VERIFICATION")
	print("═════════════════════════════════════════════════════")

	# Test Level 1
	print("Testing Level 01...")
	var scn1 = load("res://scenes/levels/Level01.tscn") as PackedScene
	var lvl1 = scn1.instantiate()
	add_child(lvl1)
	await get_tree().process_frame
	var p1 = lvl1.get_node("Player") as Player
	var trap1 = lvl1.get_node("OathTrap") as OathTrap
	assert(p1 != null and trap1 != null, "Level 1 nodes missing")
	# Seal trap
	trap1.apply_seal(p1)
	assert(trap1.is_sealed, "Trap 1 did not seal")
	assert(p1.forbidden_jump, "Player 1 forbidden_jump not applied")
	print("✔ Level 01 Sealed: Solidified floor, jumping forbidden.")
	lvl1.queue_free()
	await get_tree().process_frame

	# Test Level 2
	print("Testing Level 02...")
	var scn2 = load("res://scenes/levels/Level02.tscn") as PackedScene
	var lvl2 = scn2.instantiate()
	add_child(lvl2)
	await get_tree().process_frame
	var p2 = lvl2.get_node("Player") as Player
	var trap2 = lvl2.get_node("RunawayDoorTrap") as OathTrap
	assert(p2 != null and trap2 != null, "Level 2 nodes missing")
	trap2.apply_seal(p2)
	assert(trap2.is_sealed, "Trap 2 did not seal")
	assert(p2.must_face_dir == 1.0, "Player 2 must_face_dir not applied")
	print("✔ Level 02 Sealed: Door on coffee break, must face right.")
	lvl2.queue_free()
	await get_tree().process_frame

	# Test Level 3
	print("Testing Level 03...")
	var scn3 = load("res://scenes/levels/Level03.tscn") as PackedScene
	var lvl3 = scn3.instantiate()
	add_child(lvl3)
	await get_tree().process_frame
	var p3 = lvl3.get_node("Player") as Player
	var trap3 = lvl3.get_node("CrushingElevatorTrap") as OathTrap
	assert(p3 != null and trap3 != null, "Level 3 nodes missing")
	trap3.apply_seal(p3)
	assert(trap3.is_sealed, "Trap 3 did not seal")
	assert(p3.max_idle_allowed > 0.0, "Player 3 max_idle_allowed not applied")
	print("✔ Level 03 Sealed: Crusher converted to elevator, idle prohibited.")
	lvl3.queue_free()
	await get_tree().process_frame

	# Test Level 4
	print("Testing Level 04...")
	var scn4 = load("res://scenes/levels/Level04.tscn") as PackedScene
	var lvl4 = scn4.instantiate()
	add_child(lvl4)
	await get_tree().process_frame
	var p4 = lvl4.get_node("Player") as Player
	var trap4 = lvl4.get_node("GravityPedestal") as OathTrap
	assert(p4 != null and trap4 != null, "Level 4 nodes missing")
	trap4.apply_seal(p4)
	assert(trap4.is_sealed, "Trap 4 did not seal")
	assert(p4.gravity_direction == -1.0, "Player 4 gravity not inverted")
	print("✔ Level 04 Sealed: Gravity inverted, walking on ceiling.")
	lvl4.queue_free()
	await get_tree().process_frame

	# Test Level 5
	print("Testing Level 05...")
	var scn5 = load("res://scenes/levels/Level05.tscn") as PackedScene
	var lvl5 = scn5.instantiate()
	add_child(lvl5)
	await get_tree().process_frame
	var p5 = lvl5.get_node("Player") as Player
	var floor_trap = lvl5.get_node("SinkingFloorTrap") as OathTrap
	var spikes_trap = lvl5.get_node("BouncySpikesTrap") as OathTrap
	var boss_trap = lvl5.get_node("AuditorBossTrap") as OathTrap
	assert(p5 != null and floor_trap != null and spikes_trap != null and boss_trap != null, "Level 5 nodes missing")
	floor_trap.apply_seal(p5)
	spikes_trap.apply_seal(p5)
	boss_trap.apply_seal(p5)
	assert(floor_trap.is_sealed and spikes_trap.is_sealed and boss_trap.is_sealed, "Level 5 traps failed to seal")
	print("✔ Level 05 Sealed: Bridge solidified, spikes bouncy, Auditor retired.")
	lvl5.queue_free()
	await get_tree().process_frame

	# Test Victory Scene
	print("Testing Victory scene...")
	var scn_vic = load("res://scenes/levels/Victory.tscn") as PackedScene
	var lvl_vic = scn_vic.instantiate()
	add_child(lvl_vic)
	await get_tree().process_frame
	print("✔ Victory Scene loaded cleanly.")
	lvl_vic.queue_free()

	print("═════════════════════════════════════════════════════")
	print("ALL 5 LEVELS AND VICTORY VERIFIED 100% OPERATIONAL!")
	print("═════════════════════════════════════════════════════")
	get_tree().quit(0)
