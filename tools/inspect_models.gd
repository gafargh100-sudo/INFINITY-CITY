extends SceneTree
# CI diagnostic: prints rig, clip and size information for the downloaded models.

func _initialize() -> void:
	for folder in ["res://assets/characters", "res://assets/game_zone"]:
		for file in DirAccess.get_files_at(folder):
			if not file.ends_with(".glb"):
				continue
			var packed := load(folder + "/" + file) as PackedScene
			if packed == null:
				continue
			var model := packed.instantiate()
			var lines: PackedStringArray = []
			_describe(model, Transform3D.IDENTITY, lines, folder.ends_with("characters"), file.contains("casual-man") or file.contains("casual-woman") or file.contains("man-in-hoodie") or file.contains("doctor"))
			print("MODEL ", file)
			for line in lines:
				print("  ", line)
			model.free()
	quit()

func _describe(node: Node, parent: Transform3D, lines: PackedStringArray, character: bool, full: bool) -> void:
	var here := parent
	if node is Node3D:
		here = parent * (node as Node3D).transform
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		var box: AABB = here * (node as MeshInstance3D).mesh.get_aabb()
		lines.append("mesh %s pos=%s size=%s" % [node.name, box.position, box.size])
	if node is AnimationPlayer:
		lines.append("clips %s" % str((node as AnimationPlayer).get_animation_list()))
	if node is Skeleton3D:
		var skeleton := node as Skeleton3D
		lines.append("skeleton bones=%d scale=%s" % [skeleton.get_bone_count(), here.basis.get_scale()])
		if full:
			for i in skeleton.get_bone_count():
				var rest := skeleton.get_bone_global_rest(i)
				lines.append("bone %d %s parent=%d at=%s x=%s y=%s z=%s" % [i, skeleton.get_bone_name(i), skeleton.get_bone_parent(i), here * rest.origin, (here.basis * rest.basis.x).normalized(), (here.basis * rest.basis.y).normalized(), (here.basis * rest.basis.z).normalized()])
		elif character:
			var names: PackedStringArray = []
			for i in skeleton.get_bone_count():
				names.append(skeleton.get_bone_name(i))
			lines.append("bones " + ",".join(names))
	for child in node.get_children():
		_describe(child, here, lines, character, full)
