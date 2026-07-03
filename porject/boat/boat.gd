extends RigidBody3D
class_name Boat

## 海上碰碰船控制器。
##
## 挂载在 [RigidBody3D] 上，提供玩家 / AI 驾驶、水面约束与碰撞击杀逻辑。
## 可在任意场景中实例化 [code]res://boat/boat.tscn[/code] 复用。
##
## 使用示例：
## [codeblock]
## var boat := preload("res://boat/boat.tscn").instantiate() as Boat
## boat.control_mode = Boat.ControlMode.AI
## boat.ai_target = player_boat
## add_child(boat)
## [/codeblock]

## 控制方式：玩家输入、AI 追踪、或无控制（装饰用）。
enum ControlMode {
	PLAYER, ## 读取 Input Map 中的 move_forward / turn_left 等动作
	AI,     ## 追踪 [member ai_target]，自动前进与转向
	NONE,   ## 不受力、不读取输入
}

## 本船被击杀时触发。[param killer] 为撞击方，[param impact_force] 为相对速度大小。
signal killed(killer: Boat, impact_force: float)
## 与另一艘船发生碰撞时触发（双方都会收到），[param impact_force] 为相对速度大小。
signal boat_collision(other: Boat, impact_force: float)
## 血量变化时触发。
signal health_changed(current: float, maximum: float)

@export var control_mode: ControlMode = ControlMode.PLAYER
## 玩家编号。0 使用默认动作名；1 及以上使用 move_forward_p2 等多人后缀。
@export var player_index: int = 0
## 为 true 时激活子节点 Camera3D，作为当前主相机。
@export var attach_camera: bool = false

@export_group("Movement")
## 前进 / 后退施加的水平推力大小。
@export var engine_power: float = 28.0
## 左右转向施加的扭矩大小。
@export var turn_torque: float = 14.0
## 水平方向最大速度（m/s）。
@export var max_speed: float = 20.0
## 无输入时对水平速度的制动强度。
@export var brake_strength: float = 6.0
## 船体锁定的高度，模拟浮在水面。
@export var water_level: float = 1.0
## 低于此水平速度时不允许转向（模拟船需有初速才能打舵）。
@export var min_turn_speed: float = 1.0
## 超过此速度开始显示尾迹水花。
@export var wake_min_speed: float = 1.2
## 转弯时船体最大侧倾角（度）。
@export var turn_bank_max_deg: float = 14.0
## 侧倾跟随转向输入 / 角速度的快慢。
@export var turn_bank_smooth: float = 10.0
## 根据实际转向角速度额外叠加侧倾（越大惯性越明显）。
@export var turn_bank_from_turn_rate: float = 3.5

@export_group("Audio")
## 引擎声最低 / 最高音调（随速度变化）。
@export var engine_sound_min_pitch: float = 0.85
@export var engine_sound_max_pitch: float = 1.25
## 引擎声播放音量（分贝）。
@export var engine_sound_volume_db: float = 160.0
## 碰撞音效播放音量（分贝）。
@export var knock_sound_volume_db: float = 20.0
## 播放碰撞音效所需的最低相对速度。
@export var knock_sound_min_impact: float = 0.8
## 用于计算音调 / 音量强度的参考撞击速度。
@export var knock_sound_max_impact: float = 12.0
@export var knock_sound_min_pitch: float = 0.85
@export var knock_sound_max_pitch: float = 1.35

@export_group("Camera")
## 撞击时屏幕震动持续时间（秒）。
@export var camera_shake_duration: float = 0.3
## 震动最大位移（米，相机局部空间）。
@export var camera_shake_max_offset: float = 0.25
## 震动最大旋转角度（度）。
@export var camera_shake_max_rotation_deg: float = 3.5

@export_group("Wave")
## 是否启用海浪晃动与随机漂移。
@export var wave_enabled: bool = true
## 上下起伏幅度（米）。
@export var wave_height: float = 0.12
## 随机水平漂移推力，模拟水面横流。
@export var wave_drift_strength: float = 3.5
## 船体随浪倾斜的最大角度（度）。
@export var wave_tilt_degrees: float = 2.5
## 海浪节奏倍率，越大起伏越快。
@export var wave_speed: float = 1.0
## 随机漂移方向切换间隔（秒）的范围，实际在 min~max 间随机。
@export var wave_drift_interval_min: float = 1.5
@export var wave_drift_interval_max: float = 3.5

@export_group("Combat")
## 最大生命值。
@export var max_health: float = 100.0
## 撞击伤害基准倍率（与相对速度挂钩）。
@export var damage_multiplier: float = 6.0
## 产生伤害所需的最低相对撞击速度。
@export var min_damage_impact: float = 2.0
## 高额撞击额外伤害倍率（相对 [member min_damage_impact]）。
@export var heavy_impact_multiplier: float = 2.0
## 同一目标再次受伤的冷却（秒）。
@export var damage_cooldown: float = 0.6
## 被击杀后多少秒复活；设为 0 则不再复活。
@export var respawn_delay: float = 3.0
## 为 false 时击沉后移除节点（由敌人生成器接管）。
@export var allow_respawn: bool = true
## 击沉尸体场景。
@export var corpse_scene: PackedScene = preload("res://boat/boat_corpse.tscn")

@export_group("AI")
## AI 行为状态。
enum AiState { CHASE, RETREAT, REPOSITION }

## AI 转向灵敏度，越大转向越激进。
@export var ai_turn_strength: float = 1.0
## AI 模式下追击/攻击的目标（通常为玩家船）。
@export var ai_target: Node3D
## AI 认为已对齐、全力冲撞的最大角度偏差（度）。
@export var ai_ram_angle_deg: float = 35.0
## 后撤最短持续时间（秒）。
@export var ai_retreat_duration: float = 2.2
## 后撤阶段需拉开的距离（米）。
@export var ai_retreat_distance: float = 22.0
## 重新进攻前再次拉开的距离（米）。
@export var ai_reengage_distance: float = 26.0
## 侧向 reposition 持续时间（秒）。
@export var ai_reposition_duration: float = 1.6

## 是否处于可控制、可碰撞的存活状态。
var is_alive: bool = true
var health: float = 100.0

var _spawn_position: Vector3
var _spawn_rotation: Vector3
var _wave_time: float = 0.0
var _wave_phase: Vector3
var _drift_current: Vector2 = Vector2.ZERO
var _drift_target: Vector2 = Vector2.ZERO
var _drift_timer: float = 0.0
var _damage_cooldown_left: float = 0.0
var _health_bar: BoatHealthBar
var _hit_area: Area3D
var _ai_state: AiState = AiState.CHASE
var _ai_state_timer: float = 0.0
var _ai_flank_sign: float = 1.0
var _wake_particles: Array[GPUParticles3D] = []
var _engine_sound: AudioStreamPlayer3D
var _knock_sound: AudioStreamPlayer3D
var _camera: Camera3D
var _camera_rest_transform: Transform3D
var _camera_shake_time_left: float = 0.0
var _camera_shake_strength: float = 0.0
var _camera_shake_seed: float = 0.0
var _turn_roll_current: float = 0.0

const BODY_LAYER := 1
const HIT_LAYER := 2


func _ready() -> void:
	health = max_health
	_spawn_position = global_position
	_spawn_rotation = rotation
	_wave_phase = Vector3(randf_range(0.0, TAU), randf_range(0.0, TAU), randf_range(0.0, TAU))
	_reset_drift_target()
	_drift_timer = randf_range(wave_drift_interval_min, wave_drift_interval_max)

	_health_bar = get_node_or_null("BoatHealthBar") as BoatHealthBar
	_hit_area = get_node_or_null("HitArea") as Area3D
	_collect_wake_particles()
	_setup_engine_sound()
	_setup_knock_sound()
	_setup_camera()
	if _hit_area:
		_hit_area.area_entered.connect(_on_hit_area_area_entered)
	health_changed.connect(_on_health_changed)
	health_changed.emit(health, max_health)


func _setup_camera() -> void:
	if not attach_camera:
		return
	_camera = get_node_or_null("Camera3D") as Camera3D
	if _camera:
		_camera.current = true
		_camera_rest_transform = _camera.transform


func _process(delta: float) -> void:
	_update_camera_shake(delta)
	if not is_alive or _engine_sound == null:
		return
	var horizontal_vel := Vector3(linear_velocity.x, 0.0, linear_velocity.z)
	_update_engine_sound(horizontal_vel.length(), _get_forward_input(), delta)


func _on_health_changed(_current: float, _maximum: float) -> void:
	_update_health_bar()


func _physics_process(delta: float) -> void:
	if not is_alive:
		return

	_damage_cooldown_left = maxf(_damage_cooldown_left - delta, 0.0)

	if control_mode == ControlMode.AI:
		_update_ai_state(delta)

	var forward_input := _get_forward_input()
	var turn_input := _get_turn_input()

	# 船模朝向 +Z，投影到水平面后施加推力
	var forward := global_transform.basis.z
	forward.y = 0.0
	if forward.length_squared() < 0.0001:
		return
	forward = forward.normalized()

	var horizontal_vel := Vector3(linear_velocity.x, 0.0, linear_velocity.z)
	var speed := horizontal_vel.length()

	apply_central_force(forward * forward_input * engine_power)

	# 必须有水平速度才能转向，静止时不能原地旋转
	if turn_input != 0.0 and speed >= min_turn_speed:
		var turn_factor := clampf(speed / max_speed, 0.3, 1.0)
		apply_torque(Vector3.UP * turn_input * turn_torque * turn_factor)

	# 松开油门时施加反向力，模拟水阻减速
	if forward_input == 0.0 and speed > 0.5:
		apply_central_force(-horizontal_vel.normalized() * brake_strength * mass)

	# 速度不足时快速消掉角速度，避免停船后还在转
	if speed < min_turn_speed:
		angular_velocity.y = move_toward(angular_velocity.y, 0.0, 8.0 * delta)

	_clamp_speed()
	_apply_wave_motion(delta, turn_input, speed)
	_update_wake_splash(speed, forward_input)


func _resolve_engine_sound() -> AudioStreamPlayer3D:
	for node_name in ["EngineSound", "BoatEngine"]:
		var player := get_node_or_null(node_name) as AudioStreamPlayer3D
		if player:
			return player
	return null


func _setup_knock_sound() -> void:
	_knock_sound = get_node_or_null("KnockSound") as AudioStreamPlayer3D
	if _knock_sound:
		_knock_sound.volume_db = knock_sound_volume_db


func _play_collision_sound(impact_force: float) -> void:
	var intensity := _calc_collision_intensity(impact_force)
	if intensity < 0.0:
		return

	_apply_camera_shake(intensity)

	if _knock_sound == null or not is_alive:
		return

	_knock_sound.pitch_scale = lerpf(knock_sound_min_pitch, knock_sound_max_pitch, intensity)
	_knock_sound.volume_db = knock_sound_volume_db
	_knock_sound.play()


func _calc_collision_intensity(impact_force: float) -> float:
	if impact_force < knock_sound_min_impact:
		return -1.0
	return clampf(
		(impact_force - knock_sound_min_impact) / maxf(knock_sound_max_impact - knock_sound_min_impact, 0.001),
		0.0,
		1.0
	)


func _apply_camera_shake(intensity: float) -> void:
	if _camera == null or not attach_camera:
		return
	_camera_shake_strength = maxf(_camera_shake_strength, intensity)
	_camera_shake_time_left = maxf(_camera_shake_time_left, camera_shake_duration)
	_camera_shake_seed = randf() * TAU


func _update_camera_shake(delta: float) -> void:
	if _camera == null:
		return

	if _camera_shake_time_left <= 0.0:
		_camera.transform = _camera_rest_transform
		return

	_camera_shake_time_left = maxf(_camera_shake_time_left - delta, 0.0)
	var life_ratio := _camera_shake_time_left / camera_shake_duration
	var amount := _camera_shake_strength * life_ratio * life_ratio
	var wave := _camera_shake_time_left * 40.0 + _camera_shake_seed
	var offset := Vector3(
		sin(wave * 1.7),
		cos(wave * 2.3),
		sin(wave * 1.1) * 0.35
	) * camera_shake_max_offset * amount
	var rot := Vector3(
		sin(wave * 2.1),
		cos(wave * 1.9),
		sin(wave * 2.7)
	) * deg_to_rad(camera_shake_max_rotation_deg) * amount

	var rest := _camera_rest_transform
	_camera.transform = Transform3D(
		rest.basis * Basis.from_euler(rot),
		rest.origin + rest.basis * offset
	)

	if _camera_shake_time_left <= 0.0:
		_camera_shake_strength = 0.0
		_camera.transform = _camera_rest_transform


func _reset_camera_shake() -> void:
	_camera_shake_time_left = 0.0
	_camera_shake_strength = 0.0
	if _camera:
		_camera.transform = _camera_rest_transform


func _setup_engine_sound() -> void:
	_engine_sound = _resolve_engine_sound()
	if _engine_sound == null:
		return

	_engine_sound.volume_db = engine_sound_volume_db
	if not _engine_sound.finished.is_connected(_on_engine_sound_finished):
		_engine_sound.finished.connect(_on_engine_sound_finished)


func _on_engine_sound_finished() -> void:
	if _engine_sound == null or not is_alive:
		return
	var horizontal_vel := Vector3(linear_velocity.x, 0.0, linear_velocity.z)
	var throttle := absf(_get_forward_input())
	if horizontal_vel.length() >= 0.2 or throttle > 0.01:
		_engine_sound.play()


func _update_engine_sound(speed: float, forward_input: float, _delta: float) -> void:
	if _engine_sound == null:
		return

	var throttle := absf(forward_input)
	var active := speed >= 0.2 or throttle > 0.01

	if not active:
		if _engine_sound.playing:
			_engine_sound.stop()
		return

	if not _engine_sound.playing:
		_engine_sound.volume_db = engine_sound_volume_db
		_engine_sound.play()

	var drive := clampf(maxf(speed / max_speed, throttle), 0.0, 1.0)
	_engine_sound.pitch_scale = lerpf(engine_sound_min_pitch, engine_sound_max_pitch, drive)
	_engine_sound.volume_db = engine_sound_volume_db


func _stop_engine_sound() -> void:
	if _engine_sound:
		_engine_sound.stop()


func _collect_wake_particles() -> void:
	_wake_particles.clear()
	for node_name in ["WakeSplash", "WakeSplashL", "WakeSplashR"]:
		var particles := get_node_or_null(node_name) as GPUParticles3D
		if particles:
			_wake_particles.append(particles)


func _update_wake_splash(speed: float, forward_input: float) -> void:
	if _wake_particles.is_empty():
		return

	var intensity := 0.0
	if speed >= wake_min_speed:
		intensity = clampf(speed / max_speed, 0.15, 1.0)
		if forward_input < -0.1:
			intensity *= 0.55

	for particles in _wake_particles:
		particles.emitting = intensity > 0.05
		particles.amount_ratio = intensity


func _set_wake_visible(enabled: bool) -> void:
	for particles in _wake_particles:
		particles.emitting = false
		particles.visible = enabled


## 模拟海浪：垂直起伏、船体倾斜、平滑随机水平漂移。
func _apply_wave_motion(delta: float, turn_input: float, speed: float) -> void:
	_apply_turn_bank(delta, turn_input, speed)

	if not wave_enabled:
		global_position.y = water_level
		linear_velocity.y = 0.0
		rotation.x = 0.0
		rotation.z = _turn_roll_current
		return

	_wave_time += delta * wave_speed

	# 叠加两个不同频率的正弦波，避免机械感
	var bob := sin(_wave_time * 1.4 + _wave_phase.x) * wave_height * 0.65
	bob += sin(_wave_time * 2.3 + _wave_phase.y) * wave_height * 0.35
	global_position.y = water_level + bob

	var wave_pitch := deg_to_rad(wave_tilt_degrees) * sin(_wave_time * 1.6 + _wave_phase.z)
	var wave_roll := deg_to_rad(wave_tilt_degrees) * cos(_wave_time * 1.9 + _wave_phase.x) * 0.8
	rotation.x = wave_pitch
	rotation.z = wave_roll + _turn_roll_current
	linear_velocity.y = 0.0

	_drift_timer -= delta
	if _drift_timer <= 0.0:
		_drift_timer = randf_range(wave_drift_interval_min, wave_drift_interval_max)
		_reset_drift_target()

	_drift_current = _drift_current.lerp(_drift_target, delta * 0.8)
	apply_central_force(Vector3(_drift_current.x, 0.0, _drift_current.y) * wave_drift_strength)


func _apply_turn_bank(delta: float, turn_input: float, speed: float) -> void:
	var speed_factor := clampf(speed / max_speed, 0.0, 1.0)
	if speed < min_turn_speed:
		speed_factor = 0.0

	var max_roll := deg_to_rad(turn_bank_max_deg)
	var input_bank := -turn_input * max_roll * speed_factor
	var rate_bank := clampf(
		-angular_velocity.y * turn_bank_from_turn_rate,
		-max_roll,
		max_roll
	)
	var target_roll := clampf(input_bank + rate_bank * 0.4, -max_roll, max_roll)
	_turn_roll_current = lerpf(_turn_roll_current, target_roll, delta * turn_bank_smooth)


func _reset_drift_target() -> void:
	var angle := randf_range(0.0, TAU)
	_drift_target = Vector2(cos(angle), sin(angle))


## 返回 -1.0（后退）到 1.0（前进）的纵向输入。
func _get_forward_input() -> float:
	match control_mode:
		ControlMode.PLAYER:
			return Input.get_action_strength(_action("move_forward")) - Input.get_action_strength(_action("move_backward"))
		ControlMode.AI:
			return _get_ai_forward_input()
	return 0.0


## 返回 -1.0（左转）到 1.0（右转）的横向输入。
func _get_turn_input() -> float:
	match control_mode:
		ControlMode.PLAYER:
			return Input.get_action_strength(_action("turn_left")) - Input.get_action_strength(_action("turn_right"))
		ControlMode.AI:
			return _get_ai_turn_input()
	return 0.0


## 根据 [member player_index] 生成 Input Map 动作名，支持本地多人扩展。
func _action(base: String) -> String:
	if player_index <= 0:
		return base
	return "%s_p%d" % [base, player_index + 1]


## AI 纵向输入：按行为状态决定前进 / 后撤。
func _get_ai_forward_input() -> float:
	if not _is_ai_target_valid():
		return 0.0

	match _ai_state:
		AiState.RETREAT:
			return -1.0
		AiState.REPOSITION:
			return 0.9
		_:
			return _get_ai_chase_forward()


func _get_ai_chase_forward() -> float:
	var to_target := _vector_to_target()
	if to_target.length_squared() < 0.01:
		return 0.0

	var forward := global_transform.basis.z
	forward.y = 0.0
	forward = forward.normalized()
	var angle := rad_to_deg(forward.angle_to(to_target.normalized()))
	if angle <= ai_ram_angle_deg:
		return 1.0
	return 0.75


## AI 横向输入：追击瞄准 / 后撤远离 / 侧向绕圈。
func _get_ai_turn_input() -> float:
	if not _is_ai_target_valid():
		return randf_range(-1.0, 1.0) * 0.3

	match _ai_state:
		AiState.RETREAT:
			return _get_ai_retreat_turn()
		AiState.REPOSITION:
			return _get_ai_reposition_turn()
		_:
			return _get_ai_chase_turn()


func _get_ai_chase_turn() -> float:
	var to_target := _vector_to_target()
	if to_target.length_squared() < 0.01:
		return 0.0

	var forward := global_transform.basis.z
	forward.y = 0.0
	forward = forward.normalized()
	to_target = to_target.normalized()

	var cross := forward.cross(to_target).y
	return clampf(cross * 4.5 * ai_turn_strength, -1.0, 1.0)


func _get_ai_retreat_turn() -> float:
	# 后撤时转向远离目标，避免与玩家贴在一起。
	var to_target := _vector_to_target().normalized()
	var forward := global_transform.basis.z
	forward.y = 0.0
	forward = forward.normalized()
	var cross := forward.cross(to_target).y
	return clampf(-cross * 5.0 * ai_turn_strength, -1.0, 1.0)


func _get_ai_reposition_turn() -> float:
	# 侧向绕圈，拉开距离并寻找下一次冲撞角度。
	var chase_turn := _get_ai_chase_turn()
	return clampf(chase_turn + _ai_flank_sign * 0.55, -1.0, 1.0)


func _vector_to_target() -> Vector3:
	var to_target := ai_target.global_position - global_position
	to_target.y = 0.0
	return to_target


func _distance_to_target() -> float:
	return _vector_to_target().length()


func _update_ai_state(delta: float) -> void:
	if not _is_ai_target_valid():
		return

	_ai_state_timer = maxf(_ai_state_timer - delta, 0.0)
	var distance := _distance_to_target()

	match _ai_state:
		AiState.RETREAT:
			if _ai_state_timer <= 0.0 and distance >= ai_retreat_distance * 0.85:
				_enter_ai_state(AiState.REPOSITION)
		AiState.REPOSITION:
			if _ai_state_timer <= 0.0 and distance >= ai_reengage_distance * 0.9:
				_enter_ai_state(AiState.CHASE)
		AiState.CHASE:
			pass


func _enter_ai_state(state: AiState) -> void:
	_ai_state = state
	match state:
		AiState.RETREAT:
			_ai_state_timer = ai_retreat_duration
			_ai_flank_sign = 1.0 if randf() > 0.5 else -1.0
		AiState.REPOSITION:
			_ai_state_timer = ai_reposition_duration
		AiState.CHASE:
			_ai_state_timer = 0.0


func _on_ai_ram_contact(impact_force: float, was_attacker: bool) -> void:
	if control_mode != ControlMode.AI or not _is_ai_target_valid():
		return
	if impact_force < min_damage_impact * 0.6:
		return
	if was_attacker or _distance_to_target() < ai_retreat_distance * 0.65:
		_enter_ai_state(AiState.RETREAT)


func _is_ai_target_valid() -> bool:
	if ai_target == null or not is_instance_valid(ai_target):
		return false
	if ai_target is Boat:
		return (ai_target as Boat).is_alive
	return true


## 限制水平速度不超过 [member max_speed]。
func _clamp_speed() -> void:
	var horizontal_vel := Vector3(linear_velocity.x, 0.0, linear_velocity.z)
	if horizontal_vel.length() > max_speed:
		horizontal_vel = horizontal_vel.normalized() * max_speed
		linear_velocity = Vector3(horizontal_vel.x, linear_velocity.y, horizontal_vel.z)


func _on_hit_area_area_entered(area: Area3D) -> void:
	if area.name != "HitArea":
		return

	var other := area.get_parent() as Boat
	if other == null or other == self:
		return

	_resolve_boat_collision(other)


func _resolve_boat_collision(other: Boat) -> void:
	if not is_alive or not other.is_alive:
		return

	# 只由 instance_id 较小的一方处理，避免双方重复结算伤害
	if get_instance_id() > other.get_instance_id():
		return

	var relative_velocity := linear_velocity - other.linear_velocity
	relative_velocity.y = 0.0
	var impact_force := relative_velocity.length()

	_play_collision_sound(impact_force)
	other._play_collision_sound(impact_force)

	boat_collision.emit(other, impact_force)
	other.boat_collision.emit(self, impact_force)

	var likely_victim := _pick_victim(other, relative_velocity)
	var likely_attacker := other if likely_victim == self else self
	if self.control_mode == ControlMode.AI and other == ai_target:
		_on_ai_ram_contact(impact_force, likely_attacker == self)
	if other.control_mode == ControlMode.AI and other.ai_target == self:
		other._on_ai_ram_contact(impact_force, likely_attacker == other)

	if _damage_cooldown_left > 0.0 or other._damage_cooldown_left > 0.0:
		return

	var victim := likely_victim
	var attacker := likely_attacker
	var damage := _calc_collision_damage(impact_force, attacker, victim)
	if damage <= 0.0:
		return

	_damage_cooldown_left = damage_cooldown
	other._damage_cooldown_left = damage_cooldown
	victim.take_damage(damage, attacker)


func _calc_collision_damage(impact_force: float, attacker: Boat, victim: Boat) -> float:
	if impact_force < min_damage_impact:
		return 0.0

	var ratio := impact_force / min_damage_impact
	var damage := ratio * damage_multiplier

	var attacker_speed := Vector3(attacker.linear_velocity.x, 0.0, attacker.linear_velocity.z).length()
	var victim_speed := Vector3(victim.linear_velocity.x, 0.0, victim.linear_velocity.z).length()
	if attacker_speed > victim_speed + 1.0:
		damage *= heavy_impact_multiplier

	return damage


func take_damage(amount: float, attacker: Boat) -> void:
	if not is_alive or amount <= 0.0:
		return

	health = maxf(health - amount, 0.0)
	health_changed.emit(health, max_health)
	_update_health_bar()

	if health <= 0.0:
		die(attacker, amount)


func _update_health_bar() -> void:
	if _health_bar == null or attach_camera:
		return
	_health_bar.update_health(health, max_health)


## 判定被击杀方：速度较慢者视为被撞击方；速度接近时取较慢者。
func _pick_victim(other: Boat, _relative_velocity: Vector3) -> Boat:
	var self_speed := Vector3(linear_velocity.x, 0.0, linear_velocity.z).length()
	var other_speed := Vector3(other.linear_velocity.x, 0.0, other.linear_velocity.z).length()

	if absf(self_speed - other_speed) < 1.0:
		return self if self_speed <= other_speed else other
	return self if self_speed < other_speed else other


## 处理击杀：隐藏船体、播放沉尸动画，并在延迟后复活。
func die(killer: Boat, impact_force: float) -> void:
	if not is_alive:
		return

	is_alive = false
	health = 0.0
	health_changed.emit(health, max_health)
	_update_health_bar()
	collision_layer = 0
	collision_mask = 0
	if _hit_area:
		_hit_area.monitoring = false
		_hit_area.collision_layer = 0
		_hit_area.collision_mask = 0
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	set_physics_process(false)

	killed.emit(killer, impact_force)

	var death_position := global_position
	var death_rotation := rotation
	_hide_boat_visuals()
	await _play_death_corpse(death_position, death_rotation)

	if not allow_respawn:
		queue_free()
		return

	if respawn_delay > 0.0:
		await get_tree().create_timer(respawn_delay).timeout
	respawn()


func _hide_boat_visuals() -> void:
	visible = false
	_set_wake_visible(false)
	_stop_engine_sound()
	_reset_camera_shake()
	if _health_bar:
		_health_bar.visible = false


func _play_death_corpse(world_position: Vector3, world_rotation: Vector3) -> void:
	if corpse_scene == null:
		return

	var corpse := corpse_scene.instantiate()
	get_tree().current_scene.add_child(corpse)
	if corpse.has_method("start"):
		corpse.start(water_level, world_position, world_rotation)
	if corpse.has_signal("finished"):
		await corpse.finished


func _show_boat_visuals() -> void:
	visible = true
	_set_wake_visible(true)
	var boat_mesh := get_node_or_null("BoatMesh") as MeshInstance3D
	if boat_mesh:
		boat_mesh.visible = true
	if _health_bar and not attach_camera:
		_health_bar.visible = false


## 回到出生点并恢复控制与碰撞。
func respawn() -> void:
	global_position = _spawn_position
	rotation = _spawn_rotation
	_turn_roll_current = 0.0
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	health = max_health
	health_changed.emit(health, max_health)
	_update_health_bar()
	collision_layer = BODY_LAYER
	collision_mask = BODY_LAYER
	if _hit_area:
		_hit_area.monitoring = true
		_hit_area.collision_layer = HIT_LAYER
		_hit_area.collision_mask = HIT_LAYER
	_show_boat_visuals()
	_reset_camera_shake()
	_ai_state = AiState.CHASE
	_ai_state_timer = 0.0
	is_alive = true
	set_physics_process(true)
