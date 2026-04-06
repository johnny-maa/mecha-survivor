extends CharacterBody2D
class_name PlayerMecha

@export_group("Movement Physics (Game Feel)")
@export var max_speed: float = 250.0
@export var acceleration: float = 1800.0
@export var friction: float = 1200.0

@export_group("Rotation Physics")
@export var rotation_speed: float = 8.0

@export_group("Boost (Risk & Return)")
@export var boost_speed_multiplier: float = 3.5
@export var boost_duration: float = 0.15
@export var boost_cooldown: float = 0.8

var _is_boosting: bool = false
var _boost_timer: float = 0.0
var _boost_cooldown_timer: float = 0.0
var _target_rotation: float = 0.0

@onready var visual_root: Node2D = $VisualRoot
@onready var thruster: GPUParticles2D = $VisualRoot/ThrusterParticles
@onready var thruster_mat: ParticleProcessMaterial = thruster.process_material
@onready var camera: Camera2D = $Camera2D

@onready var turret_pivot: Node2D = $TurretPivot
@onready var muzzle: Marker2D = $TurretPivot/Muzzle
@onready var radar_area: Area2D = $RadarArea

@export_group("Weapons")
@export var fire_rate: float = 0.15
var _shoot_timer: float = 0.0
var _enemies_in_radar: Array[Node2D] = []

const PROJECTILE_SCENE = preload("res://entities/weapons/projectile.tscn")

func _ready() -> void:
	add_to_group("player")
	if "GameFeelManager" in get_tree().root:
		get_tree().root.get_node("GameFeelManager").register_camera(camera)
		
	_target_rotation = visual_root.rotation
	thruster_mat = thruster_mat.duplicate()
	thruster.process_material = thruster_mat
	
	radar_area.body_entered.connect(_on_radar_body_entered)
	radar_area.body_exited.connect(_on_radar_body_exited)

func _physics_process(delta: float) -> void:
	_handle_boost_timers(delta)
	
	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	
	if Input.is_action_just_pressed("boost") and not _is_boosting and _boost_cooldown_timer <= 0.0 and input_dir != Vector2.ZERO:
		_start_boost(input_dir)
		
	var current_max_speed = max_speed
	var current_accel = acceleration
	
	if _is_boosting:
		current_max_speed *= boost_speed_multiplier
		current_accel *= boost_speed_multiplier
		velocity = velocity.move_toward(input_dir * current_max_speed, current_accel * delta)
	else:
		if input_dir != Vector2.ZERO:
			velocity = velocity.move_toward(input_dir * current_max_speed, current_accel * delta)
		else:
			velocity = velocity.move_toward(Vector2.ZERO, friction * delta)
	
	move_and_slide()
	
	if velocity.length_squared() > 100.0:
		_target_rotation = velocity.angle()
	
	visual_root.rotation = lerp_angle(visual_root.rotation, _target_rotation, rotation_speed * delta)
	
	_update_thruster()
	
	# === 砲塔のエイムと射撃 ===
	_update_turret_aiming(delta)
	
	_shoot_timer -= delta
	if _shoot_timer <= 0.0:
		_shoot_timer = fire_rate
		_shoot()

func _update_turret_aiming(delta: float) -> void:
	# 無効ノード（消滅した敵など）をフィルタリングして除外
	_enemies_in_radar = _enemies_in_radar.filter(func(e): return is_instance_valid(e) and not e.is_queued_for_deletion())
	
	if _enemies_in_radar.is_empty():
		# 敵がいない場合は、機体の正面（VisualRootの向き）に砲塔をゆっくり戻す
		turret_pivot.rotation = lerp_angle(turret_pivot.rotation, visual_root.rotation, 5.0 * delta)
		return
		
	var closest_enemy: Node2D = null
	var min_dist: float = INF
	
	for e in _enemies_in_radar:
		var d = global_position.distance_squared_to(e.global_position)
		if d < min_dist:
			min_dist = d
			closest_enemy = e
			
	if is_instance_valid(closest_enemy):
		var target_dir = (closest_enemy.global_position - turret_pivot.global_position).normalized()
		# 激しく素早く敵を追尾する
		turret_pivot.rotation = lerp_angle(turret_pivot.rotation, target_dir.angle(), 25.0 * delta)

func _shoot() -> void:
	if _enemies_in_radar.is_empty():
		return # 敵がいない場合は撃たない（弾の無駄撃ち＆負荷を避ける）
		
	var proj = PROJECTILE_SCENE.instantiate()
	# 発射口（Muzzle）から、砲塔の向いている角度で射出する
	proj.global_position = muzzle.global_position
	proj.global_rotation = turret_pivot.global_rotation
	
	get_parent().add_child(proj)
	
	# 【Game Feel】発射の軽い反動としての画面揺れ
	if "GameFeelManager" in get_tree().root:
		get_tree().root.get_node("GameFeelManager").shake_camera(2.0, 0.1)

func _on_radar_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemy"):
		_enemies_in_radar.append(body)

func _on_radar_body_exited(body: Node2D) -> void:
	if body in _enemies_in_radar:
		_enemies_in_radar.erase(body)

func _update_thruster() -> void:
	if _is_boosting:
		thruster.amount = 120
		thruster_mat.initial_velocity_min = 400.0
		thruster_mat.initial_velocity_max = 700.0
		thruster_mat.scale_max = 18.0
		thruster_mat.color = Color(1.0, 0.4, 0.0, 1.0)
	elif velocity.length_squared() > 100.0:
		thruster.amount = 50
		thruster_mat.initial_velocity_min = 150.0
		thruster_mat.initial_velocity_max = 250.0
		thruster_mat.scale_max = 10.0
		thruster_mat.color = Color(0.2, 0.8, 1.0, 1.0)
	else:
		thruster.amount = 15
		thruster_mat.initial_velocity_min = 20.0
		thruster_mat.initial_velocity_max = 40.0
		thruster_mat.scale_max = 4.0
		thruster_mat.color = Color(0.1, 0.5, 0.8, 0.4)

func _start_boost(_dir: Vector2) -> void:
	_is_boosting = true
	_boost_timer = boost_duration

func _handle_boost_timers(delta: float) -> void:
	if _is_boosting:
		_boost_timer -= delta
		if _boost_timer <= 0.0:
			_is_boosting = false
			_boost_cooldown_timer = boost_cooldown
			velocity *= 0.5
			
	if _boost_cooldown_timer > 0.0:
		_boost_cooldown_timer -= delta
