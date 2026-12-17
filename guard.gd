extends CharacterBody3D
# 見張り。巡回 → 不審 → 警戒 の3状態。頭は一撃、胴は数発、脚は足が鈍り、腕は狙いが乱れる。

enum S { PATROL, SUSPICIOUS, ALERT, DEAD }

var main
var player
var kind := "roam"            # roam（街路を歩く）/ plaza（広場を回る）/ post（立ち番）
var state: int = S.PATROL
var hp := 130.0
var home := Vector3.ZERO
var way: Array = []
var wi := 0
var goal := Vector3.ZERO
var node_goal := Vector2i(-1, -1)
var indoor := false           # 搬入棟の中の見張り
var in_goal := -1
var prev_node := Vector2i(-1, -1)
var wait := 0.0
var meter := 0.0
var last_seen := Vector3.ZERO
var lost := 0.0
var search := 0.0
var limp := false
var arm_hit := false
var burst := 0
var shot_cd := 1.0
var strafe := 0.0
var strafe_t := 0.0
var walk_t := 0.0
var stuck := 0.0
var found := false
var looted := false
var searched := false
var radio_taken := false
var hid := false
var scan_t := 0.0
var look_base := 0.0

var rig: Node3D
var anim: AnimationPlayer
var carried: Node3D
var event_time := 0.0
var stagger_t := 0.0
var sag := 0.0
var leg_hits := 0
var down_alive := false       # 足をやられて倒れた：生きているが、もう何もできない
var silenced := false
var talked := false
var groan_t := 6.0
var held := false             # 人質に取られている
var layer0 := 0                # 撃たれた瞬間、力が抜けて体が沈む
var fall_direction := Vector3.ZERO
var gait := ""
var dropped := false
var no_blood := false
var wounds := 0
var trail := 0.0
var flash: OmniLight3D
var zones: Array = []


func _play(action:String, blend:=.13, speed:=1.0, repeat:=false) -> void:
	if not anim or not anim.has_animation(action):return
	if repeat and anim.current_animation==action:
		anim.speed_scale=speed
		return
	anim.speed_scale=speed
	if not repeat and anim.current_animation==action:anim.stop(true)
	anim.play(action,blend)


func _react(action:String,seconds:float) -> void:
	event_time=seconds
	_play(action,.062)


func resting_center() -> Vector3:
	return global_position+fall_direction*.94


func _drop_prop() -> void:
	if dropped:return
	dropped=true
	carried.reparent(self,true)
	var dst:=to_local(resting_center())*.56+Vector3(.39,0,.12)
	dst.y=.04
	var tween:=carried.create_tween().set_parallel(true)
	tween.tween_property(carried,"position",dst,.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(carried,"rotation",Vector3(.02,.38,PI/2),.41)
	tween.chain().tween_property(carried,"position:y",.077,.073)
	tween.chain().tween_property(carried,"position:y",.037,.12)


func _update_pose(moving:bool) -> void:
	if event_time>0 or state==S.DEAD:return
	var speed:=Vector2(velocity.x,velocity.z).length()
	if not moving or speed<.23:
		_play("Idle_Look",.22,.90,true)
	elif limp:
		_play("Limp",.16,clampf(speed/1.3,.7,1.32),true)
	elif state==S.ALERT and absf(velocity.dot(global_basis.x))>speed*.62:
		_play("Strafe",.14,.98,true)
	elif speed>3.05:
		_play("Run",.12,clampf(speed/4.1,.78,1.2),true)
	else:
		_play("Walk",.21,clampf(speed/1.67,.72,1.32),true)


func _zone(name_: String, pos: Vector3, shape: Shape3D) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = 2
	b.collision_mask = 0
	b.set_meta("zone", name_)
	b.set_meta("guard", self)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	b.add_child(cs)
	b.position = pos
	add_child(b)
	zones.append(b)


func _ready() -> void:
	collision_layer = 16
	collision_mask = 1 | 4 | 8
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.75
	cs.shape = cap
	cs.position.y = 0.875
	add_child(cs)
	rig=main.edition("guard_a" if main.guards.size()%2==0 else "guard_b")
	add_child(rig)
	anim=rig.find_child("AnimationPlayer",true,false) as AnimationPlayer
	for clip in ["Idle_Look","Walk","Run","Limp","Strafe"]:
		if anim and anim.has_animation(clip):
			anim.get_animation(clip).loop_mode=Animation.LOOP_LINEAR
	_play("Idle_Look",0,.93,true)
	anim.seek(randf_range(.1,2.8),true)
	carried=main.weapon_scene(0)      # 見張りは拳銃。消音器は付けていない
	var sup := carried.find_child("Suppressor", true, false) as Node3D
	if sup:
		sup.visible = false
	var skeleton:=rig.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	var strap:=BoneAttachment3D.new()
	skeleton.add_child(strap)
	strap.bone_name="Spine2"
	strap.add_child(carried)
	var rest:=skeleton.get_bone_global_rest(skeleton.find_bone("Spine2"))
	carried.transform=rest.affine_inverse()*Transform3D(Basis(Vector3.UP,deg_to_rad(73))*Basis(Vector3.RIGHT,deg_to_rad(-11)),Vector3(.12,1.2,-.3))
	flash = OmniLight3D.new()
	flash.light_color = Color(1.0, 0.75, 0.4)
	flash.light_energy = 0.0
	flash.omni_range = 9.0
	flash.position = Vector3(0, 1.3, -0.9)
	add_child(flash)
	# 当たり判定
	var hs := SphereShape3D.new()
	hs.radius = 0.15
	_zone("head", Vector3(0, 1.68, 0), hs)
	var ts := BoxShape3D.new()
	ts.size = Vector3(0.46, 0.66, 0.3)
	_zone("torso", Vector3(0, 1.2, 0), ts)
	var ls := BoxShape3D.new()
	ls.size = Vector3(0.4, 0.88, 0.28)
	_zone("leg", Vector3(0, 0.44, 0), ls)
	for s in [-1.0, 1.0]:
		var ar := BoxShape3D.new()
		ar.size = Vector3(0.13, 0.6, 0.3)
		_zone("arm", Vector3(s * 0.3, 1.2, -0.05), ar)
	look_base = rotation.y
	wait = randf_range(0.0, 2.0)


# ---------- 知覚 ----------
func can_see() -> bool:
	if main.grace_t > 0.0:
		return false      # 入った直後の数秒は、まだ誰も気づかない
	var eye: Vector3 = global_position + Vector3(0, 1.6, 0)
	var tp: Vector3 = player.global_position + Vector3(0, 0.9 if player.crouch > 0.5 else 1.4, 0)
	var d: float = eye.distance_to(tp)
	if d > 60.0:
		return false
	var fwd: Vector3 = -global_transform.basis.z
	var to: Vector3 = (tp - eye).normalized()
	var cone := -0.2 if state == S.ALERT else 0.45
	if d > 2.5 and fwd.dot(to) < cone:
		return false
	return main.los(eye, tp)


func to_suspicious(p: Vector3, secs := 6.0) -> void:
	if state == S.ALERT or state == S.DEAD:
		return
	if state==S.PATROL and event_time<=0:_react("Alert_Turn",.39)
	state = S.SUSPICIOUS
	goal = p
	node_goal = Vector2i(-1, -1)
	search = secs
	meter = maxf(meter, 0.45)


func alert_from(p: Vector3) -> void:
	if state == S.DEAD or state == S.ALERT:
		return
	state = S.ALERT
	last_seen = p
	lost = 0.0
	node_goal = Vector2i(-1, -1)
	shot_cd = randf_range(0.45, 0.9)


func to_alert() -> void:
	if state == S.DEAD or state == S.ALERT:
		return
	alert_from(player.global_position)
	main.raise_alert(self)


func to_patrol() -> void:
	state = S.PATROL
	meter = 0.0
	goal = home if kind == "post" else global_position
	node_goal = Vector2i(-1, -1)
	look_base = rotation.y


# ---------- 被弾 ----------
func hit(zone: String, dmg: float, pos: Vector3, dir: Vector3) -> void:
	if state == S.DEAD:
		return
	main.bleed(pos, dir, zone, self)
	stagger_t=.6
	sag = 1.0
	_react("Hit_Stagger",.6)
	if zone == "head":
		hp = 0.0
	elif zone == "leg":
		hp -= dmg * 0.55
		limp = true
		leg_hits += 1
		if leg_hits >= 2 or hp <= 0.0:
			down_alive = true
			hp = minf(hp, 0.0)
	elif zone == "arm":
		hp -= dmg * 0.45
		arm_hit = true
	else:
		hp -= dmg
	if hp <= 0.0:
		die(dir)
	else:
		to_alert()


# 当たった所に血の染みを付ける。骨に付けるので体の動きについていく
func add_wound(zone: String, pos: Vector3, dir: Vector3) -> void:
	if wounds >= 6:
		return
	var sks := rig.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return
	var sk := sks[0] as Skeleton3D
	var names: Array = ["Head"] if zone == "head" else (["Spine2", "Spine"] if zone == "torso" else (["UpperArm.L", "UpperArm.R", "LowerArm.L", "LowerArm.R"] if zone == "arm" else ["UpperLeg.L", "UpperLeg.R", "LowerLeg.L", "LowerLeg.R"]))
	var best := -1
	var bd := 1e9
	for nm in names:
		var bi := sk.find_bone(nm)
		if bi < 0:
			continue
		var d: float = (sk.global_transform * sk.get_bone_global_pose(bi).origin).distance_to(pos)
		if d < bd:
			bd = d
			best = bi
	if best < 0:
		return
	wounds += 1
	var at := BoneAttachment3D.new()
	sk.add_child(at)
	at.bone_idx = best
	var dc := Decal.new()
	# 濡れた染み：当たった所に濃く出て、じわじわ広がる
	dc.texture_albedo = main.blood_tex
	dc.modulate = Color(1.45, 0.17, 0.15, 1.0)
	dc.albedo_mix = 1.0
	dc.size = Vector3(0.17, 0.36, 0.17) if zone != "torso" else Vector3(0.24, 0.42, 0.24)
	dc.upper_fade = 0.02
	dc.lower_fade = 0.02
	at.add_child(dc)
	var y := -dir.normalized()            # 弾の向きに沿って体へ染みる
	var down := Vector3.DOWN - y * y.dot(Vector3.DOWN)
	if down.length() < 0.1:
		down = Vector3.FORWARD
	down = down.normalized()
	var x := y.cross(down).normalized()
	dc.global_transform = Transform3D(Basis(x, y, down), pos)
	dc.scale = Vector3(0.3, 1.0, 0.3)
	dc.create_tween().tween_property(dc, "scale", Vector3(1.25, 1.0, 1.25), 9.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	# まわりの飛び散り
	var sp := Decal.new()
	sp.texture_albedo = main.blood_spray
	sp.modulate = Color(0.62, 0.03, 0.03, 1.0)
	sp.size = dc.size * Vector3(1.5, 1.0, 1.5)
	at.add_child(sp)
	sp.global_transform = Transform3D(Basis(x, y, down).rotated(y, randf() * TAU), pos)
	# 下へ垂れる筋：少し遅れて伸びていく
	var dr := Decal.new()
	dr.texture_albedo = main.blood_tex
	dr.modulate = Color(1.3, 0.14, 0.12, 1.0)
	dr.size = Vector3(0.045, dc.size.y, 0.3)
	at.add_child(dr)
	dr.global_transform = Transform3D(Basis(x, y, down), pos + down * 0.02)
	dr.scale = Vector3(1.0, 1.0, 0.05)
	var p0 := dr.position
	var p1: Vector3 = at.global_transform.affine_inverse() * (pos + down * (0.17 if zone != "torso" else 0.24))
	var tw := dr.create_tween().set_parallel(true)
	tw.tween_property(dr, "scale:z", 1.0, 7.0).set_delay(0.8)
	tw.tween_property(dr, "position", p1, 7.0).set_delay(0.8)
	dr.position = p0


# 閃光弾：目と耳をやられて数秒動けない。そのあと音のした所を調べに来る
func stun(t: float, at: Vector3) -> void:
	if state == S.DEAD:
		return
	stagger_t = t
	_react("Hit_Stagger", 0.9)
	if state != S.ALERT:
		to_suspicious(at, 12.0)


# 素手で殴られた。気づかれていない背後からなら、その場で落ちる
func struck(dir: Vector3) -> bool:
	if state == S.DEAD:
		return false
	var local := global_basis.inverse() * dir
	if state != S.ALERT and local.z < -0.3:
		limp = true
		no_blood = true
		die(dir)
		return true
	stagger_t = 0.5
	_react("Hit_Stagger", 0.6)
	hp -= 35.0 * float(main.of("gloves")["punch"])
	if hp <= 0.0:
		die(dir)
		return true
	to_alert()
	return false


func die(dir: Vector3) -> void:
	state = S.DEAD
	collision_layer = 0
	collision_mask = 1
	for z in zones:
		z.collision_layer = 0
	velocity = Vector3.ZERO
	flash.light_energy = 0.0
	var local:=global_basis.inverse()*dir
	var fall: String
	if absf(local.x)>absf(local.z)*1.14:
		fall="Fall_Left" if local.x<0 else "Fall_Right"
		fall_direction=global_basis.x*signf(local.x)
	else:
		fall="Fall_Forward" if local.z<0 else "Fall_Backward"
		fall_direction=global_basis.z*signf(local.z)
	if limp and local.z<0 and absf(local.z)>=absf(local.x):
		fall="Takedown_Reaction"
		fall_direction=-global_basis.z
	_play(fall,.082,randf_range(.97,1.1))
	get_tree().create_timer(.30).timeout.connect(_drop_prop)
	if not down_alive:
		main.kill_spurt(self, dir)
	main.on_guard_dead(self)


# ---------- 移動 ----------
func nav(target: Vector3) -> Vector3:
	if indoor:
		return main.in_nav(self, target)
	var a: Vector3 = global_position + Vector3(0, 1.0, 0)
	if main.los(a, Vector3(target.x, 1.0, target.z)):
		node_goal = Vector2i(-1, -1)
		return target
	if node_goal.x < 0:
		node_goal = main.nearest_node(global_position)
	var np: Vector3 = main.node_pos(node_goal)
	if Vector2(np.x - global_position.x, np.z - global_position.z).length() < 1.8:
		var tn: Vector2i = main.nearest_node(target)
		var dx: int = tn.x - node_goal.x
		var dz: int = tn.y - node_goal.y
		if dx == 0 and dz == 0:
			return target
		if absi(dx) >= absi(dz):
			node_goal.x += signi(dx)
		else:
			node_goal.y += signi(dz)
		np = main.node_pos(node_goal)
	return np


func face(dir: Vector3, dt: float, rate := 6.0) -> void:
	if dir.length() < 0.01:
		return
	rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 1.0 - exp(-dt * rate))


func move_to(target: Vector3, speed: float, dt: float, turn := true) -> bool:
	var p: Vector3 = nav(target)
	var d := Vector3(p.x - global_position.x, 0, p.z - global_position.z)
	var flat := Vector3(target.x - global_position.x, 0, target.z - global_position.z)
	if flat.length() < 0.6:
		velocity.x = 0.0
		velocity.z = 0.0
		return true
	var dir := d.normalized()
	if limp:
		speed = minf(speed, 1.6)
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	if turn:
		face(dir, dt)
	var before := global_position
	_slide(dt)
	if global_position.distance_to(before) < speed * dt * 0.25:
		stuck += dt
	else:
		stuck = maxf(0.0, stuck - dt)
	walk_t += dt * speed * 3.2
	return false


func _slide(dt: float) -> void:
	if not is_on_floor():
		velocity.y -= 12.0 * dt
	else:
		velocity.y = 0.0
	move_and_slide()


func _physics_process(dt: float) -> void:
	if state == S.DEAD:
		return
	flash.light_energy = move_toward(flash.light_energy, 0.0, dt * 50.0)
	if main.ai_off or main.phase != "play":
		return
	event_time=maxf(0,event_time-dt)
	stagger_t=maxf(0,stagger_t-dt)
	if sag > 0.0 or rig.position.y != 0.0:
		sag = move_toward(sag, 0.0, dt * 1.9)
		var sg := sin(sag * PI) * 0.6 + sag * sag * 0.4      # すとんと落ちて、ゆっくり戻る
		rig.position.y = -0.2 * sg
		rig.rotation.x = 0.3 * sg
	# 撃たれた見張りは歩いた跡に血を落とす（深手ほど間隔が詰まる）
	if wounds > 0:
		trail += Vector2(velocity.x, velocity.z).length() * dt
		var gap := lerpf(0.7, 2.2, clampf(hp / 130.0, 0.0, 1.0))
		if trail > gap:
			trail = 0.0
			main.blood_decal(global_position + Vector3(randf_range(-0.18, 0.18), 0, randf_range(-0.18, 0.18)), randf_range(0.035, 0.08), true)
	if stagger_t>0:
		velocity.x=move_toward(velocity.x,0,dt*18)
		velocity.z=move_toward(velocity.z,0,dt*18)
		_slide(dt)
		return
	var see := can_see()
	var pp: Vector3 = player.global_position
	var d: float = global_position.distance_to(pp)
	var moving := false

	if state != S.ALERT:
		if see:
			var lit: float = main.light_at(pp)
			var rate: float = 1.5 * (0.2 + lit) * clampf(1.7 - d / 22.0, 0.1, 2.2) * lerpf(float(main.of("cloth")["dark"]), float(main.of("cloth")["lit"]), clampf(lit * 2.0, 0.0, 1.0))
			if lit < 0.2:
				rate *= clampf(1.6 - d / 6.0, 0.06, 1.0)      # 暗がりでは、近くに来るまで見分けられない
			if player.crouch > 0.5:
				rate *= 0.55
			if Vector2(player.velocity.x, player.velocity.z).length() > 3.5:
				rate *= 1.4
			if main.caution:
				rate *= 1.5
			if state == S.SUSPICIOUS:
				rate *= 1.3
			meter += rate * dt * main.df("det")
			last_seen = pp
			if meter >= 1.0:
				to_alert()
			elif meter > 0.4 and state == S.PATROL:
				to_suspicious(pp)
			elif state == S.SUSPICIOUS:
				goal = pp
		else:
			meter = maxf(0.0, meter - 0.3 * dt)
		scan_t -= dt
		if scan_t <= 0.0:
			scan_t = 0.5
			for b in main.bodies:
				if b.found:
					continue
				var bp: Vector3 = b.global_position
				if b == main.drag:
					continue
				if global_position.distance_to(bp) < (4.0 if b.hid else 18.0) and (-global_transform.basis.z).dot((bp - global_position).normalized()) > 0.3 \
						and main.los(global_position + Vector3(0, 1.6, 0), bp + Vector3(0, 0.4, 0)):
					b.found = true
					main.caution = true
					to_suspicious(bp, 9.0)

	match state:
		S.PATROL:
			if kind == "post":
				if global_position.distance_to(home) > 1.5:
					moving = not move_to(home, 2.0, dt)
				else:
					rotation.y = look_base + sin(Time.get_ticks_msec() / 1000.0 * 0.35 + home.x) * 1.1
					_slide(dt)
			else:
				if wait > 0.0:
					wait -= dt
					_slide(dt)
				elif move_to(goal, 1.7, dt) or stuck > 1.2:
					stuck = 0.0
					_next_patrol()
				else:
					moving = true
		S.SUSPICIOUS:
			if move_to(goal, 2.3, dt) or stuck > 1.5:
				stuck = 0.0
				search -= dt
				rotation.y += dt * 1.4
				if search <= 0.0:
					to_patrol()
			else:
				moving = true
		S.ALERT:
			if see:
				lost = 0.0
				last_seen = pp
				face(pp - global_position, dt, 9.0)
				strafe_t -= dt
				if strafe_t <= 0.0:
					strafe_t = randf_range(0.6, 1.6)
					strafe = [-1.0, 0.0, 1.0][randi() % 3]
				var right: Vector3 = global_transform.basis.x
				var fwd: Vector3 = -global_transform.basis.z
				var v: Vector3 = right * strafe * 1.6
				if d > 22.0:
					v += fwd * 3.6
				elif d < 7.0:
					v -= fwd * 1.5
				if limp:
					v *= 0.4
				velocity.x = v.x
				velocity.z = v.z
				_slide(dt)
				moving = v.length() > 0.5
				walk_t += dt * v.length() * 3.2
				shot_cd -= dt
				if shot_cd <= 0.0 and d < 46.0:
					if burst <= 0:
						burst = randi_range(3, 4)
					shoot(d)
					burst -= 1
					shot_cd = 0.11 if burst > 0 else randf_range(0.7, 1.3)
			else:
				lost += dt
				if move_to(last_seen, 4.4, dt):
					rotation.y += dt * 2.0
				else:
					moving = true
				if lost > 8.0:
					state = S.SUSPICIOUS
					goal = last_seen
					search = 10.0
	_update_pose(moving)


func _next_patrol() -> void:
	if (kind == "plaza" or kind == "route") and way.size() > 0:
		wi = (wi + 1) % way.size()
		goal = way[wi]
		wait = randf_range(0.0, 2.5) if randf() < 0.4 else 0.0
		if kind == "route":
			wait = randf_range(3.0, 7.0)
	else:
		var cur: Vector2i = main.nearest_node(global_position)
		var nxt: Vector2i = main.random_neighbor(cur, prev_node)
		prev_node = cur
		var np: Vector3 = main.node_pos(nxt)
		goal = np + Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.5, 1.5))
		wait = randf_range(1.0, 4.0) if randf() < 0.35 else 0.0


func shoot(d: float) -> void:
	# 仲間を盾にされていると、撃つのをためらう
	if main.hostage != null and is_instance_valid(main.hostage) and randf() < 0.65:
		return
	if event_time<=0:_react("Rifle_Fire",.28)
	flash.light_energy = 5.0
	main.sfx("rifle", global_position + Vector3(0, 1.3, 0), 2.0)
	var muzzle: Vector3 = global_position + Vector3(0, 1.4, 0)
	var tp: Vector3 = player.global_position + Vector3(0, 0.8 if player.crouch > 0.5 else 1.2, 0)
	if not main.los(muzzle, tp):
		main.tracer(muzzle, muzzle + (tp - muzzle).normalized() * minf(d, 30.0) + Vector3(randf_range(-1, 1), randf_range(-0.5, 0.5), randf_range(-1, 1)))
		return
	var p: float = (0.5 - d * 0.013) * main.df("aim")       # 拳銃なので遠くは当たらない
	if Vector2(player.velocity.x, player.velocity.z).length() > 3.0:
		p *= 0.6
	if player.crouch > 0.5:
		p *= 0.75
	if arm_hit:
		p *= 0.55
	if randf() < clampf(p, 0.06, 0.7):
		# 主人公の小銃と同じ威力。当たる部位は胴が多く、頭はまれ
		var r := randf()
		var zone := "torso"
		if r < 0.05:
			zone = "head"
		elif r < 0.27:
			zone = "arm"
		elif r < 0.5:
			zone = "leg"
		main.tracer(muzzle, tp)
		player.hurt(46.0 * main.df("dmg"), global_position, zone)
	else:
		# 外れ弾は体の脇を抜けて、その先まで飛ぶ
		var side: Vector3 = (tp - muzzle).normalized().cross(Vector3.UP) * randf_range(0.35, 1.1) * (1.0 if randf() < 0.5 else -1.0)
		var through: Vector3 = tp + side + Vector3(0, randf_range(-0.4, 0.5), 0)
		main.tracer(muzzle, muzzle + (through - muzzle).normalized() * (d + 25.0))
		player.near_miss()
