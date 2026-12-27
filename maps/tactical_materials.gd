class_name TacticalMaterials
extends RefCounted
## Lightweight procedural PBR textures & materials for grounded military /
## industrial maps (zero Git LFS cost, single texture sample, fast on mobile).
## Presentation only.


static func standard(color: Color, tex: Texture2D, scale: float, roughness: float = 0.88, metallic: float = 0.04) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.albedo_texture = tex
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * scale
	m.roughness = roughness
	m.metallic = metallic
	return m


## Concrete slab / wall panel with subtle grime & mortar seams.
static func concrete_texture(seed_val: int = 101) -> Texture2D:
	var sz := 128
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var img := Image.create(sz, sz, true, Image.FORMAT_RGB8)
	for y in sz:
		for x in sz:
			var n := rng.randf_range(-0.05, 0.05)
			var stain := 0.04 * sin(float(y) * TAU / sz) * cos(float(x) * TAU / sz)
			var ex := mini(x % 64, 63 - x % 64)
			var ey := mini(y % 64, 63 - y % 64)
			var seam := 0.72 if mini(ex, ey) == 0 else (0.86 if mini(ex, ey) == 1 else 1.0)
			var v := clampf((0.88 + n + stain) * seam, 0.25, 1.0)
			img.set_pixel(x, y, Color(v, v * 0.99, v * 0.96))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Wooden / steel shipping crate texture with diagonal brace & plank lines.
static func crate_texture(seed_val: int = 202) -> Texture2D:
	var sz := 128
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var img := Image.create(sz, sz, true, Image.FORMAT_RGB8)
	for y in sz:
		for x in sz:
			var border := x < 9 or y < 9 or x >= sz - 9 or y >= sz - 9
			var diag := absf(float(x - y)) < 6.0 or absf(float(x + y - (sz - 1))) < 6.0
			var plank := 0.88 if (y % 16) < 2 else 1.0
			var grain := rng.randf_range(-0.04, 0.04)
			var base := 0.78 if border else (0.84 if diag else 1.0)
			var v := clampf((base * plank) + grain, 0.3, 1.0)
			img.set_pixel(x, y, Color(v, v * 0.97, v * 0.92))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Weathered ground (packed snow or asphalt grain).
static func ground_texture(seed_val: int = 303, cool_tint: bool = false) -> Texture2D:
	var sz := 128
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var img := Image.create(sz, sz, true, Image.FORMAT_RGB8)
	for y in sz:
		for x in sz:
			var n := rng.randf_range(-0.06, 0.06)
			var wave := 0.04 * sin(float(x) * TAU / 64.0) * sin(float(y) * TAU / 64.0)
			var v := clampf(0.9 + n + wave, 0.45, 1.0)
			if cool_tint:
				img.set_pixel(x, y, Color(v * 0.95, v * 0.98, v))
			else:
				img.set_pixel(x, y, Color(v, v * 0.98, v * 0.94))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Grounded daytime sky environment (no neon sci-fi fog/glow).
static func daylight_environment(sky_top: Color, sky_horizon: Color, ground_col: Color,
		fog_col: Color, fog_density: float, sun_dir: Vector3, sun_col: Color, sun_energy: float) -> Array:
	var sun := DirectionalLight3D.new()
	sun.light_color = sun_col
	sun.light_energy = sun_energy
	sun.shadow_enabled = true
	sun.rotation = Basis.looking_at(sun_dir.normalized(), Vector3.UP).get_euler()

	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = sky_top
	sky_mat.sky_horizon_color = sky_horizon
	sky_mat.ground_horizon_color = sky_horizon.lerp(ground_col, 0.4)
	sky_mat.ground_bottom_color = ground_col
	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.72
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.fog_enabled = true
	env.fog_light_color = fog_col
	env.fog_density = fog_density
	var we := WorldEnvironment.new()
	we.environment = env
	return [sun, we]
