extends Area2D
class_name Projectile

@export var speed: float = 1200.0
@export var damage: float = 50.0

func _ready() -> void:
	# 敵との衝突検知シグナルを接続
	body_entered.connect(_on_body_entered)
	
	# 寿命（1.5秒後に消滅） - スピードが上がったので寿命は短めでOK
	get_tree().create_timer(1.5).timeout.connect(queue_free)

func _physics_process(delta: float) -> void:
	# 向いている方向へ直進するだけ（非常に軽量）
	var direction = Vector2.RIGHT.rotated(rotation)
	global_position += direction * speed * delta

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemy") and body.has_method("take_damage"):
		body.take_damage(damage)
		
		# ===== 【至高の手触り：カタルシス生成】 =====
		if "GameFeelManager" in get_tree().root:
			# ヒットストップ: 0.06秒間、時間をほぼ停止(0.05)させる
			get_tree().root.get_node("GameFeelManager").hitstop(0.06, 0.05)
			# カメラシェイク: 激しい振動(強度15.0)を0.25秒間与える
			get_tree().root.get_node("GameFeelManager").shake_camera(15.0, 0.25)
		
		# 自身は消滅
		queue_free()
