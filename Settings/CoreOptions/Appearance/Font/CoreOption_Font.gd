extends Control

@onready var menu: RGDropDown = $HBoxContainer/Menu

@onready var title: RGText = $HBoxContainer/RGText

signal value_changed(option_id,new_value)
var hovered:bool = false
var first_value_set:bool = false

func set_value(value:int):
	menu.select(value)

func get_value():
	return menu.get_selected()

func _on_menu_new_selection(_selection: String) -> void:
	value_changed.emit(name,menu.get_selected())

func _ready() -> void:
	menu.add_item("Allo",0)
	menu.add_item("SF Pro",1)

func _on_mouse_entered() -> void:
	hovered = true
	await get_tree().create_timer(1).timeout
	if !hovered:
		return
	var tooltip = RGTooltip.new()
	tooltip.set_text("Select which font is used to display text inside the app")
	RoseGarden.create_tooltip(tooltip,get_global_mouse_position())

func _on_mouse_exited() -> void:
	hovered = false
	RoseGarden.clear_tooltips()

func interact():
	menu.open()
