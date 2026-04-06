extends CharacterBody2D
class_name Enemy

@export var speed: float = 120.0
@export var max_hp: float = 100.0

var hp: float

@onready var visual: Sprite2D = $Sprite2D

func _ready() -> void:
	hp = max_hp
	add_to_group("enemy")

func _physics_process(delta: float) -> void:
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		var target: Node2D = players[0]
		var dir = (target.global_position - global_position).normalized()
		velocity = dir * speed
		move_and_slide()
		
		# 進行方向に向ける
		if velocity.length_squared() > 1.0:
			visual.rotation = lerp_angle(visual.rotation, velocity.angle(), 10.0 * delta)

func take_damage(amount: float) -> void:
	hp -= amount
	
	# 被弾時のリアクション（赤く光る）
	if is_instance_valid(visual):
		var original_color = visual.modulate
		visual.modulate = Color(1.0, 0.0, 0.0, 1.0) # 真っ赤
		var timer = get_tree().create_timer(0.1)
		timer.timeout.connect(func():
			if is_instance_valid(visual):
				visual.modulate = original_color
		)
	
	if hp <= 0:
		die()

func die() -> void:
	# 敵が死んだ際の爆発エフェクトをここで出す想定
	queue_free()
