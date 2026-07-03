extends Node3D

## 船只被击沉后的鱼类尸体，短暂漂浮后沉入海底并淡出。

signal finished

@export var pause_on_surface: float = 0.8
@export var sink_duration: float = 4.0
@export var sink_depth: float = 10.0
@export var fade_duration: float = 1.2

@onready var _fish: MeshInstance3D = $AnimalFish


func start(water_level: float, world_position: Vector3, world_rotation: Vector3) -> void:
	global_position = Vector3(world_position.x, water_level + 0.2, world_position.z)
	rotation = world_rotation
	_fish.transparency = 0.0

	var target_y := water_level - sink_depth
	var tween := create_tween()
	tween.tween_interval(pause_on_surface)
	tween.tween_property(self, "global_position:y", target_y, sink_duration) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	var fade_delay := pause_on_surface + sink_duration - fade_duration
	tween.parallel().tween_property(_fish, "transparency", 1.0, fade_duration) \
		.set_delay(maxf(fade_delay, pause_on_surface))
	tween.finished.connect(_on_tween_finished)


func _on_tween_finished() -> void:
	finished.emit()
	queue_free()
