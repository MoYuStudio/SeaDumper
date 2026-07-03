extends Node3D

const GAME_SCENE := preload("res://main.tscn")

@export var menu_boat_bob_height: float = 0.1
@export var menu_boat_bob_speed: float = 1.2
@export var menu_boat_rotate_speed: float = 0.35

@onready var _menu_boat: Node3D = $MenuBoat
@onready var _title_label: Label3D = $TitleLabel3D
@onready var _start_button: Button = $CanvasLayer/MenuPanel/VBoxContainer/StartButton
@onready var _quit_button: Button = $CanvasLayer/MenuPanel/VBoxContainer/QuitButton

var _wave_time: float = 0.0


func _ready() -> void:
	_start_button.pressed.connect(_on_start_pressed)
	_quit_button.pressed.connect(_on_quit_pressed)
	_start_button.grab_focus()


func _process(delta: float) -> void:
	_wave_time += delta
	if _menu_boat:
		_menu_boat.position.y = 0.85 + sin(_wave_time * menu_boat_bob_speed) * menu_boat_bob_height
		_menu_boat.rotation.y += delta * menu_boat_rotate_speed

	if _title_label:
		_title_label.position.y = 3.2 + sin(_wave_time * menu_boat_bob_speed * 0.8) * 0.06


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		_on_start_pressed()
	elif event.is_action_pressed("ui_cancel"):
		_on_quit_pressed()


func _on_start_pressed() -> void:
	get_tree().change_scene_to_packed(GAME_SCENE)


func _on_quit_pressed() -> void:
	get_tree().quit()
