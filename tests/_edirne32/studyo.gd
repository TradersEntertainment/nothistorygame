extends Node3D
## G32 Faz 0: model yönü stüdyosu. Her model katalog ölçüsüyle kurulur; kamera +z'den (önden) ve +x'ten bakar.
## Kırmızı çubuk +x, mavi çubuk +z yönünü gösterir. Kareler: kare/studyo_<ad>_on.png, _yan.png
## Koşu: xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --rendering-driver opengl3 res://tests/_edirne32/studyo.tscn

const ADLAR := ["edirne_cinar", "edirne_servi", "edirne_elma_agaci", "edirne_simsir_bordur", "edirne_lale_tarhi",
	"edirne_gul_tarhi", "edirne_asma_cardagi", "edirne_tas_seki", "edirne_fiskiye", "edirne_bakir_sini",
	"edirne_kitaplik", "edirne_yazi_masasi", "edirne_gok_kuresi", "edirne_usturlap_askisi", "edirne_kandillik",
	"edirne_harita_levhasi", "edirne_kursu_mushaf", "edirne_divit_hokka", "edirne_minder", "edirne_sedir_yastikli",
	"edirne_hat_levhasi", "otag_ici_rahle", "otag_ici_buyuk_hali", "otag_ici_hali2", "otag_ici_sedir",
	"edirne_kutuk_tabure", "edirne_yontma_kutugu", "edirne_sopa_demeti", "edirne_ok_sadagi", "esya_nisan_hedefi",
	"otag_ici_mangal", "edirne_avlu_duvari", "edirne_rehine_odalari", "edirne_eski_cami", "edirne_uc_serefeli_insaat",
	"edirne_saray_kapisi", "edirne_edirne_evi"]

var cam: Camera3D
var out := "res://docs/_kanit_edirne32/kare/studyo/"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("9aa4ae")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color.WHITE
	e.ambient_light_energy = 0.6
	we.environment = e
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	add_child(sun)
	cam = Camera3D.new()
	add_child(cam)
	cam.current = true
	_tur()


func _tur() -> void:
	var adlar: Array = ADLAR
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--ad="):
			adlar = a.substr(5).split(",")
	for ad: String in adlar:
		if not GModel.var_mi(ad):
			continue
		var h := Node3D.new()
		add_child(h)
		var hd := GModel.gercek_hedef(ad)
		if not GModel.gercek_var(ad):
			hd["uyum"] = "boy"
			hd["boy"] = 2.0
		GModel.koy(h, ad, Vector3.ZERO, 0.0, hd)
		var ab := _kutu(h)
		var r := maxf(ab.size.length() * 0.5, 0.3)
		Props.box(h, Vector3(r * 1.2, 0.02 * r, 0.02 * r), Vector3(r * 0.6, 0.01, 0), Color.RED)
		Props.box(h, Vector3(0.02 * r, 0.02 * r, r * 1.2), Vector3(0, 0.01, r * 0.6), Color.BLUE)
		var c := ab.get_center()
		for yon: Array in [["on", Vector3(0, 0.35, 1)], ["yan", Vector3(1, 0.35, 0)]]:
			cam.position = c + (yon[1] as Vector3).normalized() * r * 2.6
			cam.look_at(c)
			cam.far = r * 20.0
			await get_tree().process_frame
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(out + "studyo_%s_%s.png" % [ad, yon[0]]))
		print("STUDYO %s boyut=%s" % [ad, ab.size])
		h.queue_free()
		await get_tree().process_frame
	print("STUDYO BITTI")
	get_tree().quit()


func _kutu(n: Node) -> AABB:
	var ab := AABB()
	var ilk := true
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var b := mi.global_transform * mi.get_aabb()
		ab = b if ilk else ab.merge(b)
		ilk = false
	return ab
