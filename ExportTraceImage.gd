# Dungeondraft mod to export trace image
var script_class = "tool"

# Variables
var trace_sprite = null
var source_level_optionbutton = null
var export_trace_image_button = null
var _lib_mod_config = null

# Logging Functions
const ENABLE_LOGGING = true
var logging_level = 0

func outputlog(msg,level=0):
	if ENABLE_LOGGING:
		if level <= logging_level:
			printraw("(%d) <ExportTraceImage>: " % OS.get_ticks_msec())
			print(msg)
	else:
		pass

# Function to set a property on an object but block any signals for it
func set_property_but_block_signals(obj: Object, property: String, value):

	outputlog("set_property_but_block_signals: " + str(obj) + " property: " + str(property) + " value: " + str(value),3)

	obj.set_block_signals(true)
	if obj.get(property) != null:
		obj.set(property,value)
	obj.set_block_signals(false)

# Function set the trace_sprite_visibility
func set_trace_sprite_visibilty_on_export():

	outputlog("set_trace_sprite_visibilty_on_export",2)

	if export_trace_image_button.pressed:
		create_trace_sprite()

# Function to update the source level and move the trace image
func on_source_level_changed(index: int):

	outputlog("on_source_level_changed: index: " + str(index),2)

	if trace_sprite != null:
		if trace_sprite.get_parent() != null:
			trace_sprite.get_parent().remove_child(trace_sprite)
			Global.World.levels[index].Objects.add_child(trace_sprite)

# Function to capture visibility of the trace image changing
func trace_image_visibility_changed():

	outputlog("trace_image_visibility_changed: " + str(Global.World.TraceImage.visible),2)
	# If we have the export window open then check if the export_trace_image_button is active
	if Global.Editor.Windows["Export"].visible:
		export_trace_image_button.pressed = not export_trace_image_button.pressed

# Function show or hide the trace image
func show_hide_traceimage(make_visible: bool, suppress_signal: bool):

	if Global.World.TraceImage == null: return

	if suppress_signal:
		set_property_but_block_signals(Global.World.TraceImage, "visible", make_visible)
	else:
		Global.World.TraceImage.visible = make_visible
	Global.World.TraceImageVisible = make_visible

# On export window launch
func on_launch_export_window():

	outputlog("on_launch_export_window", 2)

	# If the button is in the right state force a creation/deletion set event
	if export_trace_image_button.pressed == Global.World.TraceImageVisible:
		on_export_trace_image_button_toggled(Global.World.TraceImageVisible)
	# Otherwise use the standard toggle signals
	else:
		export_trace_image_button.pressed = Global.World.TraceImageVisible

# On export window closed, show or hide the traceimage based on the export button state adn delete the trace image
func on_close_export_window():

	outputlog("on_close_export_window", 2)

	show_hide_traceimage(export_trace_image_button.pressed, true)
	delete_trace_sprite()

# Function to create a trace sprite as a visible copy of the Trace Image
func create_trace_sprite():

	outputlog("create_trace_sprite", 2)

	# If there is no trace image then do nothing
	if Global.World.TraceImage == null:
		outputlog("Global.World.TraceImage is null. Delete the traceimage if it exists.",2)
		delete_trace_sprite()
		return

	if not Global.World.TraceImage.is_connected("visibility_changed", self, "trace_image_visibility_changed"):
		Global.World.TraceImage.connect("visibility_changed", self, "trace_image_visibility_changed")

	# If the trace image on export button is disabled
	if not export_trace_image_button.pressed:
		outputlog("export_trace_image_button is not pressed. Delete the traceimage if it exists.",2)
		delete_trace_sprite()
		return

	# If there is a current trace image sprite then update it
	if trace_sprite != null:
		outputlog("move trace image to current level",2)
		trace_sprite.visible = true
		if trace_sprite.get_parent() != null:
			if trace_sprite.get_parent() != Global.World.levels[source_level_optionbutton.selected].Objects:
				trace_sprite.get_parent().remove_child(trace_sprite)
				Global.World.levels[source_level_optionbutton.selected].Objects.add_child(trace_sprite)
	# If there is no trace image sprite then make one
	else:
		outputlog("create new trace image",2)
		trace_sprite = Sprite.new()
		# Add it to the current level (as taken from the source level button)
		Global.World.levels[source_level_optionbutton.selected].Objects.add_child(trace_sprite)

	trace_sprite.texture = Global.World.TraceImage.texture
	trace_sprite.position = Global.World.TraceImage.position
	trace_sprite.scale = Global.World.TraceImage.scale
	# Set z index to just above terrain
	trace_sprite.z_index = -499
	
	# Set the opacity to TraceImage opacity
	trace_sprite.set_modulate(Color(1.0,1.0,1.0,Global.Editor.Tools["TraceImage"].Opacity.value))

	# Get a list of active mods and see if the layer trace tool mod is in there
	if "insteadofnothing.LayerTraceImage" in Script.GetActiveMods():
		outputlog("set layer to match LayerTraceImage: " + str(Global.World.TraceImage.z_index),2)
		# Set the z_index to match the TraceImage z index which has been set by the layertrace mod
		trace_sprite.z_index = Global.World.TraceImage.z_index

# Function to delete the trace sprite when the export window is closed.
func delete_trace_sprite():

	outputlog("delete_trace_sprite", 2)

	# Delete the trace_sprite
	if trace_sprite != null:
		if trace_sprite.get_parent() != null:
			trace_sprite.get_parent().remove_child(trace_sprite)
		trace_sprite.queue_free()
		trace_sprite = null

# Function to enable or disable the trace image on export
func on_export_trace_image_button_toggled(button_pressed: bool):

	outputlog("on_export_trace_image_button_toggled: " + str(button_pressed),2)

	show_hide_traceimage(false, true)

	if button_pressed:
		create_trace_sprite()
	else:
		delete_trace_sprite()


#########################################################################################################
##
## _LIB CONFIG FUNCTIONS
##
#########################################################################################################

func make_lib_configs():

	# Create a config builder to ensure we can update the offset if needed
	var _lib_config_builder = Global.API.ModConfigApi.create_config()
	_lib_config_builder\
		.h_box_container().enter()\
			.label("Core Log Level ")\
			.option_button("core_log_level", 0, ["0","1","2","3","4"])\
		.exit()
	_lib_mod_config = _lib_config_builder.build()

	logging_level = int(_lib_mod_config.core_log_level)

#########################################################################################################
##
## VERSION CHECKER FUNCTIONS
##
#########################################################################################################

# Check whether a semver strng 2 is greater than string one. Only works on simple comparisons - DO NOT USE THIS FUNCTION OUTSIDE THIS CONTEXT
func compare_semver(semver1: String, semver2: String) -> bool:

	outputlog("compare_semver: semver1: " + str(semver1) + " semver2" + str(semver2),2)
	var semver1data = get_semver_data(semver1)
	var semver2data = get_semver_data(semver2)

	if semver1data == null || semver2data == null : return false

	if semver1data["major"] != semver2data["major"]:
		return semver1data["major"] < semver2data["major"]
	if semver1data["minor"] != semver2data["minor"]:
		return semver1data["minor"] < semver2data["minor"]
	if semver1data["patch"] != semver2data["patch"]:
		return semver1data["major"] < semver2data["major"]
	
	return false

# Parse the semver string
func get_semver_data(semver: String):

	var data = {}

	if semver.split(".").size() < 3: return null

	return {
		"major": int(semver.split(".")[0]),
		"minor": int(semver.split(".")[1]),
		"patch": int(semver.split(".")[2].split("-")[0])
	}

#########################################################################################################
##
## MAIN START FUNCTION
##
#########################################################################################################

# Main Script
func start() -> void:

	outputlog("ExportTraceImage Mod Has been loaded.")

	# If _Lib is installed, store the visibility status of the layer panel
	if Engine.has_signal("_lib_register_mod"):
		# Register this mod with _lib
		Engine.emit_signal("_lib_register_mod", self)
		# Build a dictionary of input shortcut definitions for _lib
		make_lib_configs()
		var _lib_mod_meta = Global.API.ModRegistry.get_mod_info("CreepyCre._Lib").mod_meta
		if _lib_mod_meta != null:
			if compare_semver("1.1.2", _lib_mod_meta["version"]):
				var update_checker = Global.API.UpdateChecker
				
				update_checker.register(Global.API.UpdateChecker.builder()\
														.fetcher(update_checker.github_fetcher("uchideshi34", "ExportTraceImage"))\
														.downloader(update_checker.github_downloader("uchideshi34", "ExportTraceImage"))\
														.build())

	# Find the export window
	var export_dialog = Global.Editor.Windows["Export"]
	# Connect to the about to show signal and use it to create a copy of the trace image
	export_dialog.connect("about_to_show", self, "on_launch_export_window")
	# Connect to the hide signal and use it to delete the copy of the trace image
	export_dialog.connect("popup_hide", self, "on_close_export_window")
	# Connect to the export button and use it to try and force the visibility of the trace sprite as update isn't called when the export window is open
	export_dialog.find_node("OkayButton").connect("pressed", self, "set_trace_sprite_visibilty_on_export" )

	# Find the source level option button
	source_level_optionbutton = Global.Editor.Windows["Export"].find_node("SourceLevelOptions")
	# Connect to the signal when its value is changed
	source_level_optionbutton.connect("item_selected", self, "on_source_level_changed")

	# Make an export trace image button
	export_trace_image_button = CheckButton.new()
	export_trace_image_button.text = "Export Trace Image"
	export_trace_image_button.hint_tooltip = "Enable to export the trace image with the settings as configured in the Trace Image tool."
	export_trace_image_button.connect("toggled", self, "on_export_trace_image_button_toggled")
	export_trace_image_button.size_flags_horizontal = 4
	export_dialog.find_node("VAlign").add_child(export_trace_image_button)
	export_dialog.find_node("VAlign").move_child(export_trace_image_button, export_dialog.find_node("OkayButton").get_index())

