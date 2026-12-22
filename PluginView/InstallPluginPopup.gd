extends Control

@onready var plugin: RichTextLabel = $MarginContainer/VBoxContainer/VBoxContainer/Plugin
@onready var author: RichTextLabel = $MarginContainer/VBoxContainer/VBoxContainer/Author
@onready var install: RGButton = $MarginContainer/VBoxContainer/HBoxContainer/Install

var id:String

func _on_rich_text_label_meta_clicked(meta: Variant) -> void:
	OS.shell_open(meta)

func setup(plugin_name:String,plugin_author:String,plugin_id:String):
	id = plugin_id
	plugin.text += plugin_name
	author.text += plugin_author
	install.set_color(Settings.get_option_value("core.appearance/accent_color"))

func _on_cancel_pressed() -> void:
	Popups.clear_popup()

func _on_install_pressed() -> void:
	StoreManager.install_plugin(id)
	Popups.clear_popup()
