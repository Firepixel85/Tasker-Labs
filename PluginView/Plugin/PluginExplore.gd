extends Control

@onready var icon: TextureRect = $RGContainer/MarginContainer/VBoxContainer/HBoxContainer/Icon
@onready var display_name: RGText = $RGContainer/MarginContainer/VBoxContainer/HBoxContainer/VBoxContainer/Name
@onready var developer_tag: TextureRect = $RGContainer/MarginContainer/VBoxContainer/HBoxContainer/DeveloperTag
@onready var version_controlled_tag: TextureRect = $RGContainer/MarginContainer/VBoxContainer/HBoxContainer/VersionControlledTag
@onready var trusted_tag: TextureRect = $RGContainer/MarginContainer/VBoxContainer/HBoxContainer/TrustedTag
@onready var description: Label = $RGContainer/MarginContainer/VBoxContainer/Description
@onready var info: Button = $RGContainer/MarginContainer/VBoxContainer/HBoxContainer/MarginContainer/Info
@onready var author: RGText = $RGContainer/MarginContainer/VBoxContainer/HBoxContainer/VBoxContainer/Author
@onready var install: RGButton = $RGContainer/MarginContainer/VBoxContainer/HBoxContainer2/Install

var id

func setup(new_id:String):
	StoreManager.plugin_downloaded.connect(_plugin_downloaded)
	StoreManager.plugin_download_failed.connect(_plugin_download_failed)
	StoreManager.installing_plugin.connect(_installing_plugin)
	id = new_id
	display_name.set_text(StoreManager.get_plugin_name(id))
	description.set_text(StoreManager.get_plugin_description(id))
	author.set_text(StoreManager.get_plugin_author(id))
	icon.texture = ImageTexture.create_from_image(Image.load_from_file(Icons.get_icon_path(StoreManager.get_plugin_icon(id))))
	if int(StoreManager.get_download_url(id)) == ERR_UNAVAILABLE:
		install.disabled = true
		install.set_color("Purple")
		install.text = "Unavailable"
		install.tooltip_display_text = "This plugin is incompatible with this version of Tasker."
	elif PluginManager.is_plugin_available(id):
		install.disabled = false
		install.set_color("Gray",true)
		install.set_text("Uninstall")
		install.tooltip_display_text = "Uninstall "+StoreManager.get_plugin_name(id)+"."
	else:
		install.disabled = false
		install.text = "Install"
		install.set_color("Purple")
		install.tooltip_display_text = "Install "+StoreManager.get_plugin_name(id)+" from the store."


func _on_install_pressed() -> void:
	if PluginManager.is_plugin_available(id):
		var popup = TSKPopup.new()
		popup.set_title("Delete plugin?")
		popup.title_alignment = TSKPopup.ALIGNMENT_CENTER
		popup.set_description("Deleting this plugin is a permenant action that will also delete all data associated with this plugin. Are you sure?")
		popup.description_alignment = TSKPopup.ALIGNMENT_CENTER
		popup.set_type(TSKPopup.DOUBLE_ACTION)
		popup.add_action(empty,"Cancel",[],"Gray")
		popup.add_action(_deletion_confirmed,"Uninstall",[],"Red")
		popup.hide_close_button()
		Popups.create_prefab_popup(popup)
	else:
		Popups.create_popup(load("res://PluginView/InstallPluginPopup.tscn"))
		await Popups.popup_created
		Popups.get_popup().setup(StoreManager.get_plugin_name(id),StoreManager.get_plugin_author(id),id)

func empty(): #Truly funny how many of these there are
	pass

func _deletion_confirmed():
	var err = PluginManager.delete_plugin(id)
	if err != OK:
		RoseGarden.create_toast("Deletion failed","Red")
	else:
		RoseGarden.create_toast("Plugin deleted","Red")
	StoreManager.refresh()

func _on_info_mouse_entered() -> void:
	info.modulate = Color("ffffffff")

func _on_info_mouse_exited() -> void:
	info.modulate = Color("acacacff")

func _on_info_button_down() -> void:
	info.modulate = Color("ffffffaa")

func _on_info_button_up() -> void:
	info.modulate = Color("ffffffff")

func _on_info_pressed() -> void:
	Popups.create_popup(load("res://PluginView/PluginInfoPopup.tscn"))
	await Popups.popup_created
	Popups.get_popup().setup(id)


func _on_install_hovered() -> void:
	if PluginManager.is_plugin_available(id):
		install.set_color("Red")


func _on_install_de_hovered() -> void:
	if PluginManager.is_plugin_available(id):
		install.set_color("Gray")

func _plugin_downloaded(plugin_id:String):
	if plugin_id != id:
		return
	
	install.disabled = false
	install.set_color("Gray",true)
	install.set_text("Uninstall")
	install.tooltip_display_text = "Uninstall "+StoreManager.get_plugin_name(id)+"."
	
func _plugin_download_failed(plugin_id:String):
	if plugin_id != id:
		return
	
	install.disabled = false
	install.text = "Install"
	install.set_color("Purple")
	install.tooltip_display_text = "Install "+StoreManager.get_plugin_name(id)+" from the store."

func _installing_plugin(plugin_id:String):
	if !plugin_id == id:
		return
	install.set_disabled(true)
	install.set_text("Installing...")
