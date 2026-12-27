extends RefCounted
## Shared locomotion animation discovery and playback for compatible humanoid rigs.
## Model-specific clips are mapped to one common idle / walk / run interface.

static func find_animation_player(root: Node) -> AnimationPlayer:
	if root is AnimationPlayer:
		return root as AnimationPlayer
	for child in root.get_children():
		var found := find_animation_player(child)
		if is_instance_valid(found):
			return found
	return null

static func find_clip(player: AnimationPlayer, keywords: Array) -> String:
	if not is_instance_valid(player):
		return ""
	for animation_name in player.get_animation_list():
		var candidate := str(animation_name).to_lower()
		for keyword in keywords:
			if candidate.contains(str(keyword)):
				return str(animation_name)
	return ""

static func play_locomotion(player: AnimationPlayer, idle_clip: String, walk_clip: String, run_clip: String, speed_ratio: float, run_threshold: float = 0.72, blend_time: float = 0.18) -> void:
	if not is_instance_valid(player) or bool(player.get_meta("posing", false)):
		return
	var clip := idle_clip
	if speed_ratio > 0.08:
		clip = walk_clip if walk_clip != "" else idle_clip
	if speed_ratio >= run_threshold and run_clip != "":
		clip = run_clip
	if clip == "":
		return
	var animation := player.get_animation(clip)
	if animation != null and animation.loop_mode == Animation.LOOP_NONE:
		animation.loop_mode = Animation.LOOP_LINEAR
	player.speed_scale = lerpf(0.82, 1.22, clampf(speed_ratio, 0.0, 1.0))
	if player.current_animation != clip or not player.is_playing():
		player.play(clip, blend_time)
