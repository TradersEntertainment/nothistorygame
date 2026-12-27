extends Node3D
## Hafif sahne (FETIH2): düz zemin ve tek çocuk. --senaryo=<gd> verilen betiğin k(bu sahne, çocuk) işlevini koşar.
var cocuk: Person


func _ready() -> void:
	Props.solid(self, Vector3(20, 0.2, 20), Vector3(0, -0.1, 0), Color("8a8070"))
	cocuk = Person.new({"coat": Color("6a5a7a"), "pants": Color("3a3028"), "child": true, "hair": Color("3a2a1e")})
	cocuk.set_meta("gderi_tip", "osm_cocuk")
	cocuk.set_meta("no_talk", true)
	add_child(cocuk)
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0, 1.4, 2.6)
	cam.current = true
	for i in 10:
		await get_tree().process_frame
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--senaryo="):
			await load(a.trim_prefix("--senaryo=")).new().k(self, cocuk)
	get_tree().quit()
