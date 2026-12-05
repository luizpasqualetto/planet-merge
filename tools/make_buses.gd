extends SceneTree
## Writes res://default_bus_layout.tres: Master → Music, SFX (light reverb), UI.
## Run with: godot --headless -s res://tools/make_buses.gd


func _init() -> void:
	for name in ["Music", "SFX", "UI"]:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, name)
		AudioServer.set_bus_send(i, "Master")
	var reverb := AudioEffectReverb.new()
	reverb.wet = 0.12
	reverb.room_size = 0.5
	AudioServer.add_bus_effect(AudioServer.get_bus_index("SFX"), reverb)
	print("bus layout saved: ", error_string(ResourceSaver.save(AudioServer.generate_bus_layout(), "res://default_bus_layout.tres")))
	quit()
