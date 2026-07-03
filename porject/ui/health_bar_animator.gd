class_name HealthBarAnimator
extends RefCounted

## 血条颜色与扣血过渡动画（主条快降 + 延迟条慢追）。

const COLOR_HIGH := Color(0.2, 0.95, 0.25, 1.0)
const COLOR_MID := Color(1.0, 0.9, 0.1, 1.0)
const COLOR_LOW := Color(1.0, 0.18, 0.12, 1.0)

var _bar: TextureProgressBar
var _trail: TextureProgressBar
var _tween: Tween
var _initialized: bool = false


func bind(bar: TextureProgressBar, trail: TextureProgressBar = null) -> void:
	_bar = bar
	_trail = trail
	if _trail:
		_trail.tint_progress = Color(1.0, 0.75, 0.75, 0.95)


static func tint_for_ratio(ratio: float) -> Color:
	ratio = clampf(ratio, 0.0, 1.0)
	if ratio > 0.5:
		return COLOR_HIGH.lerp(COLOR_MID, (1.0 - ratio) * 2.0)
	return COLOR_MID.lerp(COLOR_LOW, (0.5 - ratio) * 2.0)


func update(current: float, maximum: float) -> void:
	if _bar == null:
		return

	_bar.max_value = maximum
	var ratio := current / maximum if maximum > 0.0 else 0.0
	_bar.tint_progress = tint_for_ratio(ratio)

	if _trail:
		_trail.max_value = maximum

	if not _initialized:
		_initialized = true
		_bar.value = current
		if _trail:
			_trail.value = current
		return

	var previous := _bar.value
	if current >= previous - 0.001:
		_kill_tween()
		_bar.value = current
		if _trail:
			_trail.value = current
		return

	if _trail:
		_trail.value = maxf(_trail.value, previous)

	_kill_tween()
	_tween = _bar.create_tween()
	_tween.set_parallel(true)
	_tween.tween_property(_bar, "value", current, 0.38) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if _trail:
		_tween.tween_property(_trail, "value", current, 0.58) \
			.set_delay(0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


func _kill_tween() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = null
