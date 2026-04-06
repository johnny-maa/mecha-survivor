extends Node2D

@export var enemy_scene: PackedScene = preload("res://entities/enemy/enemy.tscn")
@export var spawn_interval: float = 1.5
@export var spawn_radius: float = 1200.0 # 画面外から湧かせる距離

var _timer: float = 0.0
var _player: Node2D = null

func _ready() -> void:
	_find_player()

func _physics_process(delta: float) -> void:
	if not is_instance_valid(_player):
		_find_player()
		if not is_instance_valid(_player):
			return
			
	_timer -= delta
	if _timer <= 0.0:
		_timer = spawn_interval
		_spawn_enemy()
		
		# 簡易的なウェーブ進行（時間経過で湧きがどんどん激しくなる）
		spawn_interval = max(0.05, spawn_interval - 0.02)

func _find_player() -> void:
	var players = get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		_player = players[0]

func _spawn_enemy() -> void:
	if not enemy_scene:
		return
		
	var enemy = enemy_scene.instantiate()
	get_parent().add_child(enemy)
	
	# プレイヤーの周囲の円周上のランダムな位置に配置
	var random_angle = randf() * TAU
	var offset = Vector2.RIGHT.rotated(random_angle) * spawn_radius
	enemy.global_position = _player.global_position + offset
