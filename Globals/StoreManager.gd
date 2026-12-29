extends Node

const ID = "core.store_manager"
const PLUGIN_LIST_URL = "https://raw.githubusercontent.com/Rosepen-Studios/tasker-Plugin-Store/main/plugin_list.json"
var plugin_list:Dictionary = {}

signal plugin_downloaded(plugin_id:String)
signal plugin_download_failed(plugin_id:String)
signal installing_plugin(Plugin_id:String)
signal do_refresh()

func _load_plugin_list():
	Debug.log("Loading plugin list from remote repo...",ID)
	var http = HTTPRequest.new()
	add_child(http)
	var headers
	if Network.GitHubAuth.is_authorized():
		headers = [
			"User-Agent: Tasker",
			"Authorization: Bearer %s" % Network.GitHubAuth.get_access_token(),
			"Accept: application/vnd.github+json",
			"X-GitHub-Api-Version: 2022-11-28"
		]
	else:
		headers = ["User-Agent: Tasker"]
	http.request(PLUGIN_LIST_URL,headers)
	var response = await http.request_completed
	var code = response[1]
	var body = JSON.parse_string(response[3].get_string_from_utf8())
	match code:
		200:
			#Debug.error("Fuck an oppsie happened no list for you ;P") #Network error simulator
			#return ERR_PRINTER_ON_FIRE
			plugin_list = body
			Debug.log("Plugin list loaded successfully.",ID)
			return OK
		404:
			Debug.error("Plugin list not found at URL: "+PLUGIN_LIST_URL,ID)
			return ERR_FILE_NOT_FOUND
		403:
			Debug.error("Access to plugin list denied.",ID)
			return ERR_FILE_NO_PERMISSION
		_:
			Debug.error("Failed to load plugin list. HTTP response code: "+str(code),ID)
			return ERR_UNAVAILABLE

func get_plugins_for_category(category:String) -> Array:
	var list = []
	for plugin in plugin_list:
		if plugin_list[plugin]["category"] == category:
			list.append(plugin)
	return list

func get_plugin_name(plugin_id:String) -> String:
	if !plugin_list.has(plugin_id):
		Debug.warn("A process attempted to get the name of a plugin that does not exist in the plugin list. Plugin ID: "+plugin_id,ID)
		return ""

	return plugin_list[plugin_id]["name"]

func get_plugin_description(plugin_id:String) -> String:
	if !plugin_list.has(plugin_id):
		Debug.warn("A process attempted to get the description of a plugin that does not exist in the plugin list. Plugin ID: "+plugin_id,ID)
		return ""

	return plugin_list[plugin_id]["description"]

func get_plugin_category(plugin_id:String) -> String:
	if !plugin_list.has(plugin_id):
		Debug.warn("A process attempted to get the category of a plugin that does not exist in the plugin list. Plugin ID: "+plugin_id,ID)
		return ""

	return plugin_list[plugin_id]["category"]

func get_plugin_icon(plugin_id:String) -> String:
	if !plugin_list.has(plugin_id):
		Debug.warn("A process attempted to get the icon of a plugin that does not exist in the plugin list. Plugin ID: "+plugin_id,ID)
		return ""

	return plugin_list[plugin_id]["icon"]

func get_plugin_author(plugin_id:String) -> String:
	if !plugin_list.has(plugin_id):
		Debug.warn("A process attempted to get the author of a plugin that does not exist in the plugin list. Plugin ID: "+plugin_id,ID)
		return ""

	return plugin_list[plugin_id]["author"]

func get_plugin_repo(plugin_id:String) -> String:
	if !plugin_list.has(plugin_id):
		Debug.warn("A process attempted to get the repo of a plugin that does not exist in the plugin list. Plugin ID: "+plugin_id,ID)
		return ""

	return plugin_list[plugin_id]["repo"]

func get_download_url(plugin_id:String):
	if !plugin_list.has(plugin_id):
		Debug.warn("A process attempted to get the download URL of a plugin that does not exist in the plugin list. Plugin ID: "+plugin_id,ID)
		return ""

	var latest_compatible_tag = ""

	for tag in plugin_list[plugin_id]["versions"]:
		if tag.split("_").size() != 2:
			Debug.warn("Invald version tag detected for plugin "+plugin_id+". Tag: "+tag,ID)
			continue
		var target_version = tag.split("_")[1]
		if version_compatible(target_version):
			latest_compatible_tag = tag
			break

	if latest_compatible_tag == "":
		Debug.warn("Plugin: "+plugin_id+" has no versions compatible with this API version",ID)
		return ERR_UNAVAILABLE
	return plugin_list[plugin_id]["repo"]+"/releases/download/"+latest_compatible_tag+"/plugin.zip"

func version_compatible(version:String):
	var target_major_version = version.split(".")[0]
	var target_minor_version = version.split(".")[1]
	var current_major_version = Main.get_plugin_api_version().split(".")[0]
	var current_minor_version = Main.get_plugin_api_version().split(".")[1]
	if target_major_version != current_major_version:
		return false
	if int(target_minor_version) > int(current_minor_version):
		return false
	return true

func install_plugin(plugin_id:String):
	if !plugin_list.keys().has(plugin_id):
		Debug.warn("A process attempted to install a plugin that does not exist",ID)
		return ERR_DOES_NOT_EXIST
	installing_plugin.emit(plugin_id)
	#Get plugin.zip file from store
	var download_url = get_download_url(plugin_id)
	if int(download_url) == ERR_UNAVAILABLE:
		Debug.warn("A process attempted to install a plugin that has no compatible versions. Plugin ID: "+plugin_id,ID)
		return ERR_UNAVAILABLE
	Debug.log("Downloading plugin "+plugin_id+" from "+download_url,ID)
	var http = HTTPRequest.new()
	add_child(http)
	var headers
	if Network.GitHubAuth.is_authorized():
		headers = [
			"User-Agent: Tasker",
			"Authorization: Bearer %s" % Network.GitHubAuth.get_access_token(),
			"Accept: application/vnd.github+json",
			"X-GitHub-Api-Version: 2022-11-28"
		]
	else:
		headers = ["User-Agent: Tasker"]
	http.set_download_file("user://temp_plugin.zip")
	http.request(download_url,headers)
	var response = await http.request_completed
	var code = response[1]

	#Check if the download succeeded
	if code == 404:
		Debug.error("Plugin not found at URL: "+download_url,ID)
		RoseGarden.create_toast("Download failed (404)","Red")
		NotificationManager.queue_notification(
			"Plugin download failed",
			"Plugin not found at URL: "+download_url+" (404)",
			true,
			null,
			[],
			0.0
		)
		plugin_download_failed.emit(plugin_id)
		return ERR_FILE_NOT_FOUND
	elif code == 403:
		Debug.error("Access to plugin download denied.",ID)
		RoseGarden.create_toast("Download failed (403)","Red")
		NotificationManager.queue_notification(
			"Plugin download failed",
			"Access to plugin download denied.",
			true,
			null,
			[],
			0.0
		)
		plugin_download_failed.emit(plugin_id)
		return ERR_FILE_NO_PERMISSION
	elif code != 200:
		Debug.error("Failed to download plugin. HTTP response code: "+str(code),ID)
		RoseGarden.create_toast("Download failed ("+str(code)+")","Red")
		NotificationManager.queue_notification(
			"Plugin download failed",
			"Failed to download plugin. HTTP response code: "+str(code),
			true,
			null,
			[],
			0.0
		)
		plugin_download_failed.emit(plugin_id)
		return ERR_UNAVAILABLE

	#Unzip the downloaded plugin.zip file into the user:// directory
	Debug.log("Plugin "+plugin_id+" downloaded successfully. Installing...",ID)
	var zip = ZIPReader.new()
	var err = zip.open("user://temp_plugin.zip")
	if err != OK:
		Debug.error("Failed to open downloaded plugin zip file. Error code: "+error_string(err),ID)
		RoseGarden.create_toast("Installation failed","Red")
		NotificationManager.queue_notification(
			"Plugin installation failed",
			"Failed to open downloaded plugin zip file. Error code: "+error_string(err),
			true,
			null,
			[],
			0.0
		)
		plugin_download_failed.emit(plugin_id)
		return ERR_CANT_ACQUIRE_RESOURCE
	for path in zip.get_files():
		var file_data = zip.read_file(path)
		var dir_path = path.get_base_dir()
		if not dir_path.is_empty():
			DirAccess.make_dir_recursive_absolute("user://%s" % dir_path)
		var output_file = FileAccess.open("user://%s" % path, FileAccess.WRITE)
		if output_file == null:
			Debug.error("Failed to write file: %s" % path,ID)
			continue
		output_file.store_buffer(file_data)
		output_file.close()
	zip.close()

	#Remove the temporary plugin.zip file
	var dir = DirAccess.open("user://")
	if dir == null:
		Debug.error("Failed to open user directory for cleanup.",ID)
		NotificationManager.queue_notification(
			"Plugin installation failed",
			"Failed to open user directory for cleanup. Additional cleanup may be required.",
			true,
			null,
			[],
			0.0
		)
	err = dir.remove("temp_plugin.zip")
	if err != OK:
		Debug.error("Failed to delete temporary plugin zip file. Error code: "+error_string(err),ID)
		NotificationManager.queue_notification(
			"Plugin installation failed",
			"Failed to open user directory for cleanup. Additional cleanup may be required.",
			true,
			null,
			[],
			0.0
		)

	# Check if the extracted plugin directory exists
	var source_path = "user://%s" % get_plugin_name(plugin_id)
	if not DirAccess.dir_exists_absolute(source_path):
		Debug.error("Failed to locate extracted plugin directory after update, update failed",ID)
		RoseGarden.create_toast("Download failed","Red")
		NotificationManager.queue_notification(
			"Plugin installation failed",
			"Failed to locate extracted plugin directory after update, update failed",
			true,
			null,
			[],
			0.0
		)
		plugin_download_failed.emit(plugin_id)
		return ERR_FILE_NOT_FOUND

	#Move the extracted plugin directory to the user://plugins/ directory
	if not DirAccess.dir_exists_absolute("user://plugins"):
		DirAccess.make_dir_recursive_absolute("user://plugins")

	var move_err = dir.rename(
		ProjectSettings.globalize_path(source_path),
		ProjectSettings.globalize_path("user://plugins/%s" % get_plugin_name(plugin_id))
	)
	if move_err != OK:
		Debug.error("Failed to move downloaded plugin directory to plugins folder, download failed",ID)
		RoseGarden.create_toast("Download Failed","Red")
		NotificationManager.queue_notification(
			"Plugin installation failed",
			"Failed to move downloaded plugin directory to plugins folder, download failed",
			true,
			null,
			[],
			0.0
		)
		return ERR_FILE_CANT_WRITE

	Debug.log("Plugin "+plugin_id+" installed successfully.",ID)
	RoseGarden.create_toast("Plugin installed successfully","Green")
	plugin_downloaded.emit(plugin_id)
	return OK

func refresh():
	do_refresh.emit()
