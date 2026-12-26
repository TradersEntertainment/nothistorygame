extends Node
## KUMAS43 köşe eşleşmesi: kadroyu başsız giydirir, her modelde "KUMAS43IZ <ad> dugum=tutan/toplam" yazar; cikti verilirse arama anındaki köşeleri de döker.
## GDERI_AG0=1 bash C:/oyun/arac/bassiz.sh res://tests/_cevre/kumas_dok.tscn parca=0/6 cikti=D:/... [modeller=a,b]   (arac/kadro/kumas_yenile.sh)
const Kumas := preload("res://scripts/npc/g_deri_kumas.gd")


func _ready() -> void:
	var a := {"parca": "0/1", "cikti": "", "modeller": "", "bekle": "0"}      # bekle: giyindikten sonra kaç saniye yaşasın (günlükte betik hatası çıkıyor mu)
	for s in OS.get_cmdline_user_args():
		var p := s.split("=", true, 1)
		if p.size() == 2:
			a[p[0]] = p[1]
	Kumas.IZ = true
	Kumas.DOK = str(a["cikti"])
	var ms: Array = Array(str(a["modeller"]).split(",", false)) if a["modeller"] != "" else Kumas._kat().keys()
	ms.sort()
	var q := str(a["parca"]).split("/")
	var t0 := Time.get_ticks_msec()
	var kac := 0
	for i in ms.size():
		if i % int(q[1]) != int(q[0]):
			continue
		var p := Person.new({})
		p.set_meta("gderi_model", ms[i])
		add_child(p)
		p.global_position = Vector3(i * 3.0, 0, 0)
		for t in 400:
			await get_tree().process_frame
			if p.get_node_or_null("GDeri") and p.get_node("GDeri").skel:
				break
		await get_tree().process_frame
		if float(a["bekle"]) > 0.0:
			await get_tree().create_timer(float(a["bekle"])).timeout
			print("KUMASDOK yasadi %s kemik=%d" % [ms[i], p.get_node("GDeri").skel.get_bone_count()])
		if p.get_node_or_null("GDeri") == null:
			print("KUMASDOK giyilmedi ", ms[i])
		p.queue_free()
		kac += 1
	print("KUMASDOK bitti ", kac, " kisi ", Time.get_ticks_msec() - t0, " ms")
	OS.kill(OS.get_process_id())
