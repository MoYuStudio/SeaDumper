extends Node3D

@onready var _player_boat: Boat = $PlayerBoat
@onready var _enemy_spawner: Node = $EnemySpawner
@onready var _player_health_bar: TextureProgressBar = $CanvasLayer/PlayerHealthBar
@onready var _player_health_trail: TextureProgressBar = $CanvasLayer/PlayerHealthTrail
@onready var _kill_count_label: Label = $CanvasLayer/KillCountLabel

var _health_animator := HealthBarAnimator.new()
var _player_kills: int = 0


func _ready() -> void:
	_health_animator.bind(_player_health_bar, _player_health_trail)
	_enemy_spawner.player_target = _player_boat
	_enemy_spawner.enemy_spawned.connect(_on_enemy_spawned)
	_player_boat.health_changed.connect(_on_player_health_changed)
	_player_boat.killed.connect(_on_boat_killed)
	_on_player_health_changed(_player_boat.health, _player_boat.max_health)
	_update_kill_label()


func _on_enemy_spawned(enemy: Boat) -> void:
	enemy.killed.connect(_on_boat_killed)


func _on_boat_killed(killer: Boat, _impact_force: float) -> void:
	if killer != _player_boat:
		return
	_player_kills += 1
	_update_kill_label()


func _on_player_health_changed(current: float, maximum: float) -> void:
	_health_animator.update(current, maximum)


func _update_kill_label() -> void:
	_kill_count_label.text = "击杀: %d" % _player_kills
