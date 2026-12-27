extends Node
## Ayarlar sayfasındaki Tolga portresinin kurulumu nerede bekliyor: parça parça süre (ekransız, tek koşu)

func _ready() -> void:
	await get_tree().process_frame
	var t := Time.get_ticks_msec()
	var o := func(ad: String) -> void:
		print("TOLGAOLC %s ms=%d" % [ad, Time.get_ticks_msec() - t])
		t = Time.get_ticks_msec()
	var kume: Resource = load("res://scripts/veri/hazirlik_kume.gd")
	o.call("kume " + str(kume != null))
	var glb: Resource = load("res://assets/models/g/kadro/tolga2.glb") if ResourceLoader.exists("res://assets/models/g/kadro/tolga2.glb") else null
	o.call("glb " + str(glb != null))
	for i in 2:
		var st: Node3D = Node3D.new()
		add_child(st)
		var lk: Dictionary = load("res://scripts/ui/portrait_looks.gd").look("SPK_TOLGA")
		o.call("look")
		var n: Node3D = load("res://scripts/npc/person.gd").new(lk["p"])
		n.set_meta("portrait_double", true)
		n.set_meta("no_talk", true)
		n.set_meta("no_unclip", true)
		n.set_meta("spk", "SPK_TOLGA")
		n.set_meta("gderi_portre", true)
		o.call("person_new")
		st.add_child(n)
		o.call("person_agac")
		load("res://scripts/npc/g_deri.gd").hemen(n)
		o.call("gderi_hemen")
		await get_tree().process_frame
		o.call("kare")
		await get_tree().process_frame
		o.call("kare")
	var s: Node = load("res://scripts/ui/portrait_studio.gd").new()
	o.call("studio_new")
	add_child(s)
	o.call("studio_agac")
	get_tree().quit()
