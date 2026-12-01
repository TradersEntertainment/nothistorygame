extends Node3D
## G27 başarım: yakın 30 kişilik sahne (silahlı askerler, kameradan 3–11 m; hepsi _seyrek 1–2), 300 kare. GDeri aktarım
## süresi (GDeri.son_ort_ms, kare sonu bütün modeller) ve kişi başı kurulum. Önce: GDERI_OLCEK0=1 GDERI_KAVRAMA0=1.
## godot --headless --path . res://tests/_karakter/yakin30_olcum.tscn -- --gderi=1
## Satır: YAKIN30 kisi=30 model=.. aktarim_ms=.. kurulum_ms_kisi=.. kare_ms=..
const GDeri := preload("res://scripts/npc/g_deri.gd")


func _ready() -> void:
	GameState.autotest = true
	KumOva.kur(self)
	var kam := Camera3D.new()
	add_child(kam)
	kam.position = Vector3(0, 1.7, -2.0)
	kam.look_at(Vector3(0, 1.0, 6.0))
	kam.current = true
	var silah := ["sword", "spear", "sword_shield", "bow", "axe", "torch"]
	var sapka := ["bork", "helm", "helm", "helm", "bork", "turban"]
	var tip := ["", "biz_mizrakci", "biz_muhafiz", "biz_okcu", "", ""]
	for i in 30:
		var s := Soldier.new(Crowd.OTT_COATS[i % 6], "stand", sapka[i % 6])
		if tip[i % 6] != "":
			s.set_meta("gderi_tip", tip[i % 6])
		add_child(s)
		s.position = Vector3((i % 6) * 1.2 - 3.0, 0, 2.0 + (i / 6) * 1.8)
		s.rotation.y = PI
		s.equip(silah[i % 6])
	for i in 20:
		await get_tree().process_frame
	GDeri.son_ort_ms()
	var t0 := Time.get_ticks_usec()
	for i in 300:
		await get_tree().process_frame
	var kare := float(Time.get_ticks_usec() - t0) / 300.0 / 1000.0
	var ms := GDeri.son_ort_ms()
	print("YAKIN30 kisi=30 model=%d aktarim_ms=%.3f kurulum_ms_kisi=%.2f kare_ms=%.2f" % [GDeri.kurulan, ms,
		float(GDeri.kurulum_us) / maxf(GDeri.kurulan, 1) / 1000.0, kare])
	get_tree().quit()
