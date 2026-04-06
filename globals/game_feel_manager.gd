extends Node

var _is_hitstopping: bool = false

var _active_camera: Camera2D = null
var _shake_timer: float = 0.0
var _shake_intensity: float = 0.0
var _shake_decay: float = 0.0

func _ready() -> void:
	# ポーズ中もGame Feelを動作させるための設定
	process_mode = Node.PROCESS_MODE_ALWAYS

## 敵に弾が当たった際のカタルシス用。時間を一瞬止める（遅くする）。
func hitstop(duration: float, time_scale: float = 0.1) -> void:
	# 連続で呼ばれた場合は上書きするか無視するか（今回は無視して最初のヒットストップを優先）
	if _is_hitstopping:
		return
		
	_is_hitstopping = true
	Engine.time_scale = time_scale
	
	# ignore_time_scale=true によって、Engine.time_scaleに影響されずに実時間を計測
	await get_tree().create_timer(duration, true, false, true).timeout
	
	Engine.time_scale = 1.0
	_is_hitstopping = false

## プレイヤーのカメラを登録する
func register_camera(camera: Camera2D) -> void:
	_active_camera = camera

## カメラを強烈に揺らす
func shake_camera(intensity: float, duration: float) -> void:
	# 現在の揺れが大きい場合は上書き（加算にしても良い）
	if intensity > _shake_intensity:
		_shake_intensity = intensity
	
	_shake_timer = duration
	if duration > 0:
		_shake_decay = intensity / duration
	else:
		_shake_decay = 0.0

func _process(delta: float) -> void:
	# 時間がゆっくり（ヒットストップ中）でも、揺れはその分だけ純粋な時間で計算したい
	var unscaled_delta = delta
	if Engine.time_scale > 0:
		unscaled_delta = delta / Engine.time_scale
		
	if _shake_timer > 0.0:
		_shake_timer -= unscaled_delta
		# 揺れを徐々に減衰させる
		_shake_intensity = max(0.0, _shake_intensity - _shake_decay * unscaled_delta)
		
		if is_instance_valid(_active_camera):
			_active_camera.offset = Vector2(
				randf_range(-1.0, 1.0) * _shake_intensity,
				randf_range(-1.0, 1.0) * _shake_intensity
			)
	else:
		if is_instance_valid(_active_camera) and _active_camera.offset != Vector2.ZERO:
			_active_camera.offset = Vector2.ZERO
