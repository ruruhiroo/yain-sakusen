extends Node3D
# カラザフ旧市街（夜）。5×5区画の街を、Poly Haven の実写素材で組み立てる。

const P := 32.0      # 区画の間隔
const NB := 5        # 区画の数（縦横）
const PLAZAS := [Vector2i(0, 3), Vector2i(3, 2), Vector2i(1, 0)]

var rng := RandomNumberGenerator.new()
var M := {}
var walls: Array[StandardMaterial3D] = []
var props := {}
var lamps: Array[Vector3] = []
var intel: Array[Vector3] = []
var player: CharacterBody3D


func line_c(i: int) -> float:
	return (i - NB / 2.0) * P


func block_c(i: int) -> float:
	return (i - (NB - 1) / 2.0) * P


# ---------- 素材 ----------
func tex_mat(id: String, size_m := 2.0, tint := Color.WHITE, metal := false, triplanar := true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/tex/%s_diff.jpg" % id)
	m.albedo_color = tint
	m.normal_enabled = true
	m.normal_texture = load("res://assets/tex/%s_nor.jpg" % id)
	var arm: Texture2D = load("res://assets/tex/%s_arm.jpg" % id)
	m.roughness_texture = arm
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.ao_enabled = true
	m.ao_texture = arm
	m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	if metal:
		m.metallic = 1.0
		m.metallic_texture = arm
		m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	if triplanar:
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE / size_m
	return m


func flat_mat(c: Color, rough := 0.8, metallic := 0.0, emission := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metallic
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emission
	return m


func _materials() -> void:
	walls = [
		tex_mat("painted_plaster_wall", 2.0, Color(0.74, 0.62, 0.46)),
		tex_mat("plaster_stone_wall_01", 2.3, Color(0.85, 0.76, 0.62)),
		tex_mat("plastered_wall_02", 2.2, Color(0.7, 0.58, 0.42)),
		tex_mat("red_plaster_weathered", 2.0, Color(0.8, 0.72, 0.64)),
		tex_mat("blue_plaster_weathered", 2.0, Color(0.72, 0.76, 0.78)),
		tex_mat("painted_plaster_wall", 2.0, Color(0.55, 0.44, 0.32)),
		tex_mat("plaster_stone_wall_01", 2.3, Color(0.62, 0.52, 0.4)),
	]
	M["ground"] = tex_mat("dirt", 2.6, Color(0.92, 0.84, 0.72))
	M["sand"] = tex_mat("sand_03", 2.2, Color(0.95, 0.86, 0.72))
	M["concrete"] = tex_mat("concrete_wall_006", 2.0, Color(0.75, 0.7, 0.64))
	M["planks"] = tex_mat("brown_planks_05", 1.4, Color(0.5, 0.36, 0.24))
	M["shutter"] = tex_mat("wood_shutter", 1.0, Color(0.7, 0.75, 0.7))
	M["door"] = tex_mat("rough_pine_door", 1.0, Color(0.85, 0.8, 0.75), false, false)
	M["rust"] = tex_mat("rusty_metal_02", 1.5, Color.WHITE, true)
	M["iron"] = tex_mat("corrugated_iron_02", 1.6, Color(0.8, 0.8, 0.8), true)
	M["frame"] = flat_mat(Color(0.09, 0.07, 0.05), 0.7)
	M["glass"] = flat_mat(Color(0.015, 0.02, 0.03), 0.06, 0.7)
	M["lit0"] = flat_mat(Color(1.0, 0.72, 0.42), 0.6, 0.0, 2.4)
	M["lit1"] = flat_mat(Color(1.0, 0.82, 0.6), 0.6, 0.0, 1.5)
	M["bulb"] = flat_mat(Color(1.0, 0.82, 0.58), 0.5, 0.0, 10.0)
	M["screen"] = flat_mat(Color(0.55, 0.85, 1.0), 0.4, 0.0, 3.0)
	M["cloth0"] = flat_mat(Color(0.36, 0.1, 0.08), 0.95)
	M["cloth1"] = flat_mat(Color(0.1, 0.22, 0.28), 0.95)
	M["cloth2"] = flat_mat(Color(0.45, 0.3, 0.1), 0.95)
	M["cloth3"] = flat_mat(Color(0.2, 0.26, 0.14), 0.95)
	for id in ["Barrel_01", "barrel_03", "wooden_crate_02", "wooden_military_crate"]:
		props[id] = load("res://assets/models/%s/%s.gltf" % [id, id])


func _environment() -> void:
	var env := Environment.new()
	var sky_mat := PanoramaSkyMaterial.new()
	sky_mat.panorama = load("res://assets/sky/qwantani_night_puresky.hdr")
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.background_energy_multiplier = 14.0
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.22
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.0
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.12
	env.glow_hdr_threshold = 1.1
	env.ssao_enabled = true
	env.ssao_intensity = 2.5
	env.ssil_enabled = true
	env.sdfgi_enabled = true
	env.sdfgi_energy = 1.3
	env.sdfgi_cascades = 5
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.012
	env.volumetric_fog_albedo = Color(0.8, 0.78, 0.74)
	env.volumetric_fog_anisotropy = 0.55
	env.volumetric_fog_length = 90.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.03, 0.04, 0.07)
	env.fog_density = 0.004
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 0.9
	var we := WorldEnvironment.new()
	we.environment = env
	env_ref = env
	add_child(we)
	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.62, 0.72, 1.0)
	moon.light_energy = 0.22
	moon.shadow_enabled = true
	moon.rotation_degrees = Vector3(-46, 32, 0)
	moon.directional_shadow_max_distance = 110.0
	moon.light_volumetric_fog_energy = 0.4
	add_child(moon)
	moon_ref = moon


# ---------- 部品 ----------
func box(pos: Vector3, size: Vector3, mat: Material, solid := true, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	(parent if parent else self).add_child(mi)
	if solid:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		body.add_child(cs)
		mi.add_child(body)
	return mi


func cyl(pos: Vector3, r_top: float, r_bot: float, h: float, mat: Material, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = 16
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	(parent if parent else self).add_child(mi)
	return mi


func window_at(pos: Vector3, yaw: float) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = yaw
	add_child(n)
	var lit := rng.randf() < 0.16
	box(Vector3(0, 0, 0.02), Vector3(1.2, 1.5, 0.12), M["frame"], false, n)
	var pane: Material = M["glass"]
	if lit:
		pane = M["lit%d" % rng.randi_range(0, 1)]
	box(Vector3(0, 0, 0.05), Vector3(1.02, 1.32, 0.08), pane, false, n)
	box(Vector3(0, 0, 0.1), Vector3(0.05, 1.32, 0.03), M["frame"], false, n)
	box(Vector3(0, 0.12, 0.1), Vector3(1.02, 0.05, 0.03), M["frame"], false, n)
	box(Vector3(0, -0.8, 0.12), Vector3(1.4, 0.08, 0.3), M["concrete"], false, n)
	var r := rng.randf()
	if r < 0.55:      # 開いた鎧戸
		for s in [-1.0, 1.0]:
			var sh := box(Vector3(s * 0.88, 0, 0.1), Vector3(0.52, 1.36, 0.05), M["shutter"], false, n)
			sh.rotation.y = s * rng.randf_range(0.05, 0.5)
	elif r < 0.7 and not lit:   # 閉じた鎧戸
		box(Vector3(0, 0, 0.11), Vector3(1.06, 1.36, 0.05), M["shutter"], false, n)


func door_at(pos: Vector3, yaw: float) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = yaw
	add_child(n)
	box(Vector3(0, 1.15, 0.03), Vector3(1.36, 2.3, 0.14), M["frame"], false, n)
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(1.12, 2.16)
	q.mesh = qm
	q.material_override = M["door"]
	q.position = Vector3(0, 1.1, 0.11)
	n.add_child(q)
	box(Vector3(0, 0.08, 0.3), Vector3(1.7, 0.16, 0.6), M["concrete"], false, n)
	if rng.randf() < 0.55:   # 波板の庇
		var aw := box(Vector3(0, 2.75, 0.75), Vector3(2.6, 0.05, 1.5), M["iron"], false, n)
		aw.rotation.x = 0.24
		for s in [-1.0, 1.0]:
			cyl(Vector3(s * 1.2, 1.3, 1.4), 0.03, 0.03, 2.6, M["rust"], n)
	# 戸口の裸電球
	if rng.randf() < 0.18:
		var b := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.05
		sm.height = 0.1
		b.mesh = sm
		b.material_override = M["bulb"]
		b.position = Vector3(0, 2.5, 0.22)
		n.add_child(b)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.75, 0.45)
		l.light_energy = 1.2
		l.omni_range = 6.0
		l.position = Vector3(0, 2.45, 0.4)
		n.add_child(l)


var roofs: Array = []
var ladders: Array = []
var climbing := false


# ---------- 立体：屋上へのはしご、屋根どうしの渡し板、通りの遮蔽物 ----------
var comp_c := Vector3.ZERO


# 軸に沿った壁。a から b まで、床 y0 から高さ h
func _wall(x1: float, z1: float, x2: float, z2: float, y0: float, h: float, mat: Material, th := 0.3) -> void:
	var sx := maxf(absf(x2 - x1), th)
	var sz2 := maxf(absf(z2 - z1), th)
	box(Vector3(comp_c.x + (x1 + x2) * 0.5, y0 + h * 0.5, comp_c.z + (z1 + z2) * 0.5), Vector3(sx, h, sz2), mat)


# 戸口つきの壁：along は "x" か "z"。gaps は戸口の [始まり, 終わり] の並び
func _wall_gaps(along: String, fixed: float, from: float, to: float, gaps: Array, y0: float, h: float, mat: Material) -> void:
	var at := from
	for gp in gaps:
		if float(gp[0]) > at:
			if along == "x":
				_wall(at, fixed, float(gp[0]), fixed, y0, h, mat)
			else:
				_wall(fixed, at, fixed, float(gp[0]), y0, h, mat)
		# 戸口の上の小壁。四つ組 [始, 終, 腰の高さ, 上端] ならガラス窓
		var sill: float = float(gp[2]) if gp.size() > 2 else 0.0
		var top: float = float(gp[3]) if gp.size() > 3 else 2.25
		if along == "x":
			_wall(float(gp[0]), fixed, float(gp[1]), fixed, y0 + top, h - top, mat)
			if sill > 0.0:
				_wall(float(gp[0]), fixed, float(gp[1]), fixed, y0, sill, mat)
		else:
			_wall(fixed, float(gp[0]), fixed, float(gp[1]), y0 + top, h - top, mat)
			if sill > 0.0:
				_wall(fixed, float(gp[0]), fixed, float(gp[1]), y0, sill, mat)
		if sill > 0.0:
			_glass(along, fixed, float(gp[0]), float(gp[1]), y0 + sill, y0 + top)
		at = float(gp[1])
	if at < to:
		if along == "x":
			_wall(at, fixed, to, fixed, y0, h, mat)
		else:
			_wall(fixed, at, fixed, to, y0, h, mat)


# ---------- ガラス：見通せるが通れない。撃つか、走って突っ込めば割れる ----------
var panes: Array = []
var glass_mat: StandardMaterial3D
var glass_mask_set := false


func _glass(along: String, fixed: float, a: float, b: float, ya: float, yb: float) -> void:
	if glass_mat == null:
		glass_mat = StandardMaterial3D.new()
		glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass_mat.albedo_color = Color(0.55, 0.75, 0.8, 0.17)
		glass_mat.roughness = 0.04
		glass_mat.metallic = 0.25
		glass_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var size := Vector3(b - a, yb - ya, 0.03) if along == "x" else Vector3(0.03, yb - ya, b - a)
	var c := comp_c + (Vector3((a + b) * 0.5, (ya + yb) * 0.5, fixed) if along == "x" else Vector3(fixed, (ya + yb) * 0.5, (a + b) * 0.5))
	var body := StaticBody3D.new()
	body.collision_layer = 8
	body.collision_mask = 0
	body.position = c
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size + (Vector3(0, 0, 0.1) if along == "x" else Vector3(0.1, 0, 0))
	cs.shape = sh
	body.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = glass_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mi)
	add_child(body)
	body.set_meta("glass", panes.size())
	panes.append({"node": body, "c": c, "size": size, "along": along, "alive": true})


func break_glass(i: int, at: Vector3) -> void:
	var pn: Dictionary = panes[i]
	if not pn["alive"]:
		return
	pn["alive"] = false
	pn["node"].queue_free()
	sfx("glass", at, 4.0)
	make_noise(at, 22.0)
	var size: Vector3 = pn["size"]
	var ps := CPUParticles3D.new()
	ps.one_shot = true
	ps.explosiveness = 0.95
	ps.amount = 70
	ps.lifetime = 1.1
	ps.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	ps.emission_box_extents = size * 0.5
	ps.direction = Vector3(0, -0.2, 0)
	ps.spread = 180.0
	ps.initial_velocity_min = 0.4
	ps.initial_velocity_max = 2.6
	ps.gravity = Vector3(0, -9.8, 0)
	ps.angle_max = 360.0
	ps.scale_amount_min = 0.4
	ps.scale_amount_max = 1.6
	var qm := QuadMesh.new()
	qm.size = Vector2(0.06, 0.045)
	var pm := StandardMaterial3D.new()
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.albedo_color = Color(0.75, 0.9, 0.95, 0.55)
	pm.roughness = 0.05
	pm.metallic = 0.4
	pm.cull_mode = BaseMaterial3D.CULL_DISABLED
	qm.material = pm
	ps.mesh = qm
	add_child(ps)
	ps.global_position = pn["c"]
	ps.emitting = true
	get_tree().create_timer(2.5).timeout.connect(ps.queue_free)
	# 床に散ったかけら
	for k in 9:
		var sh := box(Vector3(pn["c"].x + randf_range(-0.9, 0.9), floorf(pn["c"].y / 3.4) * 3.4 + 0.012, pn["c"].z + randf_range(-0.9, 0.9)), Vector3(randf_range(0.03, 0.1), 0.006, randf_range(0.03, 0.08)), glass_mat, false)
		sh.rotation.y = randf() * TAU


func _glass_tick() -> void:
	if not glass_mask_set and player != null:
		glass_mask_set = true
		player.collision_mask |= 8
	if phase != "play":
		return
	var hs := Vector2(player.velocity.x, player.velocity.z).length()
	if hs < 4.6:
		return
	var pp: Vector3 = player.global_position + Vector3(0, 1.0, 0)
	for i in panes.size():
		var pn: Dictionary = panes[i]
		if not pn["alive"]:
			continue
		var dv: Vector3 = pp - pn["c"]
		var sz: Vector3 = pn["size"]
		if absf(dv.x) < sz.x * 0.5 + 0.75 and absf(dv.z) < sz.z * 0.5 + 0.75 and absf(dv.y) < sz.y * 0.5 + 1.0:
			break_glass(i, pn["c"])
			player.hurt(6.0, pn["c"], "arm")


const BASE_PLAN := {
	Vector2i(0, 0): "ware", Vector2i(2, 1): "ware", Vector2i(4, 3): "ware", Vector2i(0, 4): "ware",
	Vector2i(2, 0): "garage", Vector2i(4, 4): "garage", Vector2i(0, 2): "garage",
	Vector2i(4, 0): "yard", Vector2i(2, 3): "yard", Vector2i(3, 4): "yard", Vector2i(0, 1): "yard",
	Vector2i(4, 2): "fuel",
}
var olive_mat: StandardMaterial3D


func _olive() -> StandardMaterial3D:
	if olive_mat == null:
		olive_mat = flat_mat(Color(0.27, 0.29, 0.2), 0.85)
	return olive_mat


# 棚：板と支柱に箱が載っている。隙間から向こうが見える
func _rack(x: float, z: float) -> void:
	for lv in [0.18, 1.35, 2.5]:
		_fx(x, lv, z, 1.0, 0.08, 6.4, M["planks"])
		for k in 4:
			if rng.randf() < 0.75:
				var s := rng.randf_range(0.55, 0.9)
				_fx(x + rng.randf_range(-0.08, 0.08), lv + 0.08, z - 2.5 + k * 1.65 + rng.randf_range(-0.2, 0.2), s, rng.randf_range(0.45, 0.85), s, M["planks"] if rng.randf() < 0.7 else _olive())
	for sx in [-0.48, 0.48]:
		for sz2 in [-3.2, 0.0, 3.2]:
			_fx(x + sx, 0.0, z + sz2, 0.06, 3.4, 0.06, M["rust"], false)


# 倉庫：車が通り抜けられる大きな戸口が南北にあり、東に通用口。北東の隅は中二階
func _warehouse(cx: float, cz: float) -> void:
	var keep := comp_c
	comp_c = Vector3(cx, 0, cz)
	var wm: Material = M["iron"]
	var hh := 6.0
	roofs.append({"x": cx, "z": cz, "w": 20.6, "d": 20.6, "h": hh + 0.2})
	_wall_gaps("x", 10.0, -10.0, 10.0, [[-2.4, 2.4]], 0.0, hh, wm)
	_wall_gaps("x", -10.0, -10.0, 10.0, [[-2.4, 2.4]], 0.0, hh, wm)
	_wall_gaps("z", 10.0, -10.0, 10.0, [[3.0, 4.4]], 0.0, hh, wm)
	_wall(-10.0, -10.0, -10.0, 10.0, 0.0, hh, wm)
	_door(10.0, 3.0, "z", 1.4, 0.0, -1.0)
	box(Vector3(cx, hh + 0.1, cz), Vector3(20.6, 0.2, 20.6), wm)
	box(Vector3(cx, 0.02, cz), Vector3(20.0, 0.04, 20.0), M["concrete"], false)
	for rk in [[-7.0, -5.2], [-7.0, 5.2], [-4.2, -5.2], [-4.2, 5.2], [7.0, 5.6]]:
		_rack(float(rk[0]), float(rk[1]))
	# 中二階（事務と小物置き場）。下は暗い
	_fx(6.5, 2.9, -5.5, 7.0, 0.2, 9.0, M["planks"])
	for pp in [[3.2, -1.2], [9.7, -1.2], [3.2, -9.7]]:
		_fx(float(pp[0]), 0.0, float(pp[1]), 0.2, 2.9, 0.2, M["rust"])
	var ramp := box(Vector3(cx + 3.75, 1.42, cz + 2.75), Vector3(1.5, 0.2, 8.08), M["planks"])
	ramp.rotation.x = atan2(3.0, 7.5)
	_fx(6.9, 3.1, -1.05, 5.2, 1.0, 0.08, M["rust"])
	_fx(3.05, 3.1, -6.0, 0.08, 1.0, 8.0, M["rust"])
	_table(8.6, -8.4, 1.8, 0.9, 3.1)
	_fx(5.0, 3.1, -9.2, 1.0, 1.0, 1.0, M["planks"])
	_fx(8.5, 0.0, -6.0, 1.2, 1.2, 1.2, M["planks"])
	_fx(6.8, 0.0, -7.5, 1.2, 1.0, 1.2, M["planks"])
	_fx(-8.8, 0.0, 0.0, 1.3, 1.9, 2.2, flat_mat(Color(0.62, 0.5, 0.16), 0.7))      # 荷役車
	_fx(-8.8, 0.0, 1.6, 1.0, 0.12, 1.2, M["iron"], false)
	for k in 3:
		_fx(1.2 - k * 1.3, 0.0, -8.9, 1.15, 0.9 + (k % 2) * 0.5, 1.15, M["planks"])
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.82, 0.6)
	l.light_energy = 0.55
	l.omni_range = 11.0
	l.shadow_enabled = true
	l.position = Vector3(cx - 1.0, 5.2, cz + 1.0)
	add_child(l)
	box(l.position + Vector3(0, 0.3, 0), Vector3(0.14, 0.14, 0.14), M["bulb"], false)
	comp_c = keep


func _truck(x: float, z: float, jeep := false) -> void:
	var body := _olive()
	var dark := flat_mat(Color(0.05, 0.05, 0.055), 0.6)
	if jeep:
		_fx(x, 0.55, z, 1.9, 0.9, 4.1, body)
		_fx(x, 1.45, z + 0.5, 1.8, 0.7, 2.0, dark)
	else:
		_fx(x, 0.95, z + 1.1, 2.4, 2.3, 5.0, body)
		_fx(x, 0.95, z - 2.5, 2.3, 1.9, 2.0, body)
		_fx(x, 2.0, z - 3.52, 2.0, 0.7, 0.05, dark, false)
	for sx in [-1.0, 1.0]:
		for wz in ([-1.3, 1.3] if jeep else [-2.4, 0.4, 2.6]):
			_fx(x + sx * (0.85 if jeep else 1.05), 0.0, z + wz, 0.36, 0.95 if not jeep else 0.8, 0.95, dark)


# 車庫：南が開いた屋根つきの置き場。車の陰を伝って抜けられる
func _garage(cx: float, cz: float) -> void:
	var keep := comp_c
	comp_c = Vector3(cx, 0, cz)
	var hh := 4.6
	var wm: Material = M["concrete"]
	roofs.append({"x": cx, "z": cz - 1.7, "w": 20.6, "d": 16.6, "h": hh + 0.2})
	_wall(-10.0, -10.0, 10.0, -10.0, 0.0, hh, wm)
	_wall(-10.0, -10.0, -10.0, 6.6, 0.0, hh, wm)
	_wall(10.0, -10.0, 10.0, 6.6, 0.0, hh, wm)
	box(Vector3(cx, hh + 0.1, cz - 1.7), Vector3(20.6, 0.2, 16.6), M["iron"])
	for px in [-3.4, 3.4]:
		_fx(px, 0.0, 6.4, 0.4, hh, 0.4, wm)
	box(Vector3(cx, 0.02, cz), Vector3(20.0, 0.04, 20.6), M["concrete"], false)
	_truck(-6.7, -2.4)
	_truck(0.0, -2.0)
	_truck(6.7, -1.0, true)
	_table(7.6, -9.1, 3.6, 0.9, 0.0)
	_fx(3.6, 0.0, -9.3, 1.0, 1.8, 0.6, M["iron"])
	for k in 4:
		cyl(Vector3(cx - 9.2, 0.14 + k * 0.27, cz + 4.6), 0.46, 0.46, 0.26, flat_mat(Color(0.05, 0.05, 0.05), 0.9))
	box(Vector3(cx - 9.2, 0.55, cz + 4.6), Vector3(0.9, 1.1, 0.9), M["rust"]).visible = false
	for k in 3:
		cyl(Vector3(cx + 9.0, 0.45, cz + 5.4 - k * 0.8), 0.3, 0.3, 0.9, M["rust"])
	box(Vector3(cx + 9.0, 0.45, cz + 4.6), Vector3(0.7, 0.9, 2.4), M["rust"]).visible = false
	_fx(-3.0, 0.0, 9.0, 1.2, 1.0, 1.2, M["planks"])
	_fx(4.0, 0.0, 8.6, 2.2, 0.9, 1.0, M["planks"])
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.8, 0.55)
	l.light_energy = 0.5
	l.omni_range = 8.0
	l.position = Vector3(cx + 3.4, 3.9, cz - 6.0)
	add_child(l)
	box(l.position + Vector3(0, 0.3, 0), Vector3(0.14, 0.14, 0.14), M["bulb"], false)
	comp_c = keep


func _fence(gaps_s: Array, gaps_e: Array) -> void:
	var fm: Material = M["rust"]
	_wall_gaps("x", 10.4, -10.4, 10.4, gaps_s, 0.0, 2.5, fm)
	_wall_gaps("z", 10.4, -10.4, 10.4, gaps_e, 0.0, 2.5, fm)
	_wall(-10.4, -10.4, 10.4, -10.4, 0.0, 2.5, fm, 0.2)
	_wall(-10.4, -10.4, -10.4, 10.4, 0.0, 2.5, fm, 0.2)


# 資材置き場：柵の中に輸送用の箱。箱の上に登れる
func _yard(cx: float, cz: float) -> void:
	var keep := comp_c
	comp_c = Vector3(cx, 0, cz)
	_fence([[-2.2, 2.2]], [[-2.2, 2.2]])
	var cols := [flat_mat(Color(0.42, 0.16, 0.11), 0.75, 0.2), flat_mat(Color(0.16, 0.25, 0.3), 0.75, 0.2), _olive(), flat_mat(Color(0.5, 0.42, 0.26), 0.75, 0.2)]
	var k := 0
	for it in [[-7.6, -5.4, false, 2], [-7.6, 2.2, false, 1], [-4.5, -5.4, false, 1], [5.6, -8.0, true, 2], [5.6, -5.0, true, 1], [5.0, 7.4, true, 1], [-1.2, 6.6, false, 1]]:
		var ax: bool = it[2]
		var size := Vector3(6.06, 2.6, 2.44) if ax else Vector3(2.44, 2.6, 6.06)
		for lv in int(it[3]):
			box(Vector3(cx + float(it[0]), 1.3 + lv * 2.6, cz + float(it[1])), size, cols[(k + lv) % cols.size()])
		roofs.append({"x": cx + float(it[0]), "z": cz + float(it[1]), "w": size.x, "d": size.z, "h": 2.6 * int(it[3])})
		k += 1
	for i in 4:
		clutter(cx + rng.randf_range(-2.5, 2.5), cz + rng.randf_range(-3.0, 2.0))
	comp_c = keep


# 燃料置き場：柵の中に貯槽が二つとポンプ小屋
func _fuel(cx: float, cz: float) -> void:
	var keep := comp_c
	comp_c = Vector3(cx, 0, cz)
	_fence([[-2.2, 2.2]], [])
	var tm := flat_mat(Color(0.55, 0.53, 0.48), 0.6, 0.4)
	for tx in [-4.8, 3.2]:
		cyl(Vector3(cx + tx, 3.0, cz - 3.6), 3.0, 3.0, 6.0, tm)
		cyl(Vector3(cx + tx, 6.25, cz - 3.6), 0.4, 3.0, 0.5, tm)
		box(Vector3(cx + tx, 3.0, cz - 3.6), Vector3(4.6, 6.0, 4.6), tm).visible = false
		roofs.append({"x": cx + tx, "z": cz - 3.6, "w": 4.6, "d": 4.6, "h": 6.0})
		_fx(tx, 0.5, 0.8, 0.16, 0.16, 5.6, M["rust"], false)
	_fx(-0.8, 0.5, 3.6, 8.2, 0.16, 0.16, M["rust"], false)
	_fx(6.6, 0.0, 6.6, 3.6, 3.0, 3.6, M["concrete"])
	roofs.append({"x": cx + 6.6, "z": cz + 6.6, "w": 3.6, "d": 3.6, "h": 3.0})
	for k in 5:
		cyl(Vector3(cx - 8.6 + (k % 3) * 0.75, 0.45, cz + 7.6 + (k / 3) * 0.8), 0.3, 0.3, 0.9, M["rust"])
	box(Vector3(cx - 7.9, 0.45, cz + 8.0), Vector3(2.3, 0.9, 1.7), M["rust"]).visible = false
	var rl := OmniLight3D.new()
	rl.light_color = Color(1.0, 0.25, 0.15)
	rl.light_energy = 0.8
	rl.omni_range = 7.0
	rl.position = Vector3(cx - 0.8, 6.9, cz - 3.6)
	add_child(rl)
	comp_c = keep


# 設備棟：中には入れない。窓のない箱に、配管と換気口と鉄の扉
func _util(cx: float, cz: float, hh: float) -> void:
	var keep := comp_c
	comp_c = Vector3(cx, 0, cz)
	roofs.append({"x": cx, "z": cz, "w": 21.0, "d": 21.0, "h": hh})
	box(Vector3(cx, hh * 0.5, cz), Vector3(21.0, hh, 21.0), walls[1])
	box(Vector3(cx, hh + 0.25, cz), Vector3(21.4, 0.5, 21.4), M["concrete"], false)
	var dark := flat_mat(Color(0.07, 0.07, 0.075), 0.7)
	for sd in [-1.0, 1.0]:
		_fx(sd * 4.0, 0.0, sd * 10.56, 1.1, 2.1, 0.08, M["iron"], false)
		_fx(-sd * 5.0, hh - 2.2, sd * 10.56, 3.2, 1.2, 0.08, dark, false)
		_fx(sd * 10.56, hh - 2.2, sd * 3.0, 0.08, 1.2, 3.2, dark, false)
		cyl(Vector3(cx + sd * 10.75, hh * 0.5, cz - sd * 7.0), 0.13, 0.13, hh, M["rust"])
		cyl(Vector3(cx + sd * 10.75, hh * 0.5, cz - sd * 6.5), 0.08, 0.08, hh, M["rust"])
	for k in 3:
		_fx(-6.0 + k * 2.2, hh + 0.5, 5.0, 1.4, 1.0, 1.4, M["rust"])
	cyl(Vector3(cx + 5.0, hh + 1.6, cz - 5.0), 0.5, 0.6, 2.2, M["rust"])
	if int(hh * 10) % 2 == 0:
		cyl(Vector3(cx - 5.5, hh + 1.9, cz - 4.5), 1.9, 1.9, 2.8, flat_mat(Color(0.5, 0.48, 0.44), 0.6, 0.3))     # 水槽
	comp_c = keep


# 四隅の見張り台
func _corner_towers() -> void:
	for sx in [-1.0, 1.0]:
		for sz2 in [-1.0, 1.0]:
			var c: Vector3 = Vector3(sx * 82.0, 0, sz2 * 82.0)
			for lx in [-1.0, 1.0]:
				for lz in [-1.0, 1.0]:
					box(c + Vector3(lx * 1.6, 3.5, lz * 1.6), Vector3(0.25, 7.0, 0.25), M["rust"])
			box(c + Vector3(0, 7.1, 0), Vector3(4.0, 0.2, 4.0), M["planks"])
			box(c + Vector3(0, 9.6, 0), Vector3(4.6, 0.15, 4.6), M["iron"], false)
			for k in 4:
				var a := k * PI / 2
				box(c + Vector3(cos(a) * 1.95, 7.7, sin(a) * 1.95), Vector3(0.1 + absf(sin(a)) * 3.9, 1.0, 0.1 + absf(cos(a)) * 3.9), M["planks"], false)
			var sp := SpotLight3D.new()
			sp.light_color = Color(1.0, 0.93, 0.8)
			sp.light_energy = 2.2
			sp.spot_range = 46.0
			sp.spot_angle = 16.0
			add_child(sp)
			sp.global_position = c + Vector3(0, 8.6, 0)
			sp.look_at(Vector3(sx * 40.0, 0, sz2 * 40.0), Vector3.UP)


# 検問の門：通りを壁で塞ぎ、真ん中だけ開けてある。向こうが見通せない
func _checkgates() -> void:
	for seg in [[Vector2i(1, 0), Vector2i(1, 1)], [Vector2i(3, 3), Vector2i(3, 4)], [Vector2i(2, 3), Vector2i(2, 4)], [Vector2i(4, 4), Vector2i(4, 5)], [Vector2i(0, 2), Vector2i(1, 2)], [Vector2i(2, 2), Vector2i(3, 2)], [Vector2i(3, 4), Vector2i(4, 4)], [Vector2i(1, 4), Vector2i(2, 4)], [Vector2i(4, 3), Vector2i(5, 3)], [Vector2i(3, 0), Vector2i(3, 1)], [Vector2i(2, 1), Vector2i(3, 1)], [Vector2i(1, 3), Vector2i(2, 3)]]:
		var a := node_pos(seg[0])
		var b := node_pos(seg[1])
		var mid := (a + b) * 0.5
		var clash := false
		for bm in beams:
			if ((bm["a"] + bm["b"]) * 0.5 as Vector3).distance_to(mid) < 6.0:
				clash = true
		if clash:
			continue
		var along := (b - a).normalized()
		var side := Vector3(-along.z, 0, along.x)
		mid += along * 5.0
		for s in [-1.0, 1.0]:
			var c: Vector3 = mid + side * s * 3.85
			box(c + Vector3(0, 1.7, 0), Vector3(absf(side.x) * 2.3 + absf(along.x) * 0.4, 3.4, absf(side.z) * 2.3 + absf(along.z) * 0.4), M["concrete"])
			box(mid + side * s * 2.7 + Vector3(0, 2.0, 0), Vector3(0.5, 4.0, 0.5), M["concrete"])
		box(mid + Vector3(0, 4.1, 0), Vector3(absf(side.x) * 5.9 + absf(along.x) * 0.3, 0.3, absf(side.z) * 5.9 + absf(along.z) * 0.3), M["rust"], false)
		if (seg[0].x + seg[0].y) % 2 == 0:
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.8, 0.55)
			l.light_energy = 0.6
			l.omni_range = 6.5
			l.position = mid + Vector3(0, 3.7, 0)
			add_child(l)
			box(l.position, Vector3(0.14, 0.14, 0.14), M["bulb"], false)


# ---------- 通りを塞ぐ：両脇に箱・資材・壁を置いて見通しを切る。真ん中の一本道だけ残す ----------
func _street_fill() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 90417
	var cols := [flat_mat(Color(0.42, 0.16, 0.11), 0.75, 0.2), flat_mat(Color(0.16, 0.25, 0.3), 0.75, 0.2), _olive(), flat_mat(Color(0.5, 0.42, 0.26), 0.75, 0.2)]
	var net := flat_mat(Color(0.2, 0.24, 0.14), 0.95)
	var avoid: Array = []
	for gi in 3:
		avoid.append([_gate_pos(gi), 9.0])
	for bm in beams:
		avoid.append([(bm["a"] + bm["b"]) * 0.5, 5.0])
	for d in doors:
		avoid.append([d["c"], 4.2])
	for ax in 2:
		for li in NB + 1:
			for si in NB:
				var a: Vector3 = node_pos(Vector2i(si, li)) if ax == 0 else node_pos(Vector2i(li, si))
				var b: Vector3 = node_pos(Vector2i(si + 1, li)) if ax == 0 else node_pos(Vector2i(li, si + 1))
				var mid: Vector3 = (a + b) * 0.5
				var along: Vector3 = (b - a).normalized()
				var side := Vector3(-along.z, 0, along.x)
				for s in [-1.0, 1.0]:
					# 隣の区画が倉庫・車庫なら、車の出入り口の前は空けておく
					var bc := Vector2i(si, li - 1 if s * (1.0 if ax == 0 else -1.0) < 0.0 else li) if ax == 0 else Vector2i(li - 1 if s * -1.0 < 0.0 else li, si)
					var kind: String = BASE_PLAN.get(bc, "util")
					if ax == 0 and (kind == "ware" or kind == "garage"):
						continue
					if bc.x < 0 or bc.y < 0 or bc.x >= NB or bc.y >= NB:
						continue           # 外壁の側
					for slot in [[-7.5, true], [-0.8, false], [9.2, false]]:
						if r.randf() > 0.62:
							continue
						var c: Vector3 = mid + along * float(slot[0]) + side * s * 3.35
						var bad := in_pit(c, 1.7)
						for av in avoid:
							if (av[0] as Vector3).distance_to(c) < float(av[1]):
								bad = true
						if bad:
							continue
						var lx: float = absf(along.x)
						var pick := r.randi_range(0, 4) if slot[1] else r.randi_range(5, 7)
						match pick:
							0, 1:       # 輸送用の箱（たまに二段）
								var sz := Vector3(6.06 * lx + 2.44 * (1.0 - lx), 2.6, 6.06 * (1.0 - lx) + 2.44 * lx)
								var mt = cols[r.randi_range(0, 3)]
								box(c + Vector3(0, 1.3, 0), sz, mt)
								if pick == 1:
									box(c + Vector3(0, 3.9, 0), sz, cols[r.randi_range(0, 3)])
							2:          # 目隠しの壁：裏に細い抜け道ができる
								var cw: Vector3 = mid + along * float(slot[0]) + side * s * 2.5
								box(cw + Vector3(0, 1.15, 0), Vector3(6.0 * lx + 0.3 * (1.0 - lx), 2.3, 6.0 * (1.0 - lx) + 0.3 * lx), M["concrete"])
							3:          # 差し掛け屋根の資材置き
								box(c + Vector3(0, 2.7, 0), Vector3(6.2 * lx + 2.6 * (1.0 - lx), 0.1, 6.2 * (1.0 - lx) + 2.6 * lx), M["iron"], false)
								for e in [-2.9, 2.9]:
									box(c + along * e - side * s * 1.2 + Vector3(0, 1.35, 0), Vector3(0.12, 2.7, 0.12), M["rust"])
								for e in [-1.7, 0.2, 1.9]:
									box(c + along * e + side * s * 0.3 + Vector3(0, 0.6, 0), Vector3(1.3, 1.2, 1.3), M["planks"])
							4:          # 荷台つきの車の代わりに、幌をかけた大きな荷
								box(c + Vector3(0, 1.0, 0), Vector3(5.0 * lx + 2.2 * (1.0 - lx), 2.0, 5.0 * (1.0 - lx) + 2.2 * lx), net)
							5:          # 木箱の山
								box(c + Vector3(0, 0.7, 0), Vector3(1.8, 1.4, 1.8), M["planks"])
								box(c + along * 0.2 + Vector3(0, 1.75, 0), Vector3(1.0, 0.7, 1.0), M["planks"])
							6:          # 土のうの低い壁：しゃがめば隠れる
								var cs: Vector3 = mid + along * float(slot[0]) + side * s * 2.7
								box(cs + Vector3(0, 0.5, 0), Vector3(2.6 * lx + 0.6 * (1.0 - lx), 1.0, 2.6 * (1.0 - lx) + 0.6 * lx), M["sand"])
							7:          # ドラム缶
								for e in [-0.5, 0.5]:
									cyl(c + along * e + Vector3(0, 0.45, 0), 0.3, 0.3, 0.9, M["rust"])
								box(c + Vector3(0, 0.45, 0), Vector3(1.6 * lx + 0.6 * (1.0 - lx), 0.9, 1.6 * (1.0 - lx) + 0.6 * lx), M["rust"]).visible = false
				# 三本に一本、頭上に偽装網を張る
				if (si + li * 2 + ax) % 3 == 0:
					var nc: Vector3 = mid - along * 6.0 + Vector3(0, 4.7, 0)
					box(nc, Vector3(8.0 * absf(along.x) + 10.4 * absf(side.x), 0.05, 8.0 * absf(along.z) + 10.4 * absf(side.z)), net, false)


# 火花：カメラを壊した時など
func sparks(pos: Vector3, n := 26) -> void:
	var ps := CPUParticles3D.new()
	ps.one_shot = true
	ps.explosiveness = 0.92
	ps.amount = n
	ps.lifetime = 0.55
	ps.direction = Vector3(0, 0.4, 0)
	ps.spread = 180.0
	ps.initial_velocity_min = 1.5
	ps.initial_velocity_max = 5.5
	ps.gravity = Vector3(0, -9.8, 0)
	ps.scale_amount_min = 0.5
	ps.scale_amount_max = 1.0
	var qm := QuadMesh.new()
	qm.size = Vector2(0.03, 0.03)
	var pm := StandardMaterial3D.new()
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.albedo_color = Color(1.0, 0.75, 0.3)
	pm.emission_enabled = true
	pm.emission = Color(1.0, 0.6, 0.2)
	pm.emission_energy_multiplier = 6.0
	pm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.material = pm
	ps.mesh = qm
	add_child(ps)
	ps.global_position = pos
	ps.emitting = true
	var l := OmniLight3D.new()
	l.light_color = Color(0.7, 0.85, 1.0)
	l.light_energy = 3.0
	l.omni_range = 5.0
	add_child(l)
	l.global_position = pos
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, 0.05)
	tw.tween_property(l, "light_energy", 2.2, 0.03)
	tw.tween_property(l, "light_energy", 0.0, 0.12)
	tw.tween_callback(l.queue_free)
	get_tree().create_timer(1.5).timeout.connect(ps.queue_free)


func _cam_break_fx(pos: Vector3) -> void:
	sparks(pos, 34)
	sfx("click", pos, 4.0)
	# ガラスと外装のかけらが落ちる
	for i in 5:
		var sh := box(pos + Vector3(randf_range(-0.1, 0.1), 0.0, randf_range(-0.1, 0.1)), Vector3(randf_range(0.02, 0.06), 0.01, randf_range(0.02, 0.05)), flat_mat(Color(0.08, 0.09, 0.1), 0.2, 0.6), false)
		var tw := sh.create_tween().set_parallel(true)
		var fall := sqrt(maxf(pos.y, 0.1) / 4.9)
		tw.tween_property(sh, "position:y", 0.02, fall).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(sh, "position:x", sh.position.x + randf_range(-0.5, 0.5), fall)
		tw.tween_property(sh, "position:z", sh.position.z + randf_range(-0.5, 0.5), fall)
		tw.tween_property(sh, "rotation", Vector3(randf_range(-6, 6), randf_range(-6, 6), 0), fall)
	# 煙が細く上がり、しばらく火花が散る
	var sm := CPUParticles3D.new()
	sm.amount = 10
	sm.lifetime = 1.6
	sm.direction = Vector3(0, 1, 0)
	sm.spread = 12.0
	sm.initial_velocity_min = 0.25
	sm.initial_velocity_max = 0.5
	sm.gravity = Vector3.ZERO
	sm.scale_amount_min = 1.0
	sm.scale_amount_max = 2.2
	var q2 := QuadMesh.new()
	q2.size = Vector2(0.14, 0.14)
	var m2 := StandardMaterial3D.new()
	m2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m2.albedo_color = Color(0.35, 0.35, 0.36, 0.22)
	m2.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q2.material = m2
	sm.mesh = q2
	add_child(sm)
	sm.global_position = pos
	get_tree().create_timer(9.0).timeout.connect(func():
		if is_instance_valid(sm):
			sm.emitting = false
			get_tree().create_timer(2.0).timeout.connect(sm.queue_free))
	for k in 5:
		get_tree().create_timer(0.5 + k * randf_range(0.9, 1.7)).timeout.connect(func():
			sparks(pos, 8)
			sfx("click", pos, -6.0))


var house_c: Array = []      # 中を通り抜けられる、ほかの建物
const HOUSES := [Vector2i(1, 2), Vector2i(3, 0), Vector2i(1, 4), Vector2i(3, 3)]


func _compound(cx: float, cz: float, hq := true) -> void:
	# 検問所の詰所：二階建て。真ん中に廊下、両側に部屋、北東の部屋に階段。澪は二階の南西の部屋
	var keep := comp_c
	comp_c = Vector3(cx, 0, cz)
	if not hq:
		house_c.append(comp_c)
	roofs.append({"x": cx, "z": cz, "w": 20.6, "d": 20.6, "h": 7.0})
	var wm: Material = walls[1 if hq else (house_c.size() % walls.size())]
	var im: Material = M["concrete"]
	var fl := 3.4
	for st in 2:
		var y0 := st * fl
		# 外壁（南北に出入口。二階の外壁に戸口はない）
		var door: Array = [[-0.85, 0.85]] if st == 0 else []
		_wall_gaps("x", 10.0, -10.0, 10.0, door, y0, fl, wm)
		_wall_gaps("x", -10.0, -10.0, 10.0, door, y0, fl, wm)
		_wall(10.0, -10.0, 10.0, 10.0, y0, fl, wm)
		_wall(-10.0, -10.0, -10.0, 10.0, y0, fl, wm)
		# 廊下の両側の壁。部屋ごとに戸口
		# 一階の当直室と食堂は、廊下側がガラス窓。二階は事務室
		_wall_gaps("z", -1.8, -10.0, 10.0, [[-9.3, -6.7, 1.0, 2.2], [-5.8, -4.4], [4.4, 5.8], [6.7, 9.3, 1.0, 2.2]] if st == 0 else [[-5.8, -4.4], [4.4, 5.8]], y0, fl, im)
		_wall_gaps("z", 1.8, -10.0, 10.0, [[-5.8, -4.4], [4.4, 5.8], [6.7, 9.3, 1.0, 2.2]] if st == 1 else [[-5.8, -4.4], [4.4, 5.8]], y0, fl, im)
		# 部屋を南北に分ける壁
		_wall(-10.0, 0.0, -1.8, 0.0, y0, fl, im)
		_wall(1.8, 0.0, 10.0, 0.0, y0, fl, im)
	# 二階の床（階段の上だけ抜く）と屋根
	for pc in [[-10.0, -7.6, 10.0, 10.0], [-10.0, -10.0, 2.5, -7.6], [9.0, -10.0, 10.0, -7.6], [2.5, -10.0, 9.0, -9.6]]:
		box(Vector3(cx + (float(pc[0]) + float(pc[2])) * 0.5, fl - 0.12, cz + (float(pc[1]) + float(pc[3])) * 0.5), Vector3(float(pc[2]) - float(pc[0]), 0.24, float(pc[3]) - float(pc[1])), M["planks"])
	box(Vector3(cx, fl * 2 + 0.1, cz), Vector3(20.6, 0.24, 20.6), wm)
	box(Vector3(cx, 0.02, cz), Vector3(20.0, 0.04, 20.0), M["concrete"], false)
	# 階段（坂）：北東の部屋を西から東へ上がる
	var run := 5.5
	var ramp := box(Vector3(cx + 3.5 + run * 0.5, fl * 0.5 - 0.1, cz - 8.6), Vector3(sqrt(run * run + fl * fl), 0.2, 1.9), M["planks"])
	ramp.rotation.z = atan2(fl, run)
	for k in 9:
		box(Vector3(cx + 3.5 + (k + 0.5) * run / 9.0, (k + 0.5) * fl / 9.0 + 0.04, cz - 8.6), Vector3(0.1, 0.06, 1.9), M["rust"], false)
	box(Vector3(cx + 5.7, fl + 0.5, cz - 7.55), Vector3(6.5, 1.0, 0.08), M["rust"])      # 吹き抜けの手すり
	# 部屋ごとの使い道
	var olive := StandardMaterial3D.new()
	olive.albedo_color = Color(0.3, 0.31, 0.22)
	olive.roughness = 1.0
	var screen := StandardMaterial3D.new()
	screen.albedo_color = Color(0.1, 0.16, 0.2)
	screen.emission_enabled = true
	screen.emission = Color(0.35, 0.6, 0.75)
	screen.emission_energy_multiplier = 1.4
	var iron: Material = M["iron"]
	var wood: Material = M["planks"]
	# --- 一階 北西：当直室（監視の画面、無線、鍵の棚）
	_table(-9.1, -5.0, 1.0, 2.6, 0.0)
	for k in (3 if hq else 0):
		_fx(-9.35, 0.78, -5.9 + k * 0.9, 0.08, 0.42, 0.6, screen, false)
	_fx(-8.2, 0.0, -5.0, 0.45, 0.46, 0.45, wood)                # 椅子
	_fx(-8.4, 0.46, -5.0, 0.06, 0.5, 0.45, wood, false)
	_fx(-9.0, 0.78, -3.4, 0.5, 0.3, 0.4, iron, false)           # 無線機
	_fx(-5.0, 0.0, -9.6, 1.8, 1.9, 0.5, iron)                   # ロッカー
	_fx(-2.2, 1.2, -1.6, 0.06, 0.6, 0.9, wood, false)           # 鍵の板
	# --- 一階 南西：食堂
	_table(-6.0, 5.0, 1.0, 3.4, 0.0)
	_fx(-6.9, 0.0, 5.0, 0.34, 0.44, 3.2, wood)
	_fx(-5.1, 0.0, 5.0, 0.34, 0.44, 3.2, wood)
	_fx(-6.5, 0.0, 9.45, 3.4, 0.9, 0.7, iron)                   # 流しと焜炉
	_fx(-9.5, 0.0, 8.6, 0.7, 1.7, 0.7, iron)                    # 食器の棚
	for k in 4:
		_fx(-6.6 + k * 0.5, 0.78, 4.2 + k * 0.5, 0.16, 0.1, 0.16, M["concrete"], false)
	# --- 一階 南東：倉庫
	for k in 3:
		_shelf(9.55, 2.2 + k * 2.4, 0.0)
	for it in [[4.0, 8.9, 0.0], [5.25, 8.9, 0.0], [4.6, 8.9, 1.1], [3.2, 1.2, 0.0], [6.8, 6.0, 0.0]]:
		_fx(float(it[0]), float(it[2]), float(it[1]), 1.1, 1.1, 1.1, wood)
	for k in 3:
		cyl(Vector3(cx + 8.9 - k * 0.75, 0.45, cz + 9.3), 0.3, 0.3, 0.9, M["rust"])
	# --- 一階 北東：階段室（階段下に物置き）
	_fx(8.6, 0.0, -6.6, 1.1, 0.9, 1.6, wood)
	_fx(2.3, 1.1, -2.0, 0.06, 0.9, 1.4, wood, false)            # 掲示板
	# --- 二階 北西：寝室
	for k in 3:
		_bunk(-9.3, -8.6 + k * 3.0, fl, olive)
	_bunk(-4.4, -8.6, fl, olive)
	for k in 2:
		_fx(-7.8, fl, -8.6 + k * 3.0, 0.5, 0.4, 0.8, iron)        # 足元の箱
	# --- 二階 南西：留置に使っている空き部屋
	_fx(-8.9, fl, 8.6, 1.9, 0.14, 0.9, olive, false)            # 床の寝具
	_fx(-3.6, fl, 8.9, 0.45, 0.46, 0.45, wood)                  # 見張りの椅子
	cyl(Vector3(cx - 9.4, fl + 0.18, cz + 1.0), 0.16, 0.14, 0.36, M["rust"])
	# --- 二階 南東：事務室
	_table(7.0, 5.0, 2.2, 1.0, fl)
	_fx(7.0, fl, 5.9, 0.45, 0.46, 0.45, wood)
	_fx(7.4, fl + 0.78, 5.0, 0.5, 0.36, 0.08, screen, false)
	for k in 3:
		_fx(4.0 + k * 0.62, fl, 9.6, 0.55, 1.35, 0.6, iron)       # 書類棚
	_fx(9.55, fl, 2.0, 0.7, 0.9, 0.7, iron)                     # 金庫
	_fx(9.82, fl + 1.2, 5.0, 0.04, 1.1, 1.8, M["concrete"], false)   # 壁の地図
	# --- 二階 北東：階段の上と装具置き場
	_fx(9.6, fl, -3.0, 0.5, 1.9, 2.4, iron)
	_fx(5.0, fl, -0.5, 2.4, 0.44, 0.4, wood)
	# 雨戸を閉めた窓（外と内）
	for st in 2:
		for wv in [-6.0, 6.0]:
			for sd in [-1.0, 1.0]:
				_fx(wv, st * fl + 1.25, sd * 10.17, 1.3, 1.2, 0.06, wood, false)
				_fx(wv, st * fl + 1.25, sd * 9.83, 1.3, 1.2, 0.06, wood, false)
				_fx(sd * 10.17, st * fl + 1.25, wv, 0.06, 1.2, 1.3, wood, false)
				_fx(sd * 9.83, st * fl + 1.25, wv, 0.06, 1.2, 1.3, wood, false)
	# 扉：廊下から各部屋へ、それと南北の出入口
	for st in 2:
		for zz in [-5.8, 4.4]:
			_door(-1.8, zz, "z", 1.4, st * fl, -1.0)
			_door(1.8, zz, "z", 1.4, st * fl, 1.0)
	_door(-0.85, 10.0, "x", 1.7, 0.0, 1.0)
	_door(-0.85, -10.0, "x", 1.7, 0.0, -1.0)
	# 灯り：廊下、当直室、食堂、留置の部屋。寝室と事務室と倉庫は消えている
	var lamps: Array = [[0.0, 2.6, -3.0, 0.9], [0.0, fl + 2.6, 3.0, 0.8], [6.0, 2.6, -5.0, 0.6], [0.0, 2.6, 6.5, 0.5], [-6.0, fl + 2.6, 5.0, 0.7], [-6.0, 2.6, 5.0, 0.45], [-6.5, 2.6, -5.0, 0.35]]
	if not hq:
		lamps = lamps.slice(0, 3)
	# 出入口の上の外灯
	for sd in [-1.0, 1.0]:
		var ol := OmniLight3D.new()
		ol.light_color = Color(1.0, 0.8, 0.55)
		ol.light_energy = 0.7 if hq else 0.4
		ol.omni_range = 6.0
		ol.position = Vector3(cx, 2.9, cz + sd * 10.6)
		add_child(ol)
		box(ol.position + Vector3(0, 0.1, -sd * 0.3), Vector3(0.16, 0.16, 0.16), M["bulb"], false)
		box(Vector3(cx, 2.55, cz + sd * 10.5), Vector3(2.4, 0.06, 1.0), M["iron"], false)     # 庇
	if hq:
		# 屋上の無線の柱と赤い灯：遠くからの目印
		cyl(Vector3(cx - 7.0, fl * 2 + 4.2, cz - 7.0), 0.05, 0.09, 8.0, M["rust"])
		var rl := OmniLight3D.new()
		rl.light_color = Color(1, 0.15, 0.1)
		rl.light_energy = 1.6
		rl.omni_range = 9.0
		rl.position = Vector3(cx - 7.0, fl * 2 + 8.3, cz - 7.0)
		add_child(rl)
		box(rl.position, Vector3(0.2, 0.2, 0.2), M["bulb"], false)
		for k in 3:
			box(Vector3(cx + 4.0 + k * 1.4, fl * 2 + 0.75, cz + 6.0), Vector3(1.0, 1.1, 1.0), M["rust"])     # 屋上の水槽と室外機
	for lp in lamps:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.74, 0.46)
		l.light_energy = float(lp[3])
		l.omni_range = 7.5
		l.shadow_enabled = true
		l.position = Vector3(cx + float(lp[0]), float(lp[1]), cz + float(lp[2]))
		add_child(l)
		box(l.position + Vector3(0, 0.25, 0), Vector3(0.12, 0.12, 0.12), M["bulb"], false)
	var ml := OmniLight3D.new()
	ml.light_color = Color(0.5, 0.75, 0.9)
	ml.light_energy = 0.35 if hq else 0.0
	ml.omni_range = 3.5
	ml.position = Vector3(cx - 8.9, 1.2, cz - 5.0)
	add_child(ml)

	if hq:
		_place_asset("sandbags", Vector3(cx - 3.0, 0, cz + 11.6), 0.0)
		_place_asset("sandbags", Vector3(cx + 3.2, 0, cz - 11.6), PI)
	else:
		comp_c = keep


func _fx(x: float, y: float, z: float, sx: float, sy: float, sz2: float, mat: Material, solid := true) -> void:
	box(Vector3(comp_c.x + x, y + sy * 0.5, comp_c.z + z), Vector3(sx, sy, sz2), mat, solid)


func _table(x: float, z: float, w: float, d: float, y0: float) -> void:
	_fx(x, y0 + 0.72, z, w, 0.06, d, M["planks"])
	for sx in [-1.0, 1.0]:
		for sz2 in [-1.0, 1.0]:
			_fx(x + sx * (w * 0.5 - 0.06), y0, z + sz2 * (d * 0.5 - 0.06), 0.07, 0.72, 0.07, M["planks"], false)


func _bunk(x: float, z: float, y0: float, cloth: Material) -> void:
	for lv in [0.32, 1.32]:
		_fx(x, y0 + lv, z, 0.9, 0.16, 1.9, cloth)
		_fx(x, y0 + lv - 0.05, z, 0.94, 0.05, 1.94, M["rust"], false)
	for sx in [-1.0, 1.0]:
		for sz2 in [-1.0, 1.0]:
			_fx(x + sx * 0.45, y0, z + sz2 * 0.95, 0.05, 1.7, 0.05, M["rust"], false)


func _shelf(x: float, z: float, y0: float) -> void:
	for lv in 4:
		_fx(x, y0 + 0.25 + lv * 0.5, z, 0.45, 0.04, 2.0, M["planks"], false)
	for sz2 in [-1.0, 1.0]:
		_fx(x, y0, z + sz2 * 1.0, 0.45, 1.9, 0.05, M["rust"], false)
	_fx(x, y0, z, 0.45, 1.9, 2.0, M["rust"])
	for lv in 3:
		_fx(x - 0.05, y0 + 0.29 + lv * 0.5, z + (lv - 1) * 0.5, 0.3, 0.26, 0.4, M["planks"], false)


# ---------- 扉：開け閉めできる。閉めれば視線を切れる ----------
var doors: Array = []


func _door(hx: float, hz: float, along: String, w: float, y0: float, swing: float) -> void:
	var piv := Node3D.new()
	piv.position = comp_c + Vector3(hx, y0, hz)
	add_child(piv)
	var off := Vector3(w * 0.5, 1.1, 0) if along == "x" else Vector3(0, 1.1, w * 0.5)
	var size := Vector3(w - 0.04, 2.2, 0.06) if along == "x" else Vector3(0.06, 2.2, w - 0.04)
	var leaf := box(off, size, M["planks"], true, piv)
	var knob := Vector3(w - 0.14, 1.05, 0) if along == "x" else Vector3(0, 1.05, w - 0.14)
	box(knob - off, Vector3(0.14, 0.05, 0.14), M["iron"], false, leaf)
	doors.append({"wedged": false, "wm": null, "piv": piv, "t": 0.0, "k": 0.0, "sp": 3.0, "swing": swing, "c": piv.position + Vector3(off.x, 1.0, off.z)})


func _near_door():
	if phase != "play":
		return null
	var pp: Vector3 = player.global_position
	var best = null
	var bd := 1.9
	for d in doors:
		var c: Vector3 = d["c"]
		if absf(c.y - 1.0 - pp.y) > 1.6:
			continue
		var dd := Vector2(c.x - pp.x, c.z - pp.z).length()
		if dd < bd:
			bd = dd
			best = d
	return best


# くさび：閉めた扉の下に噛ませると、見張りは開けられない。背中を取られたくない扉を塞いでおく
func wedge_door() -> void:
	var d = _near_door()
	if d == null or float(d["t"]) > 0.01:
		return
	if d["wedged"]:
		player.start_act("くさびを外す", 0.8, func():
			d["wedged"] = false
			if is_instance_valid(d["wm"]):
				d["wm"].queue_free()
			player.wedges += 1
			sfx("click", null, -8.0))
	elif player.wedges > 0:
		player.start_act("くさびを噛ませる", 1.3, func():
			d["wedged"] = true
			player.wedges -= 1
			var c: Vector3 = d["c"]
			d["wm"] = box(Vector3(c.x, c.y - 0.96, c.z), Vector3(0.16, 0.07, 0.16), flat_mat(Color(0.75, 0.55, 0.15), 0.6), false)
			sfx("thud", null, -10.0)
			toast("くさびを噛ませた　残り %d" % player.wedges))
	else:
		toast("くさびがもうない")


func _door_use(d: Dictionary) -> void:
	if d.get("locked", false):
		if not has_key:
			toast("鍵が掛かっている。鍵は二階の東、事務室の鍵番が持っている")
			sfx("click", null, -8.0)
			return
		d["locked"] = false
		toast("鍵を開けた")
		sfx("click", null, -4.0)
	if d["wedged"]:
		toast("くさびが噛んでいる（%s で外す）" % kn("wedge"))
		return
	var quiet: bool = player.crouch > 0.5
	# しゃがんで開けると、まず細く開けてのぞける。もう一度で開けきる
	if float(d["t"]) > 0.5:
		d["t"] = 0.0
	elif quiet and float(d["t"]) < 0.01:
		d["t"] = 0.2
	else:
		d["t"] = 1.0
	d["sp"] = 0.9 if quiet else 3.2
	sfx("cloth", null, -10.0)
	if not quiet:
		sfx("click", null, -6.0)
		make_noise(d["c"], 8.0)


func _doors_tick(dt: float) -> void:
	for d in doors:
		# 見張りは歩きながら自分で開ける
		if float(d["t"]) < 0.5 and not d["wedged"] and not d.get("locked", false):
			for gd in guards:
				if gd.state != 3 and gd.velocity.length() > 0.4 and gd.global_position.distance_to(d["c"] - Vector3(0, 1.0, 0)) < 1.5:
					d["t"] = 1.0
					d["sp"] = 3.0
					break
		if absf(float(d["k"]) - float(d["t"])) > 0.0001:
			d["k"] = move_toward(float(d["k"]), float(d["t"]), dt * float(d["sp"]))
			d["piv"].rotation.y = float(d["swing"]) * 1.5 * smoothstep(0.0, 1.0, float(d["k"]))


func _intel_done(i: int) -> void:
	if got[i]:
		return
	var pp: Vector3 = player.global_position
	got[i] = true
	sfx("click", null, -4.0)
	toast(EVIDENCE[i])
	toast_t=6.0
	var left := 3 - got.count(true)
	if left > 0:
		say(OP, "写しを受け取った。残り %d つ。" % left)
	else:
		say(OP, "三つとも揃った。これで連中の金の流れを押さえられる。", 4.0)
	_update_obj()


func _rescue_done() -> void:
	if rescued:
		return
	var pp: Vector3 = player.global_position
	rescued = true
	sister.freed = true
	sfx("cloth", null, -4.0)
	say("澪", CHARS[who]["line"], 3.6)
	say("澪", "歩ける。先に行って。ついていく。", 2.8)
	say(OP, "確保したな。%sに車を回す。二人で戻れ。" % gate_name, 3.4)
	_update_obj()


func _vertical_build() -> void:
	var r2 := RandomNumberGenerator.new()
	r2.seed = 7717
	var wood: Material = M["planks"]
	# はしご：低い建物（二階建てまで）の多くに一本
	for rf in roofs:
		var h: float = rf["h"]
		if h > 8.3 or r2.randf() > 0.7:
			continue
		var f := r2.randi_range(0, 3)
		var out := [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(-1, 0, 0)][f] as Vector3
		var half: float = (rf["d"] if f < 2 else rf["w"]) * 0.5
		var span: float = (rf["w"] if f < 2 else rf["d"]) * 0.5 - 1.5
		var side := Vector3(out.z, 0, -out.x) * r2.randf_range(-span, span)
		var base := Vector3(rf["x"], 0, rf["z"]) + out * (half + 0.12) + side
		if start != Vector3.ZERO and base.distance_to(start) < 5.0:
			continue
		var railv := Vector3(0.05, h + 1.0, 0.05)
		var sd := Vector3(out.z, 0, -out.x) * 0.24
		box(base + sd + Vector3(0, (h + 1.0) / 2, 0), railv, M["rust"], false)
		box(base - sd + Vector3(0, (h + 1.0) / 2, 0), railv, M["rust"], false)
		var y := 0.35
		while y < h + 0.9:
			box(base + Vector3(0, y, 0), Vector3(0.5 if out.x == 0.0 else 0.035, 0.035, 0.035 if out.x == 0.0 else 0.5), M["rust"], false)
			y += 0.34
		ladders.append({"bot": base + out * 0.55, "top": base - out * 1.3 + Vector3(0, h + 0.05, 0), "h": h})
	# 渡し板：路地ごしの屋根どうし。通りをまたぐ橋もいくつか
	for i in roofs.size():
		for j in range(i + 1, roofs.size()):
			var a: Dictionary = roofs[i]
			var b: Dictionary = roofs[j]
			if absf(float(a["h"]) - float(b["h"])) > 0.9:
				continue
			var along_x := absf(float(a["z"]) - float(b["z"])) < 6.5 and absf(float(a["x"]) - float(b["x"])) > 1.0
			var along_z := absf(float(a["x"]) - float(b["x"])) < 6.5 and absf(float(a["z"]) - float(b["z"])) > 1.0
			if along_x == along_z:
				continue
			var gap: float
			var pa: Vector3
			var pb: Vector3
			if along_x:
				var sgn := signf(float(b["x"]) - float(a["x"]))
				gap = absf(float(b["x"]) - float(a["x"])) - (float(a["w"]) + float(b["w"])) * 0.5
				var zz: float = (maxf(float(a["z"]) - float(a["d"]) / 2, float(b["z"]) - float(b["d"]) / 2) + minf(float(a["z"]) + float(a["d"]) / 2, float(b["z"]) + float(b["d"]) / 2)) * 0.5
				pa = Vector3(float(a["x"]) + sgn * (float(a["w"]) / 2 - 0.7), float(a["h"]), zz)
				pb = Vector3(float(b["x"]) - sgn * (float(b["w"]) / 2 - 0.7), float(b["h"]), zz)
			else:
				var sgn2 := signf(float(b["z"]) - float(a["z"]))
				gap = absf(float(b["z"]) - float(a["z"])) - (float(a["d"]) + float(b["d"])) * 0.5
				var xx: float = (maxf(float(a["x"]) - float(a["w"]) / 2, float(b["x"]) - float(b["w"]) / 2) + minf(float(a["x"]) + float(a["w"]) / 2, float(b["x"]) + float(b["w"]) / 2)) * 0.5
				pa = Vector3(xx, float(a["h"]), float(a["z"]) + sgn2 * (float(a["d"]) / 2 - 0.7))
				pb = Vector3(xx, float(b["h"]), float(b["z"]) - sgn2 * (float(b["d"]) / 2 - 0.7))
			var alley := gap > 0.5 and gap < 4.6
			var street := gap > 8.5 and gap < 11.5 and r2.randf() < 0.4
			if not (alley or street):
				continue
			var midp := (pa + pb) * 0.5 - Vector3(0, 0.04, 0)
			var plank := box(midp, Vector3(1.0 if alley else 1.3, 0.1, pa.distance_to(pb)), wood)
			plank.look_at_from_position(midp, pb - Vector3(0, 0.04, 0), Vector3.UP)
			if street:
				for sd2 in [-0.62, 0.62]:
					var rail := box(midp + Vector3(0, 0.95, 0), Vector3(0.03, 0.03, pa.distance_to(pb)), M["rust"], false)
					rail.look_at_from_position(midp + Vector3(0, 0.95, 0) + plank.global_basis.x * sd2, pb + Vector3(0, 0.91, 0) + plank.global_basis.x * sd2, Vector3.UP)
	# 通り：両脇に遮蔽物、上には門と布。見通しを切る
	var cloths := [Color(0.2, 0.22, 0.15), Color(0.3, 0.27, 0.18), Color(0.16, 0.18, 0.14)]     # 偽装網の色
	for i in NB + 1:
		for j in NB + 1:
			for horiz in [true, false]:
				if (horiz and i >= NB) or (not horiz and j >= NB):
					continue
				var a2 := node_pos(Vector2i(i, j))
				var b2 := node_pos(Vector2i(i + 1, j) if horiz else Vector2i(i, j + 1))
				var dir := (b2 - a2).normalized()
				var lat := Vector3(-dir.z, 0, dir.x)
				for k in 3:
					if r2.randf() < 0.3:
						continue
					var at: Vector3 = a2 + dir * (8.0 + k * 8.0 + r2.randf_range(-1.5, 1.5)) + lat * (3.5 if r2.randf() < 0.5 else -3.5)
					if start != Vector3.ZERO and at.distance_to(start) < 7.0:
						continue
					var kind := r2.randf()
					if kind < 0.3:
						# 腰までの崩れた壁
						var wl := box(at + Vector3(0, 0.55, 0), Vector3(0.45, 1.1, r2.randf_range(2.2, 3.6)), walls[1])
						wl.rotation.y = atan2(dir.x, dir.z)
					elif kind < 0.55:
						# 荷車
						var ct := box(at + Vector3(0, 0.85, 0), Vector3(1.3, 0.9, 2.4), wood)
						ct.rotation.y = atan2(dir.x, dir.z) + r2.randf_range(-0.3, 0.3)
						for wz in [-0.8, 0.8]:
							var wh := cyl(Vector3(0, -0.45, wz), 0.42, 0.42, 1.5, M["rust"], ct)
							wh.rotation.z = PI / 2
					elif kind < 0.8:
						# 積んだ木箱（身を隠せる高さ）
						box(at + Vector3(0, 0.6, 0), Vector3(1.2, 1.2, 1.2), wood)
						box(at + dir * 1.25 + Vector3(0, 0.6, 0), Vector3(1.2, 1.2, 1.2), wood)
						if r2.randf() < 0.6:
							box(at + dir * 0.6 + Vector3(0, 1.75, 0), Vector3(1.1, 1.1, 1.1), wood)
					else:
						clutter(at.x, at.z)
				# 門（柱と梁）か、通りに渡した布
				var mid2 := (a2 + b2) * 0.5 + dir * r2.randf_range(-6.0, 6.0)
				var rr := r2.randf()
				if rr < 0.3:
					for s3 in [-1.0, 1.0]:
						box(mid2 + lat * s3 * 4.3 + Vector3(0, 2.2, 0), Vector3(0.7, 4.4, 0.7), walls[0])
					var bm := box(mid2 + Vector3(0, 4.7, 0), Vector3(0.8, 0.7, 9.4), walls[0], false)
					bm.rotation.y = atan2(lat.x, lat.z)
				elif rr < 0.65:
					for q2 in 2:
						var cl := box(mid2 + dir * (q2 * 3.0) + Vector3(0, 4.4 + q2 * 0.3, 0), Vector3(2.4, 0.04, 10.2), flat_mat(cloths[r2.randi_range(0, 2)], 0.9), false)
						cl.rotation.y = atan2(lat.x, lat.z)
						cl.rotation.z = r2.randf_range(-0.05, 0.05)


func _near_ladder() -> Dictionary:
	var pp: Vector3 = player.global_position
	for l in ladders:
		if pp.y < 1.0 and Vector2(pp.x - l["bot"].x, pp.z - l["bot"].z).length() < 1.5:
			return {"l": l, "up": true}
		if absf(pp.y - float(l["h"])) < 0.8 and Vector2(pp.x - l["top"].x, pp.z - l["top"].z).length() < 1.9:
			return {"l": l, "up": false}
	return {}


func _climb(nl: Dictionary) -> void:
	var l: Dictionary = nl["l"]
	climbing = true
	player.active = false
	player.velocity = Vector3.ZERO
	player.dying = true      # 動きの処理を止めておく（はしごの上では撃てない）
	var up: bool = nl["up"]
	var wall: Vector3 = Vector3(l["bot"].x + (l["top"].x - l["bot"].x) * 0.25, 0, l["bot"].z + (l["top"].z - l["bot"].z) * 0.25)
	var h: float = l["h"]
	var tw := create_tween()
	var dur := h / 1.9
	if up:
		tw.tween_property(player, "global_position", wall + Vector3(0, 0.05, 0), 0.25)
		tw.tween_property(player, "global_position", wall + Vector3(0, h + 0.1, 0), dur)
		tw.tween_property(player, "global_position", l["top"] + Vector3(0, 0.1, 0), 0.4)
	else:
		tw.tween_property(player, "global_position", wall + Vector3(0, h + 0.1, 0), 0.4)
		tw.tween_property(player, "global_position", wall + Vector3(0, 0.05, 0), dur * 0.8)
		tw.tween_property(player, "global_position", l["bot"] + Vector3(0, 0.05, 0), 0.25)
	var steps := int(dur / 0.42)
	for s in steps:
		get_tree().create_timer(0.3 + s * 0.42).timeout.connect(func(): sfx("step_hard", null, -16.0))
	tw.tween_callback(func():
		climbing = false
		if phase == "play":
			player.dying = false
			player.active = true)


func building(x: float, z: float, w: float, d: float, h: float, mi := -1) -> void:
	roofs.append({"x": x, "z": z, "w": w, "d": d, "h": h})
	# 外部で作った建物モデルがあれば、箱の建物の代わりにそれを置く（edition/building_<寸法>_<a〜d>.glb）
	var tag := "22x22" if w > 15.0 and d > 15.0 else ("10x10" if w < 15.0 and d < 15.0 else "10x22")
	var have: Array = []
	for v in ["a", "b", "c", "d"]:
		if ResourceLoader.exists("res://edition/building_%s_%s.glb" % [tag, v]):
			have.append(v)
	if not have.is_empty():
		var node := edition("building_%s_%s" % [tag, have[rng.randi_range(0, have.size() - 1)]])
		add_child(node)
		node.position = Vector3(x, 0, z)
		# 細長い建物は長辺を合わせ、それ以外は四方のどれかへ向ける
		node.rotation.y = (PI / 2 if w > d else 0.0) + (PI if rng.randf() < 0.5 else 0.0) if tag == "10x22" else rng.randi_range(0, 3) * PI / 2
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(w, h, d)
		cs.shape = sh
		body.add_child(cs)
		body.position = Vector3(x, h / 2, z)
		add_child(body)
		return
	var mat: StandardMaterial3D = walls[mi if mi >= 0 else rng.randi_range(0, walls.size() - 1)]
	box(Vector3(x, h / 2, z), Vector3(w, h, d), mat)
	box(Vector3(x, 0.3, z), Vector3(w + 0.1, 0.6, d + 0.1), M["concrete"], false)
	# 屋上の縁
	for s in [-1.0, 1.0]:
		box(Vector3(x, h + 0.25, z + s * (d / 2 - 0.12)), Vector3(w, 0.5, 0.24), mat, false)
		box(Vector3(x + s * (w / 2 - 0.12), h + 0.25, z), Vector3(0.24, 0.5, d - 0.48), mat, false)
	var door_face := rng.randi_range(0, 3)
	for f in 4:
		var along_x := f < 2
		var length := w if along_x else d
		var n := maxi(1, int(length / 3.2))
		var sgn := -1.0 if f % 2 == 1 else 1.0
		var yaw := 0.0
		if along_x:
			yaw = 0.0 if sgn > 0 else PI
		else:
			yaw = sgn * PI / 2
		for k in n:
			var o := -length / 2 + (k + 0.5) * length / n
			var pos := Vector3(x + o, 0, z + sgn * d / 2) if along_x else Vector3(x + sgn * w / 2, 0, z + o)
			var fl := 0
			while 2.0 + fl * 3.0 + 0.9 < h - 0.4:
				var is_door := fl == 0 and f == door_face and k == n / 2
				if is_door:
					door_at(pos, yaw)
				elif rng.randf() > 0.14:
					window_at(pos + Vector3(0, 2.0 + fl * 3.0, 0), yaw)
				fl += 1


func lamp(x: float, z: float) -> void:
	cyl(Vector3(x, 2.6, z), 0.05, 0.09, 5.2, M["rust"])
	box(Vector3(x, 5.15, z), Vector3(0.5, 0.06, 0.5), M["rust"], false)
	var b := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.1
	sm.height = 0.2
	b.mesh = sm
	b.material_override = M["bulb"]
	b.position = Vector3(x, 5.0, z)
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(b)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.66, 0.34)
	l.light_energy = 6.0
	l.omni_range = 17.0
	l.omni_attenuation = 1.3
	l.shadow_enabled = true
	l.light_volumetric_fog_energy = 2.2
	l.position = Vector3(x, 4.85, z)
	add_child(l)
	lamps.append(Vector3(x, 0, z))
	lamp_nodes.append({"p": Vector3(x, 0, z), "l": l, "b": b, "off": 0.0})
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 0.12
	sh.height = 5.0
	cs.shape = sh
	body.position = Vector3(x, 2.5, z)
	body.add_child(cs)
	add_child(body)


const PROP_SIZE := {
	"Barrel_01": Vector3(0.56, 0.88, 0.56), "barrel_03": Vector3(0.63, 0.93, 0.63),
	"wooden_crate_02": Vector3(1.17, 0.46, 0.53), "wooden_military_crate": Vector3(1.24, 0.46, 0.52),
}


func prop(id: String, pos: Vector3, yaw := 0.0, scale_f := 1.0) -> void:
	var sc: PackedScene = props[id]
	var n: Node3D = sc.instantiate()
	n.position = pos
	n.rotation.y = yaw
	n.scale = Vector3.ONE * scale_f
	add_child(n)
	var size: Vector3 = PROP_SIZE[id]
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	cs.position = Vector3(0, size.y / 2, 0)
	body.add_child(cs)
	n.add_child(body)


func clutter(x: float, z: float) -> void:
	var r := rng.randf()
	var yaw := rng.randf_range(0, TAU)
	if r < 0.3:
		prop("Barrel_01", Vector3(x, 0, z), yaw)
		if rng.randf() < 0.6:
			prop("barrel_03", Vector3(x + 0.75, 0, z + rng.randf_range(-0.3, 0.3)), yaw + 1.0)
	elif r < 0.6:
		prop("wooden_military_crate", Vector3(x, 0, z), yaw)
		if rng.randf() < 0.6:
			prop("wooden_military_crate", Vector3(x, 0.46, z), yaw + rng.randf_range(-0.3, 0.3))
		if rng.randf() < 0.5:
			prop("wooden_crate_02", Vector3(x + 1.1, 0, z + 0.4), yaw + 1.3)
	elif r < 0.85:
		prop("wooden_crate_02", Vector3(x, 0, z), yaw, 2.0)   # 腰の高さの大きな木箱
		if rng.randf() < 0.5:
			prop("barrel_03", Vector3(x + 1.5, 0, z), yaw)
	else:
		for k in 3:
			prop("Barrel_01" if k % 2 == 0 else "barrel_03", Vector3(x + k * 0.7, 0, z + rng.randf_range(-0.25, 0.25)), yaw + k)


func plaza(cx: float, cz: float, idx: int) -> void:
	box(Vector3(cx, 0.01, cz), Vector3(24, 0.04, 24), M["sand"], false)
	_place_asset("canopy_tent",Vector3(cx,.03,cz))
	_place_asset("intel_table",Vector3(cx,.03,cz),PI)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(1.8, 0.8, 0.9)
	cs.shape = sh
	body.position = Vector3(cx, 0.4, cz)
	body.add_child(cs)
	add_child(body)
	var li := OmniLight3D.new()
	li.light_color = Color(0.5, 0.82, 1.0)
	li.light_energy = 0.9
	li.omni_range = 5.0
	li.position = Vector3(cx, 1.2, cz + 0.2)
	add_child(li)
	intel.append(Vector3(cx, 0, cz))
	for i in 9:
		var a := rng.randf_range(0, TAU)
		var r := rng.randf_range(5.0, 10.5)
		clutter(cx + cos(a) * r, cz + sin(a) * r)
	for i in 2:   # 屋台
		var sx := cx + (7.6 if i == 1 else -7.6)
		var sz := cz + rng.randf_range(-5.0, 5.0)
		_place_asset("market_stall",Vector3(sx,.03,sz),PI/2 if i==1 else -PI/2)
		var counter:=box(Vector3(sx,.48,sz),Vector3(1.19,.96,2.55),M["planks"])
		counter.visible=false
	lamp(cx + 4.4, cz - 4.4)


# ---------- 掘り込みの水路：地面より3m低い、もう一つの階。交差点の下は暗渠になる ----------
var pits: Array = []          # 地面に開けた穴 [x0, x1, z0, z1]
const CANAL_D := 3.0


func _canals() -> void:
	var cm: Material = M["concrete"]
	var defs := [
		{"ax": "x", "f": line_c(2), "s": -1.0, "a": -74.0, "b": 74.0, "cap_a": true, "cap_b": true, "gin": [[-14.5, -11.2]], "gout": [[11.2, 14.5]]},
		{"ax": "z", "f": line_c(2), "s": 1.0, "a": -17.5, "b": 74.0, "cap_a": false, "cap_b": true, "gin": [[11.2, 14.5]], "gout": []},
		{"ax": "z", "f": line_c(3), "s": -1.0, "a": -74.0, "b": -20.8, "cap_a": true, "cap_b": false, "gin": [], "gout": []},
		{"ax": "x", "f": line_c(3), "s": -1.0, "a": -74.0, "b": -14.5, "cap_a": true, "cap_b": false, "gin": [], "gout": []},
	]
	for d in defs:
		var isx: bool = d["ax"] == "x"
		var f: float = d["f"]
		var s: float = d["s"]
		var a: float = d["a"]
		var b: float = d["b"]
		var mid_l: float = f + s * 3.15
		# 底
		var fc := Vector3((a + b) * 0.5, -CANAL_D - 0.15, mid_l) if isx else Vector3(mid_l, -CANAL_D - 0.15, (a + b) * 0.5)
		box(fc, Vector3(b - a + 0.6, 0.3, 3.9) if isx else Vector3(3.9, 0.3, b - a + 0.6), cm)
		# 両側の壁（ほかの水路とつながる所は開ける）
		for w in [[f + s * 1.35, d["gin"]], [f + s * 4.95, d["gout"]]]:
			var at := a
			var segs: Array = []
			for g in w[1]:
				segs.append([at, float(g[0])])
				at = float(g[1])
			segs.append([at, b])
			for sg in segs:
				var l: float = float(sg[1]) - float(sg[0])
				if l < 0.2:
					continue
				var c := (float(sg[0]) + float(sg[1])) * 0.5
				box(Vector3(c, -CANAL_D * 0.5 - 0.08, float(w[0])) if isx else Vector3(float(w[0]), -CANAL_D * 0.5 - 0.08, c), Vector3(l, CANAL_D + 0.15, 0.3) if isx else Vector3(0.3, CANAL_D + 0.15, l), cm)
		for cap in [["cap_a", a - 0.15], ["cap_b", b + 0.15]]:
			if d[cap[0]]:
				box(Vector3(float(cap[1]), -CANAL_D * 0.5 - 0.08, mid_l) if isx else Vector3(mid_l, -CANAL_D * 0.5 - 0.08, float(cap[1])), Vector3(0.3, CANAL_D + 0.15, 3.9) if isx else Vector3(3.9, CANAL_D + 0.15, 0.3), cm)
		# 交差点の間は空が見える。そこに降り口の坂と手すり壁
		for i in NB:
			var lo: float = maxf(line_c(i) + 5.0, a)
			var hi: float = minf(line_c(i + 1) - 5.0, b)
			if hi - lo < 8.0:
				continue
			var l0: float = minf(f + s * 1.5, f + s * 4.8)
			var l1: float = maxf(f + s * 1.5, f + s * 4.8)
			pits.append([lo, hi, l0, l1] if isx else [l0, l1, lo, hi])
			var th := atan2(CANAL_D, 5.5)
			var rl := sqrt(5.5 * 5.5 + CANAL_D * CANAL_D)
			var rlat: float = f + s * 2.15
			var ramp := box(Vector3(lo + 2.75, -CANAL_D * 0.5 - 0.11, rlat) if isx else Vector3(rlat, -CANAL_D * 0.5 - 0.11, lo + 2.75), Vector3(rl, 0.2, 1.3) if isx else Vector3(1.3, 0.2, rl), M["planks"])
			if isx:
				ramp.rotation.z = -th
			else:
				ramp.rotation.x = th
			# 手すり壁：通り側・建物側・両端（坂の入口だけ開ける）
			var pm: Material = M["concrete"]
			var mc := (lo + hi) * 0.5
			for pl in [f + s * 1.38, f + s * 4.92]:
				box(Vector3(mc, 0.45, pl) if isx else Vector3(pl, 0.45, mc), Vector3(hi - lo, 0.9, 0.24) if isx else Vector3(0.24, 0.9, hi - lo), pm)
			box(Vector3(hi + 0.12, 0.45, mid_l) if isx else Vector3(mid_l, 0.45, hi + 0.12), Vector3(0.24, 0.9, 3.5) if isx else Vector3(3.5, 0.9, 0.24), pm)
			var el: float = f + s * 3.8
			box(Vector3(lo - 0.12, 0.45, el) if isx else Vector3(el, 0.45, lo - 0.12), Vector3(0.24, 0.9, 2.0) if isx else Vector3(2.0, 0.9, 0.24), pm)
			# 灯：底に一つ、降り口に一つ
			for lp in [[mc, -1.1, f + s * 4.55, 0.5, 7.5], [lo + 0.4, 1.7, f + s * 1.38, 0.4, 4.5]]:
				var cl := OmniLight3D.new()
				cl.light_color = Color(1.0, 0.72, 0.42)
				cl.light_energy = float(lp[3])
				cl.omni_range = float(lp[4])
				cl.position = Vector3(float(lp[0]), float(lp[1]), float(lp[2])) if isx else Vector3(float(lp[2]), float(lp[1]), float(lp[0]))
				add_child(cl)
				box(cl.position, Vector3(0.12, 0.12, 0.12), M["bulb"], false)
			box((Vector3(lo + 0.4, 0.85, f + s * 1.38) if isx else Vector3(f + s * 1.38, 0.85, lo + 0.4)), Vector3(0.07, 1.7, 0.07), M["rust"], false)
			# 底に排水の管と木箱：身を隠す所
			var k := 0
			var t := lo + 9.0
			while t < hi - 2.0:
				var pl2: float = f + s * (4.2 if k % 2 == 0 else 2.2)
				box(Vector3(t, -CANAL_D + 0.5, pl2) if isx else Vector3(pl2, -CANAL_D + 0.5, t), Vector3(1.1, 1.0, 1.1), M["planks"] if k % 2 == 0 else M["rust"])
				t += 6.5
				k += 1
	# 暗渠の合流に小さな灯
	for jp in [Vector3(-12.85, -1.4, -19.1), Vector3(12.85, -1.4, -19.1), Vector3(-12.85, -1.4, 12.85)]:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.75, 0.45)
		l.light_energy = 0.35
		l.omni_range = 5.0
		l.position = jp
		add_child(l)
		box(jp + Vector3(0, 0.3, 0), Vector3(0.12, 0.12, 0.12), M["bulb"], false)


# ---------- 渡り廊下：通りの上5.4mを走る鉄の通路。階段で上がり、本館の屋上へ渡れる ----------
const CAT_Y := 5.4
var cat_pts: Array = []


func _catwalks() -> void:
	var steel: Material = M["rust"]
	var deck: Material = M["iron"]
	for d in [{"ax": "x", "f": line_c(1), "a": -68.0, "b": 68.0, "stairs": [[-62.0, 1.0, 1.0], [62.0, -1.0, 1.0]]}, {"ax": "z", "f": line_c(4), "a": -68.0, "b": 68.0, "stairs": [[62.0, -1.0, -1.0], [-2.0, -1.0, -1.0]]}]:
		var isx: bool = d["ax"] == "x"
		var f: float = d["f"]
		var a: float = d["a"]
		var b: float = d["b"]
		var mc := (a + b) * 0.5
		box(Vector3(mc, CAT_Y - 0.06, f) if isx else Vector3(f, CAT_Y - 0.06, mc), Vector3(b - a, 0.12, 1.8) if isx else Vector3(1.8, 0.12, b - a), deck)
		cat_pts.append(Vector3(mc, CAT_Y, f) if isx else Vector3(f, CAT_Y, mc))
		# 手すり（階段の踊り場と、もう一本との交点は開ける）
		for sgn in [-1.0, 1.0]:
			var gaps: Array = []
			for st in d["stairs"]:
				if float(st[2]) == sgn:
					var top: float = float(st[0]) + float(st[1]) * 10.0
					gaps.append([minf(top, top + float(st[1]) * 1.8), maxf(top, top + float(st[1]) * 1.8)])
			var other: float = line_c(4) if isx else line_c(1)
			gaps.append([other - 0.9, other + 0.9])
			if not isx and sgn > 0.0:
				gaps.append([comp_c.z - 0.8, comp_c.z + 0.8])       # 本館への渡し
			gaps.sort_custom(func(p, q): return float(p[0]) < float(q[0]))
			var at := a
			var segs: Array = []
			for g in gaps:
				segs.append([at, float(g[0])])
				at = float(g[1])
			segs.append([at, b])
			for sg in segs:
				var l: float = float(sg[1]) - float(sg[0])
				if l < 0.3:
					continue
				var c := (float(sg[0]) + float(sg[1])) * 0.5
				var lat: float = f + sgn * 0.87
				box(Vector3(c, CAT_Y + 1.0, lat) if isx else Vector3(lat, CAT_Y + 1.0, c), Vector3(l, 0.06, 0.06) if isx else Vector3(0.06, 0.06, l), steel, false)
				box(Vector3(c, CAT_Y + 0.5, lat) if isx else Vector3(lat, CAT_Y + 0.5, c), Vector3(l, 1.0, 0.05) if isx else Vector3(0.05, 1.0, l), steel).visible = false
				box(Vector3(c, CAT_Y + 0.5, lat) if isx else Vector3(lat, CAT_Y + 0.5, c), Vector3(l, 0.04, 0.04) if isx else Vector3(0.04, 0.04, l), steel, false)
		# 柱：真ん中の通り道は空けて両脇に立てる
		var t := a + 4.0
		while t < b:
			for sgn in [-1.0, 1.0]:
				var lat2: float = f + sgn * 2.0
				var pp := Vector3(t, 0, lat2) if isx else Vector3(lat2, 0, t)
				if not in_pit(pp, 0.4):
					box(pp + Vector3(0, CAT_Y * 0.5 - 0.1, 0), Vector3(0.16, CAT_Y - 0.2, 0.16), steel)
			box(Vector3(t, CAT_Y - 0.2, f) if isx else Vector3(f, CAT_Y - 0.2, t), Vector3(0.14, 0.14, 4.2) if isx else Vector3(4.2, 0.14, 0.14), steel, false)
			t += 8.0
		# 階段：通りの脇から上がり、踊り場で通路につながる
		var th := atan2(CAT_Y, 10.0)
		var rl := sqrt(100.0 + CAT_Y * CAT_Y)
		for st in d["stairs"]:
			var t0: float = st[0]
			var dir: float = st[1]
			var lat3: float = f + float(st[2]) * 3.3
			var cc: float = t0 + dir * 5.0
			var ramp := box(Vector3(cc, CAT_Y * 0.5 - 0.1, lat3) if isx else Vector3(lat3, CAT_Y * 0.5 - 0.1, cc), Vector3(rl, 0.16, 1.3) if isx else Vector3(1.3, 0.16, rl), deck)
			if isx:
				ramp.rotation.z = th * dir
			else:
				ramp.rotation.x = -th * dir
			var lc: float = t0 + dir * 10.9
			var ll: float = f + float(st[2]) * 2.45
			box(Vector3(lc, CAT_Y - 0.06, ll) if isx else Vector3(ll, CAT_Y - 0.06, lc), Vector3(1.8, 0.12, 3.1) if isx else Vector3(3.1, 0.12, 1.8), deck)
			var ec: float = t0 + dir * 11.85
			box(Vector3(ec, CAT_Y + 0.5, ll) if isx else Vector3(ll, CAT_Y + 0.5, ec), Vector3(0.06, 1.0, 3.1) if isx else Vector3(3.1, 1.0, 0.06), steel)
			box(Vector3(lc, CAT_Y * 0.5 - 0.1, f + float(st[2]) * 3.8) if isx else Vector3(f + float(st[2]) * 3.8, CAT_Y * 0.5 - 0.1, lc), Vector3(0.16, CAT_Y - 0.2, 0.16), steel)
			var lo: float = minf(t0, t0 + dir * 11.8) - 1.0
			var hi: float = maxf(t0, t0 + dir * 11.8) + 1.0
			var l0: float = minf(f + float(st[2]) * 1.6, f + float(st[2]) * 5.0)
			var l1: float = maxf(f + float(st[2]) * 1.6, f + float(st[2]) * 5.0)
			pits.append([lo, hi, l0, l1] if isx else [l0, l1, lo, hi])
			cat_pts.append(Vector3(t0, 0, lat3) if isx else Vector3(lat3, 0, t0))
	# 本館の屋上へ渡す坂
	var hq_h := 6.8
	for rf in roofs:
		if absf(float(rf["x"]) - comp_c.x) < 1.0 and absf(float(rf["z"]) - comp_c.z) < 1.0:
			hq_h = float(rf["h"])
	var x0: float = line_c(4) + 0.9
	var x1: float = comp_c.x - 10.3 + 0.15
	var rise: float = hq_h + 0.12 - CAT_Y
	var br := box(Vector3((x0 + x1) * 0.5, CAT_Y + rise * 0.5 - 0.07, comp_c.z), Vector3(sqrt((x1 - x0) * (x1 - x0) + rise * rise) + 0.3, 0.12, 1.5), deck)
	br.rotation.z = atan2(rise, x1 - x0)
	print("CATWALK hq roof h=%.1f bridge %.1f -> %.1f" % [hq_h, x0, x1])


# ====================================================================
#  搬入棟：任務はこの一棟の中で始まり、この中で終わる
#  地下一階〜三階の四層。真ん中は一階から三階まで吹き抜けで、二階と三階は回廊から見下ろせる
# ====================================================================
const BIG := Vector3(0, 0, 150)
const BFL := 3.4
var in_nodes: Array = []      # 屋内の道しるべ {p: Vector3, e: [隣の番号]}
var in_rooms: Array = []      # 地図用 {x0,x1,z0,z1,lv,kind}
var in_lights: Array = []
var intel_town: Array[Vector3] = []


func _in_node(x: float, y: float, z: float) -> int:
	in_nodes.append({"p": BIG + Vector3(x, y, z), "e": []})
	return in_nodes.size() - 1


func _in_edge(a: int, b: int) -> void:
	in_nodes[a]["e"].append(b)
	in_nodes[b]["e"].append(a)


# 穴を避けて床板を敷く（建物の中の座標）
func _slab(y: float, holes: Array, mat: Material, x0 := -28.0, x1 := 28.0, z0 := -20.0, z1 := 20.0) -> void:
	var xs := [x0, x1]
	var zs := [z0, z1]
	for h in holes:
		xs.append(float(h[0]))
		xs.append(float(h[1]))
		zs.append(float(h[2]))
		zs.append(float(h[3]))
	xs.sort()
	zs.sort()
	for zi in zs.size() - 1:
		var za: float = zs[zi]
		var zb: float = zs[zi + 1]
		if zb - za < 0.001:
			continue
		var run := -1e9
		for xi in xs.size() - 1:
			var xa: float = xs[xi]
			var xb: float = xs[xi + 1]
			if xb - xa < 0.001:
				continue
			var hole := false
			for h in holes:
				if (xa + xb) * 0.5 > float(h[0]) and (xa + xb) * 0.5 < float(h[1]) and (za + zb) * 0.5 > float(h[2]) and (za + zb) * 0.5 < float(h[3]):
					hole = true
			if hole:
				if run > -1e8:
					_fx((run + xa) * 0.5, y - 0.24, (za + zb) * 0.5, xa - run, 0.24, zb - za, mat)
				run = -1e9
			elif run < -1e8:
				run = xa
		if run > -1e8:
			_fx((run + x1) * 0.5, y - 0.24, (za + zb) * 0.5, x1 - run, 0.24, zb - za, mat)


func _in_light(x: float, y: float, z: float, e: float, r := 7.0, col := Color(1.0, 0.76, 0.5)) -> void:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = e
	l.omni_range = r
	l.shadow_enabled = true
	l.distance_fade_enabled = true
	l.distance_fade_begin = 34.0
	l.distance_fade_length = 6.0
	l.distance_fade_shadow = 20.0
	l.position = BIG + Vector3(x, y, z)
	add_child(l)
	in_lights.append(l)
	box(l.position + Vector3(0, 0.22, 0), Vector3(0.5, 0.06, 0.16), M["bulb"], false)


func _furn(kind: String, x0: float, x1: float, z0: float, z1: float, y0: float) -> void:
	var cx := (x0 + x1) * 0.5
	var cz := (z0 + z1) * 0.5
	var wood: Material = M["planks"]
	var iron: Material = M["iron"]
	var olive := _olive()
	match kind:
		"bunk":
			var k := 0
			var z := z0 + 1.5
			while z < z1 - 1.3:
				_bunk(x0 + 0.8, z, y0, olive)
				if k % 2 == 0:
					_bunk(x1 - 0.8, z, y0, olive)
				_fx(x0 + 1.8, y0, z, 0.5, 0.4, 0.8, iron)
				z += 2.7
				k += 1
		"office":
			_table(cx, cz, 2.2, 1.0, y0)
			_fx(cx, y0, cz + 0.95, 0.45, 0.46, 0.45, wood)
			_fx(cx + 0.4, y0 + 0.78, cz, 0.5, 0.36, 0.08, M["screen"], false)
			for k in 3:
				_fx(x0 + 1.0 + k * 0.62, y0, z0 + 0.5 if z0 < 0.0 else z1 - 0.5, 0.55, 1.35, 0.6, iron)
			_fx(x1 - 0.6, y0, cz, 0.7, 0.9, 0.7, iron)
		"store":
			var z := z0 + 1.6
			while z < z1 - 1.4:
				_shelf(x0 + 0.5, z, y0)
				z += 2.6
			for it in [[-1.0, 0.0, 0.0], [0.3, 1.3, 0.0], [-0.4, 0.5, 1.1], [2.2, -1.8, 0.0], [2.4, 2.0, 0.0]]:
				_fx(cx + float(it[0]), y0 + float(it[2]), cz + float(it[1]), 1.1, 1.1, 1.1, wood)
		"mess":
			_table(cx, cz, 1.0, 4.0, y0)
			_fx(cx - 0.9, y0, cz, 0.34, 0.44, 3.8, wood)
			_fx(cx + 0.9, y0, cz, 0.34, 0.44, 3.8, wood)
			_fx(x1 - 2.2, y0, z0 + 0.5 if z0 < 0.0 else z1 - 0.5, 3.4, 0.9, 0.7, iron)
		"armory":
			for k in 5:
				_fx(x1 - 0.5, y0, cz - 2.4 + k * 1.2, 0.55, 1.9, 1.0, iron)
			_table(cx - 1.0, cz, 1.0, 2.6, y0)
			_fx(cx - 1.0, y0 + 0.78, cz, 0.3, 0.12, 1.0, iron, false)
		"cell":
			_fx(x0 + 1.3, y0, z1 - 0.9, 1.9, 0.14, 0.9, olive, false)
			_fx(x1 - 1.5, y0, z0 + 1.6, 0.45, 0.46, 0.45, wood)
			cyl(BIG + Vector3(x0 + 0.6, y0 + 0.18, z0 + 1.0), 0.16, 0.14, 0.36, M["rust"])
		"comms":
			var wz := z0 + 0.8 if z0 < 0.0 else z1 - 0.8
			_table(cx, wz, 5.0, 1.0, y0)
			for k in 4:
				_fx(cx - 1.8 + k * 1.2, y0 + 0.78, wz, 0.6, 0.42, 0.08, M["screen"], false)
			_fx(cx - 2.2, y0 + 0.78, wz + 0.2, 0.5, 0.3, 0.4, iron, false)
			_fx(cx, y0, wz + (1.0 if z0 < 0.0 else -1.0), 0.45, 0.46, 0.45, wood)
		"gen":
			for sx in [-2.4, 2.4]:
				_fx(cx + sx, y0, cz, 2.6, 1.9, 1.5, iron)
				cyl(BIG + Vector3(cx + sx, y0 + 2.6, cz), 0.16, 0.16, 1.5, M["rust"])
			_fx(cx, y0, z0 + 0.6 if z0 < 0.0 else z1 - 0.6, 3.0, 1.6, 0.5, M["rust"])
		"wash":
			for k in 4:
				_fx(x0 + 1.0 + k * 1.0, y0, z0 + 0.5 if z0 < 0.0 else z1 - 0.5, 0.7, 0.85, 0.5, M["concrete"])
			_fx(x1 - 0.7, y0, cz, 0.9, 2.0, 2.6, M["concrete"])
		"dock":
			for it in [[-3.5, -2.0, 0.0], [-3.5, -0.6, 0.0], [-3.5, -1.3, 1.3], [3.6, -3.0, 0.0], [3.6, 1.0, 0.0]]:
				_fx(cx + float(it[0]), y0 + float(it[2]), cz + float(it[1]), 1.3, 1.3, 1.3, wood)
			_fx(cx, y0 + 0.2, z1 - 0.2, 5.0, 3.0, 0.1, iron, false)        # 下りたままの搬入のシャッター
		_:
			pass


const IN_ROOMS := [
	# [名前, x0, x1, z0, z1, 地下, 一階, 二階, 三階]
	["N1", -28.0, -18.0, -20.0, -8.4, "stair", "stair", "stair", "stair"],
	["N2", -18.0, -6.0, -20.0, -8.4, "gen", "mess", "bunk", "office"],
	["N3", -6.0, 6.0, -20.0, -8.4, "store", "store", "comms", "empty"],
	["N4", 6.0, 18.0, -20.0, -8.4, "store", "office", "bunk", "store"],
	["N5", 18.0, 28.0, -20.0, -8.4, "wash", "wash", "store", "comms"],
	["S1", -28.0, -18.0, 8.4, 20.0, "cell", "store", "office", "cell"],
	["S2", -18.0, -6.0, 8.4, 20.0, "store", "armory", "office", "bunk"],
	["S3", -6.0, 6.0, 8.4, 20.0, "gen", "dock", "bunk", "office"],
	["S4", 6.0, 18.0, 8.4, 20.0, "armory", "store", "mess", "store"],
	["S5", 18.0, 28.0, 8.4, 20.0, "stair", "stair", "stair", "stair"],
	["W1", -28.0, -10.4, -6.0, 0.0, "store", "office", "bunk", "armory"],
	["W2", -28.0, -10.4, 0.0, 6.0, "empty", "bunk", "armory", "office"],
	["E1", 10.4, 28.0, -6.0, 0.0, "office", "comms", "office", "bunk"],
	["E2", 10.4, 28.0, 0.0, 6.0, "store", "mess", "store", "wash"],
]
const IN_DARK := ["store", "gen"]


func _complex() -> void:
	var keep := comp_c
	comp_c = BIG
	var wm: Material = M["concrete"]
	var im: Material = walls[2 % walls.size()]
	var fm: Material = M["concrete"]
	var ngap := [[-23.7, -22.3], [-12.7, -11.3], [-0.7, 0.7], [11.3, 12.7], [22.3, 23.7]]
	var th := atan2(BFL, 7.0)
	var rl := sqrt(49.0 + BFL * BFL)
	for lv in range(-1, 3):
		var y0: float = lv * BFL
		# 外壁：出入口はない。この中で完結する
		_wall(-28.0, -20.0, 28.0, -20.0, y0, BFL, wm, 0.4)
		_wall(-28.0, 20.0, 28.0, 20.0, y0, BFL, wm, 0.4)
		_wall(-28.0, -20.0, -28.0, 20.0, y0, BFL, wm, 0.4)
		_wall(28.0, -20.0, 28.0, 20.0, y0, BFL, wm, 0.4)
		# 東西の廊下と部屋の間。二階の通信室は廊下側がガラス
		var ng: Array = ngap.duplicate()
		if lv == 1:
			ng = [[-23.7, -22.3], [-12.7, -11.3], [-4.8, -1.6, 1.0, 2.2], [-0.7, 0.7], [1.6, 4.8, 1.0, 2.2], [11.3, 12.7], [22.3, 23.7]]
		_wall_gaps("x", -8.4, -28.0, 28.0, ng, y0, BFL, im)
		_wall_gaps("x", 8.4, -28.0, 28.0, ngap if lv != 0 else [[-23.7, -22.3], [-12.7, -11.3], [-2.2, 2.2], [11.3, 12.7], [22.3, 23.7]], y0, BFL, im)
		for sx in [-1.0, 1.0]:
			_wall(sx * 28.0, -6.0, sx * 10.4, -6.0, y0, BFL, im)
			_wall(sx * 28.0, 6.0, sx * 10.4, 6.0, y0, BFL, im)
			_wall_gaps("z", sx * 10.4, -6.0, 6.0, [[-3.7, -2.3], [2.3, 3.7]], y0, BFL, im)
			_wall_gaps("x", 0.0, minf(sx * 28.0, sx * 10.4), maxf(sx * 28.0, sx * 10.4), [[minf(sx * 20.0, sx * 18.6), maxf(sx * 20.0, sx * 18.6)]], y0, BFL, im)
		# 部屋どうしの仕切り。隣へ抜ける戸口もある
		for dx in [-18.0, -6.0, 6.0, 18.0]:
			_wall_gaps("z", dx, -20.0, -8.4, [[-15.0, -13.6]] if dx == -6.0 else [], y0, BFL, im)
			_wall_gaps("z", dx, 8.4, 20.0, [[13.6, 15.0]] if dx == 6.0 else [], y0, BFL, im)
		# 吹き抜けのまわり：地下は機械室の壁、一階は柱だけ、二階と三階は手すり
		if lv == -1:
			_wall_gaps("x", -6.0, -8.0, 8.0, [[-0.7, 0.7]], y0, BFL, im)
			_wall_gaps("x", 6.0, -8.0, 8.0, [[-0.7, 0.7]], y0, BFL, im)
			_wall(-8.0, -6.0, -8.0, 6.0, y0, BFL, im)
			_wall(8.0, -6.0, 8.0, 6.0, y0, BFL, im)
			_furn("gen", -8.0, 8.0, -6.0, 6.0, y0)
		elif lv >= 1:
			var rm: Material = M["rust"]
			for sz in [-1.0, 1.0]:
				var gp: Array = [[0.0, 1.7]] if (lv == 1 and sz < 0.0) else []
				var at := -8.0
				for g2 in gp:
					_fx((at + float(g2[0])) * 0.5, y0, sz * 6.0, float(g2[0]) - at, 1.0, 0.08, rm)
					at = float(g2[1])
				_fx((at + 8.0) * 0.5, y0, sz * 6.0, 8.0 - at, 1.0, 0.08, rm)
				_fx(sz * 8.0, y0, 0.0, 0.08, 1.0, 12.0, rm)
		# 床
		var holes: Array = []
		if lv >= 0:
			holes.append([-27.8, -25.9, -16.5, -9.5])
			holes.append([25.9, 27.8, 9.5, 16.5])
		if lv >= 1:
			holes.append([-8.0, 8.0, -6.0, 6.0])
		_slab(y0, holes, fm)
		# 階段（坂）：北西と南東。上の階の坂が下の坂の真上に重なる
		if lv < 2:
			var r1 := box(BIG + Vector3(-26.85, y0 + BFL * 0.5 - 0.1, -13.0), Vector3(1.7, 0.2, rl), M["planks"])
			r1.rotation.x = th
			var r2 := box(BIG + Vector3(26.85, y0 + BFL * 0.5 - 0.1, 13.0), Vector3(1.7, 0.2, rl), M["planks"])
			r2.rotation.x = -th
		if lv >= 0:
			_fx(-25.85, y0, -13.0, 0.08, 1.0, 7.0, M["rust"])
			_fx(25.85, y0, 13.0, 0.08, 1.0, 7.0, M["rust"])
		if lv == 2:
			_fx(-26.85, y0, -9.5, 2.0, 1.0, 0.08, M["rust"])
			_fx(26.85, y0, 9.5, 2.0, 1.0, 0.08, M["rust"])
		# 扉
		for k in 5:
			var g0: float = float(ngap[k][0])
			if not (lv == 0 and k == 2):
				_door(g0, 8.4, "x", 1.4, y0, -1.0)
			_door(g0, -8.4, "x", 1.4, y0, 1.0)
		for sx in [-1.0, 1.0]:
			for zz in [-3.7, 2.3]:
				_door(sx * 10.4, zz, "z", 1.4, y0, sx)
		# 部屋の中身と灯り
		for rm2 in IN_ROOMS:
			var kind: String = rm2[5 + lv + 1]
			_furn(kind, float(rm2[1]), float(rm2[2]), float(rm2[3]), float(rm2[4]), y0)
			in_rooms.append({"n": rm2[0], "x0": float(rm2[1]), "x1": float(rm2[2]), "z0": float(rm2[3]), "z1": float(rm2[4]), "lv": lv, "kind": kind})
			var e := 0.0 if IN_DARK.has(kind) else 0.75
			if kind == "stair" or kind == "empty" or kind == "dock":
				e = 0.4
			if kind == "bunk":
				e = 0.22
			if e > 0.0:
				_in_light((float(rm2[1]) + float(rm2[2])) * 0.5, y0 + 2.9, (float(rm2[3]) + float(rm2[4])) * 0.5, e, 7.5)
		for lx in [-20.0, 20.0]:
			_in_light(lx, y0 + 2.9, -7.2, 0.5, 8.0)
			_in_light(-lx, y0 + 2.9, 7.2, 0.5, 8.0)
		if lv != 0:
			_in_light(-9.2, y0 + 2.9, 0.0, 0.35, 6.0)
			_in_light(9.2, y0 + 2.9, 0.0, 0.35, 6.0)
	# 屋根と、吹き抜けの上の天窓
	_slab(BFL * 3 + 0.24, [[-5.0, 5.0, -3.5, 3.5]], wm)
	_fx(0.0, BFL * 3 + 0.05, 0.0, 10.0, 0.06, 7.0, M["glass"])
	# 柱と、吹き抜けの階段（一階の広間から二階の回廊へ）
	for px in [-8.0, 8.0]:
		for pz in [-6.0, 6.0]:
			_fx(px, 0.0, pz, 0.5, BFL * 3, 0.5, wm)
	var ar := box(BIG + Vector3(-3.5, BFL * 0.5 - 0.1, -5.2), Vector3(rl, 0.2, 1.4), M["planks"])
	ar.rotation.z = th
	_fx(0.85, BFL - 0.24, -5.25, 1.7, 0.24, 1.5, fm)
	_fx(0.85, BFL, -4.5, 1.7, 1.0, 0.08, M["rust"])
	_fx(1.7, BFL, -5.25, 0.08, 1.0, 1.5, M["rust"])
	# 広間：荷の山、車が一台、高い所に灯
	for it in [[-4.0, 2.0, 0.0], [-4.0, 3.4, 0.0], [-4.0, 2.7, 1.3], [3.0, -1.0, 0.0], [4.4, -1.0, 0.0], [5.0, 4.0, 0.0], [-1.0, 4.6, 0.0]]:
		_fx(float(it[0]), float(it[2]), float(it[1]), 1.3, 1.3, 1.3, M["planks"])
	_truck(3.2, 2.2)
	_in_light(0.0, BFL * 3 - 0.5, 0.0, 1.1, 14.0, Color(0.75, 0.82, 1.0))
	_in_light(-5.0, 2.9, 4.0, 0.5, 7.0)
	# 地下：排水の口（塞がれた格子）と配管
	_fx(-27.7, -BFL + 0.2, 3.0, 0.1, 1.6, 1.6, M["rust"], false)
	for pz in [-19.5, 19.5]:
		cyl(BIG + Vector3(0, -0.6, pz), 0.14, 0.14, 0.3, M["rust"]).rotation.z = PI / 2
	_in_light(-22.0, -BFL + 2.9, 3.0, 0.3, 6.0)
	# 三階：天窓から下りた縄ばしご
	_fx(0.0, BFL * 2, -19.5, 0.5, BFL, 0.05, M["rust"], false)
	_in_light(0.0, BFL * 2 + 2.9, -14.0, 0.25, 6.0, Color(0.7, 0.8, 1.0))
	# 帳簿：三か所。机の上
	var ip := [Vector3(19.0, -BFL, -3.0), Vector3(12.0, 0.0, -14.2), Vector3(-12.0, BFL, 14.2)]
	intel_town = intel.duplicate()
	for i in ip.size():
		_fx(ip[i].x + 0.2, ip[i].y + 0.78, ip[i].z + 0.1, 0.3, 0.05, 0.22, M["door"], false)
		if i < intel.size():
			intel[i] = BIG + ip[i]
	_in_security()
	comp_c = keep
	_in_graph()
	print("COMPLEX rooms=%d nodes=%d doors=%d" % [in_rooms.size(), in_nodes.size(), doors.size()])


# ---------- 小型カメラ：細い棒の先のカメラ。角の先へ伸ばすか、閉まった扉の下から差し込んで向こうを見る ----------
var probe_on := false
var probe_door := false
var probe_cam: Camera3D
var probe_yaw := 0.0
var probe_pitch := 0.0
var probe_base := 0.0
var probe_seen := 0
var probe_hp := 0.0
var probe_label: Label
var probe_amb := 0.0
var probe_amb_col := Color.BLACK
var probe_amb_src := 0


func probe_use() -> void:
	if phase != "play" or probe_on or cam_view >= 0 or menu_active() or not player.active or hostage != null:
		return
	player.start_act("小型カメラを出す", 0.7, _probe_open)


func _probe_open() -> void:
	if phase != "play" or probe_on:
		return
	if probe_cam == null:
		probe_cam = Camera3D.new()
		probe_cam.fov = 96.0
		probe_cam.near = 0.03
		add_child(probe_cam)
		# 目に見えない赤外線の照明つき。映像の中だけ明るい
		var il := OmniLight3D.new()
		il.name = "ir"
		il.light_color = Color(0.55, 1.0, 0.65)
		il.light_energy = 1.6
		il.omni_range = 16.0
		il.omni_attenuation = 0.6
		probe_cam.add_child(il)
	var eye: Vector3 = player.cam.global_position
	var fwd: Vector3 = -player.cam.global_transform.basis.z
	var d = _near_door()
	probe_door = d != null and float(d["t"]) < 0.01
	if probe_door:      # 扉のほうを向いている時だけ、下から差し込む
		var dc: Vector3 = d["c"]
		probe_door = Vector3(dc.x - eye.x, 0, dc.z - eye.z).normalized().dot(Vector3(fwd.x, 0, fwd.z).normalized()) > 0.5
	var pos: Vector3
	probe_base = player.yaw
	probe_pitch = 0.0
	if probe_door:
		var c: Vector3 = d["c"]
		var dh := Vector3(c.x - eye.x, 0, c.z - eye.z).normalized()
		# 扉は壁の線の上。壁に直角な向きへ、向こう側 0.45m
		var nrm := Vector3(signf(dh.x), 0, 0) if absf(dh.x) > absf(dh.z) else Vector3(0, 0, signf(dh.z))
		pos = Vector3(c.x, c.y - 1.0 + 0.13, c.z) + nrm * 0.45
		probe_base = atan2(-nrm.x, -nrm.z)
		probe_pitch = 0.3
	else:
		var q := PhysicsRayQueryParameters3D.create(eye, eye + fwd * 3.0)
		q.collision_mask = 1 | 8
		q.exclude = [player.get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		pos = (hit.position - fwd * 0.2) if hit else (eye + fwd * 3.0)
	probe_cam.global_position = pos
	probe_yaw = 0.0
	probe_on = true
	probe_seen = 0
	probe_hp = player.hp
	player.active = false
	probe_cam.current = true
	view_rect.visible = true
	# 暗い部屋でも見えるように、映像は明るく持ち上げた緑がかりになる
	probe_amb = env_ref.ambient_light_energy
	probe_amb_col = env_ref.ambient_light_color
	probe_amb_src = env_ref.ambient_light_source
	probe_cam.get_node("ir").visible = true
	if probe_label == null:
		probe_label = Label.new()
		probe_label.add_theme_font_override("font", mono_font())
		probe_label.add_theme_font_size_override("font_size", 15)
		probe_label.add_theme_color_override("font_color", Color(0.6, 1.0, 0.7))
		probe_label.position = Vector2(60, 120)
		hud_root.add_child(probe_label)
	probe_label.visible = true
	sfx("click", null, -10.0)


func probe_close() -> void:
	if not probe_on:
		return
	probe_on = false
	player.cam.current = true
	view_rect.visible = false
	probe_cam.get_node("ir").visible = false
	if probe_label != null:
		probe_label.visible = false
	if phase == "play":
		player.active = true
	sfx("click", null, -12.0)


func _probe_input(e: InputEvent) -> bool:
	if not probe_on:
		if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == int(keys.get("probe", KEY_C)) and phase == "play":
			probe_use()
			return true
		return false
	if e is InputEventMouseMotion:
		probe_yaw = clampf(probe_yaw - e.relative.x * 0.0022 * float(opt["sens"]), -1.75, 1.75)
		probe_pitch = clampf(probe_pitch - e.relative.y * 0.0022 * float(opt["sens"]), -0.7, 1.0)
		return true
	if e is InputEventKey and e.pressed and not e.echo and (e.physical_keycode == int(keys.get("probe", KEY_C)) or e.physical_keycode == int(keys["order"]) or e.physical_keycode == int(keys["interact"])):
		probe_close()
		return true
	if e is InputEventMouseButton and e.pressed:
		probe_close()
		return true
	return e is InputEventKey


func _probe_tick(_dt: float) -> void:
	if not probe_on:
		return
	if phase != "play" or player.hp < probe_hp - 0.5:
		probe_close()       # 撃たれたら手を離す
		return
	probe_cam.rotation = Vector3(probe_pitch, probe_base + probe_yaw, 0)
	var eye: Vector3 = probe_cam.global_position
	var fw: Vector3 = -probe_cam.global_transform.basis.z
	var n := 0
	for gd in guards:
		if gd.state == 3:
			continue
		var to: Vector3 = gd.global_position + Vector3(0, 1.1, 0) - eye
		if to.length() < 28.0 and fw.angle_to(to) < 0.85 and los(eye, eye + to):
			marks[gd] = maxf(float(marks.get(gd, 0.0)), 12.0)      # 映った相手は、しばらく方位の帯に残る
			n += 1
	probe_seen = n
	probe_label.text = "PROBE CAM // %s // CONTACTS %d\n%s  戻す　　マウスで向きを変える" % ["UNDER DOOR" if probe_door else "POLE 3.0M", n, OS.get_keycode_string(int(keys.get("probe", KEY_C)))]


# 屋内のカメラと赤外線センサー。どちらも赤く光るので、近づく前に見て分かる
var in_cam0 := 0
var in_beam0 := 0


func _in_security() -> void:
	in_cam0 = cams.size()
	in_beam0 = beams.size()
	for it in [
		[Vector3(7.4, 2.75, 5.4), 0, Vector3(-3.0, 0, -2.0), "fixed"],           # 一階の広間
		[Vector3(-26.5, 2.75, -7.2), -1, Vector3(0.0, 0, -7.2), "fixed"],        # 地下の北の廊下
		[Vector3(26.5, 2.75, -7.2), 1, Vector3(0.0, 0, -7.2), "fixed"],          # 二階の北の回廊
		[Vector3(-7.4, 2.75, 5.4), 1, Vector3(4.0, 0, -3.0), "ptz"],             # 二階、吹き抜けごしに首を振る
		[Vector3(-3.0, 2.75, 7.2), 2, Vector3(-24.0, 0, 7.2), "fixed"],          # 三階、留置室の前の廊下
		[Vector3(9.2, 2.75, -5.4), 2, Vector3(9.2, 0, 5.0), "fixed"],            # 三階の東の回廊
	]:
		var y0: float = int(it[1]) * BFL
		_add_cam(BIG + (it[0] as Vector3) + Vector3(0, y0, 0), BIG + (it[2] as Vector3) + Vector3(0, y0, 0), it[3], true)
	# 赤外線：廊下の壁から壁へ三段。線そのものも薄く赤く見える
	for it in [
		[-15.0, 1, 6.15, 8.25, "x"],        # 二階、南の回廊
		[14.0, 2, -8.25, -6.15, "x"],       # 三階、北の回廊
		[2.0, 2, -10.25, -8.1, "z"],        # 三階、西の回廊
		[0.5, -1, 8.15, 10.25, "z"],        # 地下、東の通路
	]:
		var y: float = int(it[1]) * BFL
		var isx: bool = it[4] == "x"
		var p1: Vector3 = BIG + (Vector3(float(it[0]), y, float(it[2])) if isx else Vector3(float(it[2]), y, float(it[0])))
		var p2: Vector3 = BIG + (Vector3(float(it[0]), y, float(it[3])) if isx else Vector3(float(it[3]), y, float(it[0])))
		var mid: Vector3 = (p1 + p2) * 0.5
		var leds: Array = []
		for pp in [p1, p2]:
			box(pp + Vector3(0, 0.65, 0), Vector3(0.1, 1.3, 0.1), flat_mat(Color(0.1, 0.1, 0.11), 0.4), false)
			for h in [0.3, 0.65, 1.0]:
				leds.append(box(pp + Vector3(0, h, 0) + (mid - pp).normalized() * 0.06, Vector3(0.05, 0.05, 0.05), _glow(Color(1, 0.1, 0.04), 8.0), false))
		var lines: Array = []
		for h in [0.3, 0.65, 1.0]:
			var faint := box(mid + Vector3(0, h, 0), Vector3(0.008, 0.008, p1.distance_to(p2)), _glow(Color(1, 0.15, 0.1), 1.6), false)
			faint.look_at_from_position(mid + Vector3(0, h, 0), p1 + Vector3(0, h, 0), Vector3.UP)
			leds.append(faint)
			var ln := box(mid + Vector3(0, h, 0), Vector3(0.014, 0.014, p1.distance_to(p2)), _glow(Color(1, 0.25, 0.2), 3.0), false)
			ln.look_at_from_position(mid + Vector3(0, h, 0), p1 + Vector3(0, h, 0), Vector3.UP)
			ln.visible = false
			lines.append(ln)
		var rl2 := OmniLight3D.new()
		rl2.light_color = Color(1.0, 0.1, 0.06)
		rl2.light_energy = 0.35
		rl2.omni_range = 2.4
		rl2.position = mid + Vector3(0, 0.65, 0)
		add_child(rl2)
		leds.append(rl2)
		var n := Vector3(1, 0, 0) if isx else Vector3(0, 0, 1)
		beams.append({"a": p1, "b": p2, "mid": mid, "n": n, "side": 0.0, "off": 0.0, "cool": 0.0, "leds": leds, "lines": lines, "half": p1.distance_to(p2) * 0.5})


# 屋内の道しるべ：見張りはこれをたどって階をまたいで追ってくる
func _in_graph() -> void:
	var foot_nw := {}
	var top_nw := {}
	var foot_se := {}
	var top_se := {}
	var cn0 := {}
	var cwm := {}
	for lv in range(-1, 3):
		var y: float = lv * BFL + 0.05
		var xs := [-23.0, -12.0, -9.2, 0.0, 9.2, 12.0, 23.0]
		var cn: Array = []
		var cs: Array = []
		for x in xs:
			cn.append(_in_node(x, y, -7.2))
			cs.append(_in_node(x, y, 7.2))
		for i in xs.size() - 1:
			_in_edge(cn[i], cn[i + 1])
			_in_edge(cs[i], cs[i + 1])
		for sx in [-1.0, 1.0]:
			var ci := 2 if sx < 0.0 else 4
			var a := _in_node(sx * 9.2, y, -3.0)
			var b := _in_node(sx * 9.2, y, 3.0)
			_in_edge(cn[ci], a)
			_in_edge(a, b)
			_in_edge(b, cs[ci])
			var ra := _in_node(sx * 16.0, y, -3.0)
			var rb := _in_node(sx * 16.0, y, 3.0)
			_in_edge(a, ra)
			_in_edge(b, rb)
			if sx < 0.0:
				cwm[lv] = a
		# 北と南の部屋
		var rx := [-23.0, -12.0, 0.0, 12.0, 23.0]
		var ci2 := [0, 1, 3, 5, 6]
		var nr: Array = []
		var sr: Array = []
		for i in 5:
			nr.append(_in_node(rx[i], y, -14.2))
			sr.append(_in_node(rx[i], y, 14.2))
			_in_edge(nr[i], cn[ci2[i]])
			_in_edge(sr[i], cs[ci2[i]])
		# 階段室
		var na := _in_node(-24.5, y, -9.0)
		var nf := _in_node(-26.85, y, -9.0)
		var nb := _in_node(-24.0, y, -18.0)
		var nt := _in_node(-26.85, y, -17.4)
		_in_edge(nr[0], na)
		_in_edge(na, nf)
		_in_edge(nr[0], nb)
		_in_edge(nb, nt)
		foot_nw[lv] = nf
		top_nw[lv] = nt
		var sa := _in_node(24.5, y, 9.0)
		var sf := _in_node(26.85, y, 9.0)
		var sb := _in_node(24.0, y, 18.0)
		var st := _in_node(26.85, y, 17.4)
		_in_edge(sr[4], sa)
		_in_edge(sa, sf)
		_in_edge(sr[4], sb)
		_in_edge(sb, st)
		foot_se[lv] = sf
		top_se[lv] = st
		cn0[lv] = cn[3]
	for lv in range(-1, 2):
		_in_edge(foot_nw[lv], top_nw[lv + 1])
		_in_edge(foot_se[lv], top_se[lv + 1])
	var a0 := _in_node(-7.5, 0.05, -5.2)
	var a1 := _in_node(0.85, BFL + 0.05, -5.2)
	_in_edge(a0, cwm[0])
	_in_edge(a0, a1)
	_in_edge(a1, cn0[1])


func in_nearest(p: Vector3) -> int:
	var best := -1
	var bd := 1e9
	var best_any := -1
	var bd_any := 1e9
	for i in in_nodes.size():
		var q: Vector3 = in_nodes[i]["p"]
		if absf(q.y - p.y) > 1.6:
			continue
		var d := Vector2(q.x - p.x, q.z - p.z).length()
		if d < bd_any:
			bd_any = d
			best_any = i
		if d < bd and los(p + Vector3(0, 1.0, 0), q + Vector3(0, 1.0, 0)):
			bd = d
			best = i
	return best if best >= 0 else best_any


func in_next(from: int, to: int) -> int:
	if from == to or from < 0 or to < 0:
		return from
	var prev := {}
	prev[to] = to
	var queue: Array = [to]
	while queue.size() > 0:
		var c: int = queue.pop_front()
		if c == from:
			break
		for n in in_nodes[c]["e"]:
			if not prev.has(n):
				prev[n] = c
				queue.append(n)
	return int(prev.get(from, from))


func in_nav(gd, target: Vector3) -> Vector3:
	var p: Vector3 = gd.global_position
	if absf(target.y - p.y) < 1.5 and los(p + Vector3(0, 1.0, 0), target + Vector3(0, 1.0, 0)):
		gd.in_goal = -1
		return target
	if gd.in_goal < 0:
		gd.in_goal = in_nearest(p)
	if gd.in_goal < 0:
		return target
	var q: Vector3 = in_nodes[gd.in_goal]["p"]
	if Vector2(q.x - p.x, q.z - p.z).length() < 0.45 and absf(q.y - p.y) < 1.3:
		var t := in_nearest(target)
		var nx := in_next(gd.in_goal, t)
		if nx == gd.in_goal:
			return target
		gd.in_goal = nx
		q = in_nodes[gd.in_goal]["p"]
	return q


func _in_spawn(x: float, lv: int, z: float, kind: String, yaw := 0.0, way: Array = []):
	var gd = _spawn(BIG + Vector3(x, lv * BFL + 0.05, z), kind, yaw)
	gd.indoor = true
	var w: Array = []
	for p in way:
		w.append(BIG + Vector3(float(p[0]), lv * BFL + 0.05, float(p[1])))
	gd.way = w
	return gd


func _in_guards() -> void:
	# 地下
	_in_spawn(-10.0, -1, -7.2, "route", 0.0, [[-20.0, -7.2], [20.0, -7.2]])
	_in_spawn(12.0, -1, 14.0, "post", PI)
	_in_spawn(0.0, -1, 3.0, "post", 0.0)
	_in_spawn(16.0, -1, -3.0, "post", PI / 2)
	# 一階
	_in_spawn(10.0, 0, -7.2, "route", 0.0, [[-20.0, -7.2], [20.0, -7.2]])
	_in_spawn(-9.2, 0, 2.0, "route", 0.0, [[-9.2, -4.0], [-9.2, 4.0]])
	_in_spawn(1.5, 0, 1.0, "post", PI)
	_in_spawn(-12.0, 0, -14.0, "post", 0.0)
	_in_spawn(19.0, 0, 3.0, "post", PI / 2)
	# 二階
	_in_spawn(-12.0, 1, 7.2, "route", 0.0, [[-20.0, 7.2], [20.0, 7.2]])
	_in_spawn(9.2, 1, 0.0, "route", 0.0, [[9.2, -5.0], [9.2, 5.0]])
	_in_spawn(0.0, 1, -14.0, "post", PI)
	_in_spawn(12.0, 1, 14.0, "post", 0.0)
	_in_spawn(-16.0, 1, 3.0, "post", -PI / 2)
	# 三階
	_in_spawn(8.0, 2, -7.2, "route", 0.0, [[-20.0, -7.2], [20.0, -7.2]])
	_in_spawn(-9.2, 2, 3.0, "route", 0.0, [[-9.2, -5.0], [-9.2, 5.0]])
	_in_spawn(-21.0, 2, 7.2, "post", -PI / 2)
	_in_spawn(-12.0, 2, 14.0, "post", 0.0)
	_in_spawn(0.0, 2, 14.0, "post", PI)
	_in_spawn(19.0, 2, -3.0, "post", PI / 2)


# 地面：穴を避けて板を敷く
func _ground_build() -> void:
	var xs := [-200.0, 200.0]
	var zs := [-200.0, 200.0]
	for p in pits:
		xs.append(float(p[0]))
		xs.append(float(p[1]))
		zs.append(float(p[2]))
		zs.append(float(p[3]))
	xs.sort()
	zs.sort()
	for zi in zs.size() - 1:
		var z0: float = zs[zi]
		var z1: float = zs[zi + 1]
		if z1 - z0 < 0.001:
			continue
		var zc := (z0 + z1) * 0.5
		var run := -1e9
		for xi in xs.size() - 1:
			var x0: float = xs[xi]
			var x1: float = xs[xi + 1]
			var xc := (x0 + x1) * 0.5
			var hole := x1 - x0 < 0.001
			if not hole:
				for p in pits:
					if xc > float(p[0]) and xc < float(p[1]) and zc > float(p[2]) and zc < float(p[3]):
						hole = true
			if x1 - x0 < 0.001:
				continue
			if hole:
				if run > -1e8:
					box(Vector3((run + x0) * 0.5, -0.5, zc), Vector3(x0 - run, 1.0, z1 - z0), M["ground"])
				run = -1e9
			elif run < -1e8:
				run = x0
		if run > -1e8:
			box(Vector3((run + 200.0) * 0.5, -0.5, zc), Vector3(200.0 - run, 1.0, z1 - z0), M["ground"])


func in_pit(p: Vector3, grow := 0.0) -> bool:
	for q in pits:
		if p.x > float(q[0]) - grow and p.x < float(q[1]) + grow and p.z > float(q[2]) - grow and p.z < float(q[3]) + grow:
			return true
	return false


func _town() -> void:
	_canals()
	pits.append([BIG.x - 28.2, BIG.x + 28.2, BIG.z - 20.2, BIG.z + 20.2])
	_ground_build()
	for ix in NB:
		for iz in NB:
			var cx := block_c(ix)
			var cz := block_c(iz)
			var pi := PLAZAS.find(Vector2i(ix, iz))
			if pi >= 0:
				plaza(cx, cz, pi)
				continue
			if ix == 4 and iz == 1:
				_compound(cx, cz)
				continue
			if HOUSES.has(Vector2i(ix, iz)):
				_compound(cx, cz, false)
				continue
			if ix == 2 and iz == 2:
				building(cx, cz, 22, 22, 7.5, 2)
				cyl(Vector3(cx + 6, 14, cz - 6), 1.5, 1.9, 13.0, walls[2])
				cyl(Vector3(cx + 6, 21.8, cz - 6), 0.1, 2.0, 2.6, M["concrete"])
				var red := OmniLight3D.new()
				red.light_color = Color(1, 0.2, 0.12)
				red.light_energy = 3.0
				red.omni_range = 9.0
				red.position = Vector3(cx + 6, 23.6, cz - 6)
				add_child(red)
				box(Vector3(cx + 6, 23.3, cz - 6), Vector3(0.2, 0.2, 0.2), flat_mat(Color(1, 0.2, 0.12), 0.5, 0.0, 12.0), false)
				continue
			# 拠点の区画：倉庫、車庫、資材置き場、燃料置き場、設備棟
			match String(BASE_PLAN.get(Vector2i(ix, iz), "util")):
				"ware":
					_warehouse(cx, cz)
				"garage":
					_garage(cx, cz)
				"yard":
					_yard(cx, cz)
				"fuel":
					_fuel(cx, cz)
				_:
					_util(cx, cz, [5.6, 7.4, 9.0][(ix * 2 + iz) % 3])
			continue
			var r := rng.randf()
			if r < 0.22:
				building(cx, cz, 22, 22, _h())
			elif r < 0.5:
				if rng.randf() < 0.5:
					building(cx - 6.25, cz, 9.5, 22, _h())
					building(cx + 6.25, cz, 9.5, 22, _h())
				else:
					building(cx, cz - 6.25, 22, 9.5, _h())
					building(cx, cz + 6.25, 22, 9.5, _h())
			else:
				var skip := rng.randi_range(0, 3) if r < 0.8 else -1
				var q := 0
				for sx in [-1.0, 1.0]:
					for sz in [-1.0, 1.0]:
						if q == skip:
							clutter(cx + sx * 5.5, cz + sz * 5.5)
							clutter(cx + sx * 7.5, cz + sz * 3.5)
						else:
							building(cx + sx * 6.25, cz + sz * 6.25, 9.5, 9.5, _h())
						q += 1
	_corner_towers()
	# 外周の壁
	var e := NB * P / 2 + 6.0
	var length := e * 2 + 2.0
	for s in [-1.0, 1.0]:
		box(Vector3(0, 2.75, s * e), Vector3(length, 5.5, 1.2), walls[1])
		box(Vector3(s * e, 2.75, 0), Vector3(1.2, 5.5, length), walls[1])
	# 街灯
	for i in NB + 1:
		for j in NB + 1:
			if (i * 3 + j * 5) % 7 == 0 and not (i == 2 and j == 5):
				lamp(line_c(i) + 3.3 * (1.0 if i % 2 == 1 else -1.0), line_c(j) + 3.3 * (-1.0 if j % 2 == 1 else 1.0))
	# 路上の物
	for i in NB:
		for j in NB + 1:
			for o in 2:
				if rng.randf() > 0.55:
					continue
				var t := lerpf(0.25, 0.75, rng.randf()) * P
				var side := -1.0 if rng.randf() < 0.5 else 1.0
				var along := line_c(i) + t
				var line := line_c(j) + 3.1 * side
				if o == 1:
					clutter(line, along)
				else:
					clutter(along, line)


func _h() -> float:
	return 4.4 + rng.randi_range(0, 2) * 3.0 + rng.randf() * 0.6


# ================= ここから任務・敵・画面表示・音 =================
const PLACE := ["南西の荷さばき場", "北の荷さばき場", "東の荷さばき場"]
const BRIEF := [
	"夜陰作戦　　砂の署名\n\n東京　東雲埠頭　　午前二時十七分\n\n昼は海運会社の損害査定員。夜は外務調査室の協力者。\n\n三日前、姉の澪が連れ去られた。\n国境の仮設診療所で働く医師だった。\n診療所は表向き存在しない。だから国は動かない。\n\n動けるのは、私だけだ。",
	"カラザフ自治州　　隊商の拠点\n\n澪をさらったのは、国境の荷を仕切る武装した隊商だ。\n砂漠の中に、壁で囲った拠点を持っている。倉庫、車庫、宿舎、燃料置き場。\n夜明けには、国境の向こうへ引き渡される。\n\n場所はもう割れている。北東の検問所。\n隊商が寝起きに使っている詰所の、二階だ。\n調べは済んだ。あとは入って、連れて出るだけだ。\n\n三つの荷さばき場には隊商の帳簿がある。\n持ち帰れれば連中を追い詰める材料になるが、目的は澪だ。",
	"最初の接触　　東京\n\n黒い車のそばで傘を差す連絡員に会い、装備を選ぶ。\n\n{CONTROLS}\n\nTab で東京から装備選択へ",
]
const EVIDENCE := [
	"南西の荷さばき場　／　三日前の夜、診療所から女の医者を一人、荷台で運んだ。",
	"北の荷さばき場　／　医者は生かしておけ。夜明けに国境の向こうへ引き渡す。",
	"東の荷さばき場　／　引き渡しの代金と、受け取る相手の名。",
]
const HOLD_NAME := "北東の検問所"
const IN_PLACE := ["地下、東の事務室", "一階、北東の事務室", "二階、南西の事務室"]


func floor_name(y: float) -> String:
	return ["地下", "一階", "二階", "三階"][clampi(int(floor((y + 0.6) / BFL)) + 1, 0, 3)]
var hold_pos := Vector3.ZERO
var sister
var rescued := false
const BRIEF_HINT := "\n\n［ クリックで次へ ］　　 ［ C　CUSTOM ］　　 ［ O　操作設定 ］"
var attached := [true,true]
var mods := [1, 1]      # 拳銃の銃口、小銃のストックに付けている部品
const MODS := [
	[
		{"name": "なし", "desc": "素の銃口。構えは速いが、銃声が遠くまで届く。", "scale": Vector3.ONE, "noise": 2.6, "dmg": 1.0, "kick": 1.0, "spread": 1.0, "aim": 1.15, "db": 3.0, "len": 0.0},
		{"name": "サプレッサー", "desc": "銃声が届く範囲を大きく絞る。威力はわずかに落ちる。", "scale": Vector3.ONE, "noise": 1.0, "dmg": 0.92, "kick": 0.9, "spread": 1.0, "aim": 1.0, "db": 0.0, "len": 0.17},
		{"name": "コンペンセイター", "desc": "跳ね上がりを四割抑える。銃声はむしろ大きい。", "scale": Vector3(1.18, 1.18, 0.3), "noise": 3.0, "dmg": 1.0, "kick": 0.6, "spread": 1.0, "aim": 1.05, "db": 4.0, "len": 0.05},
		{"name": "延長銃身", "desc": "威力と集弾が上がる。構えは遅く、銃声は大きい。", "scale": Vector3(0.6, 0.6, 0.75), "noise": 2.4, "dmg": 1.22, "kick": 1.1, "spread": 0.55, "aim": 0.8, "db": 3.0, "len": 0.13},
	],
	[
		{"name": "なし", "desc": "短く軽い。構えは速いが、反動を体で受けられない。", "scale": Vector3.ONE, "noise": 1.0, "dmg": 1.0, "kick": 1.45, "spread": 1.3, "aim": 1.35, "db": 0.0, "len": 0.0},
		{"name": "固定ストック", "desc": "標準。反動と構えの釣り合いがいい。", "scale": Vector3.ONE, "noise": 1.0, "dmg": 1.0, "kick": 1.0, "spread": 1.0, "aim": 1.0, "db": 0.0, "len": 0.0},
		{"name": "軽量ストック", "desc": "構えが速く、腰だめでも散らばりにくい。反動はやや強い。", "scale": Vector3(0.55, 0.75, 0.9), "noise": 1.0, "dmg": 1.0, "kick": 1.2, "spread": 0.7, "aim": 1.2, "db": 0.0, "len": 0.0},
		{"name": "重ストック", "desc": "反動を四割抑え、遠くまでまとまる。構えは遅い。", "scale": Vector3(1.2, 1.25, 1.05), "noise": 1.0, "dmg": 1.0, "kick": 0.6, "spread": 0.8, "aim": 0.75, "db": 0.0, "len": 0.0},
	],
]

# ---------- 操作設定 ----------
const KEY_DEFAULT := {"forward": KEY_W, "back": KEY_S, "left": KEY_A, "right": KEY_D, "sprint": KEY_SHIFT, "crouch": KEY_CTRL, "jump": KEY_SPACE, "interact": KEY_E, "reload": KEY_R, "stone": KEY_G, "smoke": KEY_Q, "heal": KEY_H, "wedge": KEY_X, "probe": KEY_C, "nvg": KEY_N, "scope": KEY_B, "flash": KEY_V, "map": KEY_M, "weapon1": KEY_1, "weapon2": KEY_2, "unarmed": KEY_3, "order": KEY_F, "radio": KEY_T}
const OPT_DEFAULT := {"sens": 1.0, "invert": false, "fov": 72.0, "volume": 0.8, "bob": 1.0, "hud": true, "diff": 1}
# ---------- 装具：身につける物を選ぶ。どれも得と損がある ----------
const OUTFIT := [
	{"id": "boots", "name": "靴", "opts": [
		{"name": "標準の作業靴", "desc": "くせがない。", "step": 1.0, "run": 1.0},
		{"name": "静音ソール", "desc": "足音が四割ほど届きにくい。底が柔らかく、走りは少し遅い。", "step": 0.6, "run": 0.94},
		{"name": "軽量ランナー", "desc": "走りが速い。底が硬く、足音はよく響く。", "step": 1.3, "run": 1.08},
	]},
	{"id": "gloves", "name": "手袋", "opts": [
		{"name": "なし", "desc": "くせがない。", "wob": 1.0, "punch": 1.0},
		{"name": "射撃用の薄手", "desc": "握りが安定して手のブレが減る。殴るには向かない。", "wob": 0.82, "punch": 0.8},
		{"name": "拳を守る厚手", "desc": "殴りが重くなる。指先が鈍り、ブレは増える。", "wob": 1.15, "punch": 1.6},
	]},
	{"id": "cloth", "name": "服", "opts": [
		{"name": "町の普段着", "desc": "くせがない。", "dark": 1.0, "lit": 1.0},
		{"name": "黒の作業服", "desc": "暗がりで見つかりにくい。灯りの下ではかえって目立つ。", "dark": 0.72, "lit": 1.2},
		{"name": "砂色の上着", "desc": "灯りの下で壁や地面に紛れる。暗がりでは輪郭が浮く。", "dark": 1.15, "lit": 0.78},
	]},
	{"id": "tube", "name": "暗視装置の管", "opts": [
		{"name": "緑（標準）", "desc": "見慣れた緑の像。", "tint": Color(0.45, 1.0, 0.5), "rad": 0.47, "grain": 0.07, "gain": 3.2},
		{"name": "白（白リン）", "desc": "白黒の像で濃淡が読みやすい。増幅は少し控えめ。", "tint": Color(0.82, 0.95, 1.0), "rad": 0.47, "grain": 0.05, "gain": 2.9},
		{"name": "広視野", "desc": "見える円が広い。そのぶん像は粗く、ざらつく。", "tint": Color(0.45, 1.0, 0.5), "rad": 0.6, "grain": 0.16, "gain": 2.8},
	]},
	{"id": "zoom", "name": "単眼鏡の倍率", "opts": [
		{"name": "7倍（標準）", "desc": "距離と見やすさの釣り合いがいい。", "x": 7.0},
		{"name": "4倍", "desc": "広く見渡せて、動く相手を追いやすい。遠くは小さい。", "x": 4.0},
		{"name": "10倍", "desc": "遠くがはっきり見える。視野は狭く、揺れが目立つ。", "x": 10.0},
	]},
	{"id": "optic", "name": "小銃の照準器", "opts": [
		{"name": "4倍スコープ（標準）", "desc": "構えると四倍で覗ける。遠くを狙いやすいが、覗いている間は周りが見えない。", "x": 4.0, "dot": false},
		{"name": "ドットサイト", "desc": "等倍のまま、狙う点に赤い点が出る。近くで素早く撃てる。", "x": 1.0, "dot": true},
		{"name": "なし", "desc": "銃の照星と照門だけで狙う。視界はいちばん広い。", "x": 1.0, "dot": false},
	]},
]
var outfit := [0, 0, 0, 0, 0, 0]
# 狙撃手のときの銃の組み方
const SNIPER := [
	{"id": "barrel", "name": "銃身", "opts": [
		{"name": "サプレッサー（標準）", "desc": "銃声がほとんど届かない。弾はやや遅く、威力が少し落ちる。", "dmg": 225.0, "noise": 9.0, "db": -9.0, "sway": 1.0, "rate": 1.3},
		{"name": "素の銃身", "desc": "威力が高い。ただし銃声で街が起き、久我が見つかりやすくなる。", "dmg": 265.0, "noise": 48.0, "db": -1.0, "sway": 1.0, "rate": 1.2},
		{"name": "重銃身", "desc": "重さで照準が落ち着く。銃声は大きく、次弾までが長い。", "dmg": 275.0, "noise": 50.0, "db": -1.0, "sway": 0.68, "rate": 1.7},
	]},
	{"id": "scope", "name": "照準器", "opts": [
		{"name": "10倍（標準）", "desc": "距離と見やすさの釣り合いがいい。", "x": 10.0},
		{"name": "6倍", "desc": "視野が広く、動く相手や久我の周りを追いやすい。", "x": 6.0},
		{"name": "14倍", "desc": "遠くの頭まで狙える。視野は狭く、揺れが大きく見える。", "x": 14.0},
	]},
	{"id": "mag", "name": "弾倉", "opts": [
		{"name": "5発（標準）", "desc": "軽い。予備は四本。", "cap": 5, "mags": 4, "sway": 1.0},
		{"name": "10発", "desc": "続けて撃てる。重くなり、照準が少し揺れる。予備は二本。", "cap": 10, "mags": 2, "sway": 1.15},
	]},
	{"id": "bipod", "name": "二脚", "opts": [
		{"name": "なし", "desc": "銃を振りやすい。", "sway": 1.0, "sens": 1.0},
		{"name": "あり", "desc": "岩に据えて揺れを半分にする。銃を振るのは遅くなる。", "sway": 0.5, "sens": 0.6},
	]},
]
var sniper_pick := [0, 0, 0, 0]
var sniper_ui: Control


func sn(id: String) -> Dictionary:
	for i in SNIPER.size():
		if SNIPER[i]["id"] == id:
			return SNIPER[i]["opts"][clampi(int(sniper_pick[i]), 0, SNIPER[i]["opts"].size() - 1)]
	return {}


func sn_sway() -> float:
	return float(sn("barrel")["sway"]) * float(sn("mag")["sway"]) * float(sn("bipod")["sway"])


func open_sniper() -> void:
	if sniper_ui == null:
		var layer := CanvasLayer.new()
		layer.layer = 58
		add_child(layer)
		sniper_ui = preload("res://outfit.gd").new()
		sniper_ui.main = self
		sniper_ui.mode = "sniper"
		layer.add_child(sniper_ui)
		cy_fx(sniper_ui, "LOADOUT // LONG RIFLE")
	sniper_ui.open()
var outfit_ui: Control


func of(id: String) -> Dictionary:
	for i in OUTFIT.size():
		if OUTFIT[i]["id"] == id:
			return OUTFIT[i]["opts"][clampi(int(outfit[i]), 0, OUTFIT[i]["opts"].size() - 1)]
	return {}


func open_outfit() -> void:
	if outfit_ui == null:
		var layer := CanvasLayer.new()
		layer.layer = 58
		add_child(layer)
		outfit_ui = preload("res://outfit.gd").new()
		outfit_ui.main = self
		layer.add_child(outfit_ui)
		cy_fx(outfit_ui, "LOADOUT // WEARABLES")
	outfit_ui.open()


const DIFF := [
	{"name": "易しい", "desc": "見つかりにくく、敵の弾は当たりにくく軽い。カメラの反応も遅い。", "det": 0.6, "aim": 0.6, "dmg": 0.6, "cam": 1.7},
	{"name": "標準", "desc": "敵と自分の体力・威力は同じ。", "det": 1.0, "aim": 1.0, "dmg": 1.0, "cam": 1.0},
	{"name": "難しい", "desc": "見つかるのが早く、敵の狙いが正確。カメラもすぐ反応する。", "det": 1.4, "aim": 1.3, "dmg": 1.0, "cam": 0.7},
	{"name": "実戦", "desc": "一瞬で見つかり、撃たれればほぼ終わり。", "det": 1.9, "aim": 1.6, "dmg": 1.3, "cam": 0.5},
]


func df(k: String) -> float:
	return float(DIFF[clampi(int(opt["diff"]), 0, DIFF.size() - 1)][k])
var hud_draw: Control
var keys := KEY_DEFAULT.duplicate()
var opt := OPT_DEFAULT.duplicate()
var settings_ui: Control
var sfx_count := {}


# ---------- 人物と技能 ----------
const CHARS := [
	{"name": "朝倉 湊", "job": "海運会社の損害査定員", "skill": "eye", "title": "卓越した観察眼",
		"desc": "見張りがこちらに気づきかけると、その方向が画面に弧で出る。気づかれる前に身を引ける。",
		"intro": "昼は損害査定員、夜は外務調査室の協力者。嘘の申告書を十年読んできた。人の目がどこを向くかは、見れば分かる。",
		"bond": "姉。十二年、便りは年に一度の葉書だけだった。", "rel": "姉の澪",
		"line": "……遅い。あんた、いつから銃なんか持つようになったの。"},
	{"name": "久我 直", "job": "元測量士", "skill": "map", "title": "卓越した地理感覚",
		"desc": "{MAP} で拠点の見取り図を開ける。自分の位置と向き、荷さばき場、門、目標の場所が分かる。",
		"intro": "国境地帯の地図を作る測量士だった。一度歩いた街は、頭の中に図面として残る。",
		"bond": "恩人。地雷原で脚を失いかけたとき、その場で縫ってくれた。", "rel": "恩人の澪",
		"line": "……測量屋。今度も道に迷わず来たのね。"},
	{"name": "三枝 圭", "job": "元観測手", "skill": "clock", "title": "卓越した方位感覚",
		"desc": "技官が近くの見張りを「何時の方向、何メートル」で知らせてくる。画面の縁に文字盤が出て、その方向が一目で分かる。",
		"intro": "狙撃班の観測手だった。方角を時計の文字盤で考える癖が、いまも抜けない。",
		"bond": "戦友。同じ班の衛生担当で、隣でずっと脈を取っていた。", "rel": "戦友の澪",
		"line": "……十二時から来ると思ってた。相変わらず正確ね。"},
	{"name": "真壁 蓮", "job": "元山岳救助隊員", "skill": "stamina", "title": "卓越した持久力",
		"desc": "走っても疲れにくく、息がすぐ整う。足音も小さい。",
		"intro": "山岳救助隊で十年、人を背負って山を下りてきた。息の上げ方も、足の置き方も体が覚えている。",
		"bond": "幼なじみ。同じ村で育ち、同じ山で遊んだ。", "rel": "幼なじみの澪",
		"line": "……蓮。今度は背負われる側じゃなくてよかった。"},
	{"name": "氷室 朔", "job": "元競技射撃選手", "skill": "steady", "title": "卓越した据銃",
		"desc": "手のブレが半分になり、息を止めていられる時間が倍になる。",
		"intro": "ピストル競技の代表候補だった。手の震えで引退し、呼吸で震えを止める訓練を五年続けた。",
		"bond": "主治医。震えを止める呼吸を教えたのが彼女だ。", "rel": "主治医だった澪",
		"line": "……手、震えてない。ちゃんと続けてたのね。"},
	{"name": "伊吹 遥", "job": "元救急救命士", "skill": "medic", "title": "卓越した手当て",
		"desc": "救急キットを一つ多く持ち、使えば全快する。深手を負っても体力が自然に戻りやすい。",
		"intro": "救急車に八年乗った。止血と固定は、目をつぶっていてもできる。",
		"bond": "先輩。現場での判断を叩き込んでくれた。", "rel": "先輩の澪",
		"line": "……処置は自分でしたの。合格。"},
]
var who := 0
var chars_ui: Control
var map_open := false
var clock_t := 4.0
var clock_called := {}


func skill() -> String:
	return CHARS[who]["skill"]


# その技能の持ち主なら v、そうでなければ d
func sk(id: String, v: float, d := 1.0) -> float:
	return v if skill() == id else d


func char_desc(i: int) -> String:
	return String(CHARS[i]["desc"]).replace("{MAP}", kn("map"))


func char_chosen(i: int) -> void:
	who = i
	page = 0
	_show_overlay(brief_text(0) + BRIEF_HINT)


func _chars_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 55
	add_child(layer)
	chars_ui = preload("res://chars.gd").new()
	chars_ui.main = self
	chars_ui.theme = hud_root.theme
	layer.add_child(chars_ui)
	cy_fx(chars_ui, "PERSONNEL FILE // SELECT OPERATIVE")


func toggle_map() -> void:
	if phase != "play":
		return
	if skill() != "map":
		toast("街の図面は頭に入っていない")
		return
	map_open = not map_open
	sfx("cloth", null, -12.0)


func _clock_of(rel: float) -> int:
	var h := posmod(roundi(rel / (TAU / 12.0)), 12)
	return 12 if h == 0 else h


func _skill_tick(dt: float) -> void:
	if phase != "play" or skill() != "clock" or ai_off:
		return
	clock_t -= dt
	if clock_t > 0.0:
		return
	clock_t = 5.0
	var now := Time.get_ticks_msec() / 1000.0
	var best = null
	var bd := 45.0
	for g in guards:
		if g.state == 3:
			continue
		var d: float = g.global_position.distance_to(player.global_position)
		if d < bd and now - float(clock_called.get(g.get_instance_id(), -99.0)) > 25.0:
			bd = d
			best = g
	if best == null:
		return
	clock_called[best.get_instance_id()] = now
	var tg: Vector3 = best.global_position - player.global_position
	var rel := wrapf(atan2(tg.x, -tg.z) + player.yaw, -PI, PI)
	say(OP, "%d時の方向、%dメートル。一人。" % [_clock_of(rel), maxi(5, int(round(bd / 5.0)) * 5)], 2.4)


func _skill_draw(c: Control, sz: Vector2, f: Font) -> void:
	var heading: float = -player.yaw
	var mid := sz * 0.5
	var white := Color(0.93, 0.92, 0.88, 0.8)
	var dimc := Color(0.93, 0.92, 0.88, 0.32)
	if skill() == "clock":
		# 文字盤：正面が12時。近くの見張りがその時刻の位置に出る
		var r := minf(sz.y * 0.43, 340.0)
		for h in 12:
			var a := h * TAU / 12.0
			var v := Vector2(sin(a), -cos(a))
			c.draw_line(mid + v * (r - (10.0 if h % 3 == 0 else 5.0)), mid + v * r, dimc, 1.5)
			if h % 3 == 0:
				c.draw_string(f, mid + v * (r + 18.0) + Vector2(-12, 6), str(12 if h == 0 else h), HORIZONTAL_ALIGNMENT_CENTER, 24, 15, dimc)
		for g in guards:
			if g.state == 3:
				continue
			var tg: Vector3 = g.global_position - player.global_position
			var d := tg.length()
			if d > 45.0:
				continue
			var rel := wrapf(atan2(tg.x, -tg.z) - heading, -PI, PI)
			var v2 := Vector2(sin(rel), -cos(rel))
			var col := Color(0.95, 0.25, 0.18, 0.95) if g.state == 2 else white
			c.draw_circle(mid + v2 * r, 5.0, col)
			c.draw_string(f, mid + v2 * (r - 26.0) + Vector2(-40, 5), "%d時 %dm" % [_clock_of(rel), int(d)], HORIZONTAL_ALIGNMENT_CENTER, 80, 13, col)
	if skill() == "map" and map_open:
		var k := 2.3
		var o := Vector2(sz.x - 470.0, sz.y * 0.5 - 215.0)
		c.draw_rect(Rect2(o, Vector2(430, 430)), Color(0.05, 0.05, 0.045, 0.88))
		c.draw_rect(Rect2(o, Vector2(430, 430)), Color(0.5, 0.45, 0.32, 0.7), false, 1.5)
		for ix in NB:
			for iz in NB:
				var bc := o + Vector2((block_c(ix) + 93.5) * k, (block_c(iz) + 93.5) * k)
				var pz := PLAZAS.has(Vector2i(ix, iz))
				c.draw_rect(Rect2(bc - Vector2(11, 11) * k, Vector2(22, 22) * k), Color(0.36, 0.29, 0.16, 0.9) if pz else Color(0.2, 0.19, 0.17, 0.9))
				var is_hq := ix == 4 and iz == 1
				if is_hq or HOUSES.has(Vector2i(ix, iz)):
					# 中に入れる建物：廊下と南北の戸口を描く
					var oc := RED if is_hq else SAND
					c.draw_rect(Rect2(bc - Vector2(10.3, 10.3) * k, Vector2(20.6, 20.6) * k), Color(oc.r, oc.g, oc.b, 0.22))
					c.draw_rect(Rect2(bc - Vector2(10.3, 10.3) * k, Vector2(20.6, 20.6) * k), oc, false, 1.5)
					c.draw_rect(Rect2(bc - Vector2(1.8, 10.3) * k, Vector2(3.6, 20.6) * k), Color(oc.r, oc.g, oc.b, 0.35))
					c.draw_line(bc + Vector2(-10.3, 0) * k, bc + Vector2(10.3, 0) * k, Color(oc.r, oc.g, oc.b, 0.5), 1.0)
		for i in intel.size():
			var ip: Vector3 = intel[i]
			c.draw_string(f, o + Vector2((ip.x + 93.5) * k - 30, (ip.z + 93.5) * k + 5), PLACE[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.6, 0.58, 0.5) if got[i] else Color(0.98, 0.9, 0.7))
		if not rescued:
			var hp2 := o + Vector2((hold_pos.x + 93.5) * k, (hold_pos.z + 93.5) * k)
			c.draw_circle(hp2, 6.0, Color(0.95, 0.75, 0.4))
			c.draw_string(f, hp2 + Vector2(9, 4), "詰所", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.95, 0.75, 0.4))
		var gp := o + Vector2((start.x + 93.5) * k, (start.z + 93.5) * k)
		c.draw_circle(gp, 5.0, Color(0.6, 0.8, 0.9))
		c.draw_string(f, gp + Vector2(9, -6), gate_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.6, 0.8, 0.9))
		if rescued and sister:
			c.draw_circle(o + Vector2((sister.global_position.x + 93.5) * k, (sister.global_position.z + 93.5) * k), 4.0, Color(0.5, 0.9, 0.6))
		var pp := o + Vector2((player.global_position.x + 93.5) * k, (player.global_position.z + 93.5) * k)
		var fw := Vector2(sin(heading), -cos(heading))
		var sd := Vector2(-fw.y, fw.x)
		c.draw_colored_polygon(PackedVector2Array([pp + fw * 11.0, pp - fw * 6.0 + sd * 6.0, pp - fw * 6.0 - sd * 6.0]), Color(1, 1, 1, 0.95))
		c.draw_string(f, o + Vector2(207, 18), "北", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, dimc)


func kn(a: String) -> String:
	return OS.get_keycode_string(int(keys[a]))


func brief_text(i: int) -> String:
	var c := "%s %s %s %s　移動　　 %s　走る　　 %s　しゃがむ　　 %s　跳ぶ　　 %s　調べる\n右クリック　構える　　 左クリック　撃つ・殴る　　 %s　弾倉交換\n%s　石　　 %s　煙幕　　 %s　手当て　　 %s / %s / %s　拳銃・小銃・素手\n%s　見ている物に指令　　 %s　無線で聞く　　 Esc　操作設定\n%s　暗視装置　　 %s　単眼鏡　　 %s　閃光弾\n構えている間に %s を押すと、息を止めて手のブレを抑える" % [kn("forward"), kn("left"), kn("back"), kn("right"), kn("sprint"), kn("crouch"), kn("jump"), kn("interact"), kn("reload"), kn("stone"), kn("smoke"), kn("heal"), kn("weapon1"), kn("weapon2"), kn("unarmed"), kn("order"), kn("radio"), kn("nvg"), kn("scope"), kn("flash"), kn("sprint")]
	if i == 0:
		return "夜陰作戦　　砂の署名\n\n東京　東雲埠頭　　午前二時十七分\n\n%s　　%s\n%s\n\n三日前、%sが連れ去られた。\n国境の仮設診療所で働く医師だった。\n診療所は表向き存在しない。だから国は動かない。\n\n動けるのは、私だけだ。" % [CHARS[who]["name"], CHARS[who]["job"], CHARS[who]["intro"], CHARS[who]["rel"]]
	return BRIEF[i].replace("{CONTROLS}", c)


func set_mod(i: int, v: int) -> void:
	mods[i] = v
	attached[i] = v != 0


func apply_settings() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(float(opt["volume"]), 0.0001)))


func save_settings() -> void:
	var cf := ConfigFile.new()
	for k in keys:
		cf.set_value("keys", k, int(keys[k]))
	for k in opt:
		cf.set_value("opt", k, opt[k])
	cf.set_value("outfit", "pick", outfit)
	cf.set_value("outfit", "sniper", sniper_pick)
	cf.save("user://settings.cfg")


func load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load("user://settings.cfg") != OK:
		return
	for k in KEY_DEFAULT:
		keys[k] = int(cf.get_value("keys", k, KEY_DEFAULT[k]))
	for k in OPT_DEFAULT:
		opt[k] = cf.get_value("opt", k, OPT_DEFAULT[k])
	var po: Array = cf.get_value("outfit", "pick", [])
	for i in mini(po.size(), outfit.size()):
		outfit[i] = int(po[i])
	var ps: Array = cf.get_value("outfit", "sniper", [])
	for i in mini(ps.size(), sniper_pick.size()):
		sniper_pick[i] = int(ps[i])


# ---------- 作戦の段階：潜入 → 特定 → 確保 → 離脱 ----------
const STAGES := [
	["第一段階", "潜入", "搬入棟の中。見張りに気づかれずに奥へ進む"],
	["第二段階", "侵入", "階段か吹き抜けで三階まで上がる"],
	["第三段階", "確保", "三階、南西の留置室で澪の縄を切る"],
	["第四段階", "離脱", "澪を連れて、入ってきた口まで戻る"],
]
var stage_now := -1
var stage_t := 0.0
var exfil_t := -1.0


func stage() -> int:
	if rescued:
		return 3
	var s := 0
	if player.global_position.distance_to(start) > 14.0:
		s = 1
	if player.global_position.y > BFL * 2 - 0.5:
		s = 2
	return maxi(s, mini(stage_now, 2))


func _stage_tick(dt: float) -> void:
	if phase != "play":
		return
	play_t += dt
	var s := stage()
	if s != stage_now:
		stage_now = s
		stage_t = 4.5
		sfx("click", null, -6.0)
		_update_obj()
		if s == 3:
			exfil_t = 75.0 if role == "sniper" else 9.0
	stage_t = maxf(0.0, stage_t - dt)
	# 離脱の途中で、天幕が空なのに気づかれる
	if exfil_t > 0.0:
		exfil_t -= dt
		if exfil_t <= 0.0 and not ai_off:
			caution = true
			alarm("詰所", hold_pos + Vector3(0, 3, 0))
			say(OP, "部屋が空なのに気づかれた。%s" % ("街じゅうが動く。急げ。" if role == "sniper" else "棟じゅうが動く。出口まで撃ち合いになる。"), 3.6)
			for g in guards:
				if g.state < 2:
					g.to_suspicious(hold_pos, 14.0)
			if role == "sniper":
				_reinforce()
			else:
				_in_reinforce()


func objective_pos() -> Vector3:
	if rescued:
		return start
	if true:
		return hold_pos
	var best := start
	var bd := 1e9
	for k in 3:
		if not got[k] and player.global_position.distance_to(intel[k]) < bd:
			bd = player.global_position.distance_to(intel[k])
			best = intel[k]
	return best


func _hud2() -> void:
	hud_draw = Control.new()
	hud_draw.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud_draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(hud_draw)
	hud_root.move_child(hud_draw, 0)
	hud_draw.draw.connect(_hud2_draw)


func _hud2_draw() -> void:
	if phase != "play" or cam_view >= 0 or not player.cam.current:
		return
	var c := hud_draw
	var sz := c.size
	var f := hud_root.theme.default_font
	prompt_label.modulate.a = 1.0
	_tools_draw(c, sz, f, sz.x * 0.5, -player.yaw)
	if alarm_t > 0.0:
		alarm_t -= get_process_delta_time()
		var on2 := fmod(alarm_t, 0.5) > 0.2
		c.draw_rect(Rect2(sz.x * 0.5 - 150, 150, 300, 40), Color(RED.r, RED.g, RED.b, 0.9 if on2 else 0.45))
		c.draw_string(title_font(), Vector2(sz.x * 0.5 - 150, 178), "警報　　" + alarm_what, HORIZONTAL_ALIGNMENT_CENTER, 300, 20, Color(1, 0.96, 0.9))
	_ow_draw(c, sz, f)
	# 段階が変わったときの見出し
	if stage_t > 0.0 and stage_now >= 0:
		var al := clampf(minf(stage_t, 4.5 - stage_t) * 2.0, 0.0, 1.0)
		var sg2: Array = STAGES[stage_now]
		var yy := sz.y * 0.27
		var tf := title_font()
		c.draw_rect(Rect2(0, yy - 70, sz.x, 150), Color(0, 0, 0, 0.6 * al))
		c.draw_rect(Rect2(0, yy - 70, sz.x, 3), Color(RED.r, RED.g, RED.b, al))
		c.draw_rect(Rect2(0, yy + 77, sz.x, 3), Color(RED.r, RED.g, RED.b, al))
		c.draw_rect(Rect2(sz.x * 0.5 - 210, yy - 40, 6, 66), Color(RED.r, RED.g, RED.b, al))
		cy_tag(c, Vector2(sz.x * 0.5 + 130, yy - 44), "PHASE %02d / %s" % [stage_now + 1, ["INFILTRATION", "BREACH", "SECURE", "EXFIL"][stage_now]], Color(CYAN.r, CYAN.g, CYAN.b, al), 13)
		c.draw_line(Vector2(sz.x * 0.5 + 130, yy - 36), Vector2(sz.x * 0.5 + 130 + 220.0 * clampf((4.5 - stage_t) * 1.2, 0.0, 1.0), yy - 36), Color(CYAN.r, CYAN.g, CYAN.b, al * 0.8), 1.0)
		c.draw_string(tf, Vector2(sz.x * 0.5 - 190, yy - 18), sg2[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(SAND.r, SAND.g, SAND.b, al))
		c.draw_string(tf, Vector2(sz.x * 0.5 - 190, yy + 34), "　".join(String(sg2[1]).split("")), HORIZONTAL_ALIGNMENT_LEFT, -1, 58, Color(0.98, 0.96, 0.92, al))
		c.draw_string(tf, Vector2(sz.x * 0.5 - 190, yy + 62), sg2[2], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(SAND.r, SAND.g, SAND.b, al))
	_skill_draw(c, sz, f)
	# 撃たれた方向：その向きの画面の縁が短く赤くにじむ
	if player.hit_ind > 0.0:
		var hv: Vector3 = player.hit_from - player.global_position
		var hr := wrapf(atan2(hv.x, -hv.z) + player.yaw, -PI, PI)
		var rr := sz.y * 0.4
		for j in 6:
			c.draw_arc(sz * 0.5, rr + j * 9.0, hr - PI * 0.5 - 0.42, hr - PI * 0.5 + 0.42, 20, Color(0.6, 0.04, 0.03, player.hit_ind * (0.5 - j * 0.075)), 10.0, true)
	if not opt["hud"]:
		return
	var white := Color(0.93, 0.92, 0.88, 0.85)
	var dimc := Color(0.93, 0.92, 0.88, 0.4)
	# --- 方位の帯と目標 ---
	var cx := sz.x * 0.5
	var half := 260.0
	var span := deg_to_rad(110.0)
	var heading: float = -player.yaw      # 0 = 北、時計回り
	c.draw_line(Vector2(cx - half, 44), Vector2(cx + half, 44), dimc, 1.0)
	c.draw_string(mono_font(), Vector2(cx - 30, 64), "%03d" % int(wrapf(rad_to_deg(heading), 0.0, 360.0)), HORIZONTAL_ALIGNMENT_CENTER, 60, 12, Color(CYAN.r, CYAN.g, CYAN.b, 0.7))
	cy_corners(c, Rect2(cx - half - 8, 14, half * 2 + 16, 36), CYAN, 7.0, 1.0)
	cy_corners(c, Rect2(sz.x - 250, sz.y - 86, 228, 76), CYAN, 8.0, 1.0)
	cy_corners(c, Rect2(22, sz.y - 112, 222, 96), CYAN, 8.0, 1.0)
	# 行動の進み具合
	if player.act_t > 0.0:
		var ac := Vector2(sz.x * 0.5, sz.y * 0.7)
		var fr: float = 1.0 - player.act_t / maxf(player.act_dur, 0.01)
		c.draw_arc(ac, 22.0, 0.0, TAU, 40, Color(1, 1, 1, 0.16), 3.0)
		c.draw_arc(ac, 22.0, -PI / 2, -PI / 2 + TAU * fr, 40, SAND, 3.0)
		c.draw_string(_font(), ac + Vector2(-150, 50), player.act_name, HORIZONTAL_ALIGNMENT_CENTER, 300, 16, SAND)
	# 聞き耳：閉じた扉の前で止まると、向こうの気配が波で見える
	var ld = _near_door()
	if ld != null and float(ld["t"]) < 0.5 and Vector2(player.velocity.x, player.velocity.z).length() < 0.8:
		var ph := fmod(Time.get_ticks_msec() / 1000.0, 1.2) / 1.2
		for gd in guards:
			var gp: Vector3 = gd.global_position + Vector3(0, 1.1, 0)
			if gd.state == 3 or gp.distance_to(player.global_position) > 11.0 or absf(gp.y - 1.1 - player.global_position.y) > 2.0 or player.cam.is_position_behind(gp):
				continue
			var sp2: Vector2 = player.cam.unproject_position(gp)
			var mv: float = clampf(gd.velocity.length(), 0.0, 1.0)
			c.draw_arc(sp2, 8.0 + ph * 16.0, 0.0, TAU, 28, Color(SAND.r, SAND.g, SAND.b, (1.0 - ph) * (0.35 + 0.45 * mv)), 1.5)
			c.draw_circle(sp2, 2.5, Color(SAND.r, SAND.g, SAND.b, 0.7))
	for i in 24:
		var a := i * TAU / 24.0
		var d := wrapf(a - heading, -PI, PI)
		if absf(d) > span * 0.5:
			continue
		var x := cx + d / (span * 0.5) * half
		var major := i % 6 == 0
		c.draw_line(Vector2(x, 44), Vector2(x, 34 if major else 39), white if major else dimc, 1.0)
		if major:
			var name_: String = ["北", "東", "南", "西"][i / 6]
			c.draw_string(f, Vector2(x - 9, 28), name_, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, white)
	var op := objective_pos()
	var to := op - player.global_position
	var oa := atan2(to.x, -to.z)
	var od := clampf(wrapf(oa - heading, -PI, PI), -span * 0.5, span * 0.5)
	var ox := cx + od / (span * 0.5) * half
	var gold := Color(0.93, 0.75, 0.45, 0.95)
	c.draw_colored_polygon(PackedVector2Array([Vector2(ox, 47), Vector2(ox - 6, 57), Vector2(ox + 6, 57)]), gold)
	c.draw_string(f, Vector2(ox - 30, 76), "%d m" % int(to.length()), HORIZONTAL_ALIGNMENT_CENTER, 60, 15, gold)
	c.draw_line(Vector2(cx, 30), Vector2(cx, 48), white, 2.0)
	# --- 気づかれ具合：気づきかけている見張りの方向に弧が出る ---
	var mid := sz * 0.5
	for g in guards:
		if skill() != "eye":
			break
		if g.state == 3:
			continue
		var m: float = 1.0 if g.state == 2 else clampf(g.meter, 0.0, 1.0)
		if m <= 0.02:
			continue
		var tg: Vector3 = g.global_position - player.global_position
		if tg.length() > 70.0:
			continue
		var rel := wrapf(atan2(tg.x, -tg.z) - heading, -PI, PI)
		var col := Color(0.95, 0.2, 0.15, 0.9) if g.state == 2 else Color(0.95, 0.93, 0.88, 0.25 + 0.6 * m)
		var w := 0.1 + 0.22 * m
		c.draw_arc(mid, 150.0, rel - PI * 0.5 - w, rel - PI * 0.5 + w, 16, col, 5.0 if g.state == 2 else 3.0, true)
	# --- 目標の位置：その場所の上に印が浮く。画面の外なら縁に矢印 ---
	var cam3: Camera3D = player.cam
	var wp := op + Vector3(0, 2.4, 0)
	var sp := cam3.unproject_position(wp)
	var behind := cam3.is_position_behind(wp)
	var inside := Rect2(60, 90, sz.x - 120, sz.y - 200)
	if stage_t > 0.0 or role == "sniper":
		pass
	elif behind or not inside.has_point(sp):
		var dir2 := (sp - mid).normalized()
		if behind:
			dir2 = Vector2(sin(od), -0.25).normalized() if absf(od) > 0.05 else Vector2(0, 1)
		var edge := mid + dir2 * minf(sz.x * 0.5 - 70.0, sz.y * 0.5 - 110.0)
		var sd2 := Vector2(-dir2.y, dir2.x)
		c.draw_colored_polygon(PackedVector2Array([edge + dir2 * 14.0, edge - dir2 * 8.0 + sd2 * 9.0, edge - dir2 * 8.0 - sd2 * 9.0]), gold)
	else:
		c.draw_colored_polygon(PackedVector2Array([sp + Vector2(0, -11), sp + Vector2(9, 0), sp + Vector2(0, 11), sp + Vector2(-9, 0)]), Color(0, 0, 0, 0.5))
		c.draw_colored_polygon(PackedVector2Array([sp + Vector2(0, -8), sp + Vector2(6.5, 0), sp + Vector2(0, 8), sp + Vector2(-6.5, 0)]), gold)
		c.draw_string(f, sp + Vector2(-40, 30), "%d m" % int(to.length()), HORIZONTAL_ALIGNMENT_CENTER, 80, 14, gold)
	# --- 見つかり具合：方位の帯の下の「目」。開くほど危ない ---
	var worst := 0.0
	var hot := false
	for g in guards:
		if g.state == 3:
			continue
		if g.state == 2:
			hot = true
		worst = maxf(worst, clampf(g.meter, 0.0, 1.0))
	if hot or worst > 0.03 or caution:
		var ec := Vector2(cx, 104.0)
		var open := 1.0 if hot else maxf(worst, 0.12)
		var ecol := Color(0.95, 0.22, 0.16, 0.95) if hot else Color(0.95, 0.9, 0.75, 0.45 + 0.5 * worst)
		var pts := PackedVector2Array()
		for j in 25:
			var u := j / 24.0
			pts.append(ec + Vector2(lerpf(-20, 20, u), -sin(u * PI) * 11.0 * open))
		for j in 25:
			var u2 := 1.0 - j / 24.0
			pts.append(ec + Vector2(lerpf(-20, 20, u2), sin(u2 * PI) * 11.0 * open))
		c.draw_polyline(pts, ecol, 2.0, true)
		c.draw_circle(ec, 4.5 * maxf(open, 0.4), ecol)
	# --- 操作の案内：キーの形で出す ---
	if prompt_label.text != "":
		var parts := prompt_label.text.split("　", false, 1)
		if parts.size() == 2 and parts[0].length() <= 6:
			var kw := maxf(34.0, f.get_string_size(parts[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 18.0)
			var tw := f.get_string_size(parts[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
			var px := cx - (kw + 12.0 + tw) * 0.5
			var py := sz.y - 190.0
			c.draw_rect(Rect2(px - 12, py - 9, kw + tw + 36, 52), Color(0, 0, 0, 0.42))
			c.draw_rect(Rect2(px, py, kw, 34), Color(0.95, 0.93, 0.88, 0.95))
			c.draw_rect(Rect2(px, py + 30, kw, 4), Color(0.6, 0.58, 0.53, 0.95))
			c.draw_string(f, Vector2(px, py + 23), parts[0], HORIZONTAL_ALIGNMENT_CENTER, kw, 18, Color(0.08, 0.08, 0.08))
			c.draw_string(f, Vector2(px + kw + 12, py + 24), parts[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(0.97, 0.95, 0.9))
			prompt_label.modulate.a = 0.0
		else:
			prompt_label.modulate.a = 1.0
	# --- 体力・スタミナ・姿勢（左下） ---
	var bx := 34.0
	var by := sz.y - 46.0
	var hpc := Color(0.85, 0.25, 0.2, 0.95) if player.hp < 50.0 else white
	c.draw_rect(Rect2(bx + 6, by - 6, 6, 18), hpc)          # 十字＝体力
	c.draw_rect(Rect2(bx, by, 18, 6), hpc)
	for i in 5:
		var fill := clampf(player.hp / player.MAX_HP * 5.0 - i, 0.0, 1.0)
		c.draw_rect(Rect2(bx + 28 + i * 34.0, by, 30, 6), Color(0, 0, 0, 0.45))
		if fill > 0.0:
			c.draw_rect(Rect2(bx + 28 + i * 34.0, by, 30 * fill, 6), hpc)
	if player.stam < 0.995:
		c.draw_rect(Rect2(bx + 28, by + 11, 166, 3), Color(0, 0, 0, 0.45))
		c.draw_rect(Rect2(bx + 28, by + 11, 166 * player.stam, 3), Color(0.9, 0.6, 0.3, 0.9) if player.exhausted else Color(0.6, 0.8, 0.9, 0.85))
	# 姿勢は人の形で（立ち／しゃがみ）。撃たれた所は赤くなる
	var fx := bx + 8.0
	var fy := by - 22.0
	var legc := Color(0.9, 0.3, 0.25, 0.95) if player.leg_hit else white
	var armc := Color(0.9, 0.3, 0.25, 0.95) if player.arm_hit else white
	var tall := lerpf(1.0, 0.55, player.crouch)
	c.draw_circle(Vector2(fx, fy - 34.0 * tall), 4.5, white)
	c.draw_line(Vector2(fx, fy - 29.0 * tall), Vector2(fx, fy - 13.0 * tall), white, 3.0)
	c.draw_line(Vector2(fx - 7, fy - 20.0 * tall), Vector2(fx + 7, fy - 20.0 * tall), armc, 2.5)
	c.draw_line(Vector2(fx, fy - 13.0 * tall), Vector2(fx - 5 - 4 * player.crouch, fy), legc, 2.5)
	c.draw_line(Vector2(fx, fy - 13.0 * tall), Vector2(fx + 5 + 4 * player.crouch, fy), legc, 2.5)
	# --- 武器と残弾・携行品（右下）：弾は一発ずつの絵で ---
	var rx := sz.x - 34.0
	if player.bare:
		c.draw_string(f, Vector2(rx - 300, by + 6), "素手", HORIZONTAL_ALIGNMENT_RIGHT, 300, 22, white)
	else:
		var w2: Dictionary = player.weapons[player.cur]
		var md: Dictionary = MODS[player.cur][mods[player.cur]]
		var capn := int(w2["cap"])
		var magn := int(w2["mag"])
		var lowc := Color(0.9, 0.4, 0.3, 0.95)
		var step := 7.0 if capn <= 17 else 4.6
		for i in capn:
			var x2 := rx - 96.0 - (capn - i) * step
			c.draw_rect(Rect2(x2, by - 8, step - 2.0, 14), (lowc if magn <= 3 else white) if i < magn else Color(1, 1, 1, 0.13))
		c.draw_string(f, Vector2(rx - 90, by + 6), "%d" % magn, HORIZONTAL_ALIGNMENT_RIGHT, 40, 26, white if magn > 3 else lowc)
		# 予備弾倉は弾倉の形で
		for i in mini(int(w2["mags"]), 6):
			c.draw_rect(Rect2(rx - 12 - i * 11.0, by - 12, 8, 20), dimc)
		c.draw_string(f, Vector2(rx - 300, by - 24), ("拳銃" if player.cur == 0 else "小銃") + ("" if mods[player.cur] == 0 else "　" + String(md["name"])), HORIZONTAL_ALIGNMENT_RIGHT, 300, 15, dimc)
	# 携行品：石（丸）・煙幕（筒）・救急（十字）
	var iy := by + 26.0
	var ix := rx - 150.0
	# 閃光弾（筒に輪）
	if player.flashes > 0:
		var fxp := ix - 52.0
		c.draw_rect(Rect2(fxp - 4, iy - 7, 8, 15), dimc)
		c.draw_arc(Vector2(fxp + 5, iy - 9), 4.0, 0.0, TAU, 12, dimc, 1.2)
		c.draw_string(f, Vector2(fxp + 12, iy + 6), str(player.flashes), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, dimc)
	c.draw_circle(Vector2(ix, iy), 6.0, dimc if player.stones > 0 else Color(1, 1, 1, 0.12))
	c.draw_string(f, Vector2(ix + 10, iy + 6), str(player.stones), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, dimc)
	ix += 52.0
	c.draw_rect(Rect2(ix - 5, iy - 8, 10, 16), dimc if player.smokes > 0 else Color(1, 1, 1, 0.12))
	c.draw_rect(Rect2(ix - 2, iy - 11, 4, 3), dimc)
	c.draw_string(f, Vector2(ix + 10, iy + 6), str(player.smokes), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, dimc)
	ix += 52.0
	var mc := Color(0.85, 0.35, 0.3, 0.85) if player.meds > 0 else Color(1, 1, 1, 0.12)
	c.draw_rect(Rect2(ix - 2.5, iy - 8, 5, 16), mc)
	c.draw_rect(Rect2(ix - 8, iy - 2.5, 16, 5), mc)
	c.draw_string(f, Vector2(ix + 12, iy + 6), str(player.meds), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, dimc)


func open_settings() -> void:
	if settings_ui:
		settings_ui.open()


func _settings_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 60
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	settings_ui = preload("res://settings.gd").new()
	settings_ui.main = self
	settings_ui.theme = hud_root.theme
	layer.add_child(settings_ui)
	cy_fx(settings_ui, "SYSTEM // CONFIG")

var finishes := [0,0]
var previous_phase := "brief"
var sound_index := {"pistol":0,"rifle":0}
var blood_spray: Texture2D
var wall_marks: Array = []
var damage_drops: TextureRect
var floor_marks: Array[MeshInstance3D] = []
var library := {}
var coatings := {}

func edition(id: String) -> Node3D:
	if not library.has(id):
		library[id] = load("res://edition/%s.glb" % id)
	return library[id].instantiate() as Node3D

func weapon_scene(i: int) -> Node3D:
	return edition("pistol_suppressed" if i==0 else "rifle_ak")

func apply_appearance(node: Node3D, i: int) -> void:
	var part := node.find_child("Suppressor" if i==0 else "Stock",true,false) as Node3D
	if part:
		if not part.has_meta("s0"):
			part.set_meta("s0", part.scale)
		part.visible=mods[i]!=0
		part.scale=(part.get_meta("s0") as Vector3)*(MODS[i][mods[i]]["scale"] as Vector3)
	for mi in node.find_children("*","MeshInstance3D",true,false):
		for j in mi.mesh.get_surface_count():
			var mat: Material=mi.mesh.surface_get_material(j)
			if not mat or not mat.resource_name.begins_with("Gun_"):continue
			if finishes[i]==0:
				if mi.get_surface_override_material(j):
					mi.set_surface_override_material(j,null)
			else:
				var key: String="%d-%d"%[mat.get_instance_id(),finishes[i]]
				if not coatings.has(key):
					var coated:=mat.duplicate() as StandardMaterial3D
					coated.albedo_color=Color(1.45,1.12,.70) if finishes[i]==1 else Color(.62,.88,1.12)
					coated.metallic=.48
					coatings[key]=coated
				mi.set_surface_override_material(j,coatings[key])

func _place_asset(id:String,pos:Vector3,yaw:=0.0) -> Node3D:
	var node:=edition(id)
	add_child(node)
	node.position=pos
	node.rotation.y=yaw
	return node

var start := Vector3.ZERO
var guards: Array = []
var bodies: Array = []
var caution := false
var waves := 0
var phase := "brief"
var page := 0
var got := [false, false, false]
var ai_off := false
var test_out := ""
var snd := {}
static var snd_keep := {}
var blood_mat: StandardMaterial3D
var blood_tex: Texture2D
var obj_label: Label
var prompt_label: Label
var toast_label: Label
var toast_t := 0.0
var hurt_rect: TextureRect
var overlay: ColorRect
var overlay_label: Label
var obj_bar: ColorRect


func _ready() -> void:
	rng.seed = 20261216
	_materials()
	_environment()
	_town()
	_sounds()
	_tokyo()
	_hud()
	_loadout_ui()
	_cams_build()
	_beams_build()
	_checkgates()
	_complex()
	_catwalks()
	_street_fill()
	_vertical_build()
	_plan_ui()
	_ops_ui()
	_hud2()
	_chars_ui()
	_settings_ui()
	start = Vector3(line_c(2), 0.1, line_c(5) - 1.5)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--test="):
			test_out = a.substr(7)
	if test_out == "":
		load_settings()
		# 画面の更新と体の動きを同じ刻みにして、歩いたときのがたつきをなくす
		Engine.physics_ticks_per_second = clampi(int(round(DisplayServer.screen_get_refresh_rate())), 60, 240)
	apply_settings()
	for aw in OS.get_cmdline_user_args():
		if aw.begins_with("--who="):
			who = clampi(int(aw.substr(6)), 0, CHARS.size() - 1)
	player = preload("res://player.gd").new()
	player.main = self
	player.demo = test_out != ""
	add_child(player)
	player.global_position = start
	_spawn_guards()
	_update_obj()
	for a31 in OS.get_cmdline_user_args():
		if a31.begins_with("--key="):
			_keyprobe(a31.substr(6))
			return
	for a30 in OS.get_cmdline_user_args():
		if a30.begins_with("--first="):
			_firstprobe(a30.substr(8))
			return
	for a29 in OS.get_cmdline_user_args():
		if a29.begins_with("--probe="):
			_probeprobe(a29.substr(8))
			return
	for a28 in OS.get_cmdline_user_args():
		if a28.begins_with("--insec="):
			_insecprobe(a28.substr(8))
			return
	for a27 in OS.get_cmdline_user_args():
		if a27.begins_with("--big="):
			_bigprobe(a27.substr(6))
			return
	for a26 in OS.get_cmdline_user_args():
		if a26.begins_with("--cat="):
			_catprobe(a26.substr(6))
			return
	for a25 in OS.get_cmdline_user_args():
		if a25.begins_with("--canal="):
			_canalprobe(a25.substr(8))
			return
	for a24 in OS.get_cmdline_user_args():
		if a24.begins_with("--wound="):
			_woundprobe(a24.substr(8))
			return
	for a23 in OS.get_cmdline_user_args():
		if a23.begins_with("--cqb="):
			_cqbprobe(a23.substr(6))
			return
	for a22 in OS.get_cmdline_user_args():
		if a22.begins_with("--gate="):
			_gateprobe(a22.substr(7))
			return
	for a21 in OS.get_cmdline_user_args():
		if a21.begins_with("--aerial="):
			_aerialprobe(a21.substr(9))
			return
	for a20 in OS.get_cmdline_user_args():
		if a20.begins_with("--owfight="):
			_owfightprobe(a20.substr(10))
			return
	for a19 in OS.get_cmdline_user_args():
		if a19.begins_with("--fps="):
			_fpsprobe()
			return
	for a18 in OS.get_cmdline_user_args():
		if a18.begins_with("--town="):
			_townprobe(a18.substr(7))
			return
	for a17 in OS.get_cmdline_user_args():
		if a17.begins_with("--hitfx="):
			_hitprobe(a17.substr(8))
			return
	for a16 in OS.get_cmdline_user_args():
		if a16.begins_with("--act="):
			_actprobe(a16.substr(6))
			return
	for a15 in OS.get_cmdline_user_args():
		if a15.begins_with("--comp="):
			_compprobe(a15.substr(7))
			return
	for a14 in OS.get_cmdline_user_args():
		if a14.begins_with("--outfit="):
			_outfitprobe(a14.substr(9))
			return
	for a13 in OS.get_cmdline_user_args():
		if a13.begins_with("--board="):
			_boardprobe(a13.substr(8))
			return
	for a12 in OS.get_cmdline_user_args():
		if a12.begins_with("--ow="):
			_owprobe(a12.substr(5))
			return
	for a11 in OS.get_cmdline_user_args():
		if a11.begins_with("--roof="):
			_roofprobe(a11.substr(7))
			return
	for a10 in OS.get_cmdline_user_args():
		if a10.begins_with("--death="):
			_deathprobe(a10.substr(8))
			return
	for a9 in OS.get_cmdline_user_args():
		if a9.begins_with("--body="):
			_bodyprobe(a9.substr(7))
			return
	for a8 in OS.get_cmdline_user_args():
		if a8.begins_with("--tools="):
			_toolprobe(a8.substr(8))
			return
	for a7 in OS.get_cmdline_user_args():
		if a7.begins_with("--sec="):
			_secprobe(a7.substr(6))
			return
	for a6 in OS.get_cmdline_user_args():
		if a6.begins_with("--team="):
			_teamprobe(a6.substr(7))
			return
	for a5 in OS.get_cmdline_user_args():
		if a5.begins_with("--blood="):
			_bloodprobe(a5.substr(8))
			return
	for a4 in OS.get_cmdline_user_args():
		if a4.begins_with("--look="):
			_look(a4.substr(7))
			return
	for a3 in OS.get_cmdline_user_args():
		if a3.begins_with("--feel="):
			_feel(a3.substr(7))
			return
	for a2 in OS.get_cmdline_user_args():
		if a2.begins_with("--probe="):
			_probe(a2.substr(8))
			return
	if test_out != "":
		_run_test()
	else:
		_show_overlay(brief_text(0) + BRIEF_HINT)
		chars_ui.open()


# ---------- 補助 ----------
func los(a: Vector3, b: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(a, b)
	q.collision_mask = 1
	if not get_world_3d().direct_space_state.intersect_ray(q).is_empty():
		return false
	return not _smoke_blocks(a, b)


func light_at(p: Vector3) -> float:
	var best := 0.0
	for ln in lamp_nodes:
		if float(ln["off"]) > 0.0:
			continue
		var l: Vector3 = ln["p"]
		best = maxf(best, 1.0 - Vector2(p.x - l.x, p.z - l.z).length() / 13.0)
	for q in pirs:
		if float(q["on"]) > 0.0:
			best = maxf(best, 1.0 - Vector2(p.x - q["p"].x, p.z - q["p"].z).length() / 15.0)
	# 屋内：点いている天井灯の近くだけが明るい
	if absf(p.x - BIG.x) < 30.0 and absf(p.z - BIG.z) < 22.0:
		for l in in_lights:
			if l.light_energy > 0.05 and absf(l.global_position.y - p.y - 2.0) < 2.4:
				best = maxf(best, 1.0 - Vector2(p.x - l.global_position.x, p.z - l.global_position.z).length() / (l.omni_range * 0.8))
	return clampf(best, 0.0, 1.0)


func node_pos(n: Vector2i) -> Vector3:
	return Vector3(line_c(n.x), 0, line_c(n.y))


func nearest_node(p: Vector3) -> Vector2i:
	return Vector2i(clampi(roundi(p.x / P + NB / 2.0), 0, NB), clampi(roundi(p.z / P + NB / 2.0), 0, NB))


func random_neighbor(n: Vector2i, avoid: Vector2i) -> Vector2i:
	var opts: Array = []
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var m: Vector2i = n + d
		if m.x >= 0 and m.x <= NB and m.y >= 0 and m.y <= NB:
			opts.append(m)
	if opts.size() > 1:
		opts.erase(avoid)
	return opts[randi() % opts.size()]


# ---------- 敵 ----------
func _spawn(pos: Vector3, kind: String, yaw := 0.0):
	var g = preload("res://guard.gd").new()
	g.main = self
	g.player = player
	g.kind = kind
	g.rotation.y = yaw
	add_child(g)
	g.global_position = pos
	g.home = pos
	g.goal = pos
	guards.append(g)
	return g


func _hold_build() -> void:
	# 澪は詰所の二階、南西の部屋
	hold_pos = BIG + Vector3(-24.0, BFL * 2 + 0.05, 13.0)       # 搬入棟の三階、南西の留置室
	sister = preload("res://hostage.gd").new()
	sister.main = self
	sister.player = player
	add_child(sister)
	sister.global_position = hold_pos + Vector3(0, 0.05, 0)
	for hc in house_c:
		var hg = _spawn(hc + Vector3(0.0, 0.05, -2.0), "route", 0.0)
		hg.way = [hc + Vector3(0.0, 0.05, -8.0), hc + Vector3(0.0, 0.05, 8.0)]
	var rg = _spawn(comp_c + Vector3(0.0, 0.05, 1.0), "route", PI)        # 一階の廊下を行き来する
	rg.way = [comp_c + Vector3(0.0, 0.05, -8.0), comp_c + Vector3(0.0, 0.05, 8.0)]
	_spawn(comp_c + Vector3(0.0, 3.45, 7.5), "post", 0.0)                # 二階の廊下。階段の側を向く
	_spawn(comp_c + Vector3(6.0, 0.05, -4.0), "post", PI / 2)            # 階段のある部屋
	_pirs_build()


func _spawn_guards() -> void:
	_hold_build()
	for i in intel.size():
		var c: Vector3 = intel[i]
		_spawn(c + Vector3(3.35, 0.03, 1.40), "post", rng.randf_range(0, TAU))
		var b = _spawn(c + Vector3(-9.5, 0.1, -9.5), "plaza")
		b.way = [c + Vector3(-9.5, 0, -9.5), c + Vector3(9.5, 0, -9.5), c + Vector3(9.5, 0, 9.5), c + Vector3(-9.5, 0, 9.5)]
	var n := 0
	while n < 10:
		var p := node_pos(Vector2i(rng.randi_range(0, NB), rng.randi_range(0, NB)))
		if p.distance_to(start) < 55.0:
			continue
		_spawn(p + Vector3(0, 0.1, 0), "roam", rng.randf_range(0, TAU))
		n += 1
	_in_guards()


func make_noise(p: Vector3, r: float) -> void:
	if ai_off:
		return
	for g in guards:
		if g.state < 2 and g.global_position.distance_to(p) < r:
			g.to_suspicious(p)


func raise_alert(src) -> void:
	if ai_off:
		return
	caution = true
	say(OP, "見つかった。射線を切れ。", 2.6)
	for g in guards:
		if g != src and g.global_position.distance_to(src.global_position) < 40.0:
			g.alert_from(player.global_position)
	if waves < 2:
		waves += 1
		get_tree().create_timer(7.0).timeout.connect(_reinforce)


func _reinforce() -> void:
	if phase != "play":
		return
	var far := Vector2i(0, 0)
	var best := 0.0
	for c in [Vector2i(0, 0), Vector2i(NB, 0), Vector2i(0, NB), Vector2i(NB, NB)]:
		var d: float = node_pos(c).distance_to(player.global_position)
		if d > best:
			best = d
			far = c
	say(OP, "増援が入った。%sから三人。" % _dir_word(player.global_position, node_pos(far)))
	for k in 3:
		var g = _spawn(node_pos(far) + Vector3(k * 1.2 - 1.2, 0.1, 0), "roam")
		g.alert_from(player.global_position)


func tracer(from: Vector3, to: Vector3) -> void:
	# 壁で止まる
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.collision_mask = 1
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var end: Vector3 = hit.position if hit else to
	var len := from.distance_to(end)
	if len < 0.5:
		return
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.018, 0.018, len)
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.72, 0.35, 0.9)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.6, 0.25)
	mat.emission_energy_multiplier = 6.0
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.look_at_from_position((from + end) * 0.5, end, Vector3.UP if absf((end - from).normalized().y) < 0.98 else Vector3.RIGHT)
	var tw := mi.create_tween()
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.35)
	tw.parallel().tween_property(mat, "emission_energy_multiplier", 0.0, 0.35)
	tw.tween_callback(mi.queue_free)
	if hit:
		# 着弾の火花と土ぼこり
		var sp := OmniLight3D.new()
		sp.light_color = Color(1.0, 0.7, 0.4)
		sp.light_energy = 2.5
		sp.omni_range = 2.5
		sp.position = end + hit.normal * 0.1
		add_child(sp)
		var t2 := sp.create_tween()
		t2.tween_property(sp, "light_energy", 0.0, 0.15)
		t2.tween_callback(sp.queue_free)
		sfx("thud", end, -6.0)


# 仕留めたのが分かるように：倒れる瞬間に大きく噴き、そのあと脈を打つように数回
func kill_spurt(g, dir: Vector3) -> void:
	if g.no_blood:
		return
	var at: Vector3 = g.global_position + Vector3(0, 1.25, 0)
	var far: float = clampf(player.cam.global_position.distance_to(at) / 14.0, 1.0, 5.0)
	_blood_burst(at, dir + Vector3(0, 0.5, 0), 70, 2.5, 7.5, 34.0, 0.055 * far, 0.9, 9.0)
	_blood_burst(at, Vector3(0, 1, 0), 36, 1.0, 3.2, 70.0, 0.11 * far, 0.7, 2.0)
	for k in 4:
		get_tree().create_timer(0.3 + k * 0.33).timeout.connect(func():
			if is_instance_valid(g):
				var c2: Vector3 = g.resting_center() if k > 0 else at
				_blood_burst(Vector3(c2.x, maxf(0.25, 1.0 - k * 0.3), c2.z), Vector3(randf_range(-0.4, 0.4), 1, randf_range(-0.4, 0.4)), 26 - k * 4, 1.2, 3.6 - k * 0.6, 22.0, 0.05 * far, 0.7, 9.0))


func on_guard_dead(g) -> void:
	bodies.append(g)
	_ow_guard_dead(g)
	if g.no_blood:
		return
	# Project the pool under the resting torso, after the body reaches the floor.
	await get_tree().create_timer(.82).timeout
	if not is_instance_valid(g):return
	var center:Vector3=g.resting_center()
	var pool:=blood_decal(center,.22,true)
	var tween:=pool.create_tween()
	tween.tween_property(pool,"scale",Vector3(3.55,1,3.05),3.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	sfx("thud",center,-5)


func _blood_burst(pos: Vector3, dir: Vector3, n: int, vmin: float, vmax: float, spread: float, size: float, life: float, grav: float) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = n
	p.lifetime = life
	p.explosiveness = 0.96
	p.direction = dir
	p.spread = spread
	p.initial_velocity_min = vmin
	p.initial_velocity_max = vmax
	p.scale_amount_min = 0.25
	p.scale_amount_max = 1.0
	p.damping_min = 0.6
	p.damping_max = 2.2
	p.gravity = Vector3(0, -grav, 0)
	var sm := SphereMesh.new()
	sm.radius = size
	sm.height = size * 2.6
	sm.radial_segments = 6
	sm.rings = 3
	sm.material = blood_mat
	p.mesh = sm
	add_child(p)
	p.global_position = pos
	p.emitting = true
	p.finished.connect(p.queue_free)


# 弾が当たったときの血。部位で量が変わり、弾の抜ける側へ強く飛び、後ろの壁や地面に付く
func bleed(pos: Vector3, dir: Vector3, zone := "torso", who = null) -> void:
	var k := 1.0
	if zone == "head":
		k = 1.7
	elif zone == "leg" or zone == "arm":
		k = 0.55
	var out := (dir + Vector3.UP * 0.12).normalized()
	_blood_burst(pos, out, int(30 * k), 1.6, 6.5 * sqrt(k), 24.0, 0.022, 0.6, 9.8)      # 抜ける側の飛沫
	_blood_burst(pos, -dir + Vector3.UP * 0.3, int(9 * k), 0.5, 2.0, 50.0, 0.016, 0.4, 9.8)   # 撃った側への跳ね返り
	_blood_burst(pos, out, int(22 * k), 0.3, 1.6, 70.0, 0.007, 0.9, 1.2)                # 霧
	var splash := Sprite3D.new()
	splash.texture = blood_spray
	splash.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	splash.pixel_size = 0.00071
	splash.modulate = Color(0.75, 0.1, 0.08, 0.9)
	splash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(splash)
	splash.global_position = pos + dir * 0.12
	splash.scale = Vector3.ONE * 0.3 * k
	var anim := splash.create_tween().set_parallel(true)
	anim.tween_property(splash, "scale", Vector3.ONE * 0.95 * k, 0.2)
	anim.tween_property(splash, "modulate:a", 0.0, 0.26).set_delay(0.05)
	anim.chain().tween_callback(splash.queue_free)
	# 後ろに壁があれば壁に付いて垂れる。なければ弾の向きに伸びて地面へ落ちる
	var reach := 4.6 if zone == "head" else 3.2
	var flat := Vector3(dir.x, 0, dir.z).normalized()
	var q := PhysicsRayQueryParameters3D.create(pos, pos + (flat + Vector3(0, -0.05, 0)) * reach)
	q.collision_mask = 1
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit and absf((hit.normal as Vector3).y) < 0.5:
		var dist: float = pos.distance_to(hit.position)
		_wall_blood(hit.position, hit.normal, lerpf(0.5, 0.26, dist / reach) * sqrt(k), 3 if zone == "head" else 2)
	else:
		for j in int(3 * k) + 1:
			var far := randf_range(0.5, 1.0 + 1.6 * k)
			var gp := pos + flat * far + Vector3(randf_range(-0.25, 0.25), 0, randf_range(-0.25, 0.25))
			var mk := blood_decal(gp, randf_range(0.1, 0.24) * sqrt(k))
			mk.rotation.y = atan2(-flat.x, -flat.z)
			mk.scale = Vector3(1.0, 1.0, randf_range(1.6, 2.6))      # 飛んだ向きに細長く
	# 足元への滴り
	for j in 3:
		blood_decal(pos + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3)), randf_range(0.04, 0.09), true)
	if who != null and who.has_method("add_wound"):
		who.add_wound(zone, pos, dir)


func _blood_mat(pool: bool) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = blood_tex if pool else blood_spray
	mat.albedo_color = Color(0.82, 0.07, 0.06, 0.97)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.34          # 濡れているうちは灯りを照り返す
	mat.metallic_specular = 0.35
	mat.render_priority = 2 if pool else 1
	# 時間がたつと乾いて黒ずむ
	var tw := create_tween().set_parallel(true)
	tw.tween_property(mat, "albedo_color", Color(0.3, 0.035, 0.03, 0.95), 40.0)
	tw.tween_property(mat, "roughness", 0.75, 40.0)
	return mat


func _wall_blood(p: Vector3, n: Vector3, r: float, drips: int) -> void:
	var root := Node3D.new()
	add_child(root)
	root.global_position = p + n * 0.012
	root.look_at(p + n, Vector3.UP)      # -Z が壁の外向き
	var quad := QuadMesh.new()
	quad.size = Vector2(r * 2.0, r * 2.0)
	quad.material = _blood_mat(false)
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.rotation.y = PI
	mi.rotation.z = randf() * TAU
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	for j in drips:
		var w := randf_range(0.012, 0.028)
		var dq := QuadMesh.new()
		dq.size = Vector2(w, 1.0)
		dq.center_offset = Vector3(0, -0.5, 0)
		var dm := StandardMaterial3D.new()
		dm.albedo_color = Color(0.55, 0.045, 0.04, 0.9)
		dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		dm.roughness = 0.2
		dq.material = dm
		var di := MeshInstance3D.new()
		di.mesh = dq
		di.rotation.y = PI
		di.position = Vector3(randf_range(-r * 0.5, r * 0.5), randf_range(-r * 0.4, r * 0.1), -0.002)
		di.scale.y = 0.01
		di.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(di)
		var len := minf(randf_range(0.15, 0.7), maxf(0.05, p.y + di.position.y - 0.02))
		var tw := di.create_tween()
		tw.tween_interval(randf_range(0.1, 0.8))
		tw.tween_property(di, "scale:y", len, randf_range(2.5, 6.0)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(dm, "albedo_color", Color(0.26, 0.03, 0.03, 0.9), 40.0)
	wall_marks.append(root)
	if wall_marks.size() > 40:
		var first: Node3D = wall_marks.pop_front()
		first.queue_free()


func blood_decal(p:Vector3,r:float,pool:=false) -> MeshInstance3D:
	var mark:=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2(r*2,r*2)
	var mat:=_blood_mat(pool)
	plane.material=mat
	mark.mesh=plane
	mark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mark)
	var height:=.007
	for point in intel:
		if absf(p.x-point.x)<12 and absf(p.z-point.z)<12: height=.038
	mark.global_position=Vector3(p.x,height+randf()*.003,p.z)
	mark.rotation.y=randf()*TAU
	floor_marks.append(mark)
	if floor_marks.size()>145:
		var first:MeshInstance3D=floor_marks.pop_front()
		first.queue_free()
	return mark


# ---------- 音 ----------
func _wav(dur: float, lp: float, decay: float, thump: float) -> AudioStreamWAV:
	var rate := 22050
	var n := int(dur * rate)
	var data := PackedByteArray()
	data.resize(n * 2)
	var y := 0.0
	for i in n:
		var t := float(i) / rate
		y += (randf_range(-1.0, 1.0) - y) * lp
		var s := y * exp(-t * decay) * 1.6
		if thump > 0.0:
			s += sin(t * TAU * thump * exp(-t * 14.0)) * exp(-t * decay * 0.8) * 0.7
		data.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 30000))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	return w


# 帯域を絞った雑音。bell=true で息のように膨らんで消える
func _wav2(dur: float, lp: float, hpk: float, attack: float, decay: float, gain: float, thump := 0.0, bell := false) -> AudioStreamWAV:
	var rate := 22050
	var n := int(dur * rate)
	var data := PackedByteArray()
	data.resize(n * 2)
	var y := 0.0
	var y2 := 0.0
	for i in n:
		var t := float(i) / rate
		y += (randf_range(-1.0, 1.0) - y) * lp
		y2 += (y - y2) * hpk
		var env := pow(sin(PI * t / dur), 1.6) if bell else minf(t / attack, 1.0) * exp(-t * decay)
		var s := (y - y2) * env * gain
		if thump > 0.0:
			s += sin(t * TAU * thump * exp(-t * 9.0)) * exp(-t * decay * 0.9) * 0.55
		data.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 30000))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	return w


func _beat_wav() -> AudioStreamWAV:
	var rate := 22050
	var n := int(0.42 * rate)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / rate
		var s := sin(TAU * 50.0 * t) * exp(-t * 24.0)
		if t > 0.15:
			s += sin(TAU * 43.0 * (t - 0.15)) * exp(-(t - 0.15) * 24.0) * 0.7
		data.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 30000))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	return w


func _siren_wav() -> AudioStreamWAV:
	# 高い音と低い音が半秒ずつ交互に四回。硬い音色で、ほかの音と聞き分けられるように
	var rate := 22050
	var n := int(4.0 * rate)
	var data := PackedByteArray()
	data.resize(n * 2)
	var ph := 0.0
	for i in n:
		var t := float(i) / rate
		var hi := int(t / 0.5) % 2 == 0
		ph += TAU * (932.0 if hi else 698.0) / rate
		var seg := fmod(t, 0.5)
		var env := minf(1.0, seg * 60.0) * minf(1.0, (0.5 - seg) * 30.0) * minf(1.0, (4.0 - t) * 4.0)
		var s := clampf(sin(ph) * 3.0, -1.0, 1.0) * 0.55 + sin(ph * 2.0) * 0.2 + sin(ph * 3.0) * 0.12
		data.encode_s16(i * 2, int(clampf(s * env * 0.8, -1.0, 1.0) * 30000))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	return w


var alarm_t := 0.0
var alarm_what := ""


func alarm(what: String, at: Vector3) -> void:
	alarm_t = 4.0
	alarm_what = what
	sfx("siren", at, 8.0)
	sfx("siren", null, -14.0)


# ---------- 自分の道具：暗視装置・測距単眼鏡・閃光弾 ----------
var optic_rect: ColorRect
var optic_mat: ShaderMaterial
var blind_rect: ColorRect
var marks := {}
var scope_range := -1.0
var told_ir := false
const OPTIC_SHADER := """
shader_type canvas_item;
uniform sampler2D scr : hint_screen_texture, filter_linear;
uniform float t = 0.0;
uniform float mode = 1.0;
uniform float gain = 3.4;
uniform vec3 tint : source_color = vec3(0.62, 1.0, 0.7);
uniform float rad = 0.40;
uniform float grain = 0.11;
void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 c = texture(scr, uv).rgb;
	vec2 q = (uv - 0.5) * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	float r = length(q);
	if (mode < 1.5) {
		vec2 d = uv - 0.5;
		vec2 u2 = 0.5 + d * (0.90 + 0.42 * r * r);
		float bl = mix(0.0006, 0.0045, smoothstep(rad * 0.45, rad, r));
		vec3 acc = texture(scr, u2).rgb;
		float halo = 0.0;
		for (int i = 0; i < 8; i++) {
			float an = float(i) * 0.7854;
			vec2 o = vec2(cos(an), sin(an));
			acc += texture(scr, u2 + o * bl).rgb;
			vec3 h1 = texture(scr, u2 + o * 0.014).rgb;
			vec3 h2 = texture(scr, u2 + o.yx * vec2(0.032, -0.032)).rgb;
			halo += max(dot(h1, vec3(0.333)) - 0.55, 0.0) + 0.6 * max(dot(h2, vec3(0.333)) - 0.55, 0.0);
		}
		acc /= 9.0;
		float l = dot(acc, vec3(0.3, 0.59, 0.11));
		l = pow(l, 0.55) * gain + halo * 0.9;
		l = 1.0 - exp(-l * 0.9);
		float tq = floor(t * 30.0);
		float n = fract(sin(dot(floor(FRAGCOORD.xy / 1.5) + tq * 17.0, vec2(12.9898, 78.233))) * 43758.5453);
		l += (n - 0.5) * grain * (1.15 - l);
		float n2 = fract(sin(dot(floor(FRAGCOORD.xy / 2.0) + tq * 3.1, vec2(39.346, 11.135))) * 24634.63);
		l += step(0.9993, n2) * 0.45;
		l = clamp(l, 0.0, 1.0);
		vec3 gcol = mix(tint * l, vec3(l), smoothstep(0.78, 1.0, l) * 0.55);
		gcol += tint * 0.018;
		float mk = smoothstep(rad, rad - 0.022, r);
		float vg = 1.0 - 0.5 * pow(r / rad, 3.5);
		COLOR = vec4(gcol * mk * vg, 1.0);
	} else {
		float mk = smoothstep(0.445, 0.435, r);
		COLOR = vec4(c * mk, 1.0);
	}
}
"""


func _tools_ui() -> void:
	optic_rect = ColorRect.new()
	optic_mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = OPTIC_SHADER
	optic_mat.shader = sh
	optic_rect.material = optic_mat
	optic_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	optic_rect.visible = false
	var under := CanvasLayer.new()
	under.layer = -5
	add_child(under)
	under.add_child(optic_rect)
	optic_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	blind_rect = ColorRect.new()
	blind_rect.color = Color(1, 1, 1, 0)
	blind_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(blind_rect)
	blind_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _tools_tick(dt: float) -> void:
	if optic_rect == null:
		return
	var playing: bool = phase == "play" and cam_view < 0
	var nv: bool = playing and (player.nvg or (role == "sniper" and player.scope))
	var sc: bool = playing and ((player.scope and role != "sniper") or player.rscope)
	if role == "sniper" and playing and not menu_active():
		var want_sc: bool = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or player.force_aim
		if want_sc != player.scope:
			player.scope = want_sc
	optic_rect.visible = nv or sc
	optic_mat.set_shader_parameter("mode", 2.0 if sc else 1.0)
	var tb: Dictionary = of("tube")
	optic_mat.set_shader_parameter("gain", 1.9 if role == "sniper" else float(tb["gain"]))
	optic_mat.set_shader_parameter("tint", tb["tint"])
	optic_mat.set_shader_parameter("rad", 0.40 if role == "sniper" else float(tb["rad"]))
	optic_mat.set_shader_parameter("grain", float(tb["grain"]))
	optic_mat.set_shader_parameter("t", fmod(Time.get_ticks_msec() / 1000.0, 10.0))
	if phase == "play":
		env_ref.ambient_light_energy = move_toward(env_ref.ambient_light_energy, maxf(1.5, amb_base * 2.2) if nv and not sc else amb_base, dt * 6.0)
	if eye_fill != null:
		eye_fill.light_energy = move_toward(eye_fill.light_energy, 2.2 if nv and not sc else 0.75, dt * 8.0)
	# 赤外線は暗視装置ごしにだけ見える：カメラの照射と、センサーの線
	for c in cams:
		var live: bool = not c["dead"] and float(c["off"]) <= 0.0
		c["sl"].light_energy = 5.0 if nv and live else 0.3
		c["sl"].light_volumetric_fog_energy = 5.0 if nv and live else 0.5
	for b in beams:
		for ln in b["lines"]:
			ln.visible = nv and float(b["off"]) <= 0.0
		if nv and not told_ir and float(b["off"]) <= 0.0 and player.global_position.distance_to(b["mid"]) < 16.0:
			told_ir = true
			say(OP, "暗視装置なら赤外線の線が見えるはずだ。カメラの照らす範囲も分かる。", 4.2)
	blind_rect.color.a = clampf(player.blind / 1.4, 0.0, 1.0)
	# 単眼鏡：真ん中の距離を測り、見た見張りの方角を覚える
	scope_range = -1.0
	if playing and player.scope:
		var from: Vector3 = player.cam.global_position
		var fwd: Vector3 = -player.cam.global_transform.basis.z
		var q := PhysicsRayQueryParameters3D.create(from, from + fwd * 400.0)
		q.collision_mask = 1
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if hit:
			scope_range = from.distance_to(hit.position)
		for gd in guards:
			if gd.state == 3:
				continue
			var tp: Vector3 = gd.global_position + Vector3(0, 1.2, 0)
			var d: Vector3 = tp - from
			if fwd.angle_to(d) < 0.035 and los(from, tp):
				scope_range = d.length()
				if not marks.has(gd):
					sfx("click", null, -8.0)
				marks[gd] = 45.0
	for k in marks.keys():
		marks[k] = float(marks[k]) - dt
		if float(marks[k]) <= 0.0 or not is_instance_valid(k) or k.state == 3:
			marks.erase(k)


func _tools_draw(c: Control, sz: Vector2, f: Font, cx: float, heading: float) -> void:
	# 覚えた見張りの方角を、方位の帯に小さく出す
	for k in marks.keys():
		if not is_instance_valid(k):
			continue
		var to: Vector3 = k.global_position - player.global_position
		var rel: float = wrapf(atan2(to.x, -to.z) - heading, -PI, PI)
		if absf(rel) < 0.96:
			var x: float = cx + rel / 0.96 * 260.0
			c.draw_rect(Rect2(x - 2, 44, 4, 8), Color(0.95, 0.35, 0.28, clampf(float(marks[k]) / 6.0, 0.2, 0.95)))
	if player.rscope:
		# 小銃の四倍：山形の照準
		var md2 := sz * 0.5
		var rc := Color(0.95, 0.25, 0.2, 0.95)
		c.draw_line(md2, md2 + Vector2(-9, 14), rc, 2.0)
		c.draw_line(md2, md2 + Vector2(9, 14), rc, 2.0)
		for i in range(1, 4):
			c.draw_line(md2 + Vector2(-5 - i, 14 + i * 16), md2 + Vector2(5 + i, 14 + i * 16), Color(0.05, 0.05, 0.05, 0.9), 1.5)
		c.draw_line(md2 + Vector2(-150, 0), md2 + Vector2(-26, 0), Color(0.05, 0.05, 0.05, 0.9), 2.0)
		c.draw_line(md2 + Vector2(26, 0), md2 + Vector2(150, 0), Color(0.05, 0.05, 0.05, 0.9), 2.0)
	elif player.cur == 1 and not player.bare and player.aim > 0.85 and bool(of("optic")["dot"]) and role != "sniper":
		c.draw_circle(sz * 0.5, 2.6, Color(1.0, 0.15, 0.1, 0.95))
		c.draw_circle(sz * 0.5, 6.0, Color(1.0, 0.15, 0.1, 0.12))
	elif player.scope:
		var mid := sz * 0.5
		var col := Color(0.9, 0.95, 0.9, 0.85)
		c.draw_line(mid + Vector2(-60, 0), mid + Vector2(-8, 0), col, 1.0)
		c.draw_line(mid + Vector2(8, 0), mid + Vector2(60, 0), col, 1.0)
		c.draw_line(mid + Vector2(0, 8), mid + Vector2(0, 60), col, 1.0)
		for i in range(1, 5):
			c.draw_line(mid + Vector2(i * 14.0, -3), mid + Vector2(i * 14.0, 3), col, 1.0)
			c.draw_line(mid + Vector2(-i * 14.0, -3), mid + Vector2(-i * 14.0, 3), col, 1.0)
		c.draw_string(f, mid + Vector2(70, 26), ("%d m" % int(scope_range)) if scope_range > 0.0 else "--- m", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, col)
		c.draw_string(f, mid + Vector2(70, 48), "%d×　方位 %03d" % [int(of("zoom")["x"]), int(wrapf(rad_to_deg(heading), 0.0, 360.0))], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, col)
	elif player.nvg and role != "sniper":
		c.draw_string(f, Vector2(0, sz.y - 86), "暗視", HORIZONTAL_ALIGNMENT_CENTER, sz.x, 13, Color(0.7, 1.0, 0.75, 0.6))


func spawn_flash(p: Vector3) -> void:
	sfx("thud", p + Vector3(0, 0.2, 0), -2.0)
	get_tree().create_timer(1.5).timeout.connect(func():
		var at := p + Vector3(0, 0.6, 0)
		var l := OmniLight3D.new()
		l.light_energy = 90.0
		l.omni_range = 26.0
		l.position = at
		add_child(l)
		var tw := create_tween()
		tw.tween_property(l, "light_energy", 0.0, 0.35)
		tw.tween_callback(l.queue_free)
		sfx("bang", at, 10.0)
		make_noise(at, 48.0)
		flash_hits = 0
		if not ai_off:
			for gd in guards:
				if gd.state != 3 and gd.global_position.distance_to(at) < 9.0 and los(at, gd.global_position + Vector3(0, 1.4, 0)):
					gd.stun(5.0, at)
					flash_hits += 1
		var eye: Vector3 = player.cam.global_position
		var d: Vector3 = at - eye
		if d.length() < 12.0 and los(eye, at):
			var facing: bool = (-player.cam.global_transform.basis.z).angle_to(d) < 1.2
			player.blind = (3.2 if facing else 0.9) * (1.6 if player.nvg else 1.0)
			player.shock = 1.0)


var flash_hits := 0


# ---------- 赤外線ビームセンサーと、人感センサー付き投光器 ----------
var beams: Array = []
var pirs: Array = []
var beam_alarms := 0
var told_beam := false
var told_pir := false


func _beams_build() -> void:
	# 柱と柱の間に見えない赤外線が三段。横切ると鳴る
	for seg in [[Vector2i(4, 1), Vector2i(4, 2)], [Vector2i(3, 1), Vector2i(4, 1)], [Vector2i(1, 2), Vector2i(1, 3)], [Vector2i(2, 0), Vector2i(2, 1)]]:
		var a := node_pos(seg[0])
		var b := node_pos(seg[1])
		var mid := (a + b) * 0.5
		var along := (b - a).normalized()
		var side := Vector3(-along.z, 0, along.x)
		var p1 := mid + side * 4.7
		var p2 := mid - side * 4.7
		var leds: Array = []
		for pp in [p1, p2]:
			box(pp + Vector3(0, 0.6, 0), Vector3(0.12, 1.2, 0.12), flat_mat(Color(0.1, 0.1, 0.11), 0.4), false)
			for h in [0.3, 0.65, 1.0]:
				leds.append(box(pp + Vector3(0, h, 0) + (mid - pp).normalized() * 0.065, Vector3(0.03, 0.03, 0.03), _glow(Color(1, 0.12, 0.05), 5.0), false))
		var lines: Array = []
		for h in [0.3, 0.65, 1.0]:
			var ln := box(mid + Vector3(0, h, 0), Vector3(0.012, 0.012, p1.distance_to(p2)), _glow(Color(1, 0.25, 0.2), 3.0), false)
			ln.look_at_from_position(mid + Vector3(0, h, 0), p1 + Vector3(0, h, 0), Vector3.UP)
			ln.visible = false
			lines.append(ln)
		beams.append({"a": p1, "b": p2, "mid": mid, "n": along, "side": 0.0, "off": 0.0, "cool": 0.0, "leds": leds, "lines": lines})


func _pirs_build() -> void:
	var spots: Array = [comp_c + Vector3(-5.0, 0, 12.2), comp_c + Vector3(5.0, 0, -12.2)]
	for c in intel_town:
		spots.append(c + Vector3(11.5, 0, -11.5))
	for sp in spots:
		cyl(Vector3(sp.x, 1.9, sp.z), 0.04, 0.06, 3.8, M["rust"])
		box(Vector3(sp.x, 3.85, sp.z), Vector3(0.34, 0.2, 0.2), flat_mat(Color(0.15, 0.15, 0.16), 0.4), false)
		var l := OmniLight3D.new()
		l.light_color = Color(0.95, 0.97, 1.0)
		l.light_energy = 0.0
		l.omni_range = 17.0
		l.position = Vector3(sp.x, 3.6, sp.z)
		add_child(l)
		pirs.append({"p": sp, "l": l, "on": 0.0})


func _sensors_tick(dt: float) -> void:
	if phase != "play":
		return
	var pp: Vector3 = player.global_position
	for b in beams:
		var on: bool = float(b["off"]) <= 0.0
		if not on:
			b["off"] = float(b["off"]) - dt
		for led in b["leds"]:
			led.visible = on
		b["cool"] = maxf(0.0, float(b["cool"]) - dt)
		var rel: Vector3 = pp - b["mid"]
		var s: float = signf(rel.dot(b["n"]))
		var across: float = absf(rel.dot((b["a"] - b["b"]).normalized()))
		if absf(rel.y) > 2.2:
			continue
		if not told_beam and rel.length() < 14.0:
			told_beam = true
			say(OP, "その先、赤外線センサーだ。柱の間を通ると鳴る。見て %s で止められる。" % kn("order"), 4.6)
		if on and float(b["side"]) != 0.0 and s != float(b["side"]) and across < float(b.get("half", 4.7)) and float(b["cool"]) <= 0.0 and not ai_off:
			b["cool"] = 10.0
			beam_alarms += 1
			caution = true
			alarm("赤外線センサー", b["mid"] + Vector3(0, 2, 0))
			say(OP, "センサーを切った。鳴ってる。そこを離れろ。", 3.0)
			for g in guards:
				if g.state < 2 and g.global_position.distance_to(b["mid"]) < 50.0:
					g.to_suspicious(b["mid"], 12.0)
		if across < float(b.get("half", 4.7)):
			b["side"] = s
	var moving: bool = Vector2(player.velocity.x, player.velocity.z).length() > 1.8
	for q in pirs:
		var d: float = Vector2(pp.x - q["p"].x, pp.z - q["p"].z).length()
		if not told_pir and d < 20.0:
			told_pir = true
			say(OP, "人感センサーの投光器がある。熱の動きに反応する。ゆっくり動けば点かない。", 4.4)
		if d < 13.0 and moving and float(q["on"]) <= 0.0 and los(q["p"] + Vector3(0, 3.3, 0) + (pp - q["p"]).normalized() * 0.6, pp + Vector3(0, 1.0, 0)):
			q["on"] = 12.0
			sfx("click", q["p"] + Vector3(0, 3.5, 0), 6.0)
		q["on"] = maxf(0.0, float(q["on"]) - dt)
		q["l"].light_energy = move_toward(q["l"].light_energy, 7.0 if float(q["on"]) > 0.0 else 0.0, dt * 60.0)


func step_id() -> String:
	return "step_hard" if phase == "tokyo" else "step_sand"


func _sounds() -> void:
	if not snd_keep.is_empty():
		snd = snd_keep
		return
	_sounds_make()
	snd_keep = snd


func _sounds_make() -> void:
	snd["step_sand"] = _wav2(0.24, 0.2, 0.02, 0.006, 20.0, 2.4, 52.0)
	snd["step_hard"] = _wav2(0.15, 0.6, 0.1, 0.002, 46.0, 1.5, 120.0)
	snd["land"] = _wav2(0.34, 0.1, 0.01, 0.004, 14.0, 2.6, 44.0)
	snd["cloth"] = _wav2(0.24, 0.4, 0.12, 0.07, 13.0, 1.5)
	snd["breath_in"] = _wav2(0.5, 0.34, 0.07, 0.0, 0.0, 1.5, 0.0, true)
	snd["breath_out"] = _wav2(0.68, 0.16, 0.035, 0.0, 0.0, 1.9, 0.0, true)
	snd["beat"] = _beat_wav()
	snd["siren"] = _siren_wav()
	_load_real_sounds()
	snd["bang"] = _wav2(0.9, 0.9, 0.02, 0.001, 7.0, 3.2, 60.0)
	snd["whiz"] = _wav2(0.16, 0.95, 0.45, 0.02, 26.0, 1.3)
	snd["mag"] = _wav2(0.07, 0.8, 0.2, 0.001, 70.0, 1.4, 420.0)
	for id in ["pistol","rifle"]:
		for room in ["desert","tokyo"]:
			for i in 4:
				var key: String="%s_%s_0%d"%[id,room,i+1]
				snd[key]=load("res://edition/audio/"+key+".wav")
	snd["thud"] = _wav(0.2, 0.06, 26.0, 70.0)
	snd["click"] = _wav(0.05, 0.9, 90.0, 900.0)
	blood_mat=flat_mat(Color(.36,.012,.016),.32)
	blood_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	blood_spray=load("res://edition/textures/blood_spatter.png")
	blood_tex=load("res://edition/textures/blood_pool.png")


static var real_snd := {}


func _load_real_sounds() -> void:
	if ResourceLoader.exists("res://edition/audio/real/cloth_long.ogg"):
		snd["real:cloth_long"] = load("res://edition/audio/real/cloth_long.ogg")
		if OS.get_cmdline_user_args().size() > 0:
			print("REAL cloth_long ", snd["real:cloth_long"].get_length(), "s")
	for key in ["step_sand", "step_hard", "land", "cloth", "breath_in", "breath_out", "handle", "glass"]:
		var arr: Array = []
		for n in range(1, 9):
			for ext in ["wav", "ogg"]:
				var path := "res://edition/audio/real/%s_%02d.%s" % [key, n, ext]
				if ResourceLoader.exists(path):
					snd["real:%s:%d" % [key, arr.size()]] = load(path)
					arr.append(path)
		if not arr.is_empty():
			real_snd[key] = arr
			if OS.get_cmdline_user_args().size() > 0:
				print("REAL ", key, " x", arr.size())


func sfx(id: String, pos = null, db := 0.0) -> void:
	sfx_count[id] = int(sfx_count.get(id, 0)) + 1
	# 衣擦れ：長い録音の、毎回ちがう所を短く切り出して鳴らす
	if id == "cloth" and snd.has("real:cloth_long"):
		var st: AudioStream = snd["real:cloth_long"]
		var pl := AudioStreamPlayer.new()
		pl.stream = st
		pl.volume_db = db + 4.0
		pl.pitch_scale = randf_range(0.92, 1.1)
		add_child(pl)
		pl.play(randf_range(0.2, maxf(0.3, st.get_length() - 0.8)))
		var tw := pl.create_tween()
		tw.tween_interval(0.16)
		tw.tween_property(pl, "volume_db", -60.0, 0.16)
		tw.tween_callback(pl.queue_free)
		return
	if id == "handle" and not real_snd.has(id):
		id = "click"
	if id == "glass" and not real_snd.has(id):
		id = "thud"
	# 録音した音が置いてあれば、合成音の代わりにそれを鳴らす（edition/audio/real/<名前>_01.wav …）
	if real_snd.has(id):
		var arr: Array = real_snd[id]
		var rid := "real:%s:%d" % [id, rng.randi_range(0, arr.size() - 1)]
		id = rid
	if sound_index.has(id):
		var variant: int=sound_index[id]
		sound_index[id]=(variant+1)%4
		id="%s_%s_0%d"%[id,"tokyo" if phase=="tokyo" else "desert",variant+1]
	if pos == null:
		var a := AudioStreamPlayer.new()
		a.stream = snd[id]
		a.volume_db = db
		a.pitch_scale = randf_range(0.94, 1.06)
		add_child(a)
		a.finished.connect(a.queue_free)
		a.play()
	else:
		var b := AudioStreamPlayer3D.new()
		b.stream = snd[id]
		b.volume_db = db
		b.unit_size = 14.0
		b.max_distance = 220.0
		b.pitch_scale = randf_range(0.92, 1.08)
		add_child(b)
		b.global_position = pos
		b.finished.connect(b.queue_free)
		b.play()


# ---------- 画面表示（任務だけ） ----------
func _label(root: Control, size: int, col: Color) -> Label:
	var l := Label.new()
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	root.add_child(l)
	return l


func _hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var th := Theme.new()
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Yu Gothic UI", "Meiryo", "Hiragino Sans", "Hiragino Kaku Gothic ProN", "MS Gothic"])
	th.default_font = f
	th.default_font_size = 20
	var root := Control.new()
	root.theme = th
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	hud_root = root
	var g := Gradient.new()
	g.set_color(0, Color(0.5, 0, 0, 0))
	g.set_color(1, Color(0.45, 0, 0, 0.95))
	g.add_point(0.45, Color(0.5, 0, 0, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.1, 0.5)
	hurt_rect = TextureRect.new()
	hurt_rect.texture = gt
	hurt_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hurt_rect.stretch_mode = TextureRect.STRETCH_SCALE
	hurt_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	hurt_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hurt_rect.modulate.a = 0.0
	root.add_child(hurt_rect)
	var obar := ColorRect.new()
	obar.color = RED
	obar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	obar.position = Vector2(18, 28)
	obar.size = Vector2(4, 22)
	root.add_child(obar)
	obj_bar = obar
	obj_label = _label(root, 18, Color(0.9, 0.86, 0.76, 0.85))
	obj_label.add_theme_font_override("font", title_font())
	obj_label.offset_left = 30
	obj_label.offset_top = 26
	prompt_label = _label(root, 20, Color(0.95, 0.93, 0.88, 0.9))
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	prompt_label.offset_bottom = -150
	toast_label = _label(root, 20, Color(0.95, 0.93, 0.88, 0.9))
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	toast_label.offset_bottom = -90
	overlay = ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.93)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.visible = false
	root.add_child(overlay)
	overlay_label = _label(overlay, 24, Color(0.9, 0.88, 0.82))
	overlay_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	overlay_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	overlay_label.add_theme_font_override("font", title_font())
	for sgn in [0, 1]:
		var bar := ColorRect.new()
		bar.color = RED
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		overlay.add_child(bar)
		bar.set_anchors_preset(Control.PRESET_LEFT_WIDE if sgn == 0 else Control.PRESET_RIGHT_WIDE)
		bar.offset_left = 46 if sgn == 0 else -52
		bar.offset_right = 52 if sgn == 0 else -46
		bar.offset_top = 60
		bar.offset_bottom = -60
	overlay_label.add_theme_constant_override("line_spacing",6)
	overlay.color=Color(0.024,0.041,0.061,.92)
	overlay_label.offset_left=95
	cy_fx(overlay, func(): return {"brief": "BRIEFING // EYES ONLY", "dead": "SIGNAL LOST // OPERATIVE DOWN", "dying": "SIGNAL LOST", "won": "EXFIL CONFIRMED // MISSION COMPLETE"}.get(phase, "LINK ESTABLISHED"))
	overlay_label.offset_right=-95
	var custom:=Button.new()
	custom.text="CUSTOM　装備支度室"
	custom.position=Vector2(1294,42)
	custom.size=Vector2(248,56)
	custom.add_theme_color_override("font_color",Color("eac37c"))
	custom.pressed.connect(_open_loadout)
	overlay.add_child(custom)
	overlay.visibility_changed.connect(func():custom.visible=phase=="brief")
	damage_drops=TextureRect.new()
	damage_drops.texture=blood_spray
	damage_drops.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	damage_drops.mouse_filter=Control.MOUSE_FILTER_IGNORE
	damage_drops.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	damage_drops.modulate=Color(1.55,.49,.43,0)
	root.add_child(damage_drops)
	root.move_child(damage_drops,1)


func _show_overlay(t: String) -> void:
	overlay.visible = true
	overlay_label.text = t
	for ch in overlay.get_children():
		if ch is Control:
			ch.queue_redraw()
	obj_label.visible = false


func toast(t: String) -> void:
	toast_label.text = t
	toast_t = 3.5


func _update_obj() -> void:
	if phase == "tokyo":
		obj_label.text = "東京\n黒い車のそばで連絡員に会う　　Tab　装備選択"
		return
	var n := got.count(true)
	if role == "sniper":
		obj_label.text = "援護　%s\n久我を見守る。指示された相手だけを撃つ\n記録　%d / 3%s" % [STAGES[maxi(stage_now, 0)][1], got.count(true), "　　澪を確保" if rescued else ""]
		return
	var sg: Array = STAGES[maxi(stage_now, 0)]
	var t := "%s　%s\n" % [sg[0], sg[1]]
	t += String(sg[2]) + "\n"
	if not rescued and lock_on:
		t += "留置室の鍵　%s\n" % ("入手" if has_key else "二階東の鍵番が持つ")
	if not rescued and n < 3:
		t += "任意　帳簿を写す　%d / 3" % n
	obj_label.text = t


# 潜入は搬入棟の中だけ、狙撃手は街。使わない側の見張りは片づける
var intel_in: Array[Vector3] = []


func _role_sync() -> void:
	var sn := role == "sniper"
	if intel_in.is_empty():
		intel_in = intel.duplicate()
	var want: Vector3 = (comp_c + Vector3(-6.0, 3.45, 5.0)) if sn else (BIG + Vector3(-24.0, BFL * 2 + 0.05, 13.0))
	if hold_pos.distance_to(want) < 0.01:
		return
	for i in mini(intel.size(), intel_town.size()):
		intel[i] = intel_town[i] if sn else intel_in[i]
	hold_pos = want
	if sister != null and is_instance_valid(sister):
		sister.global_position = hold_pos + Vector3(0, 0.05, 0)


func _stage_pick() -> void:
	var sn := role == "sniper"
	_role_sync()
	if test_out != "" and not sn:
		return
	for gd in guards.duplicate():
		if gd.indoor == sn:
			guards.erase(gd)
			gd.queue_free()


# 屋内の始まり：目が慣れた程度には見える明るさにして、入った所から見える見張りはどかす


func _in_start_safe() -> void:
	env_ref.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env_ref.ambient_light_color = Color(0.62, 0.68, 0.85)
	env_ref.ambient_light_energy = 0.8
	amb_base = 0.8
	env_ref.volumetric_fog_density = 0.004
	_entry_marks()
	_lock_setup()
	# 屋内は空の明かりが届かないので、暗さに慣れた目のぶんを、影のない弱い光で足す
	if eye_fill == null:
		eye_fill = OmniLight3D.new()
		eye_fill.light_color = Color(0.6, 0.7, 0.95)
		eye_fill.light_energy = 0.75
		eye_fill.light_specular = 0.0
		eye_fill.omni_range = 22.0
		eye_fill.omni_attenuation = 0.5
		player.cam.add_child(eye_fill)
	var eye: Vector3 = start + Vector3(0, 1.5, 0)
	for gd in guards.duplicate():
		if not gd.indoor:
			continue
		var d: float = gd.global_position.distance_to(start)
		var sees: bool = absf(gd.global_position.y - start.y) < 2.0 and d < 30.0 and los(gd.global_position + Vector3(0, 1.5, 0), eye)
		if d < 13.0 or (sees and d < 24.0) or (d < 18.0 and absf(gd.global_position.y - start.y) < 2.0):
			guards.erase(gd)
			gd.queue_free()
		elif sees:
			# 入口のほうを向いていた者は、背を向けて立つ
			var away: Vector3 = gd.global_position - start
			gd.rotation.y = atan2(-away.x, -away.z)
			gd.kind = "post"
			gd.way = []
	grace_t = 12.0


# 入ってきた跡：用意された部屋ではなく、こじ開けて入った所から始まる
var entry_done := false


func _entry_marks() -> void:
	if entry_done:
		return
	entry_done = true
	var hole := StandardMaterial3D.new()
	hole.albedo_color = Color(0, 0, 0)
	hole.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var iron: Material = M["iron"]
	match plan_gate:
		0:      # 搬入口：シャッターを膝の高さまでこじ上げて、下をくぐった
			var w := BIG + Vector3(0, 0, 19.86)
			box(w + Vector3(0, 0.3, 0), Vector3(2.6, 0.6, 0.06), hole, false)
			box(w + Vector3(0, 1.75, -0.03), Vector3(2.6, 2.3, 0.08), iron, false)
			for i in 7:
				box(w + Vector3(0, 0.75 + i * 0.3, -0.08), Vector3(2.6, 0.03, 0.03), iron, false)
			box(w + Vector3(-1.0, 0.3, -0.25), Vector3(0.12, 0.6, 0.12), M["planks"], false)      # つっかい棒
			box(w + Vector3(0.7, 0.03, -0.7), Vector3(0.5, 0.04, 0.05), iron, false)             # バール
		1:      # 排水路：格子を外して、管から這い出た
			var w1 := BIG + Vector3(-27.86, -BFL, 3.0)
			box(w1 + Vector3(0, 0.55, 0), Vector3(0.06, 1.0, 1.0), hole, false)
			for i in 5:
				box(w1 + Vector3(0.22, 0.5, 1.0 + i * 0.2), Vector3(0.04, 1.0, 0.04), iron, false)
			box(w1 + Vector3(0.22, 0.03, 1.4), Vector3(0.05, 0.05, 1.0), iron, false)
			box(w1 + Vector3(0.22, 0.98, 1.4), Vector3(0.05, 0.05, 1.0), iron, false)
			box(w1 + Vector3(0.9, 0.01, 0.0), Vector3(1.6, 0.012, 0.8), hole, false)             # 濡れた跡
		2:      # 天窓：ガラスを外して、綱で降りた
			var c := BIG + Vector3(0, BFL * 3 - 0.04, -18.4)
			box(c, Vector3(1.2, 0.05, 1.2), hole, false)
			box(c + Vector3(0, 0.0, 0.62), Vector3(1.3, 0.08, 0.06), iron, false)
			box(c + Vector3(0, 0.0, -0.62), Vector3(1.3, 0.08, 0.06), iron, false)
			box(c + Vector3(0.62, 0.0, 0), Vector3(0.06, 0.08, 1.3), iron, false)
			box(c + Vector3(-0.62, 0.0, 0), Vector3(0.06, 0.08, 1.3), iron, false)
			box(c + Vector3(0.3, -BFL * 0.5 + 0.1, 0.2), Vector3(0.035, BFL - 0.1, 0.035), M["planks"], false)      # 綱
			box(BIG + Vector3(0.35, BFL * 2 + 0.04, -18.1), Vector3(0.5, 0.06, 0.4), M["planks"], false)


# ---------- 留置室は鍵と見張りで固めてある。鍵番を倒すか捕まえないと開かない。連れ出したあとは撃ち合いになる ----------
var lock_on := false
var force_lock := false
var has_key := false
var key_guard = null
var key_pos := Vector3.ZERO
var cell_door = null
var cell_guards: Array = []


func _lock_setup() -> void:
	if lock_on or (test_out != "" and not force_lock):
		return
	lock_on = true
	has_key = false
	var bd := 1e9
	for d in doors:
		var c: Vector3 = d["c"]
		if absf(c.y - 1.0 - hold_pos.y) < 1.5 and c.distance_to(hold_pos) < bd:
			bd = c.distance_to(hold_pos)
			cell_door = d
	if cell_door != null:
		cell_door["locked"] = true
		cell_door["t"] = 0.0
	# 鍵番：二階の東の事務室
	key_guard = _in_spawn(19.0, 1, 3.0, "post", PI / 2)
	key_pos = key_guard.global_position
	# 留置室の中に二人。扉のほうを向いている
	cell_guards = [_in_spawn(-21.5, 2, 11.5, "post", 0.0), _in_spawn(-25.5, 2, 16.0, "post", 0.0)]
	_update_obj()


func _cell_watch() -> int:
	var n := 0
	for gd in guards:
		if gd.state < 3 and not gd.down_alive and absf(gd.global_position.y - hold_pos.y) < 2.0 and gd.global_position.distance_to(hold_pos) < 8.0 and gd != hostage:
			n += 1
	return n


func _key_tick() -> void:
	if not lock_on or has_key:
		return
	var down := true
	if is_instance_valid(key_guard):
		key_pos = key_guard.global_position
		down = key_guard.state == 3 or key_guard.down_alive
		if hostage == key_guard:
			_key_get("鍵番の腰から鍵を抜いた")
			return
	if down and player.global_position.distance_to(key_pos) < 2.0:
		_key_get("倒れた鍵番から鍵を取った")


func _key_get(t: String) -> void:
	has_key = true
	toast(t)
	sfx("click", null, -3.0)
	say(OP, "鍵を取ったな。留置室は三階の南西だ。中に見張りが二人いる。", 3.6)
	_update_obj()


func _in_reinforce() -> void:
	if phase != "play":
		return
	alarm("留置室", hold_pos + Vector3(0, 2, 0))
	var n := 0
	for s in [[1.5, 0, -1.0], [-3.0, 0, 2.0], [9.2, 1, 0.0], [-9.2, 1, 2.0], [20.0, 2, -7.2], [8.0, 2, 7.2], [0.0, -1, 3.0]]:
		var p: Vector3 = BIG + Vector3(float(s[0]), int(s[1]) * BFL + 0.05, float(s[2]))
		if p.distance_to(player.global_position) < 14.0 or los(p + Vector3(0, 1.5, 0), player.cam.global_position):
			continue
		var gd = _in_spawn(float(s[0]), int(s[1]), float(s[2]), "roam")
		gd.alert_from(player.global_position)
		n += 1
	say(OP, "増援が棟に入った。%d 人。階段と吹き抜けに気をつけろ。" % n, 3.4)


var grace_t := 0.0
var eye_fill: OmniLight3D
var amb_base := 0.22


func _start() -> void:
	_stage_pick()
	_apply_plan()
	player.apply_loadout(load_n)
	player.global_position = start
	player.velocity = Vector3.ZERO
	player.yaw = gate_yaw
	player.pitch = 0.0
	player.armed = true
	_set_env(false)
	if role != "sniper":
		_in_start_safe()
	phase = "play"
	_update_obj()
	overlay.visible = false
	obj_label.visible = true
	player.active = true
	if not player.demo:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(e: InputEvent) -> void:
	if chars_ui and chars_ui.visible:
		return
	if e is InputEventKey and e.pressed and not e.echo:
		if (e.physical_keycode == KEY_ESCAPE and (phase == "tokyo" or phase == "play" or (phase == "dead" and dead_ready))) or (e.physical_keycode == KEY_O and phase == "brief"):
			open_settings()
			get_viewport().set_input_as_handled()
			return
	if _probe_input(e):
		get_viewport().set_input_as_handled()
		return
	if _ops_input(e):
		get_viewport().set_input_as_handled()
		return
	if e is InputEventKey and e.pressed and not e.echo:
		if phase=="loadout" and e.physical_keycode==KEY_ESCAPE:
			close_custom()
			return
		if phase=="brief" and e.physical_keycode==KEY_C:
			_open_loadout()
			return
	var go: bool = (e is InputEventMouseButton and e.pressed) or (e is InputEventKey and e.pressed and not e.echo and (e.physical_keycode == KEY_ENTER or e.physical_keycode == KEY_SPACE))
	if phase == "tokyo" and e is InputEventKey and e.pressed and e.physical_keycode == KEY_TAB:
		_open_loadout()
		return
	if not go:
		return
	if phase == "brief":
		get_viewport().set_input_as_handled()
		page += 1
		if page == BRIEF.size() and board != null and not board.visible:
			overlay_label.text = ""
			board.visible = true
			board.queue_redraw()
			return
		if page >= BRIEF.size():
			if board != null:
				board.visible = false
			_enter_tokyo()
		else:
			_show_overlay(brief_text(page) + "\n\n\n（クリックで" + "次へ" + "）")
	elif (phase == "dead" and dead_ready) or phase == "won":
		AudioServer.set_bus_volume_db(0, linear_to_db(maxf(float(opt["volume"]), 0.001)))
		_reload_with_loading()


# やり直し：建物を組み直す数秒のあいだ、固まって見えないように読み込み画面を先に出す
func _reload_with_loading() -> void:
	phase = "loading"
	var cl := CanvasLayer.new()
	cl.layer = 120
	add_child(cl)
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.02, 0.025)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	cl.add_child(bg)
	var vs: Vector2 = get_viewport().get_visible_rect().size
	var bar := ColorRect.new()
	bar.color = RED
	bar.position = Vector2(vs.x * 0.5 - 150, vs.y * 0.5 - 34)
	bar.size = Vector2(6, 62)
	cl.add_child(bar)
	var t1 := Label.new()
	t1.text = "読み込み中"
	t1.add_theme_font_override("font", title_font())
	t1.add_theme_font_size_override("font_size", 40)
	t1.add_theme_color_override("font_color", Color(0.93, 0.9, 0.84))
	t1.position = Vector2(vs.x * 0.5 - 128, vs.y * 0.5 - 44)
	cl.add_child(t1)
	var t2 := Label.new()
	t2.text = "REBUILDING SITE // STAND BY\n搬入棟を組み直している。数秒かかる。"
	t2.add_theme_font_override("font", mono_font())
	t2.add_theme_font_size_override("font_size", 14)
	t2.add_theme_color_override("font_color", CYAN)
	t2.position = Vector2(vs.x * 0.5 - 128, vs.y * 0.5 + 18)
	cl.add_child(t2)
	# 画面に出てから組み直しに入る
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().reload_current_scene()


func interact() -> void:
	var pp: Vector3 = player.global_position
	if phase == "tokyo" and pp.distance_to(contact_pos) < 3.0:
		if dlg_i < 0:
			_start_dialogue()
		return
	if phase != "play":
		return
	for i in 3:
		if not got[i] and absf(pp.y - intel[i].y) < 2.0 and Vector2(pp.x - intel[i].x, pp.z - intel[i].z).length() < 2.8:
			player.start_act("帳簿を写す", 2.2, _intel_done.bind(i))
			return
	if hostage != null:
		open_menu("人質", ["聞き出す", "気絶させて置く", "突き放す"], _hostage_act)
		return
	if drag != null:
		_drag_drop()
		return
	if climbing:
		return
	if player.takedown != null:
		take_hostage(player.takedown)
		return
	var dr = _near_door()
	if dr != null:
		_door_use(dr)
		return
	var nl := _near_ladder()
	if not nl.is_empty():
		_climb(nl)
		return
	var nb = _near_body()
	if nb != null:
		var opts: Array = []
		var acts: Array = []
		if not nb.looted:
			opts.append("拳銃の弾倉を抜く")
			acts.append("gun")
		if not nb.searched:
			opts.append("持ち物を調べる")
			acts.append("search")
		if not nb.radio_taken and not enemy_radio:
			opts.append("無線機を取る")
			acts.append("radio")
		if nb.down_alive and not nb.silenced:
			if not nb.talked:
				opts.append("聞き出す")
				acts.append("ask")
			opts.append("気絶させる")
			acts.append("ko")
		opts.append("引きずって運ぶ")
		acts.append("drag")
		open_menu("動けない見張り" if (nb.down_alive and not nb.silenced) else "倒れた見張り", opts, _body_act.bind(nb, acts))
		return
	if not rescued and pp.distance_to(hold_pos) < 3.0:
		if _cell_watch() > 0:
			toast("見張りが残っている。片づけてからだ")
			return
		player.start_act("縄を切る", 3.0, _rescue_done)
		return
	if rescued and pp.distance_to(start) < 5.0 and not sister.near_player():
		toast("澪がまだ追いついていない")
		return
	if rescued and pp.distance_to(start) < 5.0:
		phase = "won"
		player.active = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_show_overlay("任務完了\n\n夜明け前、%sに回された車へ澪を乗せた。\n澪は一度だけ拠点の灯を振り返り、診療所の子どもたちの名前を数えた。\n\n私は東京へ戻り、月曜には保険金の査定書を書く。\n誰にも言えない出張の理由は、助手席で眠っている。\n\n\n（クリックでもう一度）" % gate_name)

# ---------- 倒れた見張りの扱い ----------
var drag = null
var drag_trail := 0.0
var enemy_radio := false
var radio_n := 0
var radio_cd := 0.0


func _near_body():
	var pp: Vector3 = player.global_position
	var best = null
	var bd := 2.6
	for b in bodies:
		if not is_instance_valid(b):
			continue
		var d: float = minf(pp.distance_to(b.global_position), pp.distance_to(b.resting_center()))
		if d < bd:
			bd = d
			best = b
	return best


# ---------- 動けない見張り：うめき声で人を呼ぶ。黙らせるか、聞き出すか ----------
func _down_tick(dt: float) -> void:
	for b in bodies:
		if not is_instance_valid(b) or not b.down_alive or b.silenced:
			continue
		b.groan_t -= dt
		if b.groan_t <= 0.0:
			b.groan_t = randf_range(7.0, 12.0)
			make_noise(b.global_position, 10.0)
			if b.global_position.distance_to(player.global_position) < 16.0:
				say("見張り", ["……足が……くそ……", "誰か……誰か来てくれ……", "……動けない……"].pick_random(), 2.2)


# ---------- 人質：背後から捕まえて盾にする ----------
var hostage = null


func take_hostage(g) -> void:
	hostage = g
	g.held = true
	g.layer0 = g.collision_layer
	g.collision_layer = 0
	if player.bare:
		player.switch_to(0)
	sfx("cloth", null, -3.0)
	say("見張り", "……撃つな。撃つな！", 2.0)
	say(OP, "盾にしたな。連中は撃つのをためらう。動きは遅くなるぞ。", 3.2)


func _hostage_free() -> void:
	if hostage != null and is_instance_valid(hostage):
		hostage.held = false
		hostage.collision_layer = hostage.layer0
	hostage = null


func _hostage_tick(_dt: float) -> void:
	if hostage == null:
		return
	if not is_instance_valid(hostage) or hostage.state == 3 or phase != "play":
		_hostage_free()
		return
	var fw := Vector3(-sin(player.yaw), 0, -cos(player.yaw))
	hostage.global_position = player.global_position + fw * 0.8
	hostage.rotation.y = player.yaw
	hostage.velocity = Vector3.ZERO
	hostage.stagger_t = 0.3


func _hostage_act(i: int) -> void:
	if hostage == null or not is_instance_valid(hostage):
		return
	var g = hostage
	var fw := Vector3(-sin(player.yaw), 0, -cos(player.yaw))
	match i:
		0:
			player.start_act("聞き出す", 2.5, func():
				if is_instance_valid(g):
					_guard_talk(g))
		1:
			player.start_act("気絶させる", 1.2, func():
				if is_instance_valid(g) and g.state != 3:
					_hostage_free()
					g.limp = true
					g.no_blood = true
					g.silenced = true
					g.down_alive = true
					g.die(fw)
					sfx("thud", null, -6.0))
		2:
			_hostage_free()
			g.stagger_t = 1.6
			g.global_position += fw * 0.6
			get_tree().create_timer(1.6).timeout.connect(func():
				if is_instance_valid(g) and g.state != 3:
					g.to_alert())


func _guard_talk(g) -> void:
	g.talked = true
	var n := 0
	for gd in guards:
		if gd != g and gd.state != 3 and gd.global_position.distance_to(g.global_position) < 70.0:
			marks[gd] = 60.0
			n += 1
	say("見張り", "……近くに%d人だ。場所は言う……だから、もうやめてくれ……" % n, 3.4)
	say(OP, "聞き出したな。持ち場を方位の帯に出しておく。", 3.0)


func _body_act(i: int, b, acts: Array) -> void:
	if i >= acts.size():
		return
	var a: String = acts[i]
	if a == "drag":
		_body_do(i, b, acts)
		return
	player.start_act({"gun": "弾倉を抜く", "search": "持ち物を調べる", "radio": "無線機を外す", "ask": "聞き出す", "ko": "気絶させる"}[a], {"gun": 1.4, "search": 2.8, "radio": 1.8, "ask": 2.5, "ko": 1.2}[a], _body_do.bind(i, b, acts))


func _body_do(i: int, b, acts: Array) -> void:
	if not is_instance_valid(b) or i >= acts.size():
		return
	match acts[i]:
		"gun":
			b.looted = true
			b.carried.hide()
			sfx("mag", null, -2.0)
			player.weapons[0]["mags"] = int(player.weapons[0]["mags"]) + 1
			toast("拳銃の弾倉を抜いた")
		"ask":
			_guard_talk(b)
		"ko":
			b.silenced = true
			sfx("thud", null, -6.0)
			toast("気絶させた")
		"search":
			b.searched = true
			sfx("cloth", null, -3.0)
			var found: Array = []
			var r := rng.randf()
			player.weapons[0]["mags"] = int(player.weapons[0]["mags"]) + 1
			found.append("9mmの弾倉")
			if r < 0.3:
				player.meds += 1
				found.append("包帯")
			elif r < 0.5:
				player.flashes += 1
				found.append("閃光弾")
			elif r < 0.68:
				player.smokes += 1
				found.append("発煙弾")
			if rng.randf() < 0.35:
				found.append("巡回の当番表")
				for gd in guards:
					if gd.state != 3 and gd.global_position.distance_to(b.global_position) < 60.0:
						marks[gd] = 60.0
				say(OP, "当番表だ。近くの持ち場が分かる。方位の帯に出しておく。", 3.6)
			toast("見つけた： " + "、".join(found))
			toast_t = 4.5
		"radio":
			b.radio_taken = true
			enemy_radio = true
			sfx("click", null, -3.0)
			toast("無線機を取った。相手の交信が聞こえる")
		"drag":
			drag = b
			drag_trail = 0.0
			if not player.bare:
				player.go_bare()
			sfx("cloth", null, -2.0)


func _drag_drop() -> void:
	var b = drag
	drag = null
	sfx("thud", b.global_position, -8.0)
	b.hid = light_at(b.global_position) < 0.12
	b.found = false if b.hid else b.found
	toast("暗がりに隠した。近くまで来ないと見つからない" if b.hid else "明るい場所だ。遠くからでも見つかる")


func _body_tick(dt: float) -> void:
	if drag != null:
		if not is_instance_valid(drag) or phase != "play":
			drag = null
		else:
			var want: Vector3 = player.global_position + player.global_basis.z * 1.3
			want.y = drag.global_position.y
			var before: Vector3 = drag.global_position
			drag.global_position = before.lerp(want - drag.fall_direction * 0.94, 1.0 - exp(-dt * 7.0))
			drag_trail += before.distance_to(drag.global_position)
			if drag_trail > 1.1:
				drag_trail = 0.0
				sfx("cloth", drag.global_position, -10.0)
				make_noise(drag.global_position, 5.0)
				if not drag.no_blood:
					blood_decal(drag.resting_center() + Vector3(randf_range(-0.2, 0.2), 0, randf_range(-0.2, 0.2)), randf_range(0.1, 0.2), true)
	# 取った無線機：相手が動き出すと交信が入る
	if enemy_radio and phase == "play":
		radio_cd = maxf(0.0, radio_cd - dt)
		var n := 0
		for gd in guards:
			if gd.state == 1 or gd.state == 2:
				n += 1
		if n > radio_n and radio_cd <= 0.0:
			radio_cd = 9.0
			say("敵の無線", ["……物音がした。見てくる。", "……誰かいる。応援を回せ。", "……持ち場を離れる。確認する。"][rng.randi_range(0, 2)], 3.0)
		radio_n = n


var dead_ready := true
var play_t := 0.0


func player_dead() -> void:
	if phase != "play":
		return
	if test_out != "":
		phase = "dead"
		player.active = false
		_show_overlay("任務失敗")
		return
	# 倒れる：視界が落ちて傾き、音が遠のき、暗くなる
	phase = "dying"
	dead_ready = false
	player.active = false
	player.dying = true
	player.nvg = false
	player.scope = false
	player.hands.visible = false
	drag = null
	menu = []
	sub_queue.clear()
	sfx("thud", null, 2.0)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(player.head, "position:y", 0.22, 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(player.cam, "rotation:z", 1.15 * (1.0 if randf() < 0.5 else -1.0), 1.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(player.head, "rotation:x", -0.25, 1.2)
	tw.tween_property(blind_rect, "color", Color(0.05, 0.0, 0.0, 1.0), 2.6).set_delay(1.0)
	var bus: int = 0
	tw.tween_method(func(v: float): AudioServer.set_bus_volume_db(bus, v), AudioServer.get_bus_volume_db(bus), -40.0, 3.2)
	get_tree().create_timer(1.1).timeout.connect(func(): sfx("land", null, 4.0))
	get_tree().create_timer(1.8).timeout.connect(func(): say(OP, "……応答しろ。%s。応答してくれ。" % String(CHARS[who]["name"]).split(" ")[0].split("　")[0], 3.0))
	await get_tree().create_timer(4.2).timeout
	phase = "dead"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var cause: String = {"head": "頭を撃たれた。即死だった。", "torso": "胸に受けた一発が、致命傷になった。", "leg": "脚の傷から、血を失いすぎた。", "arm": "腕の傷から、血を失いすぎた。"}.get(player.last_zone, "倒れた。")
	var fate: String = ["詰所には、たどり着けなかった。", "詰所の一階で、すべてが終わった。", "澪のいる部屋まで、あと少しだった。", "澪は、門の手前で連れ戻された。"][clampi(stage_now, 0, 3)]
	var dn := 0
	for gd in guards:
		if gd.state == 3:
			dn += 1
	var t := "任　務　失　敗\n\n%s\n%s\n\n" % [cause, fate]
	t += "経過　%d分%02d秒　　　到達　%s %s\n" % [int(play_t) / 60, int(play_t) % 60, STAGES[clampi(stage_now, 0, 3)][0], STAGES[clampi(stage_now, 0, 3)][1]]
	t += "記録　%d / 3　　　倒した見張り　%d　　　鳴らした警報　%d\n\n" % [got.count(true), dn, cam_alarms + beam_alarms]
	t += "%s　%s\n" % [CHARS[who]["name"], CHARS[who]["job"]]
	_show_overlay(t)
	overlay.modulate.a = 0.0
	var tw2 := create_tween()
	tw2.tween_property(overlay, "modulate:a", 1.0, 1.6)
	tw2.tween_interval(1.2)
	tw2.tween_callback(func():
		dead_ready = true
		overlay_label.text += "\n左クリック　もう一度行く　　　　Esc　設定")


func _process(dt: float) -> void:
	if player == null:
		return
	var low: float = clampf((60.0 - player.hp) / 60.0, 0.0, 1.0)
	hurt_rect.modulate.a = clampf(player.hurt_flash * .38 + low * .5, 0.0, .8)
	damage_drops.modulate.a=0
	if phase!="play":
		damage_drops.modulate.a=0
		hurt_rect.modulate.a=0
	toast_t -= dt
	toast_label.visible = toast_t > 0.0
	var pr := ""
	if phase == "play":
		var pp: Vector3 = player.global_position
		for i in 3:
			if not got[i] and absf(pp.y - intel[i].y) < 2.0 and Vector2(pp.x - intel[i].x, pp.z - intel[i].z).length() < 2.8:
				pr = kn("interact") + "　運行記録を写す"
		if not rescued and pp.distance_to(hold_pos) < 3.0:
			pr = kn("interact") + "　縄を切る"
		var dr2 = _near_door()
		if dr2 != null:
			pr = kn("interact") + ("　扉を閉める" if float(dr2["t"]) > 0.5 else ("　扉を開けきる" if float(dr2["t"]) > 0.01 else ("　扉を細く開けてのぞく" if player.crouch > 0.5 else "　扉を開ける（しゃがむと静か）")))
			if float(dr2["t"]) < 0.01:
				pr += "　　" + kn("wedge") + ("　くさびを外す" if dr2["wedged"] else "　くさび（残り %d）" % player.wedges)
		if rescued and pp.distance_to(start) < 5.0:
			pr = kn("interact") + "　車に乗る"
		var nl2 := _near_ladder()
		if not nl2.is_empty() and drag == null and not climbing:
			pr = kn("interact") + ("　はしごを登る" if nl2["up"] else "　はしごを降りる")
		if player.bare and player.takedown != null and drag == null:
			pr = "左クリック　背後から落とす　　" + kn("interact") + "　人質に取る"
		if hostage != null:
			pr = kn("interact") + "　人質をどうするか"
		if drag != null:
			pr = kn("interact") + "　体を置く"
		elif _near_body() != null and not menu_active():
			pr = kn("interact") + "　倒れた見張り"
	elif phase == "tokyo" and player.global_position.distance_to(contact_pos) < 3.0:
		pr = kn("interact") + "　話す"
	prompt_label.text = pr
	obj_bar.visible = obj_label.visible
	hud_draw.queue_redraw()
	_skill_tick(dt)
	_stage_tick(dt)
	_tools_tick(dt)
	_doors_tick(dt)
	_hostage_tick(dt)
	_down_tick(dt)
	_glass_tick()
	if board != null and board.visible:
		board.queue_redraw()
	for sm in scan_mats:
		sm.set_shader_parameter("t", fmod(Time.get_ticks_msec() / 1000.0, 100.0))
	_ow_tick(dt)
	_body_tick(dt)
	_team_tick(dt)
	_smoke_tick(dt)
	rain.global_position = player.global_position + Vector3(0, 9.0, 0)
	_ops_tick(dt)


# ================= 東京の導入・装備選び・発煙弾 =================
const TX := 600.0
const CAP := 14
const GEAR := [
	{"id": "mag", "name": "予備弾倉", "desc": "拳銃用の弾倉", "cost": 1, "max": 6, "def": 3},
	{"id": "med", "name": "救急キット", "desc": "体力を大きく回復する（H）", "cost": 2, "max": 3, "def": 1},
	{"id": "smoke", "name": "発煙弾", "desc": "煙で敵の視線を遮る（Q）", "cost": 2, "max": 3, "def": 1},
	{"id": "stone", "name": "石 ×3", "desc": "投げて注意をそらす（G）", "cost": 1, "max": 3, "def": 1},
	{"id": "nvg", "name": "暗視装置", "desc": "わずかな光を増幅して暗がりを見る。視界は丸く狭い。赤外線の光も見える（N）", "cost": 2, "max": 1, "def": 1},
	{"id": "scope", "name": "測距単眼鏡", "desc": "7倍で遠くを見て距離を測る。見た見張りの方角を覚える（B）", "cost": 1, "max": 1, "def": 1},
	{"id": "flash", "name": "閃光弾", "desc": "光と音で近くの者を数秒動けなくする。音は遠くまで届く（V）", "cost": 2, "max": 2, "def": 0},
	{"id": "extmag", "name": "拡張弾倉", "desc": "拳銃の装弾数を12発から17発に", "cost": 2, "max": 1, "def": 0},
	{"id": "vest", "name": "防弾ベスト", "desc": "被弾を4割軽減。そのぶん疲れやすい", "cost": 4, "max": 1, "def": 0},
	{"id": "rifle", "name": "小銃", "desc": "連射できて一発が重く、遠くまで届く。ただし銃声は消音拳銃の七倍届き、反動も大きい（2で持ち替え）", "cost": 5, "max": 1, "def": 0},
]

var env_ref: Environment
var moon_ref: DirectionalLight3D
var hud_root: Control
var jp_font: SystemFont
var mincho: SystemFont
const RED := Color(0.72, 0.1, 0.08)
const SAND := Color(0.9, 0.8, 0.62)


# ---------- 少しだけ電脳寄りの飾り：走査線、角の枠、小さな英数字 ----------
const CYAN := Color(0.36, 0.86, 0.9)
var mono: SystemFont
const SCAN_SHADER := """
shader_type canvas_item;
uniform float t = 0.0;
void fragment() {
	float line = step(0.5, fract(FRAGCOORD.y / 3.0)) * 0.11;
	float bar = smoothstep(0.06, 0.0, abs(fract(UV.y - t * 0.07) - 0.5)) * 0.035;
	COLOR = vec4(0.36 * bar * 8.0, 0.86 * bar * 8.0, 0.9 * bar * 8.0, line + bar);
}
"""
var scan_mats: Array = []


func mono_font() -> SystemFont:
	if mono == null:
		mono = SystemFont.new()
		mono.font_names = PackedStringArray(["Consolas", "Cascadia Mono", "Menlo", "Courier New", "monospace"])
	return mono


func cy_tag(c: Control, pos: Vector2, text: String, col := CYAN, size := 12, right := false) -> void:
	if right:
		c.draw_string(mono_font(), pos - Vector2(600, 0), text, HORIZONTAL_ALIGNMENT_RIGHT, 600, size, Color(col.r, col.g, col.b, 0.75))
	else:
		c.draw_string(mono_font(), pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(col.r, col.g, col.b, 0.75))


func cy_corners(c: Control, r: Rect2, col := CYAN, len := 16.0, wd := 1.5) -> void:
	var k := Color(col.r, col.g, col.b, 0.7)
	for sx in [0, 1]:
		for sy in [0, 1]:
			var p := Vector2(r.position.x + r.size.x * sx, r.position.y + r.size.y * sy)
			c.draw_line(p, p + Vector2(len if sx == 0 else -len, 0), k, wd)
			c.draw_line(p, p + Vector2(0, len if sy == 0 else -len), k, wd)


# 任務の前後の画面にかぶせる飾り。tag は右上に出す英数字（文字列か、文字列を返す関数）
func cy_fx(parent: Control, tag) -> void:
	var fx := Control.new()
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(fx)
	fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fx.draw.connect(func():
		var sz := fx.size
		cy_corners(fx, Rect2(24, 20, sz.x - 48, sz.y - 40), CYAN, 26.0)
		var tx: String = tag.call() if tag is Callable else String(tag)
		cy_tag(fx, Vector2(sz.x - 40, 38), tx, CYAN, 12, true)
		cy_tag(fx, Vector2(40, sz.y - 30), "YAIN-OPS v0.9 // CH-07 ENCRYPTED // %s" % Time.get_time_string_from_system(), CYAN, 11)
		cy_tag(fx, Vector2(sz.x - 40, sz.y - 30), "N43.2 E068.5 // KARAZAF", CYAN, 11, true)
		for i in 9:
			fx.draw_rect(Rect2(40 + i * 9, 30, 5, 5 if i % 3 else 9), Color(CYAN.r, CYAN.g, CYAN.b, 0.5)))
	var sc := ColorRect.new()
	sc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = SCAN_SHADER
	sm.shader = sh
	sc.material = sm
	parent.add_child(sc)
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scan_mats.append(sm)
	parent.visibility_changed.connect(fx.queue_redraw)


func title_font() -> SystemFont:
	if mincho == null:
		mincho = SystemFont.new()
		mincho.font_names = PackedStringArray(["Yu Mincho", "BIZ UDMincho", "Hiragino Mincho ProN", "MS Mincho", "serif"])
		mincho.font_weight = 800
	return mincho
var contact_pos := Vector3.ZERO
var rain: CPUParticles3D
var rain_snd: AudioStreamPlayer
var smokes: Array = []
var load_n := {}
var load_root


func _font() -> SystemFont:
	if jp_font == null:
		jp_font = SystemFont.new()
		jp_font.font_names = PackedStringArray(["Yu Gothic UI", "Meiryo", "Hiragino Sans", "Hiragino Kaku Gothic ProN", "MS Gothic"])
		jp_font.font_weight = 700
	return jp_font


func _glow(c: Color, e: float) -> StandardMaterial3D:
	return flat_mat(c, 0.5, 0.0, e)


func _sign(pos: Vector3, text: String, c: Color) -> void:
	var lines := text.length()
	var h := 0.62 * lines + 0.35
	box(pos, Vector3(0.72, h, 0.16), _glow(c, 2.2), false)
	box(pos, Vector3(0.8, h + 0.08, 0.1), M["frame"], false)
	var stacked := ""
	for i in lines:
		stacked += text[i] + ("\n" if i < lines - 1 else "")
	for s in [1.0, -1.0]:
		var lb := Label3D.new()
		lb.text = stacked
		lb.font = _font()
		lb.font_size = 100
		lb.pixel_size = 0.0052
		lb.line_spacing = -18.0
		lb.modulate = Color(0.06, 0.02, 0.02)
		lb.outline_size = 0
		lb.position = pos + Vector3(0, 0, s * 0.085)
		lb.rotation.y = 0.0 if s > 0 else PI
		add_child(lb)


func _figure(pos:Vector3,yaw:float) -> void:
	var agent:=_place_asset("contact",pos,yaw)
	var anim:=agent.find_child("AnimationPlayer",true,false) as AnimationPlayer
	if anim and anim.has_animation("Idle"):
		anim.get_animation("Idle").loop_mode=Animation.LOOP_LINEAR
		anim.play("Idle")


func _tokyo() -> void:
	var t := RandomNumberGenerator.new()
	t.seed = 77
	var road := tex_mat("asphalt_04", 3.0, Color(0.3, 0.3, 0.33))
	road.roughness = 0.22
	road.metallic = 0.25
	box(Vector3(TX, -0.5, 22), Vector3(70, 1.0, 110), road)
	var wmats := [
		tex_mat("concrete_wall_006", 2.0, Color(0.5, 0.5, 0.52)),
		tex_mat("plastered_wall_02", 2.2, Color(0.42, 0.42, 0.45)),
		tex_mat("painted_plaster_wall", 2.0, Color(0.5, 0.47, 0.43)),
		tex_mat("concrete_wall_006", 2.0, Color(0.32, 0.33, 0.36)),
	]
	var names := ["居酒屋", "ラーメン", "薬", "カラオケ", "珈琲", "焼鳥", "麻雀", "質", "酒場", "中華", "寿司", "スナック"]
	var cols := [Color(1, 0.25, 0.2), Color(1, 0.8, 0.25), Color(0.3, 0.85, 1), Color(1, 0.35, 0.75), Color(0.95, 0.95, 0.9), Color(0.4, 1, 0.5)]
	var ni := 0
	for side in [-1.0, 1.0]:
		var z := 66.0
		while z > -5.9:
			var w := minf(t.randf_range(6.0, 11.0), z + 6.0)
			var h := t.randf_range(8.0, 22.0)
			var cz := z - w / 2
			var wx: float = TX + side * 2.9
			box(Vector3(TX + side * 7.9, h / 2, cz), Vector3(10, h, w - 0.12), wmats[t.randi_range(0, 3)])
			var r := t.randf()
			if r < 0.5:      # 閉じたシャッター
				box(Vector3(wx - side * 0.04, 1.35, cz), Vector3(0.08, 2.7, w - 1.6), M["iron"], false)
			elif r < 0.85:   # 明かりの点いた店
				box(Vector3(wx - side * 0.04, 1.35, cz), Vector3(0.08, 2.5, w - 1.8), _glow(Color(1.0, 0.72, 0.42), 0.55), false)
				box(Vector3(wx - side * 0.1, 2.3, cz), Vector3(0.06, 0.75, w - 1.4), flat_mat(Color(0.12, 0.05, 0.25) if t.randf() < 0.5 else Color(0.35, 0.05, 0.05), 0.95), false)
				var sl := OmniLight3D.new()
				sl.light_color = Color(1.0, 0.75, 0.5)
				sl.light_energy = 2.2
				sl.omni_range = 7.0
				sl.position = Vector3(wx - side * 0.9, 1.8, cz)
				add_child(sl)
				var lan := MeshInstance3D.new()   # 提灯
				var lm := SphereMesh.new()
				lm.radius = 0.16
				lm.height = 0.42
				lan.mesh = lm
				lan.material_override = _glow(Color(1.0, 0.25, 0.1), 2.5)
				lan.position = Vector3(wx - side * 0.3, 2.2, cz + w / 2 - 1.0)
				add_child(lan)
			else:
				box(Vector3(wx - side * 0.04, 1.2, cz), Vector3(0.08, 2.3, 1.2), M["glass"], false)
			# 上の階の窓
			var fl := 1
			while 3.2 + fl * 3.0 < h - 1.0:
				for k in int(w / 2.6):
					if t.randf() < 0.75:
						var pane: Material = M["glass"]
						if t.randf() < 0.3:
							pane = _glow(Color(0.85, 0.9, 1.0) if t.randf() < 0.5 else Color(1.0, 0.8, 0.55), 1.3)
						box(Vector3(wx - side * 0.03, 1.4 + fl * 3.0, cz - w / 2 + 1.5 + k * 2.6), Vector3(0.06, 1.3, 1.5), pane, false)
				fl += 1
			# 突き出し看板
			if t.randf() < 0.8:
				var nm: String = names[ni % names.size()]
				_sign(Vector3(wx - side * 0.55, t.randf_range(3.6, 5.2) + nm.length() * 0.2, cz + t.randf_range(-1.5, 1.5)), nm, cols[ni % cols.size()])
				ni += 1
			# 室外機
			if t.randf() < 0.6:
				box(Vector3(wx - side * 0.22, 0.38, cz + w / 2 - 0.8), Vector3(0.36, 0.7, 0.85), M["concrete"])
			z -= w
	# 自動販売機
	var vcol := [Color(0.8, 0.1, 0.1), Color(0.9, 0.9, 0.92), Color(0.1, 0.25, 0.7)]
	for i in 3:
		var side := -1.0 if i % 2 == 0 else 1.0
		var vz := 50.0 - i * 19.0
		var vx := TX + side * 2.5
		box(Vector3(vx, 0.915, vz), Vector3(0.7, 1.83, 1.0), flat_mat(vcol[i], 0.4, 0.3))
		box(Vector3(vx - side * 0.36, 1.2, vz), Vector3(0.02, 1.0, 0.86), _glow(Color(0.9, 0.95, 1.0), 2.4), false)
		var vl := OmniLight3D.new()
		vl.light_color = Color(0.85, 0.92, 1.0)
		vl.light_energy = 1.8
		vl.omni_range = 6.0
		vl.position = Vector3(vx - side * 0.9, 1.3, vz)
		add_child(vl)
	# コンビニ風の明るい店先（架空）
	box(Vector3(TX + 2.84, 1.4, 12), Vector3(0.08, 2.6, 6.5), _glow(Color(0.95, 0.98, 1.0), 1.0), false)
	box(Vector3(TX + 2.78, 3.05, 12), Vector3(0.14, 0.6, 7.0), _glow(Color(1.0, 0.55, 0.1), 1.6), false)
	var kl := OmniLight3D.new()
	kl.light_color = Color(0.9, 0.95, 1.0)
	kl.light_energy = 4.0
	kl.omni_range = 11.0
	kl.shadow_enabled = true
	kl.position = Vector3(TX + 1.6, 2.0, 12)
	add_child(kl)
	# 電柱と電線
	var pz := 58.0
	var pi := 0
	while pz > -4.0:
		var side := -1.0 if pi % 2 == 0 else 1.0
		var px := TX + side * 2.45
		cyl(Vector3(px, 4.5, pz), 0.11, 0.15, 9.0, M["concrete"])
		box(Vector3(px, 8.2, pz), Vector3(1.6, 0.08, 0.08), M["rust"], false)
		box(Vector3(px - side * 0.5, 6.1, pz), Vector3(1.0, 0.06, 0.1), M["rust"], false)
		box(Vector3(px - side * 1.0, 6.0, pz), Vector3(0.3, 0.06, 0.16), _glow(Color(0.85, 0.92, 1.0), 6.0), false)
		var pl := OmniLight3D.new()
		pl.light_color = Color(0.8, 0.88, 1.0)
		pl.light_energy = 3.0
		pl.omni_range = 12.0
		pl.shadow_enabled = true
		pl.light_volumetric_fog_energy = 2.0
		pl.position = Vector3(px - side * 1.0, 5.85, pz)
		add_child(pl)
		pz -= 16.0
		pi += 1
	for wx2 in [-0.7, 0.0, 0.7]:
		box(Vector3(TX + wx2, 8.25 - absf(wx2) * 0.2, 28), Vector3(0.025, 0.025, 76), M["frame"], false)
	# 行き止まりの通りと建物
	box(Vector3(TX, 8, 71.5), Vector3(40, 16, 10), wmats[3])
	box(Vector3(TX, 9, -21.5), Vector3(70, 18, 10), wmats[0])
	for s in [-1.0, 1.0]:
		box(Vector3(TX + s * 33.0, 7, -11), Vector3(6, 14, 10), wmats[1])
	for k in 7:
		box(Vector3(TX - 20 + k * 6.5, 6.0, -16.45), Vector3(2.2, 1.4, 0.06), _glow(Color(1.0, 0.8, 0.55) if k % 2 == 0 else Color(0.85, 0.9, 1.0), 1.2 if k % 3 else 0.0), false)
	# 黒い車と連絡員
	var cx := TX + 2.6
	var cz2 := -10.5
	_place_asset("sedan_black",Vector3(cx,.028,cz2),-PI/2)
	var collision:=box(Vector3(cx,.65,cz2),Vector3(4.54,1.30,1.8),M["frame"])
	collision.visible=false
	var tl := OmniLight3D.new()
	tl.light_color = Color(1, 0.1, 0.05)
	tl.light_energy = 1.6
	tl.omni_range = 5.0
	tl.position = Vector3(cx - 2.8, 0.7, cz2)
	add_child(tl)
	cyl(Vector3(TX - 2.6, 3.0, -6.4), 0.06, 0.09, 6.0, M["rust"])
	box(Vector3(TX - 2.1, 5.9, -6.9), Vector3(0.3, 0.06, 0.16), _glow(Color(1.0, 0.85, 0.6), 6.0), false)
	var cl := OmniLight3D.new()
	cl.light_color = Color(1.0, 0.82, 0.6)
	cl.light_energy = 4.5
	cl.omni_range = 13.0
	cl.shadow_enabled = true
	cl.light_volumetric_fog_energy = 2.0
	cl.position = Vector3(TX - 1.9, 5.7, -7.2)
	add_child(cl)
	contact_pos = Vector3(TX - 0.6, 0, -8.6)
	_figure(contact_pos, PI)
	# 雨
	rain = CPUParticles3D.new()
	rain.amount = 1400
	rain.lifetime = 0.75
	rain.local_coords = false
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(11, 0.5, 11)
	rain.direction = Vector3(0.06, -1, 0)
	rain.spread = 2.0
	rain.initial_velocity_min = 15.0
	rain.initial_velocity_max = 18.0
	rain.gravity = Vector3.ZERO
	var rm := QuadMesh.new()
	rm.size = Vector2(0.012, 0.55)
	var rmat := StandardMaterial3D.new()
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.albedo_color = Color(0.75, 0.8, 0.9, 0.22)
	rmat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	rm.material = rmat
	rain.mesh = rm
	rain.emitting = false
	add_child(rain)
	rain_snd = AudioStreamPlayer.new()
	var rw := _wav(2.0, 0.35, 0.0, 0.0)
	rw.loop_mode = AudioStreamWAV.LOOP_FORWARD
	rw.loop_end = int(2.0 * 22050)
	rain_snd.stream = rw
	rain_snd.volume_db = -26.0
	add_child(rain_snd)


func _set_env(tk: bool) -> void:
	env_ref.volumetric_fog_density = 0.028 if tk else 0.012
	env_ref.volumetric_fog_albedo = Color(0.7, 0.76, 0.9) if tk else Color(0.8, 0.78, 0.74)
	env_ref.ambient_light_energy = 0.5 if tk else 0.22
	amb_base = 0.22
	env_ref.background_energy_multiplier = 4.0 if tk else 14.0
	env_ref.fog_light_color = Color(0.08, 0.07, 0.11) if tk else Color(0.03, 0.04, 0.07)
	env_ref.ssr_enabled = tk
	moon_ref.visible = not tk
	rain.emitting = tk
	if tk:
		rain_snd.play()
	else:
		rain_snd.stop()


func _enter_tokyo() -> void:
	phase = "tokyo"
	overlay.visible = false
	obj_label.visible = true
	_set_env(true)
	player.armed = false
	player.global_position = Vector3(TX, 0.1, 60)
	player.yaw = 0.0
	player.pitch = 0.0
	player.active = true
	if not player.demo:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_update_obj()


# ---------- 装備選び ----------
func _loadout_ui() -> void:
	for item in GEAR:
		load_n[item.id]=item.def
	load_root=preload("res://workbench.gd").new()
	hud_root.add_child(load_root)
	load_root.setup(self)


func _gear_used() -> int:
	var n := 0
	for g in GEAR:
		n += int(load_n[g["id"]]) * int(g["cost"])
	return n


func _gear_add(id: String, d: int) -> bool:
	for g in GEAR:
		if g["id"] == id:
			var n: int = int(load_n[id]) + d
			if n < 0 or n > int(g["max"]):
				return false
			if d > 0 and _gear_used() + int(g["cost"]) > CAP:
				return false
			load_n[id] = n
			_gear_refresh()
			return true
	return false


func _gear_refresh() -> void:
	load_root.refresh()


func _open_loadout() -> void:
	previous_phase=phase
	phase="loadout"
	dlg_i=-1
	menu=[]
	sub_label.visible=false
	player.active=false
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	overlay.visible=false
	obj_label.visible=false
	if role == "sniper":
		open_sniper()      # 狙撃手は、狙撃銃の組み方を選ぶ
		return
	load_root.open()


func close_custom() -> void:
	load_root.close()
	if previous_phase=="brief":
		phase="brief"
		_show_overlay(brief_text(page) + BRIEF_HINT)
	else:
		phase="tokyo"
		player.active=true
		obj_label.visible=true
		if not player.demo:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED


func _gear_confirm() -> void:
	if phase!="loadout":return
	load_root.close()
	_open_plan()


# ---------- 発煙弾 ----------
func spawn_smoke(p: Vector3) -> void:
	var fv := FogVolume.new()
	fv.shape = RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
	fv.size = Vector3(1, 1, 1)
	var fm := FogMaterial.new()
	fm.density = 4.0
	fm.albedo = Color(0.78, 0.78, 0.78)
	fm.edge_fade = 0.5
	fv.material = fm
	add_child(fv)
	fv.global_position = p + Vector3(0, 1.4, 0)
	create_tween().tween_property(fv, "size", Vector3(9.5, 5.5, 9.5), 2.5)
	smokes.append({"p": p + Vector3(0, 1.4, 0), "t": 18.0, "n": fv, "m": fm})


func _smoke_tick(dt: float) -> void:
	for s in smokes.duplicate():
		s["t"] = float(s["t"]) - dt
		if s["t"] < 4.0:
			s["m"].density = maxf(0.0, float(s["t"])) 
		if s["t"] <= 0.0:
			s["n"].queue_free()
			smokes.erase(s)


func _smoke_blocks(a: Vector3, b: Vector3) -> bool:
	for s in smokes:
		var age: float = 18.0 - float(s["t"])
		if float(s["t"]) < 2.5:
			continue
		var r: float = minf(3.9, 0.6 + age * 1.5)
		var c: Vector3 = s["p"]
		var ab := b - a
		var k := clampf((c - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
		if (a + ab * k).distance_to(c) < r:
			return true
	return false


# ================= 指令・無線・会話・作戦 =================
const COMPASS := ["北", "北東", "東", "南東", "南", "南西", "西", "北西"]
const GATE_NAMES := ["搬入口（一階）", "排水路（地下）", "天窓（三階）"]
const PREPS := [["none", "なし"], ["lamps", "灯りを半分落としておく"], ["cams", "くさびを六個持ち込む"], ["shift", "交代の隙を突く（見張りが四人減る）"]]
const DLG := [
	{"who": "連絡員", "text": "澪さんが連れ去られて三日だ。調査室は動かない。動けるのはお前だけだ。", "opts": ["澪は生きているのか", "なぜ澪が狙われた"], "rep": ["生きている。夜明けに国境の向こうへ売られる。それまでだ。", "診た患者の中に、隊商が消したい人間がいた。"]},
	{"who": "連絡員", "text": "三つの荷さばき場の記録を重ねろ。閉じ込められている場所が出る。支援は無線の技官が一人。カメラも街灯も、言えば落とす。", "opts": ["一人で十分だ", "連れ出したあとは"], "rep": ["そう言うと思った。", "入った門に車を回す。二人で乗れ。"]},
	{"who": "連絡員", "text": "装備はトランクにある。支度が済んだら、入り方を決めろ。"},
]
const OP := "技官"

var lamp_nodes: Array = []
var cams: Array = []
var cam_alarms := 0
var cam_view := -1
var view_rect: ColorRect
var sub_label: Label
var sub_queue: Array = []
var sub_t := 0.0
var menu: Array = []
var menu_title := ""
var menu_cb := Callable()
var target := {}
var target_t := 0.0
var op_cd := 0.0
var low_warned := false
var dlg_i := -1
var dlg_t := 0.0
# ---------- 仲間の配置 ----------
const TEAM := [
	["none", "仲間なし", "一人で入る。"],
	["sniper", "狙撃手", "置いた場所の屋根から街を見下ろす。見張りを見て指令すると、射線が通れば撃つ。三発まで。"],
	["lookout", "見張り役", "置いた場所の周り四十メートルにいる見張りの数と動きを、無線で知らせる。"],
	["decoy", "陽動役", "無線で頼むと、置いた場所で騒ぎを起こして見張りを引きつける。二回まで。"],
]
var team_role := "none"
var team_pos := Vector3(0, 0, 0)
var team_left := 0
var team_cd := 0.0
var team_t := 6.0
var team_seen := -1
var team_note: Label


func team_name() -> String:
	for t in TEAM:
		if t[0] == team_role:
			return t[1]
	return ""


func _plan_click(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var k := 460.0 / 184.0
		team_pos = Vector3(clampf(e.position.x / k - 92.0, -86.0, 86.0), 0, clampf(e.position.y / k - 92.0, -86.0, 86.0))
		_plan_refresh()


# ---------- 狙撃手として援護する ----------
# 塔の上から、潜入する仲間を見守る。殺すのが目的ではない。
# 仲間が見つかりそうになったときだけ、技官の指示で、その相手を撃つ。
var role := "infil"
var ow_agent: Node3D
var ow_anim: AnimationPlayer
var ow_route: Array = []
var ow_i := 0
var ow_wait := 0.0
var ow_threat := {}
var ow_called := {}
var ow_kills := 0
var ow_needed := 0
var ow_seen := 0
var ow_hold := false
var ow_clip := ""
var ow_fail_t := 0.0
var ow_hp := 100.0
var ow_fighting := false
var ow_shot_t := 0.0
var ow_foe_t := 0.0


# 見つかった久我は、その場で撃ち返す。撃ち合いの間に狙撃で相手を落とせば助かる
func _ow_fight(dt: float, foes: Array, ap: Vector3) -> void:
	if not ow_fighting:
		ow_fighting = true
		ow_shot_t = 0.45
		ow_foe_t = 0.9
		say("久我", "見つかった。撃ち返す！", 2.2)
		say(OP, "久我が撃ち合いに入った。相手を落とせ。", 2.6)
		for g in guards:      # 銃声で周りも寄ってくる
			if g.state != 3 and g.global_position.distance_to(ap) < 28.0:
				ow_threat[g] = maxf(float(ow_threat.get(g, 0.0)), 0.55)
	var tg = foes[0]
	for g in foes:
		if g.global_position.distance_to(ap) < tg.global_position.distance_to(ap):
			tg = g
		g.stagger_t = maxf(g.stagger_t, 0.25)       # その場で久我と撃ち合う
		var gv: Vector3 = ap - g.global_position
		g.rotation.y = lerp_angle(g.rotation.y, atan2(-gv.x, -gv.z), 1.0 - exp(-dt * 8.0))
		ow_threat[g] = maxf(float(ow_threat[g]), 1.3)
		if not ow_called.has(g):
			ow_called[g] = true
			ow_seen += 1
			marks[g] = 30.0
	var dv: Vector3 = tg.global_position - ap
	ow_agent.rotation.y = lerp_angle(ow_agent.rotation.y, atan2(-dv.x, -dv.z), 1.0 - exp(-dt * 9.0))
	_ow_play("Idle", 1.0)
	var d := dv.length()
	ow_shot_t -= dt
	if ow_shot_t <= 0.0:
		ow_shot_t = randf_range(0.55, 0.95)
		var from: Vector3 = ap + Vector3(0, 1.35, 0)
		var to: Vector3 = tg.global_position + Vector3(0, 1.2, 0)
		sfx("pistol", from, 4.0)
		if randf() < clampf(0.5 - d * 0.022, 0.12, 0.45):
			tracer(from, to)
			tg.hit("torso", 50.0, to, dv.normalized())
		else:
			tracer(from, to + Vector3(randf_range(-1, 1), randf_range(-0.2, 0.9), randf_range(-1, 1)))
	ow_foe_t -= dt
	if ow_foe_t <= 0.0:
		ow_foe_t = randf_range(0.8, 1.3) / float(foes.size())
		var sg = foes.pick_random()
		if not is_instance_valid(sg) or sg.state == 3:
			return
		var f2: Vector3 = sg.global_position + Vector3(0, 1.4, 0)
		sfx("rifle", f2, 0.0)
		if randf() < clampf(0.4 - sg.global_position.distance_to(ap) * 0.02, 0.08, 0.36) * df("aim"):
			tracer(f2, ap + Vector3(0, 1.1, 0))
			blood_decal(ap + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3)), randf_range(0.06, 0.12), true)
			ow_hp -= 34.0
			if ow_hp <= 0.0:
				_ow_fail()
				return
			say(OP, "久我が撃たれた。急げ。", 1.8)
		else:
			tracer(f2, ap + Vector3(randf_range(-1.2, 1.2), randf_range(0.4, 2.0), randf_range(-1.2, 1.2)))


func _ow_path(a: Vector3, b: Vector3) -> Array:
	# 通りの交点づたいに進む
	var out: Array = []
	var n := nearest_node(a)
	var e := nearest_node(b)
	out.append(node_pos(n))
	while n != e:
		if n.x != e.x and (n.y == e.y or (n.x + n.y) % 2 == 0):
			n.x += signi(e.x - n.x)
		else:
			n.y += signi(e.y - n.y)
		out.append(node_pos(n))
	out.append(b)
	return out


const OW_PERCH := Vector3(118.5, 27.1, -16.0)


func _ow_start() -> void:
	# 持ち場：街の外、東の岩山の上。壁の外から街を見下ろす
	var top := OW_PERCH
	box(Vector3(132, 6.0, -16), Vector3(46, 12.0, 54), M["sand"])
	box(Vector3(130, 16.0, -16), Vector3(34, 8.0, 36), M["sand"])
	box(Vector3(127, 23.5, -16), Vector3(22, 7.0, 20), M["sand"])
	for rk in [[117.5, 27.5, -22.0, 1.6], [118.0, 27.4, -9.5, 1.2], [124.0, 27.8, -19.0, 2.2]]:
		box(Vector3(float(rk[0]), float(rk[1]), float(rk[2])), Vector3(float(rk[3]), float(rk[3]) * 0.8, float(rk[3]) * 1.3), M["sand"])
	box(top - Vector3(0, 0.1, 0), Vector3(3.6, 0.2, 3.6), M["planks"])
	for s in [-1.0, 1.0]:
		box(top + Vector3(s * 1.8, 0.35, 0), Vector3(0.12, 0.7, 3.6), M["rust"])
		box(top + Vector3(0, 0.35, s * 1.8), Vector3(3.6, 0.7, 0.12), M["rust"])
	player.global_position = top + Vector3(0, 0.1, 0)
	player.velocity = Vector3.ZERO
	player.give_rifle(5)
	var w: Dictionary = player.weapons[1]
	var sb: Dictionary = sn("barrel")
	w["auto"] = false
	w["rate"] = float(sb["rate"])
	w["dmg"] = float(sb["dmg"])
	w["noise"] = float(sb["noise"])
	w["cap"] = int(sn("mag")["cap"])
	w["mag"] = int(sn("mag")["cap"])
	w["mags"] = int(sn("mag")["mags"])
	w["db"] = float(sb["db"])
	w["kick"] = 0.05
	player.switch_to(1)
	player.has_scope = true
	player.shot_range = 420.0
	# 潜入する仲間
	ow_agent = edition("civilian_b")
	add_child(ow_agent)
	ow_agent.position = start
	ow_anim = ow_agent.find_child("AnimationPlayer", true, false) as AnimationPlayer
	for n in ["Idle", "Walk"]:
		if ow_anim and ow_anim.has_animation(n):
			ow_anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	ow_route = []
	var at: Vector3 = start
	for i in 3:
		for q in _ow_path(at, intel[i]):
			ow_route.append({"p": q, "do": ""})
		ow_route[-1]["do"] = "intel%d" % i
		at = intel[i]
	for q in _ow_path(at, comp_c + Vector3(0, 0, 12.5)):
		ow_route.append({"p": q, "do": ""})
	ow_route[-1]["do"] = "free"
	for q in _ow_path(comp_c + Vector3(0, 0, 12.5), start):
		ow_route.append({"p": q, "do": ""})
	ow_route[-1]["do"] = "out"
	ow_i = 0
	sister.player = ow_agent
	sub_queue.clear()
	say(OP, "持ち場についたな。入るのは久我だ。君は上から見ていろ。", 3.6)
	say(OP, "撃つのは、私が言った相手だけだ。誰も撃たずに済めば、それが一番いい。", 4.4)
	say(OP, "右クリックで照準、%s で息を止める。" % kn("sprint"), 3.4)
	_update_obj()


func _ow_play(n: String, sp: float) -> void:
	if ow_anim == null or not ow_anim.has_animation(n):
		return
	if ow_clip != n:
		ow_clip = n
		ow_anim.play(n, 0.2, sp)


func _ow_tick(dt: float) -> void:
	if role != "sniper" or ow_agent == null or phase != "play":
		return
	var ap: Vector3 = ow_agent.global_position
	var eye: Vector3 = player.cam.global_position
	# 仲間に気づきかけている見張りを数える
	var worst := 0.0
	var worst_g = null
	for g in guards:
		if g.state == 3:
			if ow_threat.has(g):
				ow_threat.erase(g)
			continue
		var d: float = g.global_position.distance_to(ap)
		var facing: bool = (-g.global_transform.basis.z).dot((ap - g.global_position).normalized()) > 0.25
		var th: float = float(ow_threat.get(g, 0.0))
		if d < 17.0 and facing and los(g.global_position + Vector3(0, 1.6, 0), ap + Vector3(0, 1.0, 0)):
			th += dt * clampf(1.5 - d / 13.0, 0.12, 1.3) * (0.25 + light_at(ap)) * (0.45 if ow_hold else 1.0) * (1.8 if g.state == 2 else 1.0) * df("det") * 0.55
		else:
			th = maxf(0.0, th - dt * 0.25)
		ow_threat[g] = th
		if th > worst:
			worst = th
			worst_g = g
	ow_hold = worst > 0.2
	# 技官の指示
	if worst_g != null and worst > 0.3 and not ow_called.has(worst_g):
		ow_called[worst_g] = true
		ow_seen += 1
		marks[worst_g] = 30.0
		var to: Vector3 = worst_g.global_position - player.global_position
		var rel: float = wrapf(atan2(to.x, -to.z) + player.yaw, -PI, PI)
		if los(eye, worst_g.global_position + Vector3(0, 1.3, 0)):
			say(OP, "%d時の方向、%dメートル。久我に気づきかけてる。撃て。" % [_clock_of(rel), int(to.length())], 3.2)
		else:
			say(OP, "%d時の方向に一人。そこからは射線が通らない。久我を止める。" % _clock_of(rel), 3.4)
	var foes: Array = []
	for g in ow_threat.keys():
		if is_instance_valid(g) and g.state != 3 and float(ow_threat[g]) >= 1.0:
			foes.append(g)
	if not foes.is_empty():
		_ow_fight(dt, foes, ap)
		return
	if ow_fighting:
		ow_fighting = false
		ow_wait = 2.0
		say("久我", "片付いた。進む。" if ow_hp > 50.0 else "……撃たれた。まだ動ける。進む。", 2.8)
	# 仲間の動き：見られていそうなら止まって伏せる
	if ow_wait > 0.0:
		ow_wait -= dt
		_ow_play("Idle", 1.0)
		return
	if ow_hold:
		_ow_play("Idle", 1.0)
		return
	if ow_i >= ow_route.size():
		return
	var tp: Vector3 = ow_route[ow_i]["p"]
	var dv := Vector3(tp.x - ap.x, 0, tp.z - ap.z)
	if dv.length() < 0.6:
		var act: String = ow_route[ow_i]["do"]
		ow_i += 1
		if act.begins_with("intel"):
			var k := int(act.substr(5))
			got[k] = true
			ow_wait = 4.0
			say("久我", "%sの記録を写した。" % PLACE[k], 2.6)
			_update_obj()
		elif act == "free":
			rescued = true
			sister.freed = true
			ow_wait = 3.0
			say("久我", "澪を確保した。戻る。", 2.6)
			_update_obj()
		elif act == "out":
			_ow_win()
		return
	var sp := 2.3
	ow_agent.global_position += dv.normalized() * sp * dt
	ow_agent.rotation.y = lerp_angle(ow_agent.rotation.y, atan2(-dv.x, -dv.z), 1.0 - exp(-dt * 7.0))
	_ow_play("Walk", 1.5)


func _ow_guard_dead(g) -> void:
	if role != "sniper":
		return
	ow_kills += 1
	if ow_called.has(g):
		ow_needed += 1
		say(OP, "よし。久我、動け。", 2.2)
	else:
		say(OP, "撃てとは言っていない。死体が増えれば、それだけ見つかりやすくなる。", 3.8)


func _ow_stats() -> String:
	return "撃った相手　%d　　　指示のあった相手　%d　　　指示なしで撃った相手　%d" % [ow_kills, ow_needed, ow_kills - ow_needed]


func _ow_fail() -> void:
	phase = "dead"
	dead_ready = false
	player.active = false
	player.scope = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	sfx("rifle", ow_agent.global_position, 0.0)
	_show_overlay("任　務　失　敗\n\n久我は撃ち返したが、押し切られた。\n無線が途切れた。\n\n%s\n記録　%d / 3\n" % [_ow_stats(), got.count(true)])
	get_tree().create_timer(2.5).timeout.connect(func():
		dead_ready = true
		overlay_label.text += "\n左クリック　もう一度行く")


func _ow_win() -> void:
	phase = "won"
	player.active = false
	player.scope = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var verdict := "一発も撃たなかった。誰にも、何も気づかれていない。" if ow_kills == 0 else ("撃ったのは、必要な相手だけだった。" if ow_kills == ow_needed else "余計な死体が残った。朝には騒ぎになる。")
	_show_overlay("任　務　完　了\n\n久我と澪が門を出た。\n%s\n\n%s\n\n（クリックで戻る）" % [verdict, _ow_stats()])


func _ow_draw(c: Control, sz: Vector2, f: Font) -> void:
	if role != "sniper" or ow_agent == null:
		return
	var cam3: Camera3D = player.cam
	# 仲間の赤外線標識
	var wp: Vector3 = ow_agent.global_position + Vector3(0, 2.1, 0)
	if not cam3.is_position_behind(wp):
		var sp := cam3.unproject_position(wp)
		c.draw_colored_polygon(PackedVector2Array([sp + Vector2(0, -7), sp + Vector2(6, 0), sp + Vector2(0, 7), sp + Vector2(-6, 0)]), Color(0.45, 0.95, 0.6, 0.9))
		c.draw_string(f, sp + Vector2(10, 5), "久我", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.45, 0.95, 0.6, 0.9))
		for hi in 3:
			c.draw_rect(Rect2(sp.x + 10 + hi * 9, sp.y + 10, 7, 3), Color(0.45, 0.95, 0.6, 0.9) if ow_hp > hi * 34.0 else Color(0.55, 0.12, 0.1, 0.9))
	# 指示のあった相手：赤い枠。枠が閉じきる前に撃つ
	for g in ow_called.keys():
		if not is_instance_valid(g) or g.state == 3:
			continue
		var gp: Vector3 = g.global_position + Vector3(0, 1.1, 0)
		if cam3.is_position_behind(gp):
			continue
		var s2 := cam3.unproject_position(gp)
		var r := clampf(900.0 / maxf(cam3.global_position.distance_to(gp), 1.0) * (72.0 / cam3.fov), 10.0, 120.0)
		var th: float = clampf(float(ow_threat.get(g, 0.0)), 0.0, 1.0)
		var col := Color(0.95, 0.25, 0.2, 0.9)
		for k in 4:
			var cx2 := -1.0 if k % 2 == 0 else 1.0
			var cy2 := -1.0 if k < 2 else 1.0
			var pc := s2 + Vector2(cx2 * r, cy2 * r)
			c.draw_line(pc, pc - Vector2(cx2 * r * 0.4, 0), col, 2.0)
			c.draw_line(pc, pc - Vector2(0, cy2 * r * 0.4), col, 2.0)
		c.draw_rect(Rect2(s2.x - r, s2.y + r + 5, r * 2.0, 4), Color(0, 0, 0, 0.5))
		c.draw_rect(Rect2(s2.x - r, s2.y + r + 5, r * 2.0 * th, 4), col)
	if ow_fighting:
		c.draw_string(f, Vector2(0, 132), "久我　交戦中", HORIZONTAL_ALIGNMENT_CENTER, sz.x, 15, Color(0.95, 0.3, 0.25, 0.95))
	elif ow_hold:
		c.draw_string(f, Vector2(0, 132), "久我　停止中", HORIZONTAL_ALIGNMENT_CENTER, sz.x, 14, Color(0.95, 0.8, 0.5, 0.85))


func _team_start() -> void:
	if role == "sniper":
		get_tree().create_timer(0.4).timeout.connect(_ow_start)
		return
	team_left = 3 if team_role == "sniper" else (2 if team_role == "decoy" else 0)
	team_seen = -1
	team_t = 8.0
	if team_role != "none":
		say(team_name(), "位置についた。" + ("射線が通る相手なら撃てる。" if team_role == "sniper" else ("ここから周りを見ている。" if team_role == "lookout" else "合図をくれれば騒ぐ。")), 3.4)


func _team_tick(dt: float) -> void:
	team_cd = maxf(0.0, team_cd - dt)
	if phase != "play" or team_role != "lookout" or ai_off:
		return
	team_t -= dt
	if team_t > 0.0:
		return
	team_t = 6.0
	var n := 0
	var hot := 0
	for g in guards:
		if g.state != 3 and g.global_position.distance_to(team_pos) < 40.0:
			n += 1
			if g.state == 2:
				hot += 1
	if n != team_seen:
		team_seen = n
		var where := _dir_word(player.global_position, team_pos)
		if n == 0:
			say("見張り役", "こちらの周りは空いた。%sは通れる。" % where, 3.2)
		else:
			say("見張り役", "こちらの周り、見張り %d 人。%s" % [n, ("%d 人が走ってる。" % hot) if hot > 0 else "まだ落ち着いてる。"], 3.4)


func _team_snipe(g) -> void:
	if team_cd > 0.0:
		say("狙撃手", "次弾を込めてる。待て。", 2.0)
		return
	if team_left <= 0:
		say("狙撃手", "弾が尽きた。あとは任せる。", 2.4)
		return
	team_cd = 6.0
	say("狙撃手", "捉える。", 1.4)
	await get_tree().create_timer(1.8).timeout
	if not is_instance_valid(g) or g.state == 3 or phase != "play":
		return
	var perch := team_pos + Vector3(0, 13.0, 0)
	var chest: Vector3 = g.global_position + Vector3(0, 1.3, 0)
	var to := chest - perch
	# 屋根の上からの射線。建物の陰と、遠すぎる相手は撃てない
	if to.length() > 130.0:
		say("狙撃手", "遠すぎる。届かない。", 2.4)
		return
	if not los(perch + to.normalized() * 2.0, chest):
		say("狙撃手", "射線が通らない。建物の陰だ。", 2.6)
		return
	team_left -= 1
	sfx("rifle", perch, 6.0)
	g.hit("head", 200.0, g.global_position + Vector3(0, 1.62, 0), to.normalized())
	make_noise(g.global_position, 16.0)
	say("狙撃手", "一人、排除。残り %d 発。" % team_left, 2.6)


func _team_decoy() -> void:
	if team_role != "decoy":
		return
	if team_left <= 0:
		say("陽動役", "もう手がない。これ以上は捕まる。", 2.6)
		return
	team_left -= 1
	say("陽動役", "始める。三十秒は引きつける。", 2.6)
	await get_tree().create_timer(2.0).timeout
	for j in 3:
		sfx("thud", team_pos + Vector3(0, 0.5, 0), 6.0)
		make_noise(team_pos, 38.0)
		await get_tree().create_timer(1.5).timeout


var plan_gate := 0
var plan_prep := "none"
var gate_name := "南門"
var gate_yaw := 0.0
var plan_root: ColorRect
var plan_btns := {}
var plan_map: Control


func _gate_pos(i: int) -> Vector3:
	if role != "sniper":
		return BIG + [Vector3(0.0, 0.1, 17.5), Vector3(-25.0, -BFL + 0.1, 3.0), Vector3(0.0, BFL * 2 + 0.1, -17.5)][i]
	if i == 1:
		return Vector3(line_c(0) + 1.5, 0.1, line_c(3))
	if i == 2:
		return Vector3(line_c(3), 0.1, line_c(0) + 1.5)
	return Vector3(line_c(2), 0.1, line_c(5) - 1.5)


func _dir_word(from: Vector3, to: Vector3) -> String:
	var a := atan2(to.x - from.x, -(to.z - from.z))
	return COMPASS[posmod(roundi(a / (PI / 4.0)), 8)]


# ---------- 字幕（無線・会話） ----------
func say(who: String, text: String, dur := 3.4) -> void:
	sub_queue.append([who, text, dur])


func _sub_now(who: String, text: String, dur: float) -> void:
	sub_queue.clear()
	sub_label.text = "%s：%s" % [who, text]
	sub_label.visible = true
	sub_t = dur


# ---------- 選択肢 ----------
func menu_active() -> bool:
	return menu.size() > 0


func open_menu(title: String, opts: Array, cb: Callable) -> void:
	menu_title = title
	menu = opts
	menu_cb = cb


func menu_pick(i: int) -> bool:
	if i < 0 or i >= menu.size():
		return false
	var cb := menu_cb
	menu = []
	cb.call(i)
	return true


func _ops_input(e: InputEvent) -> bool:
	if not (e is InputEventKey and e.pressed and not e.echo):
		return false
	var kc: int = e.physical_keycode
	if cam_view >= 0:
		if kc == int(keys["order"]):
			_exit_view()
			return true
		return false
	if menu_active():
		if kc >= KEY_1 and kc <= KEY_4:
			menu_pick(kc - KEY_1)
			return true
		if phase == "play" and (kc == int(keys["order"]) or kc == int(keys["radio"])):
			menu = []
			return true
		return false
	if phase == "tokyo" and dlg_i >= 0 and (kc == int(keys["interact"]) or kc == KEY_ENTER):
		dlg_t = 0.0
		return true
	if phase != "play":
		return false
	if kc == int(keys["order"]):
		if target.is_empty():
			say(OP, "何を指してる。カメラか街灯か、地面を見ろ。", 2.6)
		elif target["kind"] == "cam":
			open_menu("指令 ─ カメラ", ["止める（60秒）", "映像を見る"], _order.bind(target.duplicate()))
		elif target["kind"] == "guard":
			_team_snipe(target["g"])
		elif target["kind"] == "beam":
			open_menu("指令 ─ 赤外線センサー", ["止める（60秒）"], _order.bind(target.duplicate()))
		elif target["kind"] == "lamp":
			open_menu("指令 ─ 街灯", ["消す（45秒）"], _order.bind(target.duplicate()))
		else:
			open_menu("指令 ─ この地点", ["ここで物音を立てる"], _order.bind(target.duplicate()))
		return true
	if kc == int(keys["radio"]):
		open_menu("無線", ["状況は", "次はどこだ", "近くの敵は", "陽動を頼む（残り %d）" % team_left] if team_role == "decoy" else ["状況は", "次はどこだ", "近くの敵は"], _talk)
		return true
	return false


# ---------- 指令 ----------
func _order(i: int, t: Dictionary) -> void:
	if op_cd > 0.0:
		say(OP, "まだ前の作業中だ。待て。", 2.4)
		return
	var T := get_tree()
	if t["kind"] == "cam":
		var idx: int = t["idx"]
		if i == 0:
			say(OP, "了解。カメラに入る。数秒くれ。")
			op_cd = 12.0
			T.create_timer(4.0).timeout.connect(func():
				cams[idx]["off"] = 60.0
				say(OP, "止めた。六十秒だ。"))
		else:
			say(OP, "映像を回す。", 2.0)
			op_cd = 6.0
			T.create_timer(2.0).timeout.connect(func(): _enter_view(idx))
	elif t["kind"] == "beam":
		var bi: int = t["idx"]
		say(OP, "受光側をごまかす。数秒くれ。")
		op_cd = 10.0
		T.create_timer(3.5).timeout.connect(func():
			beams[bi]["off"] = 60.0
			say(OP, "止めた。六十秒、通れる。"))
	elif t["kind"] == "lamp":
		var li: int = t["idx"]
		say(OP, "その街灯だな。落とす。")
		op_cd = 10.0
		T.create_timer(3.0).timeout.connect(func():
			lamp_nodes[li]["off"] = 45.0
			say(OP, "消えた。四十五秒。"))
	else:
		var p: Vector3 = t["p"]
		say(OP, "そこで音を出す。目を離すな。")
		op_cd = 10.0
		T.create_timer(3.0).timeout.connect(func():
			sfx("thud", p + Vector3(0, 0.3, 0), 2.0)
			sfx("click", p + Vector3(0, 0.3, 0), 4.0)
			make_noise(p, 18.0))


func _talk(i: int) -> String:
	if i == 3:
		_team_decoy()
		return ""
	var pp: Vector3 = player.global_position
	var s := ""
	if i == 0:
		var alive := 0
		var alerted := 0
		for g in guards:
			if g.state != 3:
				alive += 1
				if g.state == 2:
					alerted += 1
		s = "見張りは残り %d 人。" % alive
		if alerted > 0:
			s += "%d 人がお前を追ってる。射線を切れ。" % alerted
		elif caution:
			s += "警戒が上がってる。さっきより見つかりやすい。"
		else:
			s += "まだ気づかれていない。"
	elif i == 1:
		var best := -1
		var bd := 1e9
		for k in 3:
			if not got[k] and pp.distance_to(intel[k]) < bd:
				bd = pp.distance_to(intel[k])
				best = k
		if best < 0 and not rescued:
			s = "三階、南西の留置室だ。%s、およそ %d メートル。いまお前は%s。" % [_dir_word(pp, hold_pos), int(round(pp.distance_to(hold_pos) / 10.0)) * 10, floor_name(pp.y)]
		elif best < 0:
			s = "澪さんを連れて%sへ戻れ。%s、およそ %d メートル。" % [gate_name, _dir_word(pp, start), int(round(pp.distance_to(start) / 10.0)) * 10]
		else:
			s = "%s。%s、およそ %d メートル。机の上だ。" % [IN_PLACE[best], _dir_word(pp, intel[best]), int(round(bd / 10.0)) * 10]
	else:
		var n := 0
		var near = null
		var nd := 1e9
		for g in guards:
			if g.state == 3:
				continue
			var d: float = pp.distance_to(g.global_position)
			if d < 45.0:
				n += 1
			if d < nd:
				nd = d
				near = g
		if near == null:
			s = "誰も残っていない。"
		elif n == 0:
			s = "近くにはいない。一番近いのは%s、%d メートル。" % [_dir_word(pp, near.global_position), int(nd)]
		else:
			s = "近くに %d 人。一番近いのは%s、%d メートル。" % [n, _dir_word(pp, near.global_position), int(nd)]
	say(OP, s, 4.2)
	return s


# ---------- 監視カメラ ----------
func _add_cam(pos: Vector3, look: Vector3, kind := "fixed", ceil := false) -> void:
	if ceil:
		box(pos + Vector3(0, 0.22, 0), Vector3(0.07, 0.36, 0.07), M["rust"], false)      # 天井からの腕
	else:
		cyl(Vector3(pos.x, pos.y / 2 - 0.1, pos.z), 0.05, 0.07, pos.y - 0.2, M["rust"])
	var n := Node3D.new()
	n.position = pos
	add_child(n)
	var hd := Node3D.new()
	hd.rotation.x = -0.42
	n.add_child(hd)
	box(Vector3(0, 0, -0.05), Vector3(0.16, 0.13, 0.36), flat_mat(Color(0.72, 0.72, 0.7), 0.5), false, hd)
	var led := box(Vector3(0.05, 0.035, -0.235), Vector3(0.03, 0.03, 0.02), _glow(Color(1, 0.1, 0.05), 9.0), false, hd)
	var sl := SpotLight3D.new()
	sl.light_color = Color(1.0, 0.18, 0.12)
	# 赤外線の照射は目に見えない。レンズ周りの赤い点と、ごく薄い光だけ残す
	sl.light_energy = 0.3
	sl.spot_range = 22.0 if kind == "fixed" else 45.0
	sl.spot_angle = 43.0 if kind == "fixed" else 17.0
	sl.light_volumetric_fog_energy = 0.5
	if kind == "ptz":
		var dome := MeshInstance3D.new()
		var dm := SphereMesh.new()
		dm.radius = 0.17
		dm.height = 0.34
		dm.material = flat_mat(Color(0.08, 0.08, 0.09), 0.15)
		dome.mesh = dm
		dome.position = Vector3(0, -0.02, 0)
		n.add_child(dome)
	hd.add_child(sl)
	if ceil:
		# 屋内のカメラは見て分かるように：レンズのまわりが赤く光り、壁と床に赤い光が落ちる
		box(Vector3(0, 0, -0.24), Vector3(0.12, 0.1, 0.02), _glow(Color(1, 0.08, 0.04), 6.0), false, hd).name = "ring"
		sl.light_energy = 2.2
		sl.shadow_enabled = true
		sl.spot_range = 14.0 if kind == "fixed" else 24.0
		var rg := OmniLight3D.new()
		rg.light_color = Color(1.0, 0.1, 0.06)
		rg.light_energy = 0.5
		rg.omni_range = 2.2
		rg.position = Vector3(0, 0, -0.3)
		led.add_child(rg)
	var vc := Camera3D.new()
	vc.fov = 62.0
	vc.position = Vector3(0, 0, -0.3)
	hd.add_child(vc)
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	body.set_meta("cam", cams.size())
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.3, 0.3, 0.45)
	cs.shape = sh
	body.add_child(cs)
	n.add_child(body)
	cams.append({"n": n, "hd": hd, "led": led, "sl": sl, "vc": vc, "pos": pos,
		"base": atan2(-(look.x - pos.x), -(look.z - pos.z)), "off": 0.0, "dead": false, "seen": 0.0, "cool": 0.0, "kind": kind,
		"range": (14.0 if ceil else 22.0) if kind == "fixed" else (24.0 if ceil else 45.0), "half": 0.75 if kind == "fixed" else 0.3, "yaw": 0.0})


func _cams_build() -> void:
	for c in intel:
		_add_cam(c + Vector3(-11, 4.2, -11), c)
		_add_cam(c + Vector3(11, 4.2, 11), c, "ptz")
	for nd in [Vector2i(2, 3), Vector2i(3, 1), Vector2i(1, 2)]:
		var p := node_pos(nd)
		_add_cam(p + Vector3(-3.6, 4.2, 3.6), p + Vector3(6, 0, -6))


func cam_shot(i: int) -> void:
	var c: Dictionary = cams[i]
	if c["dead"]:
		return
	c["dead"] = true
	c["led"].visible = false
	c["sl"].visible = false
	if c["hd"].has_node("ring"):
		c["hd"].get_node("ring").visible = false
	# 首が折れて垂れ下がり、少し揺れて止まる
	var hd: Node3D = c["hd"]
	var tw := hd.create_tween()
	tw.tween_property(hd, "rotation:x", -1.35, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(hd, "rotation:x", -1.05, 0.22)
	tw.tween_property(hd, "rotation:x", -1.25, 0.3)
	tw.tween_property(hd, "rotation:x", -1.2, 0.4)
	_cam_break_fx(c["pos"])
	sfx("thud", c["pos"], 2.0)
	make_noise(c["pos"], 16.0)
	say(OP, "カメラを壊したな。音で寄ってくるぞ。", 3.0)


func _enter_view(i: int) -> void:
	if phase != "play" or cams[i]["dead"]:
		return
	cam_view = i
	cams[i]["vc"].current = true
	player.active = false
	view_rect.visible = true


func _exit_view() -> void:
	if cam_view < 0:
		return
	cam_view = -1
	player.cam.current = true
	view_rect.visible = false
	if phase == "play":
		player.active = true


var board: Control


func _board_ui() -> void:
	board = Control.new()
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.visible = false
	overlay.add_child(board)
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board.draw.connect(_board_draw)


func _pic(c: Control, at: Vector2, kind: String, col: Color) -> void:
	match kind:
		"sneak":   # しゃがんだ人
			c.draw_circle(at + Vector2(6, -14), 6.0, col)
			c.draw_line(at + Vector2(4, -8), at + Vector2(-8, 4), col, 4.0)
			c.draw_line(at + Vector2(-8, 4), at + Vector2(2, 14), col, 4.0)
			c.draw_line(at + Vector2(2, 14), at + Vector2(-10, 20), col, 4.0)
			c.draw_line(at + Vector2(0, -2), at + Vector2(14, 4), col, 3.0)
		"paper":   # 記録
			c.draw_rect(Rect2(at + Vector2(-12, -18), Vector2(24, 34)), col, false, 2.5)
			for k in 4:
				c.draw_line(at + Vector2(-7, -10 + k * 7), at + Vector2(7, -10 + k * 7), col, 2.0)
		"door":
			c.draw_rect(Rect2(at + Vector2(-11, -17), Vector2(22, 34)), col, false, 2.0)
			c.draw_circle(at + Vector2(6, 2), 2.0, col)
		"stairs":
			for si in 4:
				c.draw_line(at + Vector2(-16 + si * 8, 14 - si * 8), at + Vector2(-8 + si * 8, 14 - si * 8), col, 2.0)
				c.draw_line(at + Vector2(-8 + si * 8, 14 - si * 8), at + Vector2(-8 + si * 8, 6 - si * 8), col, 2.0)
		"tent":    # 天幕
			c.draw_polyline(PackedVector2Array([at + Vector2(-20, 14), at + Vector2(0, -18), at + Vector2(20, 14), at + Vector2(-20, 14)]), col, 2.5)
			c.draw_line(at + Vector2(0, -18), at + Vector2(0, 14), col, 2.0)
			c.draw_circle(at + Vector2(0, 4), 4.0, col)
		"car":     # 車
			c.draw_rect(Rect2(at + Vector2(-22, -2), Vector2(44, 12)), col, false, 2.5)
			c.draw_polyline(PackedVector2Array([at + Vector2(-12, -2), at + Vector2(-6, -14), at + Vector2(10, -14), at + Vector2(16, -2)]), col, 2.5)
			c.draw_circle(at + Vector2(-12, 12), 5.0, col)
			c.draw_circle(at + Vector2(12, 12), 5.0, col)
		"cam":     # 固定カメラ：扇形の視界
			c.draw_rect(Rect2(at + Vector2(-14, -10), Vector2(14, 9)), col)
			c.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -6), at + Vector2(22, -14), at + Vector2(22, 10)]), Color(col.r, col.g, col.b, 0.3))
		"ptz":     # 首振りカメラ
			c.draw_circle(at + Vector2(-8, -6), 7.0, col)
			c.draw_colored_polygon(PackedVector2Array([at + Vector2(-8, -6), at + Vector2(22, -10), at + Vector2(22, -2)]), Color(col.r, col.g, col.b, 0.35))
			c.draw_arc(at + Vector2(-8, -6), 14.0, -0.9, 0.9, 10, col, 1.5)
		"beam":    # 赤外線センサー
			c.draw_rect(Rect2(at + Vector2(-20, -14), Vector2(4, 26)), col)
			c.draw_rect(Rect2(at + Vector2(16, -14), Vector2(4, 26)), col)
			for k in 3:
				c.draw_dashed_line(at + Vector2(-16, -9 + k * 8), at + Vector2(16, -9 + k * 8), Color(0.95, 0.3, 0.25), 1.5, 4.0)
		"light":   # 人感投光器
			c.draw_rect(Rect2(at + Vector2(-8, -16), Vector2(16, 8)), col)
			c.draw_colored_polygon(PackedVector2Array([at + Vector2(-8, -8), at + Vector2(8, -8), at + Vector2(20, 14), at + Vector2(-20, 14)]), Color(1.0, 0.95, 0.6, 0.3))
		"scope":   # 照準
			c.draw_arc(at, 16.0, 0.0, TAU, 28, col, 2.5)
			c.draw_line(at + Vector2(-22, 0), at + Vector2(22, 0), col, 1.5)
			c.draw_line(at + Vector2(0, -22), at + Vector2(0, 22), col, 1.5)


# 搬入棟の立体図：四枚の階を縦に離して重ね、ゆっくり回す
func _board_in(c: Control, mo: Vector2, ms: float, ang: float) -> void:
	var f2 := _font()
	var ca := cos(ang)
	var sa := sin(ang)
	var kk := ms / 78.0
	var ctr := mo + Vector2(ms * 0.5, ms * 0.6)
	var pr := func(p: Vector3) -> Vector2:
		return ctr + Vector2((p.x * ca - p.z * sa) * kk, (p.x * sa + p.z * ca) * kk * 0.5 - p.y * kk * 2.6)
	c.draw_rect(Rect2(mo + Vector2(4, 4), Vector2(ms - 8, 20)), Color(0.02, 0.035, 0.04))
	cy_tag(c, mo + Vector2(8, 16), "3D-RECON // CARGO BLOCK // 4 LEVELS // ROT %03d" % int(wrapf(rad_to_deg(ang), 0.0, 360.0)), CYAN, 11)
	for lv in range(-1, 3):
		var y: float = lv * BFL
		var plate := PackedVector2Array()
		for cr in [Vector3(-28, y, -20), Vector3(28, y, -20), Vector3(28, y, 20), Vector3(-28, y, 20)]:
			plate.append(pr.call(cr))
		c.draw_colored_polygon(plate, Color(0.03, 0.09, 0.1, 0.82))
		for rm in in_rooms:
			if int(rm["lv"]) != lv:
				continue
			var q := PackedVector2Array()
			for cr in [Vector3(rm["x0"], y, rm["z0"]), Vector3(rm["x1"], y, rm["z0"]), Vector3(rm["x1"], y, rm["z1"]), Vector3(rm["x0"], y, rm["z1"])]:
				q.append(pr.call(cr))
			if rm["kind"] == "stair":
				c.draw_colored_polygon(q, Color(0.24, 0.2, 0.12, 0.9))
			for e in 4:
				c.draw_line(q[e], q[(e + 1) % 4], Color(CYAN.r, CYAN.g, CYAN.b, 0.45), 1.0)
		if lv >= 1:
			var hole := PackedVector2Array()
			for cr in [Vector3(-8, y, -6), Vector3(8, y, -6), Vector3(8, y, 6), Vector3(-8, y, 6)]:
				hole.append(pr.call(cr))
			c.draw_colored_polygon(hole, Color(0.0, 0.0, 0.0, 0.85))
		for e in 4:
			c.draw_line(plate[e], plate[(e + 1) % 4], Color(CYAN.r, CYAN.g, CYAN.b, 0.9), 1.4)
		c.draw_string(f2, pr.call(Vector3(-28, y, 20)) + Vector2(-34, 6), ["B1", "1F", "2F", "3F"][lv + 1], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, CYAN)
		# 階段：上の階へつなぐ線
		if lv < 2:
			for sp in [Vector3(-26.85, y, -13.0), Vector3(26.85, y, 13.0)]:
				c.draw_line(pr.call(sp), pr.call(sp + Vector3(0, BFL, 0)), SAND, 2.0)
		if lv == 0:
			c.draw_line(pr.call(Vector3(-7.0, 0, -5.2)), pr.call(Vector3(0.8, BFL, -5.2)), SAND, 2.0)
	for i in 3:
		var ip: Vector2 = pr.call(intel[i] - BIG)
		c.draw_rect(Rect2(ip - Vector2(5, 7), Vector2(10, 14)), SAND, false, 1.5)
		c.draw_string(f2, ip + Vector2(9, 5), "帳簿", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, SAND)
	for ci in range(in_cam0, cams.size()):
		c.draw_circle(pr.call(cams[ci]["pos"] - BIG), 3.5, Color(0.95, 0.25, 0.2))
	for bi in range(in_beam0, beams.size()):
		c.draw_line(pr.call(beams[bi]["a"] - BIG), pr.call(beams[bi]["b"] - BIG), Color(0.98, 0.6, 0.2), 3.0)
	var sp2: Vector2 = pr.call(_gate_pos(plan_gate) - BIG)
	var hp2: Vector2 = pr.call(hold_pos - BIG)
	var run := fmod(Time.get_ticks_msec() / 1000.0 * 0.25, 1.0)
	c.draw_dashed_line(sp2, hp2, Color(0.5, 0.9, 0.6), 2.0, 8.0)
	c.draw_circle(sp2.lerp(hp2, run), 3.5, Color(0.5, 0.9, 0.6))
	for it in [[sp2, SAND, "入"], [hp2, RED, "★"]]:
		c.draw_circle(it[0], 13.0, Color(0.03, 0.03, 0.03))
		c.draw_arc(it[0], 13.0, 0.0, TAU, 24, it[1], 2.0)
		c.draw_string(f2, (it[0] as Vector2) + Vector2(-15, 6), it[2], HORIZONTAL_ALIGNMENT_CENTER, 30, 15, Color(0.93, 0.9, 0.84))
	c.draw_string(f2, mo + Vector2(0, ms + 24), "★ 澪のいる留置室（三階 南西）　砂色＝階段　真ん中の黒＝吹き抜け　□＝帳簿（任意）　赤い点＝カメラ　橙＝赤外線", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.7, 0.68, 0.62))


# 作戦を決める画面の見取り図：四つの階を並べる
func _plan_in() -> void:
	var f := _font()
	plan_map.draw_rect(Rect2(0, 0, 460, 460), Color(0.075, 0.07, 0.06))
	var k := 3.7
	for lv in range(-1, 3):
		var idx := lv + 1
		var o := Vector2(12 + (idx % 2) * 226, 30 + (1 - idx / 2) * 222) + Vector2(28, 20) * k
		plan_map.draw_rect(Rect2(o - Vector2(28, 20) * k, Vector2(56, 40) * k), Color(0.13, 0.125, 0.11))
		for rm in in_rooms:
			if int(rm["lv"]) != lv:
				continue
			var r := Rect2(o + Vector2(rm["x0"], rm["z0"]) * k, Vector2(float(rm["x1"]) - float(rm["x0"]), float(rm["z1"]) - float(rm["z0"])) * k)
			if rm["kind"] == "stair":
				plan_map.draw_rect(r, Color(0.36, 0.29, 0.16))
			plan_map.draw_rect(r, Color(0.3, 0.27, 0.2), false, 1.0)
		if lv >= 1:
			plan_map.draw_rect(Rect2(o + Vector2(-8, -6) * k, Vector2(16, 12) * k), Color(0.03, 0.03, 0.03))
		plan_map.draw_rect(Rect2(o - Vector2(28, 20) * k, Vector2(56, 40) * k), Color(0.45, 0.4, 0.3), false, 2.0)
		plan_map.draw_string(f, o + Vector2(-28 * k, -20 * k - 6), ["地下", "一階", "二階", "三階"][idx], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.85, 0.82, 0.72))
		for i in 3:
			if absf(intel[i].y - lv * BFL) < 1.0:
				var ip := o + Vector2(intel[i].x - BIG.x, intel[i].z - BIG.z) * k
				plan_map.draw_rect(Rect2(ip - Vector2(4, 5), Vector2(8, 10)), Color(0.95, 0.9, 0.75), false, 1.5)
		for ci in range(in_cam0, cams.size()):
			var cp3: Vector3 = cams[ci]["pos"] - BIG
			if cp3.y > lv * BFL and cp3.y < (lv + 1) * BFL:
				plan_map.draw_circle(o + Vector2(cp3.x, cp3.z) * k, 3.5, Color(0.95, 0.2, 0.15))
		for bi in range(in_beam0, beams.size()):
			var ba: Vector3 = beams[bi]["a"] - BIG
			var bb: Vector3 = beams[bi]["b"] - BIG
			if absf(ba.y - lv * BFL) < 1.0:
				plan_map.draw_line(o + Vector2(ba.x, ba.z) * k, o + Vector2(bb.x, bb.z) * k, Color(0.98, 0.6, 0.2), 3.0)
		if absf(hold_pos.y - lv * BFL) < 1.0:
			plan_map.draw_string(f, o + Vector2(hold_pos.x - BIG.x, hold_pos.z - BIG.z) * k + Vector2(-7, 6), "★", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.95, 0.3, 0.25))
		for i in 3:
			var g := _gate_pos(i)
			if absf(g.y - 0.1 - lv * BFL) < 1.0:
				var gp := o + Vector2(g.x - BIG.x, g.z - BIG.z) * k
				var sel := plan_gate == i
				plan_map.draw_circle(gp, 7.0 if sel else 4.5, Color(1.0, 0.85, 0.3) if sel else Color(0.5, 0.5, 0.48))
				plan_map.draw_string(f, gp + Vector2(10, 4), GATE_NAMES[i].substr(0, 3), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.9, 0.5) if sel else Color(0.6, 0.6, 0.58))
	plan_map.draw_string(f, Vector2(214, 16), "北", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.6, 0.6, 0.58))


func _board_draw() -> void:
	_role_sync()
	var c := board
	var sz := c.size
	var f := title_font()
	var f2 := _font()
	var ink := Color(0.93, 0.9, 0.84)
	c.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.03, 0.028, 0.026))
	c.draw_rect(Rect2(70, 44, 6, 46), RED)
	cy_tag(c, Vector2(92, 104), "OP-YAIN // TARGET: MIO // STATUS: GO", CYAN, 12)
	c.draw_string(f, Vector2(92, 80), "作戦の概要", HORIZONTAL_ALIGNMENT_LEFT, -1, 38, ink)
	c.draw_string(f2, Vector2(330, 78), "狙撃手として、潜入する久我を街の外の岩山から守る" if role == "sniper" else "ひとりで入り、澪を連れて出る", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, SAND)
	# --- 左：街の立体図。線で組んだ模型がゆっくり回る ---
	var ms := minf(sz.y - 250.0, sz.x * 0.42)
	var mo := Vector2(80, 120)
	c.draw_rect(Rect2(mo, Vector2(ms, ms)), Color(0.02, 0.035, 0.04))
	cy_corners(c, Rect2(mo - Vector2(6, 6), Vector2(ms + 12, ms + 12)), CYAN, 18.0)
	var ang := Time.get_ticks_msec() / 1000.0 * 0.12 + 0.6
	var ca := cos(ang)
	var sa := sin(ang)
	var kk := ms / 205.0
	var ctr := mo + Vector2(ms * 0.5, ms * 0.56)
	var pr := func(p: Vector3) -> Vector2:
		return ctr + Vector2((p.x * ca - p.z * sa) * kk, (p.x * sa + p.z * ca) * kk * 0.5 - p.y * kk * 1.25)
	var depth := func(p: Vector3) -> float:
		return p.x * sa + p.z * ca
	cy_tag(c, mo + Vector2(8, 16), "3D-RECON // KARAZAF CARAVAN BASE // ROT %03d" % int(wrapf(rad_to_deg(ang), 0.0, 360.0)), CYAN, 11)
	if role != "sniper":
		_board_in(c, mo, ms, ang)
	else:
		# 地面の格子
		for gi in range(-3, 4):
			var gv := gi * 32.0
			c.draw_line(pr.call(Vector3(gv, 0, -96)), pr.call(Vector3(gv, 0, 96)), Color(CYAN.r, CYAN.g, CYAN.b, 0.1), 1.0)
			c.draw_line(pr.call(Vector3(-96, 0, gv)), pr.call(Vector3(96, 0, gv)), Color(CYAN.r, CYAN.g, CYAN.b, 0.1), 1.0)
		# 広場
		for pi in PLAZAS.size():
			var pc := Vector3(block_c(PLAZAS[pi].x), 0, block_c(PLAZAS[pi].y))
			var quad := PackedVector2Array()
			for cr in [Vector3(-11, 0, -11), Vector3(11, 0, -11), Vector3(11, 0, 11), Vector3(-11, 0, 11)]:
				quad.append(pr.call(pc + cr))
			c.draw_colored_polygon(quad, Color(SAND.r, SAND.g, SAND.b, 0.16))
		# 建物：奥から順に
		var order: Array = roofs.duplicate()
		order.sort_custom(func(r1, r2): return depth.call(Vector3(r1["x"], 0, r1["z"])) < depth.call(Vector3(r2["x"], 0, r2["z"])))
		for rf in order:
			var hw: float = float(rf["w"]) * 0.5
			var hd: float = float(rf["d"]) * 0.5
			var h: float = rf["h"]
			var base := Vector3(rf["x"], 0, rf["z"])
			var top := PackedVector2Array()
			var bot := PackedVector2Array()
			for cr in [Vector3(-hw, 0, -hd), Vector3(hw, 0, -hd), Vector3(hw, 0, hd), Vector3(-hw, 0, hd)]:
				bot.append(pr.call(base + cr))
				top.append(pr.call(base + cr + Vector3(0, h, 0)))
			# 手前の二面を薄く塗って、奥の線を隠す
			for e in 4:
				var n2 := [Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)][e] as Vector3
				if depth.call(n2) > 0.0:
					c.draw_colored_polygon(PackedVector2Array([bot[e], bot[(e + 1) % 4], top[(e + 1) % 4], top[e]]), Color(0.03, 0.09, 0.1, 0.92))
			var enter: bool = absf(float(rf["h"]) - 7.0) < 0.01 and absf(float(rf["w"]) - 20.6) < 0.01
			var ishq: bool = enter and Vector2(float(rf["x"]) - comp_c.x, float(rf["z"]) - comp_c.z).length() < 1.0
			c.draw_colored_polygon(top, Color(0.3, 0.07, 0.06, 0.95) if ishq else (Color(0.24, 0.2, 0.12, 0.95) if enter else Color(0.06, 0.2, 0.22, 0.95)))
			for e in 4:
				c.draw_line(top[e], top[(e + 1) % 4], Color(CYAN.r, CYAN.g, CYAN.b, 0.85), 1.2)
				c.draw_line(bot[e], top[e], Color(CYAN.r, CYAN.g, CYAN.b, 0.35), 1.0)
		# 相手の備え：カメラ（赤）、赤外線センサー（橙）
		for cm in cams:
			var cp2: Vector2 = pr.call(cm["pos"])
			c.draw_line(pr.call(Vector3(cm["pos"].x, 0, cm["pos"].z)), cp2, Color(0.95, 0.3, 0.25, 0.5), 1.0)
			c.draw_circle(cp2, 3.0, Color(0.95, 0.3, 0.25))
		for bm2 in beams:
			c.draw_line(pr.call(bm2["a"] + Vector3(0, 0.6, 0)), pr.call(bm2["b"] + Vector3(0, 0.6, 0)), Color(0.98, 0.6, 0.2), 2.0)
		# 道順と目印
		var pts: Array = [start if start != Vector3.ZERO else Vector3(line_c(2), 0, line_c(5))]
		pts.append(hold_pos)
		pts.append(pts[0])
		var names := ["門", "★", ""]
		for i in 3:
			var ip2: Vector2 = pr.call(Vector3(intel[i].x, 0.5, intel[i].z))
			c.draw_rect(Rect2(ip2 - Vector2(6, 8), Vector2(12, 16)), SAND, false, 1.5)
			c.draw_string(f2, ip2 + Vector2(10, 5), "帳簿", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, SAND)
		var run := fmod(Time.get_ticks_msec() / 1000.0 * 0.25, 1.0)
		for i in pts.size() - 1:
			var col2 := SAND if i < 1 else Color(0.5, 0.9, 0.6)
			var pa2: Vector2 = pr.call(Vector3(pts[i].x, 0.3, pts[i].z))
			var pb2: Vector2 = pr.call(Vector3(pts[i + 1].x, 0.3, pts[i + 1].z))
			c.draw_dashed_line(pa2, pb2, col2, 2.0, 8.0)
			c.draw_circle(pa2.lerp(pb2, run), 3.5, col2)
		for i in 2:
			var g0: Vector2 = pr.call(Vector3(pts[i].x, 0, pts[i].z))
			var g1: Vector2 = pr.call(Vector3(pts[i].x, 22, pts[i].z))
			var mc2 := RED if i == 1 else SAND
			c.draw_line(g0, g1, Color(mc2.r, mc2.g, mc2.b, 0.7), 1.5)
			c.draw_circle(g1, 14.0, Color(0.03, 0.03, 0.03))
			c.draw_arc(g1, 14.0, 0.0, TAU, 24, mc2, 2.0)
			c.draw_string(f2, g1 + Vector2(-15, 6), names[i], HORIZONTAL_ALIGNMENT_CENTER, 30, 16, ink)
		if role == "sniper":
			var tw2: Vector2 = pr.call(OW_PERCH)
			_pic(c, tw2, "scope", Color(0.5, 0.9, 0.6))
			c.draw_string(f2, tw2 + Vector2(24, 5), "持ち場（東の岩山）", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.5, 0.9, 0.6))
		c.draw_string(f2, mo + Vector2(0, ms + 24), "★ 澪のいる詰所　砂色の屋根＝中を通り抜けられる建物　緑＝帰り道　赤い点＝カメラ　橙＝赤外線センサー", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, SAND)
	# --- 右：四つの段階 ---
	var rx := mo.x + ms + 60.0
	var cw := sz.x - rx - 80.0
	var steps: Array = [
		["sneak", "一　潜入", "場所は判明済み。この一棟の中に四つの階がある。廊下は見張りが行き来する。"],
		["door", "二　侵入", "しゃがんで開けると細く開いてのぞける。扉の前で止まれば気配が分かる。くさびで扉を塞げる。"],
		["stairs", "三　確保", "階段は北西と南東。広間の階段は二階の回廊へ。三階の南西の部屋で縄を切る。"],
		["car", "四　離脱", "入ってきた口へ戻る。確保から少しすると、空の部屋に気づかれる。"],
	]
	if role == "sniper":
		steps = [
			["scope", "一　見守る", "右クリックで照準を覗く。緑の印が久我。"],
			["sneak", "二　指示を待つ", "技官が「何時の方向、何メートル」と言う。赤い枠がその相手。"],
			["paper", "三　撃つのは最後の手", "枠の下の線が伸びきる前に撃つ。指示のない相手は撃たない。"],
			["car", "四　離脱まで", "久我と澪が門を出れば終わり。撃たずに済めば、それが一番いい。"],
		]
	for i in 4:
		var y := 120.0 + i * 92.0
		c.draw_rect(Rect2(rx, y, cw, 80), Color(0.08, 0.075, 0.07))
		c.draw_rect(Rect2(rx, y, 4, 80), RED)
		_pic(c, Vector2(rx + 48, y + 42), steps[i][0], ink)
		c.draw_string(f, Vector2(rx + 96, y + 32), steps[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, ink)
		c.draw_string(f2, Vector2(rx + 96, y + 60), steps[i][2], HORIZONTAL_ALIGNMENT_LEFT, cw - 110, 15, SAND)
	# --- 右下：相手の備え ---
	var ly := 120.0 + 4 * 92.0 + 14.0
	c.draw_string(f, Vector2(rx, ly + 16), "相手の備え", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, ink)
	var dev: Array = [
		["cam", "固定カメラ", "広く近くを見る。真下と横は死角"],
		["ptz", "首振りカメラ", "遠くまで見るが、一方向ずつ"],
		["beam", "赤外線センサー", "柱の間を通ると鳴る。暗視で見える"],
		["light", "人感投光器", "速く動くと点く。ゆっくりなら点かない"],
	]
	for i in 4:
		var x := rx + (i % 2) * (cw * 0.5)
		var y2 := ly + 34.0 + (i / 2) * 58.0
		_pic(c, Vector2(x + 26, y2 + 22), dev[i][0], SAND)
		c.draw_string(f2, Vector2(x + 60, y2 + 18), dev[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, ink)
		c.draw_string(f2, Vector2(x + 60, y2 + 40), dev[i][2], HORIZONTAL_ALIGNMENT_LEFT, cw * 0.5 - 66, 13, Color(0.7, 0.68, 0.63))
	c.draw_string(f2, Vector2(0, sz.y - 34), "（クリックで出発）", HORIZONTAL_ALIGNMENT_CENTER, sz.x, 17, SAND)


func _ops_ui() -> void:
	_board_ui()
	_tools_ui()
	view_rect = ColorRect.new()
	view_rect.color = Color(0.1, 0.5, 0.2, 0.09)
	view_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	view_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view_rect.visible = false
	hud_root.add_child(view_rect)
	hud_root.move_child(view_rect, 0)
	sub_label = _label(hud_root, 21, Color(0.96, 0.94, 0.86, 0.95))
	sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	sub_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub_label.offset_bottom = -36
	sub_label.offset_left = 200
	sub_label.offset_right = -200
	sub_label.visible = false
	hud_root.move_child(sub_label, hud_root.get_child_count() - 3)


func _ops_tick(dt: float) -> void:
	# 字幕
	if sub_t > 0.0:
		sub_t -= dt
		if sub_t <= 0.0:
			sub_label.visible = false
	if sub_t <= 0.0 and sub_queue.size() > 0 and (phase == "play" or phase == "tokyo"):
		var s: Array = sub_queue.pop_front()
		sub_label.text = "%s：%s" % [s[0], s[1]]
		sub_label.visible = true
		sub_t = s[2]
		sfx("click", null, -16.0)
	if phase != "play" and phase != "tokyo":
		sub_label.visible = false
	# 連絡員との会話
	if dlg_i >= 0 and not menu_active():
		dlg_t -= dt
		if dlg_t <= 0.0:
			dlg_i += 1
			if dlg_i >= DLG.size():
				dlg_i = -1
				_open_loadout()
			else:
				_dlg_show()
	# 街灯
	for ln in lamp_nodes:
		if float(ln["off"]) > 0.0:
			ln["off"] = float(ln["off"]) - dt
		ln["l"].visible = float(ln["off"]) <= 0.0
		ln["b"].visible = float(ln["off"]) <= 0.0
	if phase == "play":
		op_cd = maxf(0.0, op_cd - dt)
		_cams_tick(dt)
		_sensors_tick(dt)
		_probe_tick(dt)
		grace_t = maxf(0.0, grace_t - dt)
		_key_tick()
		if player.hp < 50.0 and not low_warned:
			low_warned = true
			say(OP, "出血がひどい。隠れて手当てしろ。")
		target_t -= dt
		if target_t <= 0.0 and cam_view < 0 and not menu_active():
			target_t = 0.15
			_find_target()
	# 選択肢と案内
	if menu_active():
		var t := menu_title + ("\n" if menu_title != "" else "")
		for i in menu.size():
			t += "%d %s　　" % [i + 1, menu[i]]
		if phase == "play":
			t += "F やめる"
		prompt_label.text = t
	elif probe_on:
		prompt_label.text = "小型カメラ%s　　マウスで向きを変える　　%s 戻す　　映った見張り %d 人" % ["（扉の下）" if probe_door else "", OS.get_keycode_string(int(keys.get("probe", KEY_C))), probe_seen]
	elif cam_view >= 0:
		prompt_label.text = "監視カメラの映像　　F 戻る"
	elif phase == "play" and prompt_label.text == "" and not target.is_empty() and target["kind"] != "point":
		prompt_label.text = kn("order") + "　指令（%s）" % ("カメラ" if target["kind"] == "cam" else ("見張りを狙撃" if target["kind"] == "guard" else ("赤外線センサー" if target["kind"] == "beam" else "街灯")))


func _find_target() -> void:
	target = {}
	var from: Vector3 = player.cam.global_position
	var fwd: Vector3 = -player.cam.global_transform.basis.z
	var best := 0.075
	for i in cams.size():
		if cams[i]["dead"]:
			continue
		var p: Vector3 = cams[i]["pos"]
		var d: Vector3 = p - from
		if d.length() < 80.0 and fwd.angle_to(d) < best and los(from, p - d.normalized() * 0.5):
			best = fwd.angle_to(d)
			target = {"kind": "cam", "idx": i}
	for i in lamp_nodes.size():
		var p2: Vector3 = lamp_nodes[i]["p"] + Vector3(0, 5.0, 0)
		var d2: Vector3 = p2 - from
		if d2.length() < 80.0 and fwd.angle_to(d2) < best and los(from, p2 - d2.normalized() * 0.8):
			best = fwd.angle_to(d2)
			target = {"kind": "lamp", "idx": i}
	for i in beams.size():
		for pp2 in [beams[i]["a"], beams[i]["b"]]:
			var p3: Vector3 = pp2 + Vector3(0, 0.7, 0)
			var d3: Vector3 = p3 - from
			if d3.length() < 40.0 and fwd.angle_to(d3) < best and los(from, p3 - d3.normalized() * 0.5):
				best = fwd.angle_to(d3)
				target = {"kind": "beam", "idx": i}
	if team_role == "sniper":
		var qg := PhysicsRayQueryParameters3D.create(from, from + fwd * 120.0)
		qg.collision_mask = 1 | 2
		qg.exclude = [player.get_rid()]
		var hg := get_world_3d().direct_space_state.intersect_ray(qg)
		if hg and hg.collider.has_meta("guard"):
			target = {"kind": "guard", "g": hg.collider.get_meta("guard")}
	if target.is_empty():
		var q := PhysicsRayQueryParameters3D.create(from, from + fwd * 45.0)
		q.collision_mask = 1
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if hit and hit.normal.y > 0.7 and from.distance_to(hit.position) > 5.0:
			target = {"kind": "point", "p": hit.position}


func _cams_tick(dt: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var tp: Vector3 = player.global_position + Vector3(0, 0.8 if player.crouch > 0.5 else 1.2, 0)
	for i in cams.size():
		var c: Dictionary = cams[i]
		if c["dead"]:
			continue
		var on: bool = float(c["off"]) <= 0.0
		if not on:
			c["off"] = float(c["off"]) - dt
		c["led"].visible = on
		c["sl"].visible = on
		if c["hd"].has_node("ring"):
			c["hd"].get_node("ring").visible = on
		if not on:
			c["seen"] = 0.0
			continue
		if c["kind"] == "ptz":
			# 首振り：決まった三方向を順に見て、それぞれ数秒とどまる。見ていない方向は空く
			var ph := fmod(t + i * 3.1, 25.5)
			var want: float = [-0.95, 0.0, 0.95][int(ph / 8.5)]
			c["yaw"] = move_toward(float(c["yaw"]), want, dt * 0.75)
			c["n"].rotation.y = float(c["base"]) + float(c["yaw"])
		else:
			c["n"].rotation.y = float(c["base"])
		c["cool"] = maxf(0.0, float(c["cool"]) - dt)
		var eye: Vector3 = c["hd"].global_position
		var d: Vector3 = tp - eye
		var sees: bool = d.length() < float(c["range"]) and (-c["hd"].global_transform.basis.z).angle_to(d) < float(c["half"]) and los(eye + d.normalized() * 0.4, tp)
		if sees:
			c["seen"] = float(c["seen"]) + dt * (0.6 if player.crouch > 0.5 else 1.0)
		else:
			c["seen"] = maxf(0.0, float(c["seen"]) - dt * 0.7)
		if float(c["seen"]) > df("cam") and float(c["cool"]) <= 0.0:
			c["seen"] = 0.0
			c["cool"] = 8.0
			cam_alarms += 1
			caution = true
			alarm("カメラ", c["pos"])
			say(OP, "カメラに映った。見張りが向かってる。")
			if not ai_off:
				for g in guards:
					if g.global_position.distance_to(c["pos"]) < 45.0:
						g.to_suspicious(player.global_position, 10.0)


# ---------- 連絡員との会話 ----------
func _start_dialogue() -> void:
	player.active = false
	dlg_i = 0
	_dlg_show()


func _dlg_show() -> void:
	var d: Dictionary = DLG[dlg_i]
	if d.has("opts"):
		_sub_now(d["who"], d["text"], 999.0)
		open_menu("", d["opts"], _dlg_pick)
	else:
		_sub_now(d["who"], d["text"], 3.2)
		dlg_t = 3.2


func _dlg_pick(i: int) -> void:
	_sub_now(DLG[dlg_i]["who"], DLG[dlg_i]["rep"][i], 2.4)
	dlg_t = 2.4


# ---------- 作戦 ----------
func _plan_ui() -> void:
	plan_root = ColorRect.new()
	plan_root.color = Color(0.015, 0.015, 0.02, 0.97)
	plan_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	plan_root.visible = false
	hud_root.add_child(plan_root)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	plan_root.add_child(cc)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 48)
	cc.add_child(hb)
	plan_map = Control.new()
	plan_map.custom_minimum_size = Vector2(460, 460)
	plan_map.draw.connect(_plan_draw)
	plan_map.gui_input.connect(_plan_click)
	plan_map.mouse_default_cursor_shape = Control.CURSOR_CROSS
	hb.add_child(plan_map)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	vb.custom_minimum_size.x = 430
	hb.add_child(vb)
	var title := Label.new()
	title.text = "作戦"
	title.add_theme_font_size_override("font_size", 28)
	vb.add_child(title)
	var note := Label.new()
	note.text = "潜入 → 特定 → 確保 → 離脱\n赤い点＝カメラ　橙の線＝赤外線センサー　黄の点＝人感投光器"
	note.add_theme_color_override("font_color", Color(0.65, 0.63, 0.58))
	vb.add_child(note)
	vb.add_child(HSeparator.new())
	var l1 := Label.new()
	l1.text = "侵入口"
	vb.add_child(l1)
	for i in 3:
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(_plan_set.bind("gate", i))
		vb.add_child(b)
		plan_btns["gate%d" % i] = b
	var l2 := Label.new()
	l2.text = "技官の事前工作（一つ）"
	vb.add_child(l2)
	for p in PREPS:
		var b2 := Button.new()
		b2.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b2.pressed.connect(_plan_set.bind("prep", p[0]))
		vb.add_child(b2)
		plan_btns["prep" + p[0]] = b2
	var l3 := Label.new()
	l3.text = "仲間（一人）　─　地図をクリックして置く"
	vb.add_child(l3)
	var tb := HBoxContainer.new()
	tb.add_theme_constant_override("separation", 6)
	vb.add_child(tb)
	for t in TEAM:
		var b3 := Button.new()
		b3.pressed.connect(_plan_set.bind("team", t[0]))
		b3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.add_child(b3)
		plan_btns["team" + t[0]] = b3
	team_note = Label.new()
	team_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	team_note.custom_minimum_size = Vector2(430, 56)
	team_note.add_theme_font_size_override("font_size", 16)
	team_note.add_theme_color_override("font_color", Color(0.65, 0.63, 0.58))
	vb.add_child(team_note)
	vb.add_child(HSeparator.new())
	var go := Button.new()
	go.text = "作戦開始"
	go.custom_minimum_size = Vector2(0, 52)
	go.add_theme_font_size_override("font_size", 24)
	go.pressed.connect(_plan_confirm)
	vb.add_child(go)
	_plan_refresh()


func _plan_set(key: String, val) -> void:
	if key == "gate":
		plan_gate = val
	elif key == "team":
		team_role = val
	else:
		plan_prep = val
	_plan_refresh()


func _plan_refresh() -> void:
	for i in 3:
		plan_btns["gate%d" % i].text = ("●  " if plan_gate == i else "○  ") + GATE_NAMES[i]
	for p in PREPS:
		plan_btns["prep" + p[0]].text = ("●  " if plan_prep == p[0] else "○  ") + p[1]
	for t in TEAM:
		plan_btns["team" + t[0]].text = ("● " if team_role == t[0] else "") + t[1]
		if team_role == t[0]:
			team_note.text = t[2]
	plan_map.queue_redraw()


func _plan_draw() -> void:
	if role != "sniper":
		_plan_in()
		return
	var k := 460.0 / 184.0
	var f := _font()
	plan_map.draw_rect(Rect2(0, 0, 460, 460), Color(0.075, 0.07, 0.06))
	plan_map.draw_rect(Rect2(3 * k, 3 * k, 178 * k, 178 * k), Color(0.3, 0.27, 0.2), false, 2.0)
	for ix in NB:
		for iz in NB:
			var c := Vector2((block_c(ix) + 92) * k, (block_c(iz) + 92) * k)
			var pz := PLAZAS.has(Vector2i(ix, iz))
			plan_map.draw_rect(Rect2(c - Vector2(11, 11) * k, Vector2(22, 22) * k), Color(0.36, 0.29, 0.16) if pz else Color(0.17, 0.16, 0.14))
	for i in intel.size():
		var p: Vector3 = intel[i]
		plan_map.draw_string(f, Vector2((p.x + 92) * k - 26, (p.z + 92) * k + 5), PLACE[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.95, 0.9, 0.75))
	for c2 in cams:
		var cp: Vector3 = c2["pos"]
		plan_map.draw_circle(Vector2((cp.x + 92) * k, (cp.z + 92) * k), 3.5, Color(0.95, 0.2, 0.15))
	for b in beams:
		plan_map.draw_line(Vector2((b["a"].x + 92) * k, (b["a"].z + 92) * k), Vector2((b["b"].x + 92) * k, (b["b"].z + 92) * k), Color(0.98, 0.6, 0.2), 2.0)
	for q in pirs:
		plan_map.draw_circle(Vector2((q["p"].x + 92) * k, (q["p"].z + 92) * k), 3.0, Color(0.98, 0.9, 0.35))
	for i in 3:
		var g := _gate_pos(i)
		var gp := Vector2((g.x + 92) * k, (g.z + 92) * k)
		var sel := plan_gate == i
		plan_map.draw_circle(gp, 8.0 if sel else 5.0, Color(1.0, 0.85, 0.3) if sel else Color(0.5, 0.5, 0.48))
		plan_map.draw_string(f, gp + Vector2(12, -8), GATE_NAMES[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.9, 0.5) if sel else Color(0.6, 0.6, 0.58))
	plan_map.draw_string(f, Vector2(214, 22), "北", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.6, 0.6, 0.58))
	if team_role != "none":
		var tp := Vector2((team_pos.x + 92) * k, (team_pos.z + 92) * k)
		var tc := Color(0.45, 0.85, 0.95)
		if team_role == "lookout":
			plan_map.draw_arc(tp, 40.0 * k, 0, TAU, 48, Color(0.45, 0.85, 0.95, 0.35), 1.5)
		elif team_role == "decoy":
			plan_map.draw_arc(tp, 38.0 * k, 0, TAU, 48, Color(0.95, 0.7, 0.4, 0.3), 1.5)
		plan_map.draw_rect(Rect2(tp - Vector2(6, 6), Vector2(12, 12)), tc)
		plan_map.draw_string(f, tp + Vector2(10, 5), team_name(), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, tc)


func _open_plan() -> void:
	phase = "plan"
	plan_root.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _plan_confirm() -> void:
	plan_root.visible = false
	_start()
	toast("カラザフ　隊商の拠点　　午前四時六分　　" + gate_name)


func _apply_plan() -> void:
	start = _gate_pos(plan_gate)
	gate_name = GATE_NAMES[plan_gate]
	gate_yaw = [0.0, -PI / 2, PI][plan_gate]
	if plan_prep == "lamps" and role != "sniper":
		for i in in_lights.size():
			if i % 2 == 0:
				in_lights[i].light_energy = 0.0
	elif plan_prep == "cams" and role != "sniper":
		player.wedges = 6
	elif plan_prep == "shift" and role != "sniper":
		var cut2 := 0
		for g2 in guards.duplicate():
			if cut2 < 4 and g2.indoor and g2.kind == "post" and g2.global_position.distance_to(hold_pos) > 16.0:
				guards.erase(g2)
				g2.queue_free()
				cut2 += 1
	elif plan_prep == "lamps":
		for i in lamp_nodes.size():
			if i % 2 == 0:
				lamp_nodes[i]["off"] = 1e9
	elif plan_prep == "cams":
		for i in [0, 3, 6]:
			if i < cams.size():
				cams[i]["off"] = 1e9
	elif plan_prep == "shift":
		var cut := 0
		for g in guards.duplicate():
			if cut < 4 and g.kind == "roam":
				guards.erase(g)
				g.queue_free()
				cut += 1
	var far := Vector2i(0, 0)
	var bd := 0.0
	for c in [Vector2i(0, 0), Vector2i(NB, 0), Vector2i(0, NB), Vector2i(NB, NB), Vector2i(3, 3), Vector2i(2, 1)]:
		var d: float = node_pos(c).distance_to(start)
		if d > bd:
			bd = d
			far = c
	for g in guards:
		if g.kind == "roam" and g.global_position.distance_to(start) < 50.0:
			g.global_position = node_pos(far) + Vector3(randf_range(-2, 2), 0.1, randf_range(-2, 2))
			g.goal = g.global_position
			g.home = g.global_position
	_team_start()
	say(OP, "聞こえるか。赤い光がカメラだ。見て %s で俺に指令を出せ。%s で状況を聞ける。" % [kn("order"), kn("radio")], 5.0)


# ---------- 自動テスト（--test=出力先） ----------
func _aim(t: Vector3) -> void:
	var d: Vector3 = t - (player.global_position + Vector3(0, 1.62, 0))
	player.yaw = atan2(-d.x, -d.z)
	player.pitch = asin(d.normalized().y)


func _snap(n: String) -> void:
	get_viewport().get_texture().get_image().save_png("%s_%s.png" % [test_out, n])


func _w(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _run_test() -> void:
	var T := get_tree()
	ai_off = true
	_enter_tokyo()
	await _w(3.0)
	player.global_position = contact_pos + Vector3(0.2, 0.1, 2.6)
	_aim(contact_pos + Vector3(0, 1.4, 0))
	await _w(0.6)
	interact()
	await _w(0.6)
	print("TEST dlg sub=", sub_label.text, " menu=", menu)
	_snap("01_dialogue")
	var n := 0
	while phase != "loadout" and n < 100:
		if menu_active():
			menu_pick(n % 2)
		await _w(0.25)
		n += 1
	print("TEST phase=", phase, " (expect loadout)")
	_gear_add("mag", -1)
	_gear_add("mag", -1)
	_gear_add("med", -1)
	print("TEST rifle=", _gear_add("rifle", 1), " used=", _gear_used())
	set_mod(0, 0)
	finishes[1] = 1
	load_root.select(1)
	await _w(0.6)
	_snap("02_custom")
	_gear_confirm()
	print("TEST phase=", phase, " (expect plan)")
	_plan_set("gate", 1)
	_plan_set("prep", "cams")
	await _w(0.5)
	_snap("03_plan")
	_plan_confirm()
	var offc := 0
	for c in cams:
		if float(c["off"]) > 100.0:
			offc += 1
	var sup = player.weapons[0]["node"].find_child("Suppressor", true, false)
	print("TEST phase=", phase, " gate=", gate_name, " cams=", cams.size(), " off=", offc, " weapons=", player.weapons.size(), " suppressor_visible=", sup.visible, " (expect play 西門 9 3 2 false)")
	await _w(2.0)
	# ---- 一人称の手と銃 ----
	var tl := OmniLight3D.new()
	tl.light_energy = 2.5
	tl.omni_range = 14.0
	tl.position = Vector3(0, 2.2, 0.4)
	player.add_child(tl)
	player.hp = 99999.0
	player.global_position = intel[1] + Vector3(6.0, 0.1, -7.0)
	player.yaw = 0.6
	player.pitch = -0.05
	await _w(1.2)
	_snap("10_pistol_hip")
	player.force_aim = true
	await _w(0.12)
	_snap("11_pistol_to_ads_mid")
	await _w(0.8)
	_snap("12_pistol_ads")
	player.fire()
	await _w(0.04)
	_snap("13_pistol_fire")
	await _w(0.5)
	player.force_aim = false
	await _w(0.6)
	player.reload()
	await _w(0.35)
	_snap("14_pistol_reload_a")
	await _w(0.5)
	_snap("15_pistol_reload_b")
	await _w(1.3)
	player.test_sprint = true
	await _w(0.15)
	_snap("16_sprint_mid")
	await _w(0.6)
	_snap("17_sprint")
	player.test_sprint = false
	await _w(0.15)
	_snap("18_sprint_out_mid")
	await _w(0.6)
	player.throw_item(false)
	await _w(0.25)
	_snap("19_throw_a")
	await _w(0.35)
	_snap("20_throw_b")
	await _w(0.6)
	_snap("21_after_throw")
	player.switch_to(1)
	await _w(0.08)
	_snap("22_switch_mid")
	await _w(0.8)
	_snap("23_rifle_hip")
	player.force_aim = true
	await _w(0.8)
	_snap("24_rifle_ads")
	player.fire()
	await _w(0.04)
	_snap("25_rifle_fire")
	player.force_aim = false
	await _w(0.7)
	player.reload()
	await _w(0.6)
	_snap("26_rifle_reload_a")
	await _w(0.8)
	_snap("27_rifle_reload_b")
	await _w(1.2)
	player.test_sprint = true
	await _w(0.6)
	_snap("28_rifle_sprint")
	player.test_sprint = false
	await _w(0.6)
	player.switch_to(0)
	await _w(0.08)
	_snap("29_switch_back_mid")
	await _w(0.8)
	# ---- 見張りの手と小銃 ----
	var g = guards[3]
	for gx in guards:
		if gx.kind == "roam":
			g = gx
			break
	var side: Vector3 = g.global_transform.basis.x
	player.global_position = g.global_position + side * 3.0 - g.global_transform.basis.z * 1.2
	_aim(g.global_position + Vector3(0, 1.1, 0))
	await _w(0.8)
	_snap("40_guard_idle")
	ai_off = false
	g.wait = 0.0
	n = 0
	while n < 12:
		await _w(0.25)
		_aim(g.global_position + Vector3(0, 1.1, 0))
		n += 1
		if n == 3:
			_snap("41_guard_walk_or_turn")
		if n == 6:
			_snap("42_guard_b")
		if n == 9:
			_snap("43_guard_c")
	print("TEST guard state=", g.state, " anim=", g.anim.current_animation)
	_aim(g.global_position + Vector3(0, 1.1, 0))
	await _w(0.3)
	_snap("44_guard_alert")
	player.force_aim = true
	_aim(g.global_position + Vector3(0, 0.45, 0))
	await _w(0.5)
	player.fire()
	await _w(0.12)
	_aim(g.global_position + Vector3(0, 1.1, 0))
	await _w(0.1)
	_snap("45_guard_stagger")
	await _w(1.2)
	_aim(g.global_position + Vector3(0, 1.1, 0))
	await _w(0.2)
	_snap("46_guard_limp")
	print("TEST leg hp=", g.hp, " limp=", g.limp, " anim=", g.anim.current_animation)
	_aim(g.global_position + Vector3(0, 1.68, 0))
	await _w(0.5)
	player.fire()
	await _w(0.25)
	_aim(g.global_position + Vector3(0, 0.8, 0))
	_snap("47_guard_fall_a")
	await _w(0.5)
	_snap("48_guard_fall_b")
	await _w(3.5)
	_aim(g.global_position + Vector3(0, 0.3, 0))
	await _w(0.3)
	_snap("49_guard_down")
	print("TEST dead state=", g.state, " anim=", g.anim.current_animation, " bodies=", bodies.size())
	ai_off = true
	for x in guards:
		if x.state == 2:
			x.state = 0
	phase = "play"
	overlay.visible = false
	obj_label.visible = true
	player.active = true
	player.force_aim = false
	# ---- 指令 ----
	player.global_position = intel_town[0] + Vector3(3.5, 0.1, 3.5)
	_aim(cams[1]["pos"])
	n = 0
	while cam_alarms == 0 and n < 90:
		await _w(0.25)
		n += 1
	print("TEST cam alarm=", cam_alarms, " after s=", n * 0.25, " target=", target, " (expect 1, cam 1)")
	_snap("60_camera")
	op_cd = 0.0
	_order(0, {"kind": "cam", "idx": 1})
	await _w(5.0)
	var before := cam_alarms
	print("TEST cam off=", float(cams[1]["off"]) > 0.0, " (expect true)")
	await _w(15.0)
	print("TEST alarms while off=", cam_alarms - before, " (expect 0)")
	op_cd = 0.0
	_order(1, {"kind": "cam", "idx": 4})
	await _w(3.0)
	print("TEST view=", cam_view, " active=", player.active, " (expect 4 false)")
	_snap("61_camview")
	_exit_view()
	print("TEST view=", cam_view, " active=", player.active, " (expect -1 true)")
	var lp: Vector3 = lamp_nodes[1]["p"]
	var l0 := light_at(lp)
	op_cd = 0.0
	_order(0, {"kind": "lamp", "idx": 1})
	await _w(4.0)
	print("TEST lamp light ", l0, " -> ", light_at(lp), " (expect 1 -> 0)")
	for i in 3:
		print("TEST talk", i, "=", _talk(i))
	await _w(0.5)
	_snap("62_radio")
	player.global_position = start
	var gd = guards[8]
	ai_off = false
	op_cd = 0.0
	_order(0, {"kind": "point", "p": gd.global_position + Vector3(4, 0, 0)})
	await _w(4.5)
	print("TEST decoy guard state=", gd.state, " (expect 1)")
	ai_off = true
	player.global_position = cams[2]["pos"] + Vector3(6, -4.1, 6)
	player.force_aim = true
	_aim(cams[2]["pos"])
	await _w(1.0)
	player.fire()
	await _w(0.5)
	print("TEST cam shot dead=", cams[2]["dead"], " (expect true)")
	# ---- 任務の流れ ----
	phase = "play"
	overlay.visible = false
	for i in 3:
		player.global_position = intel[i] + Vector3(1.6, 0.1, 0)
		await _w(0.3)
		interact()
	print("TEST got=", got, " obj=", obj_label.text.replace("\n", " / "))
	player.global_position = hold_pos + Vector3(1.2, 0.1, 6.0)
	_aim(hold_pos + Vector3(0, 1.0, 0))
	await _w(0.6)
	_snap("70_hold")
	player.global_position = hold_pos + Vector3(1.2, 0.1, 0)
	await _w(0.3)
	interact()
	print("TEST rescued=", rescued, " obj=", obj_label.text.replace("\n", " / "))
	player.global_position = start + Vector3(0, 0, -30)
	await _w(0.3)
	player.global_position = start
	await _w(0.2)
	interact()
	print("TEST without sister phase=", phase, " (expect play)")
	await _w(2.5)
	print("TEST sister dist=%.1f (expect < 9)" % sister.global_position.distance_to(player.global_position))
	interact()
	print("TEST phase=", phase, " (expect won)")
	await _w(0.3)
	_snap("70_won")
	T.quit()


# ---------- 手と小銃のずれの計測（--probe=出力先） ----------
func _probe(out: String) -> void:
	ai_off = true
	phase = "play"
	overlay.visible = false
	_set_env(false)
	await _w(1.5)
	var g = guards[5]
	g.global_position = Vector3(line_c(2), 0.03, line_c(4) + 6.0)
	g.rotation.y = 0.0
	var pc := Camera3D.new()
	pc.fov = 32.0
	add_child(pc)
	pc.look_at_from_position(g.global_position + Vector3(2.3, 1.35, -2.6), g.global_position + Vector3(0, 1.15, 0))
	pc.current = true
	var pl := OmniLight3D.new()
	pl.light_energy = 3.0
	pl.omni_range = 9.0
	add_child(pl)
	pl.global_position = g.global_position + Vector3(1.5, 2.2, -2.0)
	var sk := g.rig.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var hr := sk.find_bone("Hand.R")
	var hl := sk.find_bone("Hand.L")
	var base_r := Vector3.ZERO
	var base_l := Vector3.ZERO
	for clip in ["Idle_Look", "Walk", "Run", "Strafe", "Limp", "Rifle_Fire", "Alert_Turn", "Hit_Stagger"]:
		g.anim.play(clip, 0.0)
		var worst_r := 0.0
		var worst_l := 0.0
		var steps := 8
		for i in steps:
			g.anim.seek(g.anim.get_animation(clip).length * i / steps, true)
			await _w(0.06)
			var inv: Transform3D = g.carried.global_transform.affine_inverse()
			var pr: Vector3 = inv * (sk.global_transform * sk.get_bone_global_pose(hr).origin)
			var pl2: Vector3 = inv * (sk.global_transform * sk.get_bone_global_pose(hl).origin)
			if clip == "Idle_Look" and i == 0:
				base_r = pr
				base_l = pl2
			worst_r = maxf(worst_r, pr.distance_to(base_r))
			worst_l = maxf(worst_l, pl2.distance_to(base_l))
			if i == 3:
				get_viewport().get_texture().get_image().save_png("%s_%s.png" % [out, clip])
		print("PROBE %s  right hand drift %.1f cm  left hand drift %.1f cm" % [clip, worst_r * 100.0, worst_l * 100.0])
	print("PROBE grip offsets R=", base_r, " L=", base_l)
	var h0: float = player.hp
	player.hurt(80.0, g.global_position, "torso")
	var h1: float = player.hp
	player.hurt(80.0, g.global_position, "leg")
	var h2: float = player.hp
	player.hp = h0
	player.hurt(80.0, g.global_position, "arm")
	var h3: float = player.hp
	player.hurt(80.0, g.global_position, "head")
	print("PROBE player hp %.1f torso->%.1f leg->%.1f | arm->%.1f head->%.1f leg_hit=%s arm_hit=%s guard hp=%.1f" % [h0, h1, h2, h3, player.hp, player.leg_hit, player.arm_hit, guards[6].hp])
	# 方向別の転倒と小銃の落下、血だまり
	var dirs := [Vector3(-1, 0, 0), Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 0, 1)]
	for k in 4:
		var gg = guards[8 + k]
		gg.global_position = Vector3(line_c(2) + 2.2 * (k - 1.5), 0.03, line_c(4) + 6.0)
		gg.rotation.y = 0.0
	await _w(0.3)
	pc.fov = 50.0
	pc.look_at_from_position(g.global_position + Vector3(0, 3.6, -6.5), g.global_position + Vector3(0, 0.4, 0))
	g.global_position += Vector3(0, 0, 30)
	for k in 4:
		var gg = guards[8 + k]
		var d: Vector3 = gg.global_basis * dirs[k]
		gg.hit("head", 55.0, gg.global_position + Vector3(0, 1.6, 0), d)
	await _w(0.6)
	get_viewport().get_texture().get_image().save_png(out + "_fall_mid.png")
	await _w(4.0)
	get_viewport().get_texture().get_image().save_png(out + "_fall_end.png")
	for k in 4:
		var gg = guards[8 + k]
		print("PROBE fall %d anim=%s state=%d rifle_y=%.2f rifle_dist=%.2f" % [k, gg.anim.current_animation if gg.anim.current_animation != "" else gg.anim.assigned_animation, gg.state, gg.carried.global_position.y, gg.carried.global_position.distance_to(gg.global_position)])
	print("PROBE bodies=", bodies.size())
	get_tree().quit()


# ---------- 体の実感の確認（--feel=出力先） ----------
func _feel(out: String) -> void:
	ai_off = true
	phase = "play"
	overlay.visible = false
	_set_env(false)
	player.active = true
	player.global_position = Vector3(line_c(2), 0.1, line_c(4) + 10.0)
	player.yaw = 0.0
	var l := OmniLight3D.new()
	l.light_energy = 1.2
	l.omni_range = 5.0
	player.cam.add_child(l)
	await _w(1.0)
	sfx_count.clear()
	# 走る → 疲れる
	player.test_iv = Vector2(0, -1)
	player.test_sprint = true
	var worst := 0.0
	var last_pitch: float = player.head.rotation.x
	var tt := 0.0
	while tt < 6.5:
		await get_tree().physics_frame
		tt += 1.0 / Engine.physics_ticks_per_second
		worst = maxf(worst, absf(player.head.rotation.x - last_pitch))
		last_pitch = player.head.rotation.x
		if absf(tt - 1.0) < 0.009:
			get_viewport().get_texture().get_image().save_png(out + "_run.png")
	player.test_sprint = false
	player.test_iv = Vector2.ZERO
	print("FEEL run 6.5s: steps=%d cloth=%d breaths=%d stam=%.2f max head pitch jump per tick=%.4f rad" % [int(sfx_count.get("step_sand", 0)), int(sfx_count.get("cloth", 0)), int(sfx_count.get("breath_in", 0)) + int(sfx_count.get("breath_out", 0)), player.stam, worst])
	# 止まって息を整える間の揺れ（以前はここで震えた）
	worst = 0.0
	tt = 0.0
	var b0 := int(sfx_count.get("breath_in", 0)) + int(sfx_count.get("breath_out", 0))
	while tt < 4.0:
		await get_tree().physics_frame
		tt += 1.0 / Engine.physics_ticks_per_second
		worst = maxf(worst, absf(player.head.rotation.x - last_pitch))
		last_pitch = player.head.rotation.x
	print("FEEL recover 4s: breaths=%d stam=%.2f max head pitch jump per tick=%.4f rad" % [int(sfx_count.get("breath_in", 0)) + int(sfx_count.get("breath_out", 0)) - b0, player.stam, worst])
	# 跳ぶ → 着地
	player.stam = 1.0
	player.exhausted = false
	player.test_jump = true
	var low := 0.0
	tt = 0.0
	while tt < 1.6:
		await get_tree().physics_frame
		tt += 1.0 / Engine.physics_ticks_per_second
		low = minf(low, player.land)
	print("FEEL jump: land sound=%d deepest dip=%.3f" % [int(sfx_count.get("land", 0)), low])
	# 素手
	player.go_bare()
	await _w(0.8)
	get_viewport().get_texture().get_image().save_png(out + "_bare.png")
	var g = guards[3]
	g.global_position = player.global_position + Vector3(0, 0, -1.1)
	g.rotation.y = 0.0     # 向こうを向いている（背後を取った形）
	g.state = 0
	await _w(0.3)
	player.pitch = -0.15
	player.fire()
	await _w(0.22)
	get_viewport().get_texture().get_image().save_png(out + "_punch.png")
	await _w(1.6)
	print("FEEL punch from behind: guard state=%d anim=%s (expect 3 Takedown_Reaction)" % [g.state, g.anim.assigned_animation])
	get_viewport().get_texture().get_image().save_png(out + "_takedown.png")
	var g2 = guards[4]
	g2.global_position = player.global_position + Vector3(0, 0, -1.1)
	g2.rotation.y = PI     # こちらを向いている
	g2.state = 0
	await _w(0.3)
	player.cooldown = 0.0
	player.fire()
	await _w(0.6)
	print("FEEL punch from front: hp=%.0f state=%d (expect 95, 2)" % [g2.hp, g2.state])
	g2.global_position += Vector3(0, 0, -40)
	# 部品
	player.switch_to(0)
	for i in 4:
		set_mod(0, i)
		apply_appearance(player.weapons[0].node, 0)
		var md: Dictionary = player.mod()
		await _w(0.5)
		get_viewport().get_texture().get_image().save_png("%s_muzzle%d.png" % [out, i])
		print("FEEL muzzle %s: noise=%.1f dmg=%.0f kick=%.3f" % [md.name, 8.0 * float(md.noise), 55.0 * float(md.dmg), 0.03 * float(md.kick)])
	# 操作設定
	open_settings()
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out + "_settings.png")
	settings_ui.assign("reload", KEY_W)
	print("FEEL rebind reload->W: reload=%s forward=%s paused=%s" % [kn("reload"), kn("forward"), get_tree().paused])
	settings_ui._reset()
	settings_ui.visible = false
	get_tree().paused = false
	print("FEEL after reset: reload=%s forward=%s" % [kn("reload"), kn("forward")])
	# CUSTOM 画面
	_open_loadout()
	await _w(0.5)
	load_root.select(0)
	load_root.toggle()
	await _w(0.6)
	get_viewport().get_texture().get_image().save_png(out + "_custom.png")
	get_tree().quit()


func _look(out: String) -> void:
	ai_off = true
	phase = "play"
	overlay.visible = false
	_set_env(false)
	await _w(0.5)
	var base := Vector3(line_c(2), 0.03, line_c(4) + 10.0)
	var ids := ["civilian_a", "civilian_b", "contact"]
	for i in 3:
		var n: Node3D = edition(ids[i])
		add_child(n)
		n.global_position = base + Vector3((i - 1) * 1.3, 0, 0)
		n.rotation.y = PI
	var pc := Camera3D.new()
	pc.fov = 40.0
	add_child(pc)
	pc.look_at_from_position(base + Vector3(0, 1.2, 4.2), base + Vector3(0, 0.95, 0))
	pc.current = true
	var pl := OmniLight3D.new()
	pl.light_energy = 4.0
	pl.omni_range = 10.0
	add_child(pl)
	pl.global_position = base + Vector3(0.5, 2.4, 3.0)
	await _w(0.6)
	get_viewport().get_texture().get_image().save_png(out + ".png")
	get_tree().quit()


func _wobmax(sec: float) -> float:
	var w := 0.0
	var tt := 0.0
	while tt < sec:
		await get_tree().physics_frame
		tt += 1.0 / Engine.physics_ticks_per_second
		w = maxf(w, player.wob.length())
	return rad_to_deg(w)


func _bloodprobe(out: String) -> void:
	ai_off = true
	phase = "play"
	overlay.visible = false
	_set_env(false)
	player.active = true
	await _w(0.6)
	# 手のブレ
	var a := await _wobmax(3.0)
	player.force_aim = true
	await _w(0.5)
	var b := await _wobmax(3.0)
	player.test_hold = true
	await _w(0.3)
	var c := await _wobmax(2.0)
	player.test_hold = false
	await _w(0.2)
	var c2 := await _wobmax(1.0)
	player.shock = 0.0
	player.stam = 0.1
	var d := await _wobmax(1.5)
	player.stam = 1.0
	player.arm_hit = true
	var e := await _wobmax(2.0)
	player.arm_hit = false
	player.near_miss()
	var f := await _wobmax(1.0)
	print("BLOOD wobble deg: hip=%.2f aim=%.2f hold=%.2f after-hold=%.2f tired=%.2f arm-hit=%.2f near-miss=%.2f" % [a, b, c, c2, d, e, f])
	player.force_aim = false
	# 壁の前で撃たれる
	var from := node_pos(Vector2i(2, 3)) + Vector3(0, 1.2, 10.0)
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3(30, 0, 0))
	q.collision_mask = 1
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var wall: Vector3 = hit.position
	var g = guards[5]
	var g2 = guards[6]
	g.global_position = Vector3(wall.x - 1.3, 0.03, wall.z)
	g2.global_position = Vector3(wall.x - 1.3, 0.03, wall.z + 2.6)
	g.rotation.y = PI * 0.5
	g2.rotation.y = PI * 0.5
	var pc := Camera3D.new()
	pc.fov = 55.0
	add_child(pc)
	pc.look_at_from_position(Vector3(wall.x - 4.6, 1.7, wall.z + 5.2), Vector3(wall.x - 0.4, 0.9, wall.z + 1.2))
	pc.current = true
	var pl := OmniLight3D.new()
	pl.light_energy = 2.2
	pl.omni_range = 9.0
	pl.light_color = Color(1.0, 0.8, 0.6)
	add_child(pl)
	pl.global_position = Vector3(wall.x - 2.6, 2.6, wall.z + 1.3)
	await _w(0.5)
	var marks0 := floor_marks.size()
	g.hit("torso", 55.0, g.global_position + Vector3(0, 1.25, 0), Vector3(1, 0, 0))
	g2.hit("head", 55.0, g2.global_position + Vector3(0, 1.62, 0), Vector3(1, 0, 0))
	await _w(0.1)
	get_viewport().get_texture().get_image().save_png(out + "_a.png")
	await _w(1.2)
	get_viewport().get_texture().get_image().save_png(out + "_b.png")
	await _w(6.0)
	get_viewport().get_texture().get_image().save_png(out + "_c.png")
	print("BLOOD wall marks=%d floor marks +%d wounds=%d" % [wall_marks.size(), floor_marks.size() - marks0, g.wounds])
	# 手負いの見張りが残す血の跡
	var m1 := floor_marks.size()
	player.global_position = g.global_position + Vector3(-14, 0.1, 0)
	player.hp = 99999
	ai_off = false
	g.to_alert()
	await _w(5.0)
	ai_off = true
	print("BLOOD trail marks +%d (guard hp=%.0f moved)" % [floor_marks.size() - m1, g.hp])
	get_tree().quit()


func _teamprobe(out: String) -> void:
	chars_ui.open()
	chars_ui.show_char(2)
	await _w(0.4)
	get_viewport().get_texture().get_image().save_png(out + "_chars.png")
	chars_ui.confirm()
	await _w(0.3)
	get_viewport().get_texture().get_image().save_png(out + "_brief.png")
	print("TEAM who=%d skill=%s" % [who, skill()])
	_open_plan()
	_plan_set("team", "sniper")
	team_pos = node_pos(Vector2i(2, 3))
	_plan_refresh()
	await _w(0.4)
	get_viewport().get_texture().get_image().save_png(out + "_plan.png")
	plan_root.visible = false
	ai_off = true
	phase = "play"
	overlay.visible = false
	obj_label.visible = true
	_set_env(false)
	player.active = true
	player.global_position = node_pos(Vector2i(2, 3)) + Vector3(0, 0.1, 12.0)
	player.yaw = 0.0
	for i in 3:
		guards[i].global_position = player.global_position + [Vector3(8, 0, -14), Vector3(-12, 0, -6), Vector3(3, 0, 20)][i]
	await _w(0.6)
	get_viewport().get_texture().get_image().save_png(out + "_clock.png")
	ai_off = false
	clock_t = 0.0
	_skill_tick(0.1)
	ai_off = true
	print("TEAM clock callout: ", sub_label.text)
	who = 1
	toggle_map()
	await _w(0.4)
	get_viewport().get_texture().get_image().save_png(out + "_map.png")
	map_open = false
	# 狙撃
	_team_start()
	var g = guards[0]
	_team_snipe(g)
	await _w(2.6)
	print("TEAM snipe in street: guard state=%d left=%d (expect 3, 2)" % [g.state, team_left])
	var g2 = guards[1]
	g2.global_position = block_c(0) * Vector3(1, 0, 0) + Vector3(0, 0.03, line_c(0))
	team_cd = 0.0
	team_pos = node_pos(Vector2i(5, 5))
	await _w(0.3)
	_team_snipe(g2)
	await _w(2.6)
	print("TEAM snipe far side: guard state=%d left=%d" % [g2.state, team_left])
	# 陽動
	team_role = "decoy"
	team_pos = guards[2].global_position + Vector3(10, 0, 0)
	_team_start()
	guards[2].state = 0
	ai_off = false
	_talk(3)
	await _w(4.5)
	print("TEAM decoy: guard state=%d left=%d (expect 1, 1)" % [guards[2].state, team_left])
	get_tree().quit()


func _secprobe(out: String) -> void:
	ai_off = true
	phase = "play"
	overlay.visible = false
	obj_label.visible = true
	_set_env(false)
	player.active = true
	player.hp = 99999
	await _w(0.6)
	# 赤外線ビーム
	var b: Dictionary = beams[0]
	player.global_position = b["mid"] - b["n"] * 7.0 + Vector3(0, 0.1, 0)
	player.yaw = atan2(-b["n"].x, -b["n"].z)
	player.pitch = -0.12
	await _w(0.6)
	get_viewport().get_texture().get_image().save_png(out + "_beam.png")
	ai_off = false
	for g in guards:
		g.queue_free()
	guards.clear()
	player.test_iv = Vector2(0, -1)
	await _w(4.5)
	player.test_iv = Vector2.ZERO
	print("SEC beam crossed: alarms=%d (expect 1)" % beam_alarms)
	_order(0, {"kind": "beam", "idx": 0})
	await _w(4.2)
	player.yaw += PI
	player.test_iv = Vector2(0, -1)
	await _w(4.5)
	player.test_iv = Vector2.ZERO
	print("SEC beam crossed while stopped: alarms=%d off=%s (expect 1 true)" % [beam_alarms, float(b["off"]) > 0.0])
	ai_off = true
	# 人感投光器
	var q: Dictionary = pirs[1]
	player.global_position = q["p"] + Vector3(-9.0, 0.1, 4.0)
	player.yaw = atan2(9.0, -4.0) + PI
	await _w(0.8)
	var l0: float = light_at(player.global_position)
	print("SEC pir standing still: on=%.1f light=%.2f (expect 0)" % [float(q["on"]), l0])
	player.test_iv = Vector2(0, -1)
	await _w(1.0)
	player.test_iv = Vector2.ZERO
	await _w(0.4)
	print("SEC pir after walking: on=%.1f light=%.2f (expect >0)" % [float(q["on"]), light_at(player.global_position)])
	get_viewport().get_texture().get_image().save_png(out + "_pir.png")
	# カメラ
	var kinds := {}
	for c in cams:
		kinds[c["kind"]] = int(kinds.get(c["kind"], 0)) + 1
	var c1: Dictionary = cams[1]
	var y0: float = c1["n"].rotation.y
	var lo := y0
	var hi := y0
	var tt := 0.0
	while tt < 26.0:
		await get_tree().create_timer(0.5).timeout
		tt += 0.5
		lo = minf(lo, c1["n"].rotation.y)
		hi = maxf(hi, c1["n"].rotation.y)
	print("SEC cameras=%s ptz sweep=%.2f rad range=%.0f half=%.2f | fixed range=%.0f half=%.2f" % [kinds, hi - lo, float(c1["range"]), float(c1["half"]), float(cams[0]["range"]), float(cams[0]["half"])])
	player.global_position = cams[1]["pos"] + Vector3(-5, -4.1, -5)
	player.yaw = atan2(5.0, -5.0) + PI
	player.pitch = 0.5
	await _w(0.5)
	get_viewport().get_texture().get_image().save_png(out + "_ptz.png")
	get_tree().quit()


func _toolprobe(out: String) -> void:
	ai_off = true
	phase = "play"
	overlay.visible = false
	obj_label.visible = true
	_set_env(false)
	player.active = true
	player.hp = 99999
	player.flashes = 2
	await _w(0.6)
	var b: Dictionary = beams[0]
	player.global_position = b["mid"] - b["n"] * 8.0 + Vector3(0, 0.1, 0)
	player.yaw = atan2(-b["n"].x, -b["n"].z)
	player.pitch = -0.1
	await _w(0.8)
	get_viewport().get_texture().get_image().save_png(out + "_dark.png")
	player.toggle_nvg()
	await _w(1.0)
	print("TOOL nvg=%s ambient=%.2f beam lines visible=%s cam ir=%.1f" % [player.nvg, env_ref.ambient_light_energy, b["lines"][0].visible, cams[0]["sl"].light_energy])
	get_viewport().get_texture().get_image().save_png(out + "_nvg.png")
	# カメラの照射
	var c0: Dictionary = cams[0]
	player.global_position = Vector3(c0["pos"].x, 0.1, c0["pos"].z) + Vector3(sin(float(c0["base"])), 0, cos(float(c0["base"]))) * -22.0 + Vector3(4, 0, 0)
	var dv: Vector3 = c0["pos"] - player.global_position
	player.yaw = atan2(-dv.x, -dv.z)
	player.pitch = 0.12
	await _w(0.8)
	get_viewport().get_texture().get_image().save_png(out + "_nvgcam.png")
	player.toggle_nvg()
	await _w(0.8)
	print("TOOL nvg off ambient=%.2f lines=%s" % [env_ref.ambient_light_energy, b["lines"][0].visible])
	# 単眼鏡
	var gd: Node3D = guards[0]
	var gp: Vector3 = gd.global_position
	var okp := gp
	for dd in [Vector3(0, 0, 30), Vector3(30, 0, 0), Vector3(0, 0, -30), Vector3(-30, 0, 0), Vector3(0, 0, 14), Vector3(14, 0, 0)]:
		if los(gp + Vector3(0, 1.5, 0), gp + dd + Vector3(0, 1.5, 0)):
			okp = gp + dd
			break
	player.global_position = okp + Vector3(0, 0.1, 0)
	await _w(0.3)
	var tv: Vector3 = gd.global_position + Vector3(0, 1.2, 0) - player.cam.global_position
	player.yaw = atan2(-tv.x, -tv.z)
	player.pitch = atan2(tv.y, Vector2(tv.x, tv.z).length())
	player.toggle_scope()
	await _w(1.0)
	print("TOOL scope fov=%.1f range=%.1f true=%.1f marks=%d hands=%s" % [player.cam.fov, scope_range, tv.length(), marks.size(), player.hands.visible])
	get_viewport().get_texture().get_image().save_png(out + "_scope.png")
	player.fire()
	await _w(0.8)
	print("TOOL scope off by click: scope=%s fov=%.1f marks=%d" % [player.scope, player.cam.fov, marks.size()])
	get_viewport().get_texture().get_image().save_png(out + "_marked.png")
	# 閃光弾
	ai_off = false
	player.global_position = gd.global_position + (okp - gp).normalized() * 9.0 + Vector3(0, 0.1, 0)
	player.pitch = -0.2
	await _w(0.2)
	player.throw_flash()
	await _w(1.75)
	print("TOOL flash: hits=%d guard stagger=%.1f state=%d blind=%.1f left=%d" % [flash_hits, gd.stagger_t, gd.state, player.blind, player.flashes])
	get_viewport().get_texture().get_image().save_png(out + "_flash.png")
	await _w(5.5)
	print("TOOL after 5.5s: stagger=%.1f blind=%.1f state=%d" % [gd.stagger_t, player.blind, gd.state])
	get_tree().quit()


func _bodyprobe(out: String) -> void:
	ai_off = true
	phase = "play"
	overlay.visible = false
	obj_label.visible = true
	_set_env(false)
	player.active = true
	player.hp = 99999
	await _w(0.6)
	get_viewport().get_texture().get_image().save_png(out + "_stage.png")
	var gd = guards[0]
	gd.die(Vector3(0, 0, 1))
	await _w(1.6)
	player.global_position = gd.resting_center() + Vector3(1.6, 0.1, 1.6)
	var dv: Vector3 = gd.resting_center() - player.global_position
	player.yaw = atan2(-dv.x, -dv.z)
	player.pitch = -0.55
	await _w(0.5)
	interact()
	await _w(0.4)
	print("BODY menu=", menu)
	get_viewport().get_texture().get_image().save_png(out + "_menu.png")
	var m0: int = int(player.weapons[0]["mags"])
	menu_pick(0)
	await _w(0.2)
	print("BODY rifle=%s looted=%s" % [player.has_rifle(), gd.looted])
	interact()
	menu_pick(0)
	await _w(0.2)
	print("BODY searched=%s pistol mags %d -> %d" % [gd.searched, m0, int(player.weapons[0]["mags"])])
	interact()
	print("BODY menu2=", menu)
	menu_pick(0)
	await _w(0.2)
	print("BODY radio=%s" % enemy_radio)
	interact()
	print("BODY menu3=", menu)
	menu_pick(0)
	await _w(0.3)
	var open: Vector3 = node_pos(Vector2i(2, 3))
	player.global_position = open + Vector3(0, 0.1, 0)
	gd.global_position = open + Vector3(0, gd.global_position.y, 1.5)
	player.yaw = 0.0
	await _w(0.6)
	var p0: Vector3 = player.global_position
	var b0: Vector3 = gd.global_position
	player.test_iv = Vector2(0, -1)
	await _w(4.0)
	player.test_iv = Vector2.ZERO
	await _w(0.4)
	print("BODY dragging=%s body moved=%.1f m player moved speed=%.2f m/s bare=%s" % [drag != null, b0.distance_to(gd.global_position), p0.distance_to(player.global_position) / 4.0, player.bare])
	print("BODY player dist to start=%.1f" % player.global_position.distance_to(p0))
	player.yaw += PI
	player.pitch = -0.6
	await _w(0.4)
	get_viewport().get_texture().get_image().save_png(out + "_drag.png")
	var li: float = light_at(gd.global_position)
	interact()
	await _w(0.3)
	print("BODY dropped: drag=%s light=%.2f hid=%s" % [drag == null, li, gd.hid])
	get_tree().quit()


func _deathprobe(out: String) -> void:
	ai_off = true
	phase = "play"
	overlay.visible = false
	obj_label.visible = true
	_set_env(false)
	player.active = true
	await _w(0.6)
	player.global_position = node_pos(Vector2i(2, 3)) + Vector3(0, 0.1, 0)
	player.toggle_nvg()
	await _w(1.2)
	get_viewport().get_texture().get_image().save_png(out + "_nvg.png")
	player.toggle_nvg()
	await _w(0.5)
	got[0] = true
	play_t = 754.0
	test_out = ""
	player.hurt(999.0, player.global_position + Vector3(0, 0, -5), "torso")
	await _w(1.3)
	print("DEATH phase=%s head y=%.2f roll=%.2f" % [phase, player.head.position.y, player.cam.rotation.z])
	get_viewport().get_texture().get_image().save_png(out + "_fall.png")
	await _w(4.0)
	print("DEATH phase=%s ready=%s" % [phase, dead_ready])
	await _w(3.2)
	print("DEATH ready=%s" % dead_ready)
	get_viewport().get_texture().get_image().save_png(out + "_result.png")
	get_tree().quit()


func _roofprobe(out: String) -> void:
	ai_off = true
	phase = "play"
	overlay.visible = false
	obj_label.visible = true
	_set_env(false)
	env_ref.ambient_light_energy = 1.2
	player.active = true
	await _w(0.6)
	print("ROOF roofs=%d ladders=%d" % [roofs.size(), ladders.size()])
	player.global_position = node_pos(Vector2i(2, 4)) + Vector3(0, 0.1, 0)
	player.yaw = 0.0
	player.pitch = 0.05
	env_ref.ambient_light_energy = 1.2
	await _w(0.5)
	get_viewport().get_texture().get_image().save_png(out + "_street.png")
	player.yaw = PI / 2
	await _w(0.4)
	get_viewport().get_texture().get_image().save_png(out + "_street2.png")
	var l: Dictionary = ladders[3]
	player.global_position = l["bot"] + Vector3(0, 0.1, 0)
	var dv: Vector3 = l["top"] - l["bot"]
	player.yaw = atan2(-dv.x, -dv.z)
	player.pitch = 0.5
	await _w(0.5)
	get_viewport().get_texture().get_image().save_png(out + "_ladder.png")
	interact()
	await _w(float(l["h"]) / 1.9 + 1.4)
	player.pitch = -0.25
	await _w(0.8)
	print("ROOF climbed: y=%.2f roof h=%.2f on_floor=%s active=%s" % [player.global_position.y, float(l["h"]), player.is_on_floor(), player.active])
	get_viewport().get_texture().get_image().save_png(out + "_top.png")
	player.test_iv = Vector2(0, -1)
	await _w(1.5)
	player.test_iv = Vector2.ZERO
	await _w(0.3)
	print("ROOF walked on roof: y=%.2f" % player.global_position.y)
	player.global_position = l["top"] + Vector3(0, 0.1, 0)
	await _w(0.4)
	interact()
	await _w(float(l["h"]) / 1.9 + 1.4)
	print("ROOF down: y=%.2f hp=%.0f" % [player.global_position.y, player.hp])
	get_tree().quit()


func _owprobe(out: String) -> void:
	role = "sniper"
	phase = "play"
	overlay.visible = false
	obj_label.visible = true
	_set_env(false)
	player.active = true
	player.hp = 99999
	await _w(0.6)
	_ow_start()
	await _w(1.0)
	print("OW perch y=%.1f on_floor=%s weapon=%d mag=%d route=%d" % [player.global_position.y, player.is_on_floor(), player.cur, int(player.weapons[1]["mag"]), ow_route.size()])
	var dv: Vector3 = ow_agent.global_position + Vector3(0, 1, 0) - player.cam.global_position
	player.yaw = atan2(-dv.x, -dv.z)
	player.pitch = atan2(dv.y, Vector2(dv.x, dv.z).length())
	await _w(0.5)
	get_viewport().get_texture().get_image().save_png(out + "_perch.png")
	player.force_aim = true
	await _w(0.8)
	print("OW scope=%s fov=%.1f" % [player.scope, player.cam.fov])
	get_viewport().get_texture().get_image().save_png(out + "_scope.png")
	player.force_aim = false
	Engine.time_scale = 8.0
	var t := 0.0
	var shot := 0
	while phase == "play" and t < 500.0:
		await get_tree().create_timer(1.0).timeout
		t += 1.0
		for g in ow_called.keys():
			if is_instance_valid(g) and g.state != 3 and float(ow_threat.get(g, 0.0)) > 0.6:
				if shot == 0:
					Engine.time_scale = 1.0
					var d2: Vector3 = g.global_position + Vector3(0, 1.2, 0) - player.cam.global_position
					player.yaw = atan2(-d2.x, -d2.z)
					player.pitch = atan2(d2.y, Vector2(d2.x, d2.z).length())
					player.force_aim = true
					await _w(0.5)
					get_viewport().get_texture().get_image().save_png(out + "_target.png")
					player.fire()
					await _w(0.6)
					print("OW fired at called guard: state=%d los=%s dist=%.0f" % [g.state, los(player.cam.global_position, g.global_position + Vector3(0, 1.2, 0)), d2.length()])
					get_viewport().get_texture().get_image().save_png(out + "_hit.png")
					player.force_aim = false
					Engine.time_scale = 8.0
				if g.state != 3:
					g.die(Vector3(0, 0, 1))
				shot += 1
	Engine.time_scale = 1.0
	print("OW end phase=%s t=%.0f called=%d kills=%d needed=%d got=%s rescued=%s" % [phase, t, ow_seen, ow_kills, ow_needed, got, rescued])
	await _w(0.5)
	get_viewport().get_texture().get_image().save_png(out + "_end.png")
	get_tree().quit()


func _boardprobe(out: String) -> void:
	await _w(0.5)
	overlay.visible = true
	overlay_label.text = ""
	board.visible = true
	board.queue_redraw()
	await _w(0.5)
	get_viewport().get_texture().get_image().save_png(out + "_a.png")
	role = "sniper"
	board.queue_redraw()
	await _w(0.5)
	get_viewport().get_texture().get_image().save_png(out + "_b.png")
	# 曳光と噴き出し
	role = "infil"
	board.visible = false
	phase = "play"
	overlay.visible = false
	_set_env(false)
	player.active = true
	player.hp = 99999
	ai_off = true
	var gd = guards[0]
	var okp: Vector3 = node_pos(Vector2i(2, 3))
	gd.global_position = okp + Vector3(0.8, gd.global_position.y, -7.0)
	player.global_position = okp + Vector3(0, 0.1, 0)
	player.yaw = 0.0
	player.pitch = 0.0
	env_ref.ambient_light_energy = 1.4
	await _w(0.5)
	env_ref.ambient_light_energy = 1.4
	gd.look_at(Vector3(okp.x, gd.global_position.y, okp.z))
	gd.shoot(9.0)
	await _w(0.06)
	get_viewport().get_texture().get_image().save_png(out + "_tracer.png")
	await _w(0.6)
	gd.die(Vector3(0, 0, 1))
	await _w(0.12)
	get_viewport().get_texture().get_image().save_png(out + "_spurt.png")
	await _w(0.5)
	get_viewport().get_texture().get_image().save_png(out + "_spurt2.png")
	get_tree().quit()


func _outfitprobe(out: String) -> void:
	await _w(0.5)
	_open_loadout()
	await _w(0.8)
	get_viewport().get_texture().get_image().save_png(out + "_bench.png")
	open_outfit()
	await _w(0.3)
	outfit_ui._pick(0, 1)
	outfit_ui._pick(2, 1)
	outfit_ui._pick(3, 1)
	outfit_ui._pick(4, 2)
	await _w(0.4)
	get_viewport().get_texture().get_image().save_png(out + "_outfit.png")
	outfit_ui.close_()
	load_root.close()
	ai_off = true
	phase = "play"
	overlay.visible = false
	_set_env(false)
	player.active = true
	await _w(0.5)
	print("OUTFIT boots step=%.2f run=%.2f gloves wob=%.2f cloth dark=%.2f zoom=%.0f" % [float(of("boots")["step"]), float(of("boots")["run"]), float(of("gloves")["wob"]), float(of("cloth")["dark"]), float(of("zoom")["x"])])
	player.global_position = node_pos(Vector2i(2, 3)) + Vector3(0, 0.1, 0)
	player.toggle_nvg()
	await _w(1.2)
	get_viewport().get_texture().get_image().save_png(out + "_white.png")
	player.toggle_nvg()
	player.toggle_scope()
	await _w(0.8)
	print("OUTFIT scope fov=%.1f (expect 7.2)" % player.cam.fov)
	get_tree().quit()


func _compprobe(out: String) -> void:
	ai_off = true
	phase = "play"
	overlay.visible = false
	obj_label.visible = true
	_set_env(false)
	player.active = true
	player.hp = 99999
	await _w(0.6)
	player.global_position = comp_c + Vector3(0, 0.1, 15.0)
	player.yaw = 0.0
	player.pitch = 0.1
	await _w(0.6)
	get_viewport().get_texture().get_image().save_png(out + "_front.png")
	player.test_iv = Vector2(0, -1)
	await _w(3.2)
	player.test_iv = Vector2.ZERO
	await _w(0.3)
	print("COMP walked in through the door: z=%.1f (door at 10, expect < 9)" % (player.global_position.z - comp_c.z))
	get_viewport().get_texture().get_image().save_png(out + "_hall.png")
	# 階段の部屋へ
	player.global_position = comp_c + Vector3(2.6, 0.1, -8.6)
	player.yaw = -PI / 2
	player.pitch = 0.2
	await _w(0.5)
	get_viewport().get_texture().get_image().save_png(out + "_stairs.png")
	player.test_iv = Vector2(0, -1)
	await _w(5.0)
	player.test_iv = Vector2.ZERO
	await _w(0.4)
	print("COMP climbed stairs: y=%.2f x=%.1f (expect y about 3.4)" % [player.global_position.y, player.global_position.x - comp_c.x])
	player.global_position = comp_c + Vector3(0.0, 3.5, -2.0)
	player.yaw = PI
	player.pitch = 0.0
	await _w(0.5)
	print("COMP upper floor holds: y=%.2f on_floor=%s" % [player.global_position.y, player.is_on_floor()])
	get_viewport().get_texture().get_image().save_png(out + "_upper.png")
	player.global_position = hold_pos + Vector3(2.5, 0.1, 0.5)
	var dv: Vector3 = sister.global_position - player.global_position
	player.yaw = atan2(-dv.x, -dv.z)
	await _w(0.5)
	print("COMP sister y=%.2f guards inside=%d" % [sister.global_position.y, guards.filter(func(g): return g.global_position.distance_to(comp_c) < 14.0).size()])
	get_viewport().get_texture().get_image().save_png(out + "_room.png")
	# 小銃の四倍
	player.give_rifle(2)
	player.switch_to(1)
	player.global_position = node_pos(Vector2i(2, 3)) + Vector3(0, 0.1, 0)
	player.yaw = 0.0
	player.force_aim = true
	env_ref.ambient_light_energy = 1.2
	await _w(1.2)
	env_ref.ambient_light_energy = 1.2
	await _w(0.2)
	print("COMP rifle scope=%s fov=%.1f (expect true 18)" % [player.rscope, player.cam.fov])
	get_viewport().get_texture().get_image().save_png(out + "_rscope.png")
	get_tree().quit()


func _actprobe(out: String) -> void:
	ai_off = true
	phase = "play"
	overlay.visible = false
	obj_label.visible = true
	_set_env(false)
	player.active = true
	player.act_timed = true
	await _w(0.6)
	_update_obj()
	# 扉
	player.global_position = comp_c + Vector3(0.0, 0.1, 5.1)
	player.yaw = PI / 2
	player.pitch = 0.0
	await _w(0.5)
	var d = _near_door()
	print("ACT near door=%s doors=%d" % [d != null, doors.size()])
	get_viewport().get_texture().get_image().save_png(out + "_door_closed.png")
	var hit0 := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(comp_c + Vector3(0, 1.2, 5.1), comp_c + Vector3(-6, 1.2, 5.1), 1))
	interact()
	await _w(1.0)
	var hit1 := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(comp_c + Vector3(0, 1.2, 5.1), comp_c + Vector3(-3.5, 1.2, 5.1), 1))
	print("ACT door closed blocks=%s  after open k=%.2f blocks=%s (expect true 1.00 false)" % [not hit0.is_empty(), float(d["k"]), not hit1.is_empty()])
	get_viewport().get_texture().get_image().save_png(out + "_door_open.png")
	player.test_iv = Vector2(0, -1)
	await _w(2.5)
	player.test_iv = Vector2.ZERO
	print("ACT walked through door: x=%.1f (expect < -3)" % (player.global_position.x - comp_c.x))
	await _w(0.3)
	get_viewport().get_texture().get_image().save_png(out + "_mess.png")
	# くさび
	player.global_position = comp_c + Vector3(-3.0, 0.1, 5.1)
	await _w(0.3)
	var wd = _near_door()
	_door_use(wd)
	await _w(1.5)
	wedge_door()
	await _w(1.8)
	_door_use(wd)
	await _w(0.5)
	print("ACT wedge: wedged=%s left=%d door stays shut t=%.1f (expect true 2 0.0)" % [wd["wedged"], player.wedges, float(wd["t"])])
	# 手当て
	player.hp = 40.0
	player.meds = 1
	player.try_heal()
	await _w(1.5)
	print("ACT heal mid: hp=%.0f act_t=%.1f name=%s (expect 40, >0)" % [player.hp, player.act_t, player.act_name])
	get_viewport().get_texture().get_image().save_png(out + "_heal.png")
	await _w(3.0)
	print("ACT heal done: hp=%.0f meds=%d (expect 120 0)" % [player.hp, player.meds])
	# 中断
	player.hp = 40.0
	player.meds = 1
	player.try_heal()
	await _w(0.5)
	player.hurt(5.0, Vector3.ZERO)
	await _w(4.0)
	print("ACT interrupted heal: hp=%.0f meds=%d (expect 35 1)" % [player.hp, player.meds])
	# 縄
	player.global_position = hold_pos + Vector3(1.5, 0.1, 0.5)
	await _w(0.4)
	interact()
	await _w(1.0)
	print("ACT rope mid rescued=%s" % rescued)
	await _w(2.6)
	print("ACT rope done rescued=%s stage=%d (expect true 3)" % [rescued, stage()])
	# 部屋の見た目
	var views := [["duty", Vector3(-3.0, 0.1, -2.0), Vector3(-9.0, 1.0, -6.0)], ["store", Vector3(3.0, 0.1, 3.0), Vector3(9.0, 1.0, 7.0)], ["bunks", Vector3(-3.0, 3.5, -1.5), Vector3(-9.0, 4.2, -7.0)], ["office", Vector3(3.0, 3.5, 1.5), Vector3(8.0, 4.2, 7.0)], ["cell", Vector3(-3.0, 3.5, 2.0), Vector3(-7.0, 4.2, 6.0)]]
	env_ref.ambient_light_energy = 0.9
	for v in views:
		player.global_position = comp_c + v[1]
		var dv: Vector3 = comp_c + v[2] - (player.global_position + Vector3(0, 1.6, 0))
		player.yaw = atan2(-dv.x, -dv.z)
		player.pitch = atan2(dv.y, Vector2(dv.x, dv.z).length())
		await _w(0.5)
		env_ref.ambient_light_energy = 0.9
		await _w(0.1)
		get_viewport().get_texture().get_image().save_png(out + "_" + v[0] + ".png")
	get_tree().quit()


func _hitprobe(out: String) -> void:
	ai_off = true
	phase = "play"
	overlay.visible = false
	_set_env(false)
	player.active = true
	await _w(0.6)
	var g = guards[guards.size() - 1]
	var o: Vector3 = node_pos(Vector2i(2, 3)) + Vector3(0, 0.1, 0)
	g.global_position = o + Vector3(0, 0, -2.6)
	g.rotation.y = PI
	player.global_position = o
	player.yaw = 0.0
	player.pitch = -0.05
	env_ref.ambient_light_energy = 1.4
	await _w(0.8)
	env_ref.ambient_light_energy = 1.4
	await _w(0.1)
	get_viewport().get_texture().get_image().save_png(out + "_before.png")
	ai_off = false
	player.hp = 99999
	g.hit("torso", 30.0, g.global_position + Vector3(0.05, 1.25, 0.16), Vector3(0, 0, -1))
	await _w(0.22)
	print("HIT sag rig y=%.2f tilt=%.2f stagger=%.2f hp=%.0f (expect y<-0.1)" % [g.rig.position.y, g.rig.rotation.x, g.stagger_t, g.hp])
	get_viewport().get_texture().get_image().save_png(out + "_sag.png")
	ai_off = true
	await _w(2.5)
	print("HIT recovered rig y=%.2f wounds=%d" % [g.rig.position.y, g.wounds])
	get_viewport().get_texture().get_image().save_png(out + "_wound.png")
	get_tree().quit()


func _townprobe(out: String) -> void:
	ai_off = true
	phase = "play"
	overlay.visible = false
	_set_env(false)
	player.active = true
	await _w(0.6)
	print("TOWN houses=%d doors=%d guards=%d comp=%s" % [house_c.size(), doors.size(), guards.size(), comp_c])
	# 詰所の外観
	player.global_position = comp_c + Vector3(-6.0, 0.1, 17.0)
	var dv: Vector3 = comp_c + Vector3(0, 5.0, 0) - (player.global_position + Vector3(0, 1.6, 0))
	player.yaw = atan2(-dv.x, -dv.z)
	player.pitch = 0.2
	await _w(1.0)
	get_viewport().get_texture().get_image().save_png(out + "_hq.png")
	print("TOWN fps at hq=%d" % Engine.get_frames_per_second())
	player.global_position = start
	await _w(1.5)
	print("TOWN fps at gate=%d" % Engine.get_frames_per_second())
	if house_c.is_empty():
		get_tree().quit()
		return
	# 通り抜けられる建物を、南から北へ歩いて抜ける
	var hc: Vector3 = house_c[0]
	player.global_position = hc + Vector3(0, 0.1, 12.0)
	player.yaw = 0.0
	player.pitch = 0.0
	await _w(0.5)
	get_viewport().get_texture().get_image().save_png(out + "_house.png")
	interact()
	await _w(0.8)
	player.test_iv = Vector2(0, -1)
	await _w(5.2)
	interact()
	await _w(3.0)
	player.test_iv = Vector2.ZERO
	print("TOWN walked through house: z=%.1f (start 12, expect < -10)  fps=%d" % [player.global_position.z - hc.z, Engine.get_frames_per_second()])
	get_tree().quit()


func _fpsprobe() -> void:
	ai_off = true
	phase = "play"
	overlay.visible = false
	_set_env(false)
	player.active = true
	await _w(2.0)
	for v in [["gate", start], ["street", node_pos(Vector2i(2, 3))], ["hq outside", comp_c + Vector3(0, 0.1, 15)], ["hq corridor", comp_c + Vector3(0, 0.1, 5)], ["hq upper room", comp_c + Vector3(-6, 3.5, 5)], ["old far corner", node_pos(Vector2i(0, 5))]]:
		player.global_position = v[1] + Vector3(0, 0.1, 0)
		player.yaw = 0.0
		await _w(3.2)
		print("FPS %s = %d" % [v[0], Engine.get_frames_per_second()])
	get_tree().quit()


func _owfightprobe(out: String) -> void:
	role = "sniper"
	_open_loadout()
	await _w(0.6)
	sniper_ui._pick(1, 2)
	sniper_ui._pick(3, 1)
	await _w(0.3)
	get_viewport().get_texture().get_image().save_png(out + "_custom.png")
	sniper_ui.visible = false
	phase = "play"
	overlay.visible = false
	obj_label.visible = true
	_set_env(false)
	player.active = true
	player.hp = 99999
	await _w(0.4)
	_ow_start()
	await _w(1.0)
	print("OWF rifle dmg=%.0f cap=%d sway=%.2f" % [float(player.weapons[1]["dmg"]), int(player.weapons[1]["cap"]), sn_sway()])
	player.force_aim = true
	await _w(0.8)
	print("OWF scope fov=%.1f (14x expect 5.1)" % player.cam.fov)
	player.force_aim = false
	var g = guards[0]
	var ap: Vector3 = ow_agent.global_position
	g.global_position = ap + Vector3(7.0, 0.05, 0.0)
	g.rotation.y = PI / 2
	ow_threat[g] = 1.2
	var hp0: float = g.hp
	var dv: Vector3 = ap + Vector3(3.5, 1, 0) - player.cam.global_position
	player.yaw = atan2(-dv.x, -dv.z)
	player.pitch = atan2(dv.y, Vector2(dv.x, dv.z).length())
	await _w(1.6)
	print("OWF fighting=%s" % ow_fighting)
	get_viewport().get_texture().get_image().save_png(out + "_fight.png")
	var n := 0
	while ow_fighting and phase == "play" and n < 80:
		await _w(0.25)
		n += 1
	print("OWF after %.1fs: guard state=%d hp %.0f -> %.0f, kuga hp=%.0f, phase=%s, fighting=%s" % [n * 0.25 + 1.6, g.state, hp0, g.hp, ow_hp, phase, ow_fighting])
	get_tree().quit()


func _aerialprobe(out: String) -> void:
	ai_off = true
	phase = "play"
	overlay.visible = false
	hud_root.visible = false
	_set_env(false)
	await _w(0.6)
	var cam := Camera3D.new()
	cam.far = 900.0
	add_child(cam)
	cam.current = true
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-1.0, 0.6, 0)
	sun.light_energy = 1.2
	add_child(sun)
	env_ref.ambient_light_energy = 2.0
	for v in [["top", Vector3(0, 230, 1), Vector3.ZERO, 50.0], ["ne", Vector3(150, 90, -130), Vector3(40, 0, -20), 50.0], ["sw", Vector3(-150, 90, 150), Vector3(-20, 0, 30), 50.0], ["hq", comp_c + Vector3(28, 22, 30), comp_c + Vector3(0, 3, 0), 60.0], ["house", house_c[0] + Vector3(-26, 16, 28), house_c[0] + Vector3(0, 3, 0), 60.0], ["street", node_pos(Vector2i(2, 3)) + Vector3(0, 1.7, 14), node_pos(Vector2i(2, 2)) + Vector3(0, 2, 0), 72.0]]:
		cam.global_position = v[1]
		cam.look_at(v[2], Vector3.UP if v[0] != "top" else Vector3(0, 0, -1))
		cam.fov = v[3]
		await _w(0.4)
		env_ref.ambient_light_energy = 2.0
		await _w(0.15)
		get_viewport().get_texture().get_image().save_png(out + "_" + v[0] + ".png")
	get_tree().quit()


func _gateprobe(out: String) -> void:
	ai_off = true
	await _w(0.5)
	who = 3
	_enter_tokyo()
	await _w(2.0)
	get_viewport().get_texture().get_image().save_png(out + "_tokyo.png")
	for gi in [2, 0]:
		plan_gate = gi
		_start()
		await _w(1.2)
		print("GATE %d %s pos=%s yaw=%.2f on_floor=%s" % [gi, gate_name, player.global_position, player.yaw, player.is_on_floor()])
		get_viewport().get_texture().get_image().save_png(out + "_%d.png" % gi)
	get_tree().quit()


func _cqbprobe(out: String) -> void:
	ai_off = true
	phase = "play"
	overlay.visible = false
	_set_env(false)
	player.active = true
	player.hp = 99999
	await _w(0.6)
	# ガラス
	print("CQB panes=%d" % panes.size())
	player.global_position = comp_c + Vector3(0.6, 0.1, -8.0)
	player.yaw = PI / 2
	player.pitch = 0.0
	env_ref.ambient_light_energy = 1.0
	await _w(0.8)
	get_viewport().get_texture().get_image().save_png(out + "_glass.png")
	var alive0 := 0
	for pn in panes:
		if pn["alive"]:
			alive0 += 1
	player.cooldown = 0.0
	player.fire()
	await _w(0.3)
	var alive1 := 0
	for pn in panes:
		if pn["alive"]:
			alive1 += 1
	print("CQB shot glass: %d -> %d panes (expect one fewer)" % [alive0, alive1])
	await _w(0.4)
	get_viewport().get_texture().get_image().save_png(out + "_broken.png")
	# 足を二発：生きたまま倒れる
	var g = guards[guards.size() - 1]
	var o: Vector3 = node_pos(Vector2i(2, 3)) + Vector3(0, 0.1, 0)
	g.global_position = o + Vector3(0, 0, -3.0)
	g.rotation.y = PI
	player.global_position = o
	player.yaw = 0.0
	ai_off = false
	await _w(0.3)
	g.hit("leg", 55.0, g.global_position + Vector3(0.1, 0.5, 0.1), Vector3(0, 0, -1))
	await _w(0.3)
	g.hit("leg", 55.0, g.global_position + Vector3(-0.1, 0.5, 0.1), Vector3(0, 0, -1))
	await _w(1.5)
	print("CQB leg x2: state=%d down_alive=%s wounds=%d in bodies=%s (expect 3 true)" % [g.state, g.down_alive, g.wounds, bodies.has(g)])
	ai_off = true
	player.global_position = g.global_position + Vector3(0, 0.1, 1.6)
	await _w(0.4)
	interact()
	await _w(0.3)
	get_viewport().get_texture().get_image().save_png(out + "_down.png")
	print("CQB menu=%s %s" % [menu_title, menu])
	menu = []
	_guard_talk(g)
	print("CQB talked=%s marks=%d" % [g.talked, marks.size()])
	# 人質
	var h2 = guards[guards.size() - 2]
	h2.global_position = o + Vector3(8, 0, -1.6)
	h2.rotation.y = 0.0
	h2.state = 0
	player.global_position = o + Vector3(8, 0.1, 0)
	player.yaw = 0.0
	player.go_bare()
	await _w(0.5)
	print("CQB behind guard: takedown=%s" % (player.takedown != null))
	interact()
	await _w(0.4)
	print("CQB hostage=%s bare=%s" % [hostage != null, player.bare])
	player.test_iv = Vector2(0, -1)
	await _w(2.0)
	player.test_iv = Vector2.ZERO
	print("CQB moved with hostage: player z=%.1f hostage ahead=%.2f (expect about 0.8)" % [player.global_position.z - o.z, player.global_position.distance_to(h2.global_position)])
	get_viewport().get_texture().get_image().save_png(out + "_hostage.png")
	_hostage_act(1)
	await _w(2.2)
	print("CQB knocked out: state=%d hostage=%s" % [h2.state, hostage != null])
	get_tree().quit()


func _woundprobe(out: String) -> void:
	ai_off = true
	phase = "play"
	overlay.visible = false
	_set_env(false)
	player.active = true
	player.hp = 99999
	await _w(0.6)
	env_ref.ambient_light_energy = 1.6
	var g = guards[guards.size() - 1]
	var o: Vector3 = node_pos(Vector2i(2, 3)) + Vector3(0, 0.1, 0)
	g.global_position = o + Vector3(0, 0, -2.4)
	g.rotation.y = PI
	player.global_position = o
	player.yaw = 0.0
	player.pitch = -0.12
	var wc := Camera3D.new()
	add_child(wc)
	wc.fov = 34.0
	wc.global_position = g.global_position + Vector3(0.5, 1.15, 1.9)
	wc.look_at(g.global_position + Vector3(0, 0.95, 0))
	wc.current = true
	var wl := OmniLight3D.new()
	wl.light_energy = 1.2
	wl.omni_range = 6.0
	add_child(wl)
	wl.global_position = g.global_position + Vector3(0.5, 1.8, 1.8)
	await _w(0.5)
	g.hit("torso", 20.0, g.global_position + Vector3(0.06, 1.28, 0.17), Vector3(0, 0, -1))
	g.hit("leg", 10.0, g.global_position + Vector3(-0.12, 0.62, 0.12), Vector3(0, 0, -1))
	await _w(0.4)
	print("WOUND g=%s state=%d" % [g.global_position, g.state])
	get_viewport().get_texture().get_image().save_png(out + "_0.png")
	await _w(8.0)
	print("WOUND g=%s state=%d" % [g.global_position, g.state])
	get_viewport().get_texture().get_image().save_png(out + "_8.png")
	get_tree().quit()


func _canalprobe(out: String) -> void:
	ai_off = true
	phase = "play"
	overlay.visible = false
	_set_env(false)
	player.active = true
	player.hp = 99999
	await _w(0.6)
	print("CANAL pits=%d" % pits.size())
	player.global_position = Vector3(-13.85, 0.1, 51.0)
	player.yaw = PI
	player.pitch = -0.25
	await _w(0.6)
	get_viewport().get_texture().get_image().save_png(out + "_top.png")
	player.test_iv = Vector2(0, -1)
	await _w(4.5)
	print("CANAL down the ramp: pos=%s (expect y about -3)" % player.global_position)
	player.pitch = 0.0
	await _w(0.3)
	get_viewport().get_texture().get_image().save_png(out + "_floor.png")
	await _w(6.0)
	player.test_iv = Vector2.ZERO
	print("CANAL walked along the bottom: pos=%s on_floor=%s" % [player.global_position, player.is_on_floor()])
	# 暗渠を抜けて北へ：合流まで
	player.global_position = Vector3(-12.85, -2.9, 30.0)
	player.yaw = 0.0
	player.test_iv = Vector2(0, -1)
	await _w(9.0)
	print("CANAL through the covered part: pos=%s (expect z < 8, y about -3)" % player.global_position)
	get_viewport().get_texture().get_image().save_png(out + "_tunnel.png")
	player.test_iv = Vector2.ZERO
	# 坂を上って戻れるか
	player.global_position = Vector3(-13.85, -2.9, 60.5)
	player.yaw = 0.0
	player.test_iv = Vector2(0, -1)
	await _w(5.0)
	player.test_iv = Vector2.ZERO
	print("CANAL up the ramp: pos=%s (expect y about 0)" % player.global_position)
	var bad := 0
	for g in guards:
		if g.global_position.y < -0.5:
			bad += 1
	print("CANAL guards below ground=%d (expect 0)" % bad)
	get_tree().quit()


func _catprobe(out: String) -> void:
	ai_off = true
	phase = "play"
	overlay.visible = false
	_set_env(false)
	player.active = true
	player.hp = 99999
	await _w(0.6)
	env_ref.ambient_light_energy = 1.4
	# 東西の通路：西の階段を上がる
	player.global_position = Vector3(-63.0, 0.1, line_c(1) + 3.3)
	player.yaw = -PI / 2
	player.pitch = 0.1
	await _w(0.5)
	get_viewport().get_texture().get_image().save_png(out + "_stairs.png")
	player.test_iv = Vector2(0, -1)
	await _w(6.5)
	player.test_iv = Vector2.ZERO
	print("CAT up the stairs: pos=%s (expect y about 5.4)" % player.global_position)
	# 踊り場から通路へ、東へ歩く
	player.global_position = Vector3(-51.0, CAT_Y + 0.1, line_c(1))
	player.yaw = -PI / 2
	player.pitch = -0.2
	await _w(0.5)
	get_viewport().get_texture().get_image().save_png(out + "_deck.png")
	player.test_iv = Vector2(0, -1)
	await _w(8.0)
	player.test_iv = Vector2.ZERO
	print("CAT along the deck: pos=%s (expect y 5.4, x > -35)" % player.global_position)
	# 南北の通路から本館の屋上へ
	player.global_position = Vector3(line_c(4), CAT_Y + 0.1, comp_c.z)
	player.yaw = -PI / 2
	player.pitch = 0.0
	await _w(0.5)
	get_viewport().get_texture().get_image().save_png(out + "_tohq.png")
	player.test_iv = Vector2(0, -1)
	await _w(4.0)
	player.test_iv = Vector2.ZERO
	print("CAT onto the hq roof: pos=%s (expect x > 54, y about roof)" % player.global_position)
	# 水路の明るさ
	env_ref.ambient_light_energy = 0.0
	_set_env(false)
	player.global_position = Vector3(-12.85, -2.9, 25.0)
	player.yaw = PI
	await _w(0.6)
	get_viewport().get_texture().get_image().save_png(out + "_canal.png")
	get_tree().quit()


func _bigprobe(out: String) -> void:
	ai_off = true
	phase = "play"
	overlay.visible = false
	player.hp = 99999
	await _w(0.5)
	for gi in 3:
		plan_gate = gi
		_start()
		ai_off = true
		await _w(1.2)
		print("BIG start %d %s pos=%s on_floor=%s" % [gi, gate_name, player.global_position - BIG, player.is_on_floor()])
		get_viewport().get_texture().get_image().save_png(out + "_start%d.png" % gi)
	# 北西の階段：地下から三階まで歩いて上がる
	for lv in range(-1, 2):
		player.global_position = BIG + Vector3(-26.85, lv * BFL + 0.1, -9.1)
		player.yaw = 0.0
		player.pitch = 0.0
		player.test_iv = Vector2(0, -1)
		await _w(4.2)
		player.test_iv = Vector2.ZERO
		print("BIG nw stair from level %d: y=%.2f z=%.1f (expect y %.2f)" % [lv, player.global_position.y, player.global_position.z - BIG.z, (lv + 1) * BFL])
	for lv in range(-1, 2):
		player.global_position = BIG + Vector3(26.85, lv * BFL + 0.1, 9.1)
		player.yaw = PI
		player.test_iv = Vector2(0, -1)
		await _w(4.2)
		player.test_iv = Vector2.ZERO
		print("BIG se stair from level %d: y=%.2f (expect %.2f)" % [lv, player.global_position.y, (lv + 1) * BFL])
	# 吹き抜けの階段
	player.global_position = BIG + Vector3(-7.6, 0.1, -5.2)
	player.yaw = -PI / 2
	player.test_iv = Vector2(0, -1)
	await _w(4.6)
	player.test_iv = Vector2.ZERO
	print("BIG atrium stair: pos=%s (expect y %.2f)" % [player.global_position - BIG, BFL])
	# 写真
	env_ref.ambient_light_energy = 0.25
	for sh in [["hall", Vector3(-7.0, 0.1, 5.0), -PI * 0.75, 0.35], ["balcony", Vector3(-9.2, BFL * 2 + 0.1, -7.2), -PI * 0.7, -0.5], ["corr", Vector3(-24.0, BFL + 0.1, 7.2), -PI / 2, 0.0], ["room", Vector3(10.0, 0.1, -17.0), PI * 0.2, 0.0], ["base", Vector3(-20.0, -BFL + 0.1, -7.2), -PI / 2, 0.0]]:
		player.global_position = BIG + (sh[1] as Vector3)
		player.yaw = float(sh[2])
		player.pitch = float(sh[3])
		await _w(0.7)
		get_viewport().get_texture().get_image().save_png(out + "_%s.png" % sh[0])
	for fp in [["hall 1F", Vector3(-7.0, 0.1, 5.0), -PI * 0.75], ["balcony 3F", Vector3(-9.2, BFL * 2 + 0.1, -7.2), -PI * 0.7], ["corridor B1", Vector3(-20.0, -BFL + 0.1, -7.2), -PI / 2]]:
		player.global_position = BIG + (fp[1] as Vector3)
		player.yaw = float(fp[2])
		player.pitch = 0.0
		await _w(2.0)
		print("BIG fps %s = %d" % [fp[0], Engine.get_frames_per_second()])
	# 見張り：階をまたいで追ってくるか
	var n_in := 0
	var fell := 0
	for gd in guards:
		if gd.indoor:
			n_in += 1
			if absf(gd.global_position.y - gd.home.y) > 0.6:
				fell += 1
	print("BIG indoor guards=%d off their floor=%d (expect 0)" % [n_in, fell])
	var chaser = null
	for gd in guards:
		if gd.indoor and gd.kind == "post" and gd.home.y < -1.0:
			chaser = gd
			break
	player.global_position = BIG + Vector3(-22.0, BFL + 0.1, -14.0)
	var tgt := player.global_position
	var t := 0.0
	while t < 40.0 and chaser.global_position.distance_to(tgt) > 2.5:
		var w: Vector3 = in_nav(chaser, tgt)
		var dv := Vector3(w.x - chaser.global_position.x, 0, w.z - chaser.global_position.z)
		if dv.length() > 0.05:
			chaser.velocity.x = dv.normalized().x * 3.2
			chaser.velocity.z = dv.normalized().z * 3.2
		chaser.velocity.y -= 12.0 * 0.05
		if chaser.is_on_floor():
			chaser.velocity.y = -0.5
		chaser.move_and_slide()
		_doors_tick(0.05)
		await get_tree().physics_frame
		t += 1.0 / 60.0
		if int(t * 60.0) % 240 == 0:
			print("BIG  chase t=%.0f pos=%s goal=%d way=%s vel=%s" % [t, chaser.global_position - BIG, chaser.in_goal, w - BIG, chaser.velocity])
	print("BIG chaser from basement to 2F stair room: dist=%.1f y=%.2f t=%.0f (expect dist < 2.5, y %.2f)" % [chaser.global_position.distance_to(tgt), chaser.global_position.y, t, BFL])
	get_tree().quit()


func _insecprobe(out: String) -> void:
	phase = "play"
	overlay.visible = false
	player.hp = 99999
	await _w(0.5)
	plan_gate = 0
	_start()
	ai_off = false
	for gd in guards.duplicate():
		guards.erase(gd)
		gd.queue_free()
	await _w(0.5)
	print("INSEC cams indoor=%d beams indoor=%d" % [cams.size() - in_cam0, beams.size() - in_beam0])
	# カメラ：三階の留置室前の廊下に立つ
	var a0 := cam_alarms
	player.global_position = BIG + Vector3(-12.0, BFL * 2 + 0.1, 7.2)
	player.yaw = -PI / 2
	player.pitch = 0.2
	await _w(0.6)
	get_viewport().get_texture().get_image().save_png(out + "_cam.png")
	var n := 0
	while cam_alarms == a0 and n < 40:
		await _w(0.25)
		n += 1
	print("INSEC stood in front of the 3F camera: alarms %d -> %d after %.1fs (expect +1)" % [a0, cam_alarms, n * 0.25])
	# 下の階の同じ場所では映らない
	a0 = cam_alarms
	player.global_position = BIG + Vector3(-12.0, 0.1, 7.2)
	await _w(5.0)
	print("INSEC same spot two floors below: alarms %d -> %d (expect no change)" % [a0, cam_alarms])
	# 赤外線：二階の南の回廊を横切る
	var b0 := beam_alarms
	player.global_position = BIG + Vector3(-11.5, BFL + 0.1, 7.2)
	player.yaw = PI / 2
	player.pitch = 0.0
	await _w(0.8)
	get_viewport().get_texture().get_image().save_png(out + "_beam.png")
	player.test_iv = Vector2(0, -1)
	await _w(3.0)
	player.test_iv = Vector2.ZERO
	print("INSEC walked through the 2F beam: x=%.1f alarms %d -> %d (expect +1)" % [player.global_position.x - BIG.x, b0, beam_alarms])
	# 一階の同じ所を歩いても鳴らない
	b0 = beam_alarms
	for bm in beams:
		bm["cool"] = 0.0
	player.global_position = BIG + Vector3(-11.5, 0.1, 7.2)
	player.test_iv = Vector2(0, -1)
	await _w(3.0)
	player.test_iv = Vector2.ZERO
	print("INSEC same walk one floor below: alarms %d -> %d (expect no change)" % [b0, beam_alarms])
	# 撃って壊す
	var ci := in_cam0
	player.global_position = cams[ci]["pos"] + Vector3(-5.0, -2.65, -3.0)
	player.force_aim = true
	_aim(cams[ci]["pos"])
	await _w(1.0)
	player.fire()
	await _w(0.5)
	print("INSEC shot the hall camera: dead=%s (expect true)" % cams[ci]["dead"])
	get_tree().quit()


func _probeprobe(out: String) -> void:
	phase = "play"
	overlay.visible = false
	player.hp = 99999
	await _w(0.5)
	plan_gate = 0
	_start()
	ai_off = true
	await _w(0.5)
	# 三階、南の寝室の扉の前。中に見張りが一人立っている
	player.global_position = BIG + Vector3(-12.0, BFL * 2 + 0.1, 7.3)
	player.yaw = PI
	player.pitch = 0.0
	await _w(0.6)
	var gd = null
	for x in guards:
		if x.indoor and x.global_position.distance_to(BIG + Vector3(-12.0, BFL * 2, 14.0)) < 2.0:
			gd = x
	print("PROBE guard in the room=%s, door near=%s, player sees him=%s (expect true true false)" % [gd != null, _near_door() != null, los(player.cam.global_position, gd.global_position + Vector3(0, 1.1, 0))])
	get_viewport().get_texture().get_image().save_png(out + "_before.png")
	marks.clear()
	probe_use()
	await _w(1.0)
	print("PROBE on=%s under door=%s cam=%s player active=%s seen=%d marked=%s (expect true true, z > 8.4, false, 1, true)" % [probe_on, probe_door, probe_cam.global_position - BIG, player.active, probe_seen, marks.has(gd)])
	get_viewport().get_texture().get_image().save_png(out + "_door.png")
	var ev := InputEventMouseMotion.new()
	ev.relative = Vector2(-300, 0)
	_probe_input(ev)
	await _w(0.4)
	print("PROBE turned: yaw=%.2f (expect about 0.66)" % probe_yaw)
	probe_close()
	await _w(0.3)
	print("PROBE closed: on=%s player active=%s player cam=%s (expect false true true)" % [probe_on, player.active, player.cam.current])
	# 扉のない所：角から先へ伸ばす
	player.global_position = BIG + Vector3(-9.2, BFL + 0.1, -4.0)
	player.yaw = 0.0
	player.pitch = 0.0
	await _w(0.4)
	probe_use()
	await _w(1.0)
	print("PROBE pole: on=%s under door=%s ahead=%.1f m (expect true false, 2 to 3)" % [probe_on, probe_door, probe_cam.global_position.distance_to(player.cam.global_position)])
	get_viewport().get_texture().get_image().save_png(out + "_pole.png")
	get_tree().quit()


func _firstprobe(arg: String) -> void:
	await _w(0.5)
	var out := arg.get_slice(":", 0)
	for gi in [int(arg.get_slice(":", 1))]:
		plan_gate = gi
		_start()
		ai_off = false
		await _w(1.0)
		var hp0: float = player.hp
		await _w(5.0)
		get_viewport().get_texture().get_image().save_png(out + "_%d.png" % gi)
		player.nvg = true
		await _w(1.0)
		get_viewport().get_texture().get_image().save_png(out + "_%d_nv.png" % gi)
		player.nvg = false
		player.yaw = [PI, PI * 0.5, 0.0][gi]
		player.pitch = [-0.15, -0.3, 0.75][gi]
		await _w(1.0)
		get_viewport().get_texture().get_image().save_png(out + "_%d_back.png" % gi)
		await _w(4.0)
		var worst := 0
		var near := 1e9
		var n := 0
		for gd in guards:
			if gd.indoor:
				n += 1
				worst = maxi(worst, gd.state if gd.state < 3 else 0)
				near = minf(near, gd.global_position.distance_to(start))
		print("FIRST %s: stood still 12s, hp %.0f -> %.0f, highest guard state=%d (0 calm), nearest=%.0f m, guards=%d, phase=%s" % [gate_name, hp0, player.hp, worst, near, n, phase])
	get_tree().quit()


func _keyprobe(out: String) -> void:
	await _w(0.5)
	force_lock = true
	plan_gate = 0
	_start()
	player.hp = 99999
	await _w(0.5)
	# 立ったまま 30 秒：誰か寄ってくるか
	for k in 3:
		await _w(10.0)
		var near := 1e9
		var worst := 0
		for gd in guards:
			if gd.indoor and gd.state < 3:
				near = minf(near, gd.global_position.distance_to(player.global_position))
				worst = maxi(worst, gd.state)
		print("KEY still %d s: nearest=%.0f m highest state=%d cam alarms=%d beam alarms=%d" % [(k + 1) * 10, near, worst, cam_alarms, beam_alarms])
	ai_off = true
	var c: Vector3 = cell_door["c"]
	player.global_position = Vector3(c.x, hold_pos.y + 0.1, c.z - 1.0)
	await _w(0.4)
	_door_use(cell_door)
	await _w(0.6)
	print("KEY locked door without key: open=%.1f locked=%s (expect 0.0 true), near door is the cell door=%s" % [float(cell_door["t"]), cell_door["locked"], _near_door() == cell_door])
	key_guard.die(Vector3(1, 0, 0))
	await _w(0.5)
	player.global_position = key_guard.global_position + Vector3(0.8, 0.1, 0)
	await _w(0.6)
	print("KEY after standing by the fallen key guard: has_key=%s (expect true)" % has_key)
	player.global_position = Vector3(c.x, hold_pos.y + 0.1, c.z - 1.0)
	await _w(0.4)
	_door_use(cell_door)
	await _w(1.0)
	print("KEY door with key: open=%.1f locked=%s (expect 1.0 false)" % [float(cell_door["t"]), cell_door["locked"]])
	get_viewport().get_texture().get_image().save_png(out + "_cell.png")
	player.global_position = hold_pos + Vector3(1.0, 0.1, 0)
	await _w(0.5)
	interact()
	await _w(0.5)
	print("KEY rope with guards alive: watchers=%d rescued=%s acting=%s (expect 2 or more, false)" % [_cell_watch(), rescued, player.act_t > 0.0 if "act_t" in player else false])
	for gd in guards.duplicate():
		if gd.state < 3 and gd.global_position.distance_to(hold_pos) < 8.0 and absf(gd.global_position.y - hold_pos.y) < 2.0:
			gd.die(Vector3(1, 0, 0))
	await _w(0.5)
	var n0 := guards.size()
	_rescue_done()
	ai_off = false
	await _w(14.0)
	var al := 0
	for gd in guards:
		if gd.state == 2:
			al += 1
	print("KEY after rescue: watchers=%d rescued=%s guards %d -> %d, alerted=%d (expect 0 true, more, some)" % [_cell_watch(), rescued, n0, guards.size(), al])
	get_tree().quit()
