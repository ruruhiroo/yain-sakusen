extends CharacterBody3D
# 助け出す相手。縄を解かれるまでは動かず、解かれたら主人公のあとをついて歩く。

var main
var player
var freed := false
var rig: Node3D
var anim: AnimationPlayer
var stuck := 0.0
var far := 0.0
var cur := ""


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.28
	cap.height = 1.6
	col.shape = cap
	col.position.y = 0.8
	add_child(col)
	rig = main.edition("civilian_b")
	add_child(rig)
	anim = rig.find_child("AnimationPlayer", true, false) as AnimationPlayer
	for n in ["Idle", "Walk"]:
		if anim and anim.has_animation(n):
			anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	_play("Idle", 1.0)


func _play(n: String, speed: float) -> void:
	if anim == null or not anim.has_animation(n):
		return
	if cur != n:
		cur = n
		anim.play(n, 0.2, speed)
	else:
		anim.speed_scale = speed


func near_player() -> bool:
	return global_position.distance_to(player.global_position) < 9.0


func _physics_process(dt: float) -> void:
	if not freed:
		return
	var to: Vector3 = player.global_position - global_position
	to.y = 0.0
	var d := to.length()
	var want := Vector3.ZERO
	if d > 2.4:
		want = to.normalized() * clampf((d - 1.6) * 2.2, 1.6, 5.8)
	velocity.x = move_toward(velocity.x, want.x, dt * 14.0)
	velocity.z = move_toward(velocity.z, want.z, dt * 14.0)
	velocity.y = 0.0 if is_on_floor() else velocity.y - 12.0 * dt
	move_and_slide()
	var sp := Vector2(velocity.x, velocity.z).length()
	if sp > 0.3:
		rotation.y = lerp_angle(rotation.y, atan2(-velocity.x, -velocity.z), 1.0 - exp(-dt * 8.0))
		_play("Walk", clampf(sp / 1.5, 0.8, 2.6))
	else:
		_play("Idle", 1.0)
	# 角に引っかかったり離れすぎたら、主人公のすぐ後ろへ寄せる
	if want != Vector3.ZERO and sp < 0.4:
		stuck += dt
	else:
		stuck = 0.0
	far = far + dt if d > 28.0 else 0.0
	if stuck > 1.5 or far > 1.2:
		stuck = 0.0
		far = 0.0
		global_position = player.global_position + player.global_basis.z * 1.6
