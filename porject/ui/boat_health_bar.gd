extends Node3D
class_name BoatHealthBar

## 船体上方 3D 血条，复用 TextureProgressBar 贴图。

@onready var _viewport: SubViewport = $SubViewport
@onready var _trail_bar: TextureProgressBar = $SubViewport/DamageTrail
@onready var _bar: TextureProgressBar = $SubViewport/TextureProgressBar
@onready var _sprite: Sprite3D = $Sprite3D

var _animator := HealthBarAnimator.new()


func _ready() -> void:
	_animator.bind(_bar, _trail_bar)
	_refresh_sprite()


func _process(_delta: float) -> void:
	if visible:
		_refresh_sprite()


func update_health(current: float, maximum: float) -> void:
	_animator.update(current, maximum)
	visible = current > 0.0 and current < maximum
	if visible:
		_refresh_sprite()


func _refresh_sprite() -> void:
	_sprite.texture = _viewport.get_texture()
