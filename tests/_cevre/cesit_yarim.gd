extends Node
## Renk çeşidi koruması: içe aktarması yarım (path='siz) doku "var" sayılmamalı, yüklenemeyen doku kişiyi dokusuz bırakmamalı.
## kapak.sh <bolum> --kodbekle=9999 --kod='ch.get_tree().root.add_child(load("res://tests/_cevre/cesit_yarim.gd").new())'
const Cesit := preload("res://scripts/npc/g_deri_cesit.gd")
const YARIM := "res://tests/_cevre/yarim_deneme.jpg"


func _ready() -> void:
	var h := 0
	# 1) path= olmayan .import
	Image.create(8, 8, false, Image.FORMAT_RGB8).save_jpg(YARIM)
	var f := FileAccess.open(YARIM + ".import", FileAccess.WRITE)
	f.store_string("[remap]\n\nimporter=\"texture\"\ntype=\"CompressedTexture2D\"\n\n[deps]\n\nsource_file=\"%s\"\n" % YARIM)
	f.close()
	print("CESITYARIM exists=%s hazir=%s" % [ResourceLoader.exists(YARIM), Cesit.hazir(YARIM)])
	h += int(Cesit.hazir(YARIM))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(YARIM))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(YARIM + ".import"))
	# 2) içe aktarılmış model hazır sayılmalı
	h += int(not Cesit.hazir("res://assets/models/g/kadro/azap3b.glb"))
	# 3) olmayan doku seçtirilse de kimse dokusuz kalmaz: _c3…_c5 yok, yüklenemez (GDERI_CESIT_HEP=1 ile koş)
	var l: Array = []
	for k in 12:
		var ad: String = ["azap3b", "vezir", "asker_yeniceri_kirmizi"][k % 3]
		Cesit._say[ad] = 5
		var p := Person.new({"coat": Color("7a5a3a"), "hat": "turban", "mustache": true, "seed": k * 7 + 3})
		p.set_meta("gderi_model", ad)
		p.set_meta("no_chat", true)
		add_child(p)
		p.global_position = Vector3(k * 1.2, 400, 0)
		l.append(p)
		await get_tree().create_timer(0.4).timeout      # her kişi doku sayısını yeniden yanlış okusun
	await get_tree().create_timer(3.0).timeout
	var dusen := 0
	for p: Node3D in l:
		var g := p.get_node_or_null("GDeri")
		var ag := 0
		var bos := 0
		if g and g.get("model"):
			for n in (g.get("model") as Node).find_children("*", "MeshInstance3D", true, false):
				var mi := n as MeshInstance3D
				if mi.mesh == null or not mi.is_visible_in_tree():
					continue
				for i in mi.mesh.get_surface_count():
					var d := _dokulu(mi.get_active_material(i))
					ag += 1
					bos += int(not d)
					if not d:
						print("CESITYARIM dokusuz yuzey: ", mi.name, " ", mi.get_active_material(i))
		print("CESITYARIM kisi=%s ces=%s yuzey=%d dokusuz=%d" % [g.get("ad") if g else "-", g.get("_ces") if g else "-", ag, bos])
		dusen += int(g != null and int(g.get("_ces")) == 0)
		h += int(g == null or int(g.get("_ces")) > 2 or ag == 0 or bos > 0)
	h += int(dusen == 0)      # hiç kimse yedeğe düşmediyse deneme bir şey sınamadı
	print("CESITYARIM ", "PASS" if h == 0 else "FAIL %d" % h, " yedege dusen=", dusen)
	OS.kill(OS.get_process_id())


func _dokulu(m: Material) -> bool:
	if m is BaseMaterial3D:
		return (m as BaseMaterial3D).albedo_texture != null
	if m is ShaderMaterial and (m as ShaderMaterial).shader:
		for u: Dictionary in (m as ShaderMaterial).shader.get_shader_uniform_list():
			if (m as ShaderMaterial).get_shader_parameter(u["name"]) is Texture2D:
				return true
	return false
