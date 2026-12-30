extends RefCounted
## City-wide look for the GL Compatibility (Android) renderer: cloud sky,
## surface textures, distant skyline and distance culling of small details.

const SKY_SHADER := """
shader_type sky;

uniform vec3 top_color : source_color = vec3(0.10, 0.27, 0.58);
uniform vec3 horizon_color : source_color = vec3(0.66, 0.78, 0.90);
uniform vec3 ground_color : source_color = vec3(0.22, 0.23, 0.22);
uniform float cloudiness = 0.48;
uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;

void sky() {
	float up = EYEDIR.y;
	vec3 color = mix(horizon_color, top_color, pow(clamp(up, 0.0, 1.0), 0.55));
	if (up > 0.02) {
		vec2 uv = EYEDIR.xz / (up + 0.18);
		float n = texture(clouds, uv * 0.11).r * 0.68 + texture(clouds, uv * 0.31 + vec2(0.37, 0.11)).r * 0.32;
		float cover = smoothstep(1.0 - cloudiness, 1.0 - cloudiness + 0.24, n) * smoothstep(0.02, 0.22, up);
		vec3 lit = mix(horizon_color, vec3(1.0), 0.55) * clamp(dot(top_color + horizon_color, vec3(0.42)), 0.12, 1.0);
		color = mix(color, lit, cover * 0.85);
	}
	if (LIGHT0_ENABLED) {
		float aim = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
		color += LIGHT0_COLOR * (smoothstep(0.9993, 0.9997, aim) * 3.0 + pow(aim, 90.0) * 0.28) * min(LIGHT0_ENERGY, 1.0);
	}
	COLOR = mix(color, ground_color, smoothstep(0.0, -0.08, up));
}
"""


static func noise_texture(frequency: float, seed_value: int, as_normal: bool = false, low: float = 0.0) -> NoiseTexture2D:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.seed = seed_value
	noise.frequency = frequency
	noise.fractal_octaves = 4
	var texture := NoiseTexture2D.new()
	texture.width = 256
	texture.height = 256
	texture.seamless = true
	texture.generate_mipmaps = true
	texture.noise = noise
	if as_normal:
		texture.as_normal_map = true
		texture.bump_strength = 3.0
	elif low > 0.0:
		var ramp := Gradient.new()
		ramp.set_color(0, Color(low, low, low))
		ramp.set_color(1, Color.WHITE)
		texture.color_ramp = ramp
	return texture


static func sky_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = SKY_SHADER
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("clouds", noise_texture(0.018, 7))
	return material


static func surface(color: Color, grain_frequency: float, metres_per_tile: float, low: float, roughness: float, bumps: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.albedo_texture = noise_texture(grain_frequency, 11, false, low)
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = Vector3.ONE / metres_per_tile
	material.roughness = roughness
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if bumps > 0.0:
		material.normal_enabled = true
		material.normal_texture = noise_texture(grain_frequency * 1.6, 23, true)
		material.normal_scale = bumps
	return material


static func paving(color: Color) -> StandardMaterial3D:
	# Square slabs with dark joints, 1.2 m each.
	var size := 128
	var image := Image.create(size, size, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	for y in range(size):
		for x in range(size):
			var slab := (x / 64) + (y / 64) * 2
			var value := 0.90 + float(slab % 3) * 0.035 + rng.randf_range(-0.05, 0.05)
			if x % 64 < 2 or y % 64 < 2:
				value = 0.55
			image.set_pixel(x, y, Color(value, value, value))
	image.generate_mipmaps()
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.albedo_texture = ImageTexture.create_from_image(image)
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = Vector3.ONE / 2.4
	material.roughness = 0.88
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return material


## A ring of far towers around the playable map so streets never end in empty
## sky. One MultiMesh, so it costs a single draw call.
static func add_skyline(parent: Node3D, window_material: StandardMaterial3D) -> void:
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	var size := 64
	var image := Image.create(size, size, false, Image.FORMAT_RGB8)
	var lights := Image.create(size, size, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	lights.fill(Color.BLACK)
	for y in range(size):
		for x in range(size):
			var pane := x % 8 >= 2 and x % 8 <= 5 and y % 8 >= 2 and y % 8 <= 5
			image.set_pixel(x, y, Color(0.45, 0.52, 0.62) if pane else Color(0.92, 0.92, 0.92))
	for cell_y in range(8):
		for cell_x in range(8):
			if rng.randf() < 0.3:
				lights.fill_rect(Rect2i(cell_x * 8 + 2, cell_y * 8 + 2, 4, 4), Color(1.0, 0.78, 0.45))
	image.generate_mipmaps()
	lights.generate_mipmaps()
	var material := window_material
	material.albedo_texture = ImageTexture.create_from_image(image)
	material.vertex_color_use_as_albedo = true
	material.emission_enabled = true
	material.emission = Color.BLACK
	material.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
	material.emission_texture = ImageTexture.create_from_image(lights)
	material.emission_energy_multiplier = 0.0
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = Vector3.ONE / 24.0
	material.roughness = 0.6
	box.material = material
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = box
	many.instance_count = 150
	var tints := [Color(0.52, 0.60, 0.72), Color(0.66, 0.60, 0.55), Color(0.44, 0.52, 0.60), Color(0.72, 0.72, 0.74), Color(0.55, 0.45, 0.42)]
	for index in range(many.instance_count):
		var angle := TAU * float(index) / float(many.instance_count) + rng.randf_range(-0.02, 0.02)
		var direction := Vector3(cos(angle), 0.0, sin(angle))
		# Push out to a square so towers clear the map corners.
		var reach := 1.0 / maxf(absf(direction.x), absf(direction.z))
		var at := direction * reach * rng.randf_range(720.0, 860.0)
		var dimensions := Vector3(rng.randf_range(20.0, 44.0), rng.randf_range(30.0, 110.0), rng.randf_range(20.0, 44.0))
		# No tower may stand on, or crowd, the prison beyond the city limits.
		if PrisonComplex.FULL_RECT.grow(34.0).has_point(Vector2(at.x, at.z)):
			dimensions = Vector3.ZERO
		many.set_instance_transform(index, Transform3D(Basis.from_scale(dimensions), at + Vector3.UP * dimensions.y * 0.5))
		many.set_instance_color(index, tints[index % tints.size()])
	var instance := MultiMeshInstance3D.new()
	instance.name = "DistantSkyline"
	instance.multimesh = many
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	# Visual-only land under the skyline, just below the playable ground.
	var land := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(2400.0, 2400.0)
	land.mesh = plane
	land.material_override = surface(Color(0.20, 0.24, 0.19), 0.03, 30.0, 0.7, 1.0, 0.0)
	land.position.y = -0.06
	land.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(land)


## Stops drawing (and shadowing) small details once they are too far to read.
## Returns how many meshes were limited.
static func cull_small_details(root: Node) -> int:
	var count := 0
	var pending: Array[Node] = [root]
	while not pending.is_empty():
		var node: Node = pending.pop_back()
		# Characters and vehicles manage their own visibility.
		if node is CharacterBody3D:
			continue
		pending.append_array(node.get_children())
		if not node is MeshInstance3D or node.mesh == null or node.visibility_range_end > 0.0:
			continue
		var extent: Vector3 = node.mesh.get_aabb().size * node.global_transform.basis.get_scale()
		var sizes := [absf(extent.x), absf(extent.y), absf(extent.z)]
		sizes.sort()
		var limit := 0.0
		if sizes[2] < 0.7:
			limit = 36.0
		elif sizes[2] < 2.0:
			limit = 60.0
		elif sizes[1] < 0.35:
			# Long thin trims, rails and floor bands.
			limit = 75.0
		# Visibility is measured from the centre, so very long pieces must stay.
		if limit <= 0.0 or sizes[2] > 14.0:
			continue
		node.visibility_range_end = limit
		node.visibility_range_end_margin = 4.0
		if sizes[2] < 2.0:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		count += 1
	return count
