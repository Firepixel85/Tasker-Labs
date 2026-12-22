extends Control

@onready var display_name: RichTextLabel = $RGContainer/MarginContainer/VBoxContainer/Name
@onready var author: RichTextLabel = $RGContainer/MarginContainer/VBoxContainer/Author
@onready var version: RichTextLabel = $RGContainer/MarginContainer/VBoxContainer/Version
@onready var category: RichTextLabel = $RGContainer/MarginContainer/VBoxContainer/Category
@onready var description: RichTextLabel = $RGContainer/MarginContainer/VBoxContainer/Description
@onready var install: RGButton = $RGContainer/MarginContainer/VBoxContainer/HBoxContainer2/Install

var git_link:String
var id:String
func setup(plugin_id:String):
	display_name.text += StoreManager.get_plugin_name(plugin_id)
	author.text += StoreManager.get_plugin_author(plugin_id)
	category.text += get_category_name(StoreManager.get_plugin_category(plugin_id))
	description.text += StoreManager.get_plugin_description(plugin_id)
	git_link = StoreManager.get_plugin_repo(plugin_id)
	id = plugin_id
	install.set_color(Settings.get_option_value("core.appearance/accent_color"))
	if PluginManager.is_plugin_available(id):
		install.set_text("Uninstall")
		install.set_color("Red",true)


func _on_source_pressed() -> void:
	OS.shell_open(git_link)

func _on_close_pressed() -> void:
	Popups.clear_popup()

func _on_versions_pressed() -> void:
	OS.shell_open(git_link+"/releases")

func _on_install_pressed() -> void:
	if !PluginManager.is_plugin_available(id):
		tree_exited.connect(add_popup.bind(StoreManager.get_plugin_name(id),StoreManager.get_plugin_author(id),id), CONNECT_ONE_SHOT)
		Popups.clear_popup()
	else:
		var popup = TSKPopup.new()
		popup.set_title("Delete plugin?")
		popup.title_alignment = TSKPopup.ALIGNMENT_CENTER
		popup.set_description("Deleting this plugin is a permenant action that will also delete all data associated with this plugin. Are you sure?")
		popup.description_alignment = TSKPopup.ALIGNMENT_CENTER
		popup.set_type(TSKPopup.DOUBLE_ACTION)
		popup.add_action(func empty():pass,"Cancel",[],"Gray")
		popup.add_action(PluginManager.delete_plugin,"Uninstall",[id],"Red")
		popup.hide_close_button()
		Popups.clear_popup()
		await Popups.popup_cleared
		Popups.create_prefab_popup(popup)


static func add_popup(plugin_name:String,plugin_auhtor:String,plugin_id:String):
	Popups.create_popup(load("res://PluginView/InstallPluginPopup.tscn"))
	await Popups.popup_created
	Popups.get_popup().setup(plugin_name,plugin_auhtor,plugin_id)

func get_category_name(cat:String):
	match cat:
		"qol":
			return "Quality of Life"
		"misc":
			return "Misc"
		"time_management":
			return "Time Management"
		"task_management":
			return "Task Management"
