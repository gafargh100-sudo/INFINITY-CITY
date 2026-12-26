extends RefCounted

# Small procedurally generated textures: no downloads, shared between all users.

static var _cache: Dictionary = {}


static func flat(color: Color, roughness: float = 0.8, metallic: float = 0.0) -> StandardMaterial3D:
	var key := "flat|%s|%s|%s" % [color.to_html(), roughness, metallic]
	if _cache.has(key):
		return _cache[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	if color.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_cache[key] = material
	return material


static func metal(color: Color) -> StandardMaterial3D:
	return flat(color, 0.34, 0.75)


static func glow(color: Color, energy: float = 1.4) -> StandardMaterial3D:
	var key := "glow|%s|%s" % [color.to_html(), energy]
	if _cache.has(key):
		return _cache[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	_cache[key] = material
	return material


static func wood(color: Color) -> StandardMaterial3D:
	return _textured("wood", color, 0.62, 0.5)


static func tile(color: Color) -> StandardMaterial3D:
	return _textured("tile", color, 0.32, 0.5)


static func brick(color: Color) -> StandardMaterial3D:
	return _textured("brick", color, 0.9, 0.5)


static func concrete(color: Color) -> StandardMaterial3D:
	return _textured("concrete", color, 0.93, 0.35)


static func fabric(color: Color) -> StandardMaterial3D:
	return _textured("fabric", color, 0.98, 1.6)


static func _textured(pattern: String, color: Color, roughness: float, scale: float) -> StandardMaterial3D:
	var key := "%s|%s" % [pattern, color.to_html()]
	if _cache.has(key):
		return _cache[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.albedo_texture = _texture(pattern)
	material.roughness = roughness
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = Vector3.ONE * scale
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cache[key] = material
	return material


static func _texture(pattern: String) -> ImageTexture:
	var key := "texture|" + pattern
	if _cache.has(key):
		return _cache[key]
	var size := 128
	var image := Image.create(size, size, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(pattern)
	for y in range(size):
		for x in range(size):
			var value := 0.92 + rng.randf_range(-0.06, 0.06)
			match pattern:
				"wood":
					var plank := y / 16
					value = 0.82 + float((plank * 37) % 7) * 0.025 + sin(float(x) * 0.09 + float(plank) * 2.1 + sin(float(y) * 0.7)) * 0.05 + rng.randf_range(-0.03, 0.03)
					if y % 16 == 0 or (x + plank * 47) % 128 == 0:
						value = 0.5
				"tile":
					if x % 32 < 2 or y % 32 < 2:
						value = 0.62
				"brick":
					var row := y / 16
					if y % 16 < 2 or (x + (row % 2) * 16) % 32 < 2:
						value = 1.0
					else:
						value = 0.78 + float((row * 13 + ((x + (row % 2) * 16) / 32) * 7) % 5) * 0.035 + rng.randf_range(-0.04, 0.04)
				"fabric":
					value = 0.88 + (0.07 if (x + y) % 2 == 0 else -0.05) + rng.randf_range(-0.03, 0.03)
			value = clampf(value, 0.0, 1.0)
			image.set_pixel(x, y, Color(value, value, value))
	image.generate_mipmaps()
	var texture := ImageTexture.create_from_image(image)
	_cache[key] = texture
	return texture
