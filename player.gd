extends CharacterBody3D
# 一人称の主人公。歩く・走る（疲労あり）・しゃがむ・構える・撃つ（反動あり）。
# 画面に照準や残弾は出さない。

const WALK := 2.6
const RUN := 5.6
const CROUCH := 1.3
const SENS := 0.0022

var main
var active := false
var armed := true
var demo := false
var test_sprint := false
var force_aim := false
const MAX_HP := 130.0      # 見張りと同じ体力
var hp := MAX_HP
var leg_hit := false
var arm_hit := false
var vest := false
var hurt_flash := 0.0
var hurt_t := 99.0
var stones := 3
var meds := 1
var smokes := 1
var flashes := 0
var has_nvg := true
var has_scope := true
var nvg := false
var scope := false
var blind := 0.0
var dying := false
var shot_range := 200.0
var rscope := false
var wedges := 3               # 扉に噛ませるくさび
var act_t := 0.0              # 時間のかかる行動（手当て、写し、縄など）の残り
var act_dur := 0.0
var act_name := ""
var act_cb: Callable
var act_var := 0              # 動きの型（毎回どれかになる）
var act_k := 0.0
var act_timed := false
var act_snd := 0.0
var draw_side := 1.0
var burst := 0.0              # 続けて撃った数。反動が積み上がる
var burst_side := 0.0         # その連射で銃口が流れる向き
var kick_roll := 0.0
var flash_on := 0.0           # 発砲炎が見えている残り時間（一、二フレーム）           # 小銃の四倍スコープを覗いている
var last_zone := "torso"
var step_t := 0.0
var test_iv := Vector2.ZERO
var test_jump := false
var test_hold := false
var bare := false             # 素手
var aim_prev := 0.0
var draw := 0.0               # 持ち替え直後。1 から 0 へ、下から持ち上げる
var bare_up := 0.0            # 素手を構えている度合い（近くに相手がいるか、殴った直後だけ上げる）
var takedown = null           # いま背後を取れている見張り
var look_lag := Vector2.ZERO  # 視点を振ったときの手の遅れ
var land := 0.0               # 着地の沈み（ばね）
var land_v := 0.0
var was_floor := true
var fall_v := 0.0
var step_n := 0
var breath_ph := 0.0
var breath_t := 0.0
var breath_in := true
var beat_t := 0.0
var flinch := 0.0
var lean := 0.0
var wob := Vector2.ZERO       # 手のブレ（弾もこの分だけずれる）
var shock := 0.0              # 撃たれた・弾がかすめた直後の震え
var tremor := Vector2.ZERO
var hold_left := 4.0          # 息を止めていられる残り秒
var holding := false
var drip := 0.0
var hit_ind := 0.0
var hit_from := Vector3.ZERO
var yaw := 0.0
var pitch := 0.0
var stam := 1.0
var exhausted := false
var crouch := 0.0
var aim := 0.0
var bob := 0.0
var kick := Vector2.ZERO      # 視点の跳ね上がり
var gun_kick := 0.0
var cooldown := 0.0
var weapons: Array = []
var cur := 0
var hands: Node3D
var hands_anim: AnimationPlayer
var hand_anchor: BoneAttachment3D
var anchor_rest: Transform3D
var gesture_t:=0.0
var lower:=0.0
var last_pose:=""
var effect:Sprite3D
var flash_id:=0

var head: Node3D
var cam: Camera3D
var flash: OmniLight3D
var col: CollisionShape3D


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1 | 4 | 16
	col = CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.75
	col.shape = cap
	col.position.y = 0.875
	add_child(col)
	head = Node3D.new()
	head.position.y = 1.62
	add_child(head)
	cam = Camera3D.new()
	cam.fov = 72.0
	cam.near = 0.03
	cam.far = 400.0
	cam.current = true
	head.add_child(cam)
	flash = OmniLight3D.new()
	flash.light_color = Color(1.0, 0.8, 0.5)
	flash.light_energy = 0.0
	flash.omni_range = 8.0
	flash.position = Vector3(0.1, -0.05, -0.8)
	cam.add_child(flash)
	_add_weapon({
		"id": "pistol", "path": "res://assets/pistol.glb", "cap": 12, "mag": 12, "mags": 3,
		"dmg": 55.0, "noise": 8.0, "auto": false, "rate": 0.16, "kick": 0.03, "snd": "pistol", "db": -6.0, "flash": 2.5,
		"hip": Vector3(0.12, -0.085, -0.3), "ads": Vector3(0.0, -0.002, -0.27),
	})


	hands=main.edition("fp_arms")
	cam.add_child(hands)
	hands_anim=hands.find_child("AnimationPlayer",true,false) as AnimationPlayer
	var rig:=hands.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	hand_anchor=BoneAttachment3D.new()
	rig.add_child(hand_anchor)
	hand_anchor.bone_name="Root"
	anchor_rest=rig.get_bone_global_rest(rig.find_bone("Root")).affine_inverse()
	_bind_model(weapons[0].node)
	# 素手の構え：拳銃の構えから両手を左右に離した形を作る
	var src := hands_anim.get_animation("Pistol_Aim")
	if src and not hands_anim.has_animation("Unarmed"):
		var un := src.duplicate(true) as Animation
		for ti in un.get_track_count():
			if un.track_get_type(ti) != Animation.TYPE_POSITION_3D:
				continue
			var tp := String(un.track_get_path(ti))
			var off := Vector3.ZERO
			if tp.ends_with("LowerArm.L"):
				off = Vector3(-0.1, 0.0, 0.0)
			elif tp.ends_with("LowerArm.R"):
				off = Vector3(0.12, 0.0, 0.0)
			if off != Vector3.ZERO:
				for ki in un.track_get_key_count(ti):
					un.track_set_key_value(ti, ki, (un.track_get_key_value(ti, ki) as Vector3) + off)
		un.loop_mode = Animation.LOOP_LINEAR
		hands_anim.get_animation_library(hands_anim.get_animation_library_list()[0]).add_animation("Unarmed", un)
	for name_ in ["Rifle_Aim","Pistol_Aim","Sprint_Lowered"]:
		if hands_anim.has_animation(name_):hands_anim.get_animation(name_).loop_mode=Animation.LOOP_LINEAR
	for mi in hands.find_children("*","MeshInstance3D",true,false):
		mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	effect=Sprite3D.new()
	effect.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	effect.shaded=false
	effect.visible=false
	effect.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cam.add_child(effect)


# 時間のかかる行動を始める。終わると cb を呼ぶ。撃たれると中断する
func start_act(label: String, dur: float, cb: Callable) -> bool:
	if act_t > 0.0 or dying:
		return false
	if main.test_out != "" and not act_timed:
		cb.call()
		return true
	act_t = dur
	act_dur = dur
	act_name = label
	act_cb = cb
	act_var = randi() % 3
	act_snd = 0.0
	scope = false
	return true


func cancel_act() -> void:
	if act_t > 0.0:
		act_t = 0.0
		main.toast(act_name + "を中断した")


func _act_tick(dt: float) -> void:
	act_k = move_toward(act_k, 1.0 if act_t > 0.0 else 0.0, dt * 4.5)
	if act_t <= 0.0:
		return
	act_t -= dt
	act_snd -= dt
	if act_snd <= 0.0:
		act_snd = randf_range(0.55, 0.95)
		main.sfx("cloth", null, -12.0)
	if act_t <= 0.0:
		act_t = 0.0
		if act_cb.is_valid():
			act_cb.call()


func try_heal() -> void:
	if meds > 0 and (hp < MAX_HP or leg_hit or arm_hit):
		start_act("手当て", 2.4 if main.skill() == "medic" else 3.8, _heal_done)


func _heal_done() -> void:
	if meds <= 0:
		return
	meds -= 1
	hp = MAX_HP if main.skill() == "medic" else minf(MAX_HP, hp + 80.0)
	leg_hit = false
	arm_hit = false
	main.toast("手当てをした　残り %d" % meds)


func _gesture(clip:String,duration:float) -> void:
	gesture_t=duration
	last_pose=""
	if hands_anim.current_animation==clip:hands_anim.stop(true)
	if hands_anim.has_animation(clip):
		var speed:=hands_anim.get_animation(clip).length/maxf(duration,.05)
		hands_anim.play(clip,.052,speed)


func _bind_model(node:Node3D) -> void:
	node.reparent(hand_anchor,false)
	node.transform=anchor_rest


func _add_weapon(w: Dictionary) -> void:
	var slot:=weapons.size()
	var node:Node3D=main.weapon_scene(slot)
	cam.add_child(node)
	if hand_anchor:_bind_model(node)
	main.apply_appearance(node,slot)
	for mi in node.find_children("*","MeshInstance3D",true,false):
		mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w["node"]=node
	w["anchor"]=Vector3.ZERO
	w["hip"]=Vector3(.121,-.124,-.335) if slot==0 else Vector3(.125,-.175,-.446)
	w["ads"]=Vector3(0,-.061,-.29) if slot==0 else Vector3(0,-.118,-.452)
	node.visible = false
	weapons.append(w)


func has_rifle() -> bool:
	return weapons.size() > 1


func give_rifle(mags: int) -> void:
	if has_rifle():
		weapons[1]["mags"] = int(weapons[1]["mags"]) + mags
		return
	_add_weapon({
		"id": "rifle", "path": "res://assets/rifle.glb", "cap": 30, "mag": 30, "mags": mags,
		"dmg": 80.0, "noise": 60.0, "auto": true, "rate": 0.1, "kick": 0.022, "snd": "rifle", "db": -2.0, "flash": 6.0,
		"hip": Vector3(0.1, -0.1, 0.16), "ads": Vector3(0.0, -0.002, 0.2),
	})


func switch_to(i: int) -> void:
	if i < weapons.size() and (i != cur or bare):
		cur = i
		bare = false
		draw = 1.0
		draw_side = [1.0, -0.7, 0.3].pick_random()
		main.sfx("cloth", null, -10.0)
		gesture_t=0.0
		last_pose=""
		cooldown = 0.5
		main.sfx("handle", null, -7.0)


func apply_loadout(d: Dictionary) -> void:
	main.apply_appearance(weapons[0].node,0)
	weapons[0]["mags"] = int(d.get("mag", 3))
	if int(d.get("extmag", 0)) > 0:
		weapons[0]["cap"] = 17
	weapons[0]["mag"] = weapons[0]["cap"]
	meds = int(d.get("med", 1)) + (1 if main.skill() == "medic" else 0)
	smokes = int(d.get("smoke", 1))
	flashes = int(d.get("flash", 0))
	has_nvg = int(d.get("nvg", 1)) > 0
	has_scope = int(d.get("scope", 1)) > 0
	stones = int(d.get("stone", 1)) * 3
	vest = int(d.get("vest", 0)) > 0
	if int(d.get("rifle", 0)) > 0:
		give_rifle(2)


func _unhandled_input(e: InputEvent) -> void:
	if demo or not active:
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var k := 0.55 if aim > 0.5 else 1.0
		if scope and main.role == "sniper":
			k = float(main.sn("bipod")["sens"]) / float(main.sn("scope")["x"])
		elif scope:
			k = 1.0 / float(main.of("zoom")["x"])
		elif rscope:
			k = 0.32
		k *= float(main.opt["sens"])
		yaw -= e.relative.x * SENS * k
		pitch = clampf(pitch - e.relative.y * SENS * k * (-1.0 if main.opt["invert"] else 1.0), -1.45, 1.45)
		look_lag = (look_lag + Vector2(e.relative.x, e.relative.y) * 0.0005 * k).limit_length(0.06)
	elif e is InputEventMouseButton and e.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif e.button_index == MOUSE_BUTTON_LEFT:
			fire()
	elif e is InputEventKey and e.pressed and not e.echo:
		var kc: int = e.physical_keycode
		var K: Dictionary = main.keys
		if kc == KEY_ESCAPE:
			main.open_settings()
			get_viewport().set_input_as_handled()
		elif kc == int(K["reload"]):
			reload()
		elif kc == int(K["interact"]):
			main.interact()
		elif kc == int(K["stone"]):
			throw_item(false)
		elif kc == int(K["smoke"]):
			throw_item(true)
		elif kc == int(K["nvg"]):
			toggle_nvg()
		elif kc == int(K["scope"]):
			toggle_scope()
		elif kc == int(K["flash"]):
			throw_flash()
		elif kc == int(K["weapon1"]):
			if not main.menu_active():
				switch_to(0)
		elif kc == int(K["weapon2"]):
			if not main.menu_active():
				switch_to(1)
		elif kc == int(K["unarmed"]):
			if not main.menu_active():
				go_bare()
		elif kc == int(K["map"]):
			main.toggle_map()
		elif kc == int(K.get("wedge", KEY_X)):
			main.wedge_door()
		elif kc == int(K["heal"]):
			try_heal()


# 弾がかすめた：当たらなくても体がすくんで手が震える
func near_miss() -> void:
	shock = minf(1.0, shock + 0.4)
	main.sfx("whiz", null, -5.0)
	kick += Vector2(randf_range(-0.006, 0.006), randf_range(-0.004, 0.006))


func mod() -> Dictionary:
	return main.MODS[cur][main.mods[cur]]


func go_bare() -> void:
	if bare or not armed:
		return
	bare = true
	draw = 0.6
	gesture_t = 0.0
	last_pose = ""
	cooldown = 0.4
	main.sfx("cloth", null, -8.0)


# 素手で殴る。気づかれていない背後からなら音もなく落とせる
func punch() -> void:
	if act_t > 0.0:
		return
	cooldown = 0.55
	_gesture("Throw", 0.5)
	main.sfx("cloth", null, -7.0)
	stam = maxf(0.0, stam - 0.06)
	get_tree().create_timer(0.2).timeout.connect(_punch_hit)


func _punch_hit() -> void:
	var dir := -cam.global_transform.basis.z
	var q := PhysicsRayQueryParameters3D.create(cam.global_position, cam.global_position + dir * 1.7)
	q.exclude = [get_rid()]
	q.collision_mask = 1 | 2
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit and hit.collider.has_meta("zone"):
		kick += Vector2(randf_range(-0.01, 0.01), 0.012)
		main.sfx("thud", null, -5.0)
		if not hit.collider.get_meta("guard").struck(dir):
			main.make_noise(global_position, 5.0)
	elif hit:
		main.sfx("thud", null, -12.0)


func key(k: Key) -> bool:
	return active and not demo and Input.is_physical_key_pressed(k)


func cooldown_for_reload() -> float:
	return 1.6 if cur == 0 else 2.2


func reload() -> void:
	if act_t > 0.0:
		return
	if not armed or bare:
		return
	var w: Dictionary = weapons[cur]
	if int(w["mags"]) > 0 and cooldown <= 0.0:
		get_tree().create_timer(cooldown_for_reload() * 0.3).timeout.connect(main.sfx.bind("mag", null, -7.0))
		get_tree().create_timer(cooldown_for_reload() * 0.72).timeout.connect(main.sfx.bind("mag", null, -4.0))
		main.sfx("cloth", null, -12.0)
		w["mags"] = int(w["mags"]) - 1
		w["mag"] = w["cap"]
		cooldown = 1.6 if cur == 0 else 2.2
		_gesture("Pistol_Reload" if cur==0 else "Rifle_Reload",cooldown)
		main.sfx("click", null, -8.0)


func hurt(dmg: float, _from: Vector3, zone := "torso") -> void:
	cancel_act()
	if main.phase != "play":
		return
	last_zone = zone
	# 見張りと同じ当たり分け：頭は即死、胴はそのまま、脚と腕は軽減して後遺症が残る
	if zone == "head":
		hp = 0.0
	elif zone == "leg":
		hp -= dmg * 0.55
		if not leg_hit:
			main.toast("脚を撃たれた")
		leg_hit = true
	elif zone == "arm":
		hp -= dmg * 0.45
		if not arm_hit:
			main.toast("腕を撃たれた")
		arm_hit = true
	else:
		hp -= dmg * (0.6 if vest else 1.0)
	hurt_flash = 1.0
	hurt_t = 0.0
	shock = 1.0
	hit_ind = 1.0
	hit_from = _from
	for j in 3:
		main.blood_decal(global_position + Vector3(randf_range(-0.35, 0.35), 0, randf_range(-0.35, 0.35)), randf_range(0.04, 0.1), true)
	flinch = 1.0 if randf() < 0.5 else -1.0
	kick += Vector2(randf_range(-0.03, 0.03), randf_range(-0.01, 0.03))
	main.sfx("thud", null, -4.0)
	if hp <= 0.0:
		main.player_dead()


func toggle_nvg() -> void:
	if main.phase != "play":
		return
	if not has_nvg:
		main.toast("暗視装置は持ってきていない")
		return
	nvg = not nvg
	main.sfx("click", null, -4.0)


func toggle_scope() -> void:
	if main.phase != "play":
		return
	if not has_scope:
		main.toast("単眼鏡は持ってきていない")
		return
	scope = not scope
	hands.visible = not scope
	main.sfx("cloth", null, -6.0)


func throw_flash() -> void:
	if not armed or scope or main.phase != "play":
		return
	if flashes <= 0:
		main.toast("閃光弾はない")
		return
	flashes -= 1
	_gesture("Throw",.82)
	var from := cam.global_position
	var to := from - cam.global_transform.basis.z * 13.0
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.collision_mask = 1
	var hitd := get_world_3d().direct_space_state.intersect_ray(q)
	var pt: Vector3 = (hitd.position + hitd.normal * 0.3) if hitd else to
	pt.y = 0.0
	main.spawn_flash(pt)


func throw_item(smoke: bool) -> void:
	if not armed:
		return
	if smoke:
		if smokes <= 0:
			return
		smokes -= 1
	else:
		if stones <= 0:
			return
		stones -= 1
	_gesture("Throw",.82)
	var from := cam.global_position
	var to := from - cam.global_transform.basis.z * (12.0 if smoke else 16.0)
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.collision_mask = 1
	var hitd := get_world_3d().direct_space_state.intersect_ray(q)
	var p: Vector3 = hitd.position if hitd else to
	p.y = 0.0
	main.sfx("thud", p + Vector3(0, 0.2, 0), -2.0)
	if smoke:
		main.spawn_smoke(p)
	else:
		main.make_noise(p, 13.0)


func fire() -> void:
	if act_t > 0.0:
		return
	if not armed or cooldown > 0.0:
		return
	if scope and main.role != "sniper":
		toggle_scope()
		return
	if main.drag != null:
		main._drag_drop()
		return
	if bare:
		punch()
		return
	var md := mod()
	var w: Dictionary = weapons[cur]
	if int(w["mag"]) <= 0:
		main.sfx("click", null, -8.0)
		cooldown = 0.25
		return
	w["mag"] = int(w["mag"]) - 1
	cooldown = w["rate"]
	main.sfx(w["snd"], null, float(w["db"]) + float(md["db"]))
	main.make_noise(global_position, float(w["noise"]) * float(md["noise"]))
	var hip := 1.0 - aim
	var kv: float = float(w["kick"]) * float(md["kick"])
	# 反動：鋭く跳ねて、横にも流れる。連射すると同じ向きへ積み上がり、跳ねた分は全部は戻らない
	if burst < 0.5:
		burst_side = randf_range(-1.0, 1.0)
	burst = minf(burst + 1.0, 8.0)
	kick += Vector2((burst_side * 0.3 + randf_range(-0.35, 0.35)) * kv * (0.7 + 0.1 * burst), kv * randf_range(0.85, 1.25) * (1.0 + 0.05 * burst) + hip * 0.02)
	pitch = minf(pitch + kv * 0.3, 1.45)
	yaw -= burst_side * kv * 0.06
	kick_roll = randf_range(-1.0, 1.0)
	_gesture("Pistol_Fire" if cur==0 else "Rifle_Fire",.19 if cur==0 else .10)
	flash_id=flash_id%4+1
	effect.texture=load("res://edition/textures/muzzle_flash_0%d.png"%flash_id)
	# 発砲炎：一瞬だけ。大きさも形も毎回ちがう。消音器つきはほぼ見えない
	var supp: bool = (cur == 0 and int(main.mods[0]) == 1) or (main.role == "sniper" and float(w["noise"]) < 20.0)
	var fb := randf_range(0.6, 1.3) * (0.45 if randf() < 0.2 else 1.0)
	effect.pixel_size=(.00015 if cur==0 else .00031) * fb
	flash_on = 0.0 if (supp or scope or rscope) else randf_range(0.02, 0.034)
	effect.rotation.z=randf()*TAU
	effect.visible=true
	gun_kick = 1.0
	flash.light_energy = float(w["flash"]) * (0.05 if supp else fb * 1.8)
	var spread := 0.004 + hip * 0.03 + (0.02 if velocity.length() > 3.0 else 0.0) + (0.02 if arm_hit else 0.0)
	spread *= float(md["spread"])
	var sn: bool = (scope and main.role == "sniper") or rscope
	if sn:
		spread = 0.0005
	# 弾は銃口の向きへ飛ぶ。手がブレていれば、そのぶん外れる
	var dir := -cam.global_transform.basis.z - cam.global_transform.basis.x * wob.x + cam.global_transform.basis.y * wob.y
	if sn:
		dir = -cam.global_transform.basis.z      # 照準の揺れは視界そのものに出ている
	dir = (dir + cam.global_transform.basis.x * randf_range(-spread, spread) + cam.global_transform.basis.y * randf_range(-spread, spread)).normalized()
	var q := PhysicsRayQueryParameters3D.create(cam.global_position, cam.global_position + dir * shot_range)
	q.exclude = [get_rid()]
	q.collision_mask = 1 | 2 | 8
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit and hit.collider.has_meta("glass"):
		# ガラスは割れて、弾はそのまま抜ける
		main.break_glass(int(hit.collider.get_meta("glass")), hit.position)
		q = PhysicsRayQueryParameters3D.create(hit.position + dir * 0.1, cam.global_position + dir * shot_range)
		q.exclude = [get_rid()]
		q.collision_mask = 1 | 2
		hit = get_world_3d().direct_space_state.intersect_ray(q)
	if hit and hit.collider.has_meta("cam"):
		main.cam_shot(hit.collider.get_meta("cam"))
	elif hit and hit.collider.has_meta("zone"):
		hit.collider.get_meta("guard").hit(hit.collider.get_meta("zone"), float(w["dmg"]) * float(md["dmg"]), hit.position, dir)
	elif hit:
		var d := Decal.new()
		d.texture_albedo = load("res://edition/textures/impact_concrete.png")
		d.size = Vector3(0.09, 0.3, 0.09)
		get_parent().add_child(d)
		d.global_position = hit.position
		var n: Vector3 = hit.normal
		if absf(n.y) < 0.99:
			d.look_at(hit.position + n.cross(Vector3.UP), n)


func _physics_process(dt: float) -> void:
	if dying:
		return
	var iv := Vector2.ZERO
	var K: Dictionary = main.keys
	if key(K["forward"]): iv.y -= 1
	if key(K["back"]): iv.y += 1
	if key(K["left"]): iv.x -= 1
	if key(K["right"]): iv.x += 1
	if test_iv != Vector2.ZERO:
		iv = test_iv
	iv = iv.normalized()
	var want_crouch := key(K["crouch"])
	var want_aim: bool = armed and not bare and main.role != "sniper" and (force_aim or (active and not demo and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)))
	hurt_flash = move_toward(hurt_flash, 0.0, dt * 1.6)
	hurt_t += dt
	var mend: float = main.sk("medic", 80.0, 45.0)
	if hurt_t > 5.0 and hp < mend and hp > 0.0:
		hp = minf(mend, hp + 3.0 * dt)
	var sprint: bool = (key(K["sprint"]) and iv.y < 0 and not exhausted and not want_crouch and not want_aim) or test_sprint
	crouch = move_toward(crouch, 1.0 if want_crouch else 0.0, dt * 5.0)
	aim = move_toward(aim, 1.0 if want_aim else 0.0, dt * 6.0 * (1.0 if bare else float(mod()["aim"])))
	if active and not demo and armed and not bare and weapons[cur]["auto"] and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) \
			and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		fire()
	# 疲労
	if sprint:
		stam = maxf(0.0, stam - dt / (5.2 if vest else 7.0) * (0.8 if bare else 1.0) * main.sk("stamina", 0.55))
		if stam <= 0.0:
			exhausted = true
	else:
		stam = minf(1.0, stam + dt / (9.0 if iv != Vector2.ZERO else 5.0) * main.sk("stamina", 1.7))
		if stam > 0.35:
			exhausted = false
	var speed := (RUN * (1.12 if bare else 1.0) * float(main.of("boots")["run"])) if sprint else WALK * (1.1 if bare else 1.0)
	speed *= lerpf(1.0, 0.4, act_k)
	if main.hostage != null:
		speed = minf(speed, WALK * 0.6)
	if main.drag != null:
		speed = WALK * 0.55
	if exhausted:
		speed = WALK * 0.75
	if leg_hit:
		speed = minf(speed, 1.6)
	speed = lerpf(speed, CROUCH, crouch)
	if aim > 0.5:
		speed = minf(speed, 1.7)
	rotation.y = yaw
	var wish := (transform.basis * Vector3(iv.x, 0, iv.y)) * speed
	var acc := 9.0 if is_on_floor() else 2.0
	velocity.x = move_toward(velocity.x, wish.x, acc * dt * 2.2)
	velocity.z = move_toward(velocity.z, wish.z, acc * dt * 2.2)
	if is_on_floor():
		if (key(K["jump"]) or test_jump) and not exhausted and crouch < 0.2:
			test_jump = false
			velocity.y = 4.2
			stam = maxf(0.0, stam - 0.12)
			land_v += 0.9
			main.sfx("cloth", null, -9.0)
	else:
		velocity.y -= 12.0 * dt
	if not is_on_floor():
		fall_v = velocity.y
	move_and_slide()
	# 着地：落ちた速さのぶんだけ視点と手が沈む
	var on_floor := is_on_floor()
	if on_floor and not was_floor and fall_v < -10.5 and main.phase == "play":
		hurt((-fall_v - 10.0) * 18.0, global_position, "leg")
		main.toast("落ちて脚を痛めた")
	if on_floor and not was_floor and fall_v < -1.5:
		var imp := clampf(-fall_v / 6.0, 0.25, 1.3)
		land_v -= imp * 1.6
		main.sfx("land", null, -8.0 + imp * 5.0)
		main.sfx("cloth", null, -12.0)
		if imp > 0.6:
			main.make_noise(global_position, 6.0)
	was_floor = on_floor
	land_v += (-land * 110.0 - land_v * 13.0) * dt
	land = clampf(land + land_v * dt, -1.0, 0.6)
	if sprint and is_on_floor():
		step_t -= dt
		if step_t <= 0.0:
			step_t = 0.4
			main.make_noise(global_position, 7.0 * main.sk("stamina", 0.6) * float(main.of("boots")["step"]))

	# 視点
	var hs := Vector2(velocity.x, velocity.z).length()
	bob += dt * hs * 2.1
	var tired := 1.0 - stam
	var t := Time.get_ticks_msec() / 1000.0
	# 息止め：構えている間に走るキー。長くは続かず、吐いた直後はかえって揺れる
	var want_hold: bool = (aim > 0.6 or (scope and main.role == "sniper")) and (key(main.keys["sprint"]) or test_hold) and not exhausted
	if want_hold and hold_left > 0.0:
		if not holding:
			main.sfx("breath_in", null, -24.0)
		holding = true
		hold_left -= dt
		stam = maxf(0.0, stam - dt * 0.03)
	else:
		if holding:
			main.sfx("breath_out", null, -20.0)
			shock = minf(1.0, shock + 0.3)
		holding = false
		if not want_hold:
			hold_left = minf(4.0 * main.sk("steady", 2.0), hold_left + dt * 0.7)
	shock = move_toward(shock, 0.0, dt * 0.22)
	hit_ind = move_toward(hit_ind, 0.0, dt * 0.8)
	# 息の位相は積み上げる（疲労が変わっても飛ばない。以前はここで画面が震えていた）
	breath_ph += dt * (1.5 + tired * 2.6)
	var breath := sin(breath_ph) * (0.002 + tired * 0.007) * (0.15 if holding else 1.0)
	# 手のブレ：ゆっくりした揺れ（呼吸・筋肉）と細かい震え（疲労・負傷・恐怖）
	var amp := lerpf(0.0065, 0.0028, aim) + tired * 0.011 + shock * 0.014 + minf(hs, 6.0) * 0.0012
	if arm_hit:
		amp += 0.012
	if hp < 50.0:
		amp += (50.0 - hp) / 50.0 * 0.008
	amp *= lerpf(1.0, 0.65, crouch) * main.sk("steady", 0.5) * float(main.of("gloves")["wob"])
	if holding:
		amp *= 0.22
	if bare:
		amp *= 0.4
	var slow := Vector2(sin(t * 1.31) + 0.5 * sin(t * 2.87 + 1.0), sin(t * 1.73 + 2.0) + 0.5 * sin(t * 3.61))
	var shake := shock * 1.0 + tired * 0.35 + (0.8 if arm_hit else 0.0) + (0.5 if hp < 50.0 else 0.0)
	tremor = tremor.lerp(Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)), 1.0 - exp(-dt * 26.0))
	wob = slow * amp + tremor * shake * 0.0035 * (0.3 if holding else 1.0)
	# 深手のときは歩いた跡に血が落ちる
	if hp < 60.0 and hp > 0.0 and main.phase == "play":
		drip += hs * dt + dt * 0.15
		if drip > 1.3:
			drip = 0.0
			main.blood_decal(global_position + Vector3(randf_range(-0.2, 0.2), 0, randf_range(-0.2, 0.2)), randf_range(0.03, 0.07), true)
	var feel: float = main.opt["bob"]
	# 足音：頭が沈むたびに一歩
	var sn := int(bob / PI)
	if sn != step_n:
		step_n = sn
		if on_floor and hs > 0.6 and main.phase != "brief":
			main.sfx(main.step_id(), null, (-28.0 if crouch > 0.5 else (-13.0 if sprint else -20.0)) + main.sk("stamina", -5.0, 0.0) + linear_to_db(float(main.of("boots")["step"])))
			if sprint:
				main.sfx("cloth", null, -19.0)
	# 息づかい：疲れるほど速く大きく。走り終えてもしばらく続く
	if tired > 0.55 and hp > 0.0 and main.phase != "brief":
		breath_t -= dt
		if breath_t <= 0.0:
			var heavy := clampf((tired - 0.3) / 0.7, 0.0, 1.0)
			if exhausted:
				heavy = 1.0
			main.sfx("breath_in" if breath_in else "breath_out", null, lerpf(-28.0, -14.0, heavy))
			breath_in = not breath_in
			breath_t = lerpf(1.05, 0.46, heavy)
	else:
		breath_t = 0.0
		breath_in = true
	# 鼓動：深手のとき
	if hp > 0.0 and hp < 50.0 and main.phase == "play":
		beat_t -= dt
		if beat_t <= 0.0:
			beat_t = lerpf(0.62, 0.95, hp / 50.0)
			main.sfx("beat", null, lerpf(-3.0, -12.0, hp / 50.0))
	look_lag = look_lag.lerp(Vector2.ZERO, 1.0 - exp(-dt * 10.0))
	flinch = move_toward(flinch, 0.0, dt * 3.5)
	var side: float = (global_basis.inverse() * velocity).x
	lean = lerpf(lean, clampf(side / RUN, -1.0, 1.0), 1.0 - exp(-dt * 7.0))
	kick = kick.lerp(Vector2.ZERO, 1.0 - exp(-dt * 9.0))
	gun_kick = lerpf(gun_kick, 0.0, 1.0 - exp(-dt * 16.0))      # 鋭く戻り、最後はゆっくり落ち着く
	cooldown = maxf(0.0, cooldown - dt)
	flash.light_energy = move_toward(flash.light_energy, 0.0, dt * 110.0)
	flash_on -= dt
	burst = move_toward(burst, 0.0, dt * 4.5)
	head.position.y = lerpf(1.62, 0.98, crouch) + sin(bob * 2.0) * 0.022 * feel * minf(hs / 3.0, 1.6) * (1.0 - aim * 0.7) + land * 0.1
	head.rotation.x = pitch + kick.y + breath
	head.rotation.y = kick.x
	cam.rotation.z = sin(bob) * 0.006 * feel * minf(hs / 3.0, 1.5) - lean * 0.012 + flinch * absf(flinch) * 0.045
	var target_fov := float(main.opt["fov"]) + (6.0 if sprint else 0.0) - aim * 20.0
	var ox: float = float(main.of("optic")["x"])
	rscope = cur == 1 and not bare and armed and ox > 1.0 and aim > 0.8 and main.role != "sniper" and gesture_t <= 0.0
	if cur == 1 and not bare and ox > 1.0 and main.role != "sniper":
		target_fov = lerpf(float(main.opt["fov"]), 72.0 / ox, smoothstep(0.5, 1.0, aim))
	if scope:
		target_fov = 72.0 / float(main.sn("scope")["x"] if main.role == "sniper" else main.of("zoom")["x"])
	blind = maxf(0.0, blind - dt)
	# 狙撃の照準：手の揺れがそのまま視界の揺れになる
	var sk2 := 0.5 if ((scope and main.role == "sniper") or rscope) else 0.0
	if scope and main.role == "sniper":
		sk2 *= main.sn_sway() * sqrt(float(main.sn("scope")["x"]) / 10.0)
	cam.rotation.x = wob.y * sk2
	cam.rotation.y = wob.x * sk2
	cam.rotation.z += kick_roll * gun_kick * 0.012
	if act_k > 0.001:
		var at2 := Time.get_ticks_msec() / 1000.0
		cam.rotation.x += (-0.2 - 0.07 * act_var + sin(at2 * 5.0) * 0.014) * act_k
		cam.rotation.y += (0.11 * (act_var - 1) + sin(at2 * 3.1) * 0.012) * act_k
		cam.rotation.z += 0.05 * (act_var - 1) * act_k
	cam.fov = lerpf(cam.fov, target_fov, 1.0 - exp(-dt * (22.0 if scope else 9.0)))
	# 銃
	for i in weapons.size():
		weapons[i]["node"].visible = armed and not bare and i == cur and not (gesture_t>0 and hands_anim.current_animation=="Throw")
	var w: Dictionary = weapons[cur]
	var gun: Node3D = w["node"]
	var hip_pos: Vector3 = w["hip"]
	var ads_pos: Vector3 = w["ads"]
	var anchor: Vector3 = w["anchor"]
	# 走り中だけ銃を下げる。弾倉交換は手の動きが見えるよう、クリップ側の下げだけに任せる
	var low := 0.0
	if sprint:
		low = 0.3 if cur == 0 else 1.0   # 拳銃は Sprint_Lowered 自体が下げるので控えめに
	hip_pos += Vector3(0.03, -0.07, 0.04) * low
	var bare_rot := Vector3.ZERO
	if bare:
		# ふだんは腕を下ろして歩く。相手が手の届く所にいるときと、殴った直後だけ構える
		var near := false
		takedown = null
		for gd in main.guards:
			if gd.state == 3:
				continue
			var dv: Vector3 = gd.global_position - global_position
			if dv.length() < 2.6 and (-global_basis.z).dot(dv.normalized()) > 0.5:
				near = true
				if dv.length() < 1.9 and gd.state != 2 and (gd.global_basis.inverse() * (-global_basis.z)).z < -0.3:
					takedown = gd
		bare_up = move_toward(bare_up, 1.0 if (near or gesture_t > 0.0 or cooldown > 0.0) else 0.0, dt * 5.0)
		var swing := sin(bob) * minf(hs / 3.0, 1.8)
		var down := Vector3(0.0, -0.40 + (0.07 if sprint else 0.0) + absf(swing) * 0.012, -0.24)
		hip_pos = down.lerp(Vector3(0.0, -0.135, -0.3), smoothstep(0.0, 1.0, bare_up))
		ads_pos = hip_pos
		# 腕の振り：左右が交互に前へ出る
		bare_rot = Vector3(-0.35 if not sprint else -0.1, swing * (0.34 if sprint else 0.2), swing * 0.06) * (1.0 - bare_up)
	else:
		takedown = null
	var run_k := (2.4 if sprint else 1.0) * feel
	var sway := Vector3(sin(bob) * 0.006 * run_k, absf(cos(bob)) * 0.005 * run_k + breath * 0.9, 0.0) * (1.0 - aim * 0.85)
	# 手の慣性：視点を振ると遅れてついてくる。横歩きで傾き、着地で沈む。じっとしていてもわずかに揺れる
	var loose := 1.0 - aim * 0.7
	sway += Vector3(-look_lag.x * 0.22, look_lag.y * 0.18, 0.0) * loose
	sway += Vector3(sin(t * 0.71) * 0.0012, sin(t * 1.13 + 1.0) * 0.001, 0.0) * (1.0 + tired * 2.0)
	sway += Vector3(-lean * 0.006, land * 0.045, -land * 0.01)
	if arm_hit:
		sway += Vector3(sin(t * 19.0), sin(t * 23.0 + 2.0), 0.0) * 0.0009
	var target := hip_pos.lerp(ads_pos, smoothstep(0.0, 1.0, aim)) + sway + Vector3(0, gun_kick * 0.006, gun_kick * 0.055)
	draw = move_toward(draw, 0.0, dt * 2.6)
	var dr := draw * draw * (3.0 - 2.0 * draw)
	target += Vector3(0.05, -0.34, 0.06) * dr
	lower=lerpf(lower,low,1.0-exp(-dt*12))
	hands.rotation = Vector3(gun_kick * 0.075 - .31 * lower * (1.0 - aim), .03*(1-aim) + kick_roll * gun_kick * 0.02, -.12*lower + kick_roll * gun_kick * 0.05)
	hands.rotation += Vector3(look_lag.y * 0.9 + land * 0.16, look_lag.x * 1.1, -lean * 0.05 + sin(bob) * 0.02 * (run_k - 1.0)) * loose
	hands.rotation += Vector3(wob.y, wob.x, tremor.x * shock * 0.01) + bare_rot + Vector3(-0.9, 0.25 * draw_side, -0.2 * draw_side) * dr
	# 構え始めと下ろし際に、わずかに行き過ぎて戻る
	var aim_v := (aim - aim_prev) / maxf(dt, 0.001)
	aim_prev = aim
	hands.rotation += Vector3(aim_v * 0.012, 0.0, -aim_v * 0.006)
	hands.rotation += Vector3(-0.8, 0.35 * (act_var - 1), 0.2 * (act_var - 1)) * act_k
	hands.position = target - hands.basis * anchor
	hands.position.y -= 0.2 * act_k
	gesture_t=maxf(0,gesture_t-dt)
	_act_tick(dt)
	hands.visible=armed and cam.current and not scope and not rscope
	if gesture_t<=0:
		var pose:="Sprint_Lowered" if sprint and cur==0 and not bare else ("Pistol_Aim" if cur==0 else "Rifle_Aim")
		if bare:
			pose="Unarmed"
		if pose!=last_pose:
			hands_anim.play(pose,.13)
			last_pose=pose
	effect.position=cam.to_local(gun.to_global(Vector3(0,.037 if cur==0 else .046,(-.15-float(main.MODS[0][main.mods[0]]["len"])) if cur==0 else -.494)))
	effect.visible=flash_on > 0.0 and armed and not bare
