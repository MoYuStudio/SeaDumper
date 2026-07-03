extends Node3D

## 在玩家周围周期性生成 AI 敌船，被击沉后由生成器补充新敌人。

signal enemy_spawned(enemy: Boat)

@export var boat_scene: PackedScene = preload("res://boat/boat.tscn")
@export var player_target: Node3D
@export var max_enemies: int = 3
@export var spawn_interval: float = 10.0
@export var initial_spawn_count: int = 1
@export var min_spawn_distance: float = 20.0
@export var max_spawn_distance: float = 55.0
@export var water_level: float = 1.0

@export_group("Enemy Stats")
@export var enemy_engine_power: float = 32.0
@export var enemy_turn_torque: float = 12.0
@export var enemy_max_speed: float = 28.0
@export var enemy_ai_turn_strength: float = 1.4

@export var enemy_meshes: Array[Mesh] = []

var _active_enemies: Array[Boat] = []
var _spawn_timer: float = 0.0


func _ready() -> void:
	if enemy_meshes.is_empty():
		enemy_meshes = [
			preload("res://asset/boat_model/boat-sail-b.obj"),
			preload("res://asset/boat_model/boat-speed-a.obj"),
			preload("res://asset/boat_model/boat-tug-a.obj"),
			preload("res://asset/boat_model/boat-row-small.obj"),
		]

	for _i in initial_spawn_count:
		spawn_enemy()
	_spawn_timer = spawn_interval


func _process(delta: float) -> void:
	_purge_invalid_enemies()
	if _active_enemies.size() >= max_enemies:
		return

	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		_spawn_timer = spawn_interval
		spawn_enemy()


func spawn_enemy() -> void:
	if boat_scene == null or player_target == null or not is_instance_valid(player_target):
		return
	if _active_enemies.size() >= max_enemies:
		return

	var enemy := boat_scene.instantiate() as Boat
	add_child(enemy)

	enemy.global_position = _pick_spawn_position()
	enemy.rotation.y = randf_range(0.0, TAU)
	enemy.control_mode = Boat.ControlMode.AI
	enemy.ai_target = player_target
	enemy.allow_respawn = false
	enemy.engine_power = enemy_engine_power
	enemy.turn_torque = enemy_turn_torque
	enemy.max_speed = enemy_max_speed
	enemy.ai_turn_strength = enemy_ai_turn_strength
	enemy.water_level = water_level

	var boat_mesh := enemy.get_node_or_null("BoatMesh") as MeshInstance3D
	if boat_mesh and not enemy_meshes.is_empty():
		boat_mesh.mesh = enemy_meshes.pick_random()

	_active_enemies.append(enemy)
	enemy.tree_exited.connect(_on_enemy_tree_exited.bind(enemy), CONNECT_ONE_SHOT)
	enemy_spawned.emit(enemy)


func get_active_enemies() -> Array[Boat]:
	_purge_invalid_enemies()
	return _active_enemies.duplicate()


func _pick_spawn_position() -> Vector3:
	var origin := player_target.global_position
	for _attempt in 12:
		var angle := randf() * TAU
		var distance := randf_range(min_spawn_distance, max_spawn_distance)
		var pos := origin + Vector3(cos(angle) * distance, 0.0, sin(angle) * distance)
		pos.y = water_level
		if pos.distance_to(origin) >= min_spawn_distance:
			return pos
	return origin + Vector3(min_spawn_distance, water_level, 0.0)


func _purge_invalid_enemies() -> void:
	for i in range(_active_enemies.size() - 1, -1, -1):
		if not is_instance_valid(_active_enemies[i]):
			_active_enemies.remove_at(i)


func _on_enemy_tree_exited(enemy: Boat) -> void:
	_active_enemies.erase(enemy)
