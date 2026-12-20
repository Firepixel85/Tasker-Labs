@tool
extends Control

@onready var container: HBoxContainer = $Container
@onready var checkbox: TextureRect = $Container/Checkbox
@onready var display_text: RGText = $Container/Text

@export var text:String = "Text":
	set(new_value):
		text = new_value
		_update()
@export var selected:bool = false:
	set(new_value):
		selected = new_value
		_update()

var highlighted:bool = false

signal toggled(selected:bool)
signal hovered()
signal unhovered()

func _update():
	if container == null:
		return
	size = container.size

	display_text.set_text(text)

	var filename = RoseGarden._file_path+"Checkbox/"
	if selected:
		filename += "Selected"
	else:
		filename += "Unselected"
	if highlighted:
		filename += "Highlighted"
	filename += ".svg"
	checkbox.texture = load(filename)

func _on_button_mouse_entered() -> void:
	highlighted = true
	display_text.set_color("Main")
	_update()
	hovered.emit()

func _on_button_mouse_exited() -> void:
	highlighted = false
	display_text.set_color("Secondary")
	_update()
	unhovered.emit()

func _on_button_pressed() -> void:
	selected = !selected
	_update()
	toggled.emit(selected)

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		_update()

func _ready() -> void:
	_update()
