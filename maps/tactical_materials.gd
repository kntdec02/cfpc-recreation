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


## Concrete slab / wall panel with subtle weathering, vertical rain grime, and
## light expansion joints (avoids a harsh prototype grid look).
static func concrete_texture(seed_val: int = 101) -> Texture2D:
	var sz := 256
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var img := Image.create(sz, sz, true, Image.FORMAT_RGB8)
	for y in sz:
		var top_grime := clampf(1.0 - (1.0 - float(y) / sz) * 0.14, 0.80, 1.0)
		for x in sz:
			var n := rng.randf_range(-0.04, 0.04)
			var macro := 0.05 * sin(float(x) * TAU / sz * 2.0 + 0.7) * cos(float(y) * TAU / sz * 1.0)
			var streak := 0.03 * sin(float(x) * TAU / 42.0) * (1.0 - float(y) / sz)
			var seam_x := 0.90 if (x % 128) == 0 else (0.95 if (x % 128) == 1 else 1.0)
			var seam_y := 0.89 if (y % 128) == 0 else 1.0
			var v := clampf((0.84 + n + macro - streak) * top_grime * seam_x * seam_y, 0.30, 0.96)
			img.set_pixel(x, y, Color(v, v * 0.99, v * 0.97))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Wooden / steel shipping crate texture with fine planks and subtle frame.
static func crate_texture(seed_val: int = 202) -> Texture2D:
	var sz := 128
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var img := Image.create(sz, sz, true, Image.FORMAT_RGB8)
	for y in sz:
		var plank_shade := 0.95 + 0.05 * sin(float(y / 16) * 2.1)
		for x in sz:
			var border := x < 7 or y < 7 or x >= sz - 7 or y >= sz - 7
			var diag := absf(float(x - y)) < 4.5 or absf(float(x + y - (sz - 1))) < 4.5
			var seam := 0.84 if (y % 16) == 0 else 1.0
			var grain := rng.randf_range(-0.035, 0.035) + 0.02 * sin(float(x) * 0.35 + float(y) * 0.04)
			var base := 0.82 if border else (0.91 if diag else 1.0)
			var v := clampf((base * plank_shade * seam) + grain, 0.28, 0.95)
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
			var n := rng.randf_range(-0.05, 0.05)
			var wave := 0.045 * sin(float(x) * TAU / 64.0) * cos(float(y) * TAU / 64.0)
			var v := clampf(0.84 + n + wave, 0.40, 0.95)
			if cool_tint:
				img.set_pixel(x, y, Color(v * 0.93, v * 0.96, v))
			else:
				img.set_pixel(x, y, Color(v, v * 0.98, v * 0.95))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Grounded daytime sky environment (muted classic tactical exposure).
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
	env.ambient_light_energy = 0.40
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.82
	env.fog_enabled = true
	env.fog_light_color = fog_col
	env.fog_density = fog_density
	var we := WorldEnvironment.new()
	we.environment = env
	return [sun, we]
