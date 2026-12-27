extends Node3D
## KUMSAHA: Kum Havuzu'nun genişleyen kataloğu, zemini, havası ve başka sahneye gömülmesi (görüntüsüz mantık denemesi).
##   SURE=240 bash C:/oyun/arac/bassiz.sh res://tests/_cevre/kum_saha.tscn            hepsi
##   … katalog=1 | belge=1 | saha=1 | arazi=1 → yalnız o bölüm (makine doluyken 240 sn'ye sığsın)
##   … kutuphane=1 on=es_fr_ → kimliği böyle başlayanlar
##   … donem=1 → dönem paketlerinin bütün rolleri ve hazır girdileri kurulur (yeni dönem ya da model ekleyince koş)
##   … kutuphane=1 → yalnız model kütüphanesi (gm_*)      Çıktı: KUMSAHA ok/FAIL …, sonda KUMSAHA PASS/FAIL

const KumArazi := preload("res://scripts/kum/arazi.gd")
const Denetim := preload("res://scripts/kum/denetim.gd")

var _ok := true


func _bak(k: bool, ad: String) -> void:
	print("KUMSAHA %s %s" % ["ok" if k else "FAIL", ad])
	if not k:
		_ok = false


func _ready() -> void:
	_calis.call_deferred()


func _arg(ad: String) -> bool:
	return OS.get_cmdline_user_args().has(ad + "=1")


func _calis() -> void:
	if _arg("kutuphane"):
		await _katalog(true)
	elif _arg("donem"):
		_bak(await _donemler() > 1, "donem_bitti")      # hata yarıda keserse 0 döner: yalancı PASS olmaz
	else:
		var hepsi := not (_arg("katalog") or _arg("belge") or _arg("saha") or _arg("arazi"))
		if hepsi or _arg("katalog"):
			await _katalog(false)
		if hepsi or _arg("belge"):
			await _belge()
		if hepsi or _arg("saha"):
			await _gomulu()
		if hepsi or _arg("arazi"):
			await _araziler()
	print("KUMSAHA %s" % ("PASS" if _ok else "FAIL"))
	get_tree().quit(0 if _ok else 1)


## Her kayıt tek başına kurulur (çizgi kayıtlar 24 m ile): düğüm var, kutusu dolu, tabanı yerde
func _katalog(kutuphane: bool) -> void:
	var g := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = WorldBoundaryShape3D.new()
	g.add_child(cs)
	add_child(g)
	var n := 0
	var kotu: Array = []
	var on := ""
	for x: String in OS.get_cmdline_user_args():
		if x.begins_with("on="):
			on = x.trim_prefix("on=")
	for k: Dictionary in KumKatalog.kayitlar():
		if bool(k.get("kutuphane", false)) != kutuphane or not String(k["kimlik"]).begins_with(on):
			continue
		n += 1
		var kim := String(k["kimlik"])
		if String(k.get("modul", "")) != "" and not kutuphane:
			print("KUMSAHA deneniyor=%s t=%.1f" % [kim, Time.get_ticks_msec() / 1000.0])
		var ay := {}
		if bool(k.get("cizgi", false)):
			ay["_boy"] = KumKatalog.boy_oturt(kim, 24.0)
		var a := KumKatalog.kur(self, kim, ay, 7)
		if a == null:
			kotu.append(kim + ":kurulmadi")
			continue
		await get_tree().process_frame
		var ab: AABB = a.get_meta("kum_aabb", AABB())
		var bos := ab.size.length() < 0.05
		var havada := ab.position.y > 0.12 and not bool(k.get("suda", false)) and not bool(k.get("cizgi", false)) and kim != "isik"
		if bos or havada:
			kotu.append("%s:%s" % [kim, "bos" if bos else "havada %.2f" % ab.position.y])
		if not kutuphane or on != "" or bos or havada:
			print("KUMSAHA kayit=%s kat=%s kutu=%s alt=%.2f ucgen=%d ms=%.0f" % [kim, k["kategori"], KumBelge._v3_s(ab.size), ab.position.y,
				KumKatalog.ucgen(a), float(a.get_meta("kum_kurma_ms", 0.0))])
		a.free()
	g.free()
	_bak(kotu.is_empty() and n > 0, "katalog n=%d %s" % [n, " ".join(kotu)])


func _donemler() -> int:
	const Donem := preload("res://scripts/kum/donem.gd")
	for d: String in Donem.liste():
		var pk := Donem.oku(d)
		var is_ler: Array = []
		for rol: String in pk.get("roller", {}):
			is_ler.append([rol, "asker_canli", {"rol": rol}])
		for h: Dictionary in pk.get("hazir", []):
			is_ler.append([Donem.ad_sec(h["ad"]), String(h["kayit"]), h.get("ayar", {})])
		var kotu: Array = []
		for x: Array in is_ler:
			var k := KumKatalog.kayit(x[1])
			var ay := KumKatalog.ayar_tam(x[1], x[2]) if not k.is_empty() else {}
			if x[1] == "tabur":
				ay["sayi"] = 8
			if bool(k.get("cizgi", false)):
				ay["_boy"] = KumKatalog.boy_oturt(x[1], 24.0)
			var a := KumKatalog.kur(self, x[1], ay, 3) if not k.is_empty() else null
			for i in 3:
				await get_tree().process_frame
			var ab: AABB = a.get_meta("kum_aabb", AABB()) if a else AABB()
			var silahsiz: bool = x[1] == "asker_canli" and a != null and String((pk["roller"].get(String(x[2].get("rol", "")), {}) as Dictionary).get("tufek", "")) != "" and a.find_child("Talim", true, false) == null
			if ab.size.length() < 0.05 or silahsiz:
				kotu.append(x[0])
			print("KUMSAHA donem=%s %s kutu=%s" % [d, x[0], KumBelge._v3_s(ab.size)])
			if a:
				a.free()
		_bak(kotu.is_empty(), "donem %s n=%d %s" % [d, is_ler.size(), " | ".join(kotu)])
	return Donem.liste().size()


func _ornek(set_ad: String) -> KumBelge:
	var b := KumBelge.new()
	b.set_ad = set_ad
	b.donem = "1453"
	var i := 0
	for e: Array in [["ev_sira", Vector3(-40, 0, -10)], ["sur", Vector3(-20, 0, 20)], ["hendek", Vector3(-20, 0, 32)], ["kisi", Vector3(4, 0, 4)],
			["asker_canli", Vector3(8, 0, 4)], ["top_murettebat", Vector3(14, 0, -8)], ["ates", Vector3(0, 0, 0)], ["agac", Vector3(30, 0, -14)]]:
		var k := b.varlik_ekle(e[0], e[1], 20.0 * i, 1.0, 5 + i, KumKatalog.ayar_tam(e[0], {}))
		var v := b.varlik(k)
		v["ad"] = "a_" + String(e[0])
		if bool(KumKatalog.kayit(e[0]).get("cizgi", false)):
			v["uc"] = KumBelge.yuv_v3((e[1] as Vector3) + Vector3(31.3, 0, 4))
		i += 1
	b.varlik_adli("a_kisi")["ayar"]["bakis"] = "merkez"
	b.varlik_adli("a_top_murettebat")["ayar"]["hedef"] = "merkez"
	b.noktalar.append({"ad": "merkez", "tur": "bakis", "konum": Vector3(0, 0, -30), "yaw": 0.0})
	return b


func _belge() -> void:
	var b := _ornek("tepe")
	b.hava = {"saat": 18.5, "hava": "acik"}
	b.zemin = {"yukseklik": 7.0, "tohum": 4}
	var m := b.metin()
	var c := KumBelge.coz(m)
	_bak(c.metin() == m and c.hatalar.is_empty(), "belge_gidisdonus hata=%s" % str(c.hatalar))
	_bak(c.dogrula().is_empty(), "belge_denetle %s" % str(c.dogrula()))
	_bak(c.donem == "1453" and float(c.zemin["yukseklik"]) == 7.0 and c.varlik_adli("a_sur").has("uc"), "belge_alanlar")
	var eski := KumBelge.new()
	eski.varlik_ekle("fici", Vector3.ZERO, 0.0, 1.0, 1, {})
	_bak(not eski.metin().contains("donem") and not eski.metin().contains("hava") and not eski.metin().contains("\"uc\""), "eski_belge_ayni")


## Ortak zemin malzemesinin bütün değerleri (gömülü saha bunları değiştirmemeli)
func _palet() -> String:
	var m: ShaderMaterial = KumArazi.Zemin.malzeme()
	var out: Array = []
	for u: Dictionary in m.shader.get_shader_uniform_list():
		out.append(str(m.get_shader_parameter(u["name"])))
	return "|".join(out)


func _gomulu() -> void:
	var yol := "user://kum/_saha_%d.json" % OS.get_process_id()
	_bak(_ornek("tepe").yaz(yol) == OK, "yaz")
	var yore0 := _palet()
	var s := KumSahne.ac(self, yol, {"yer": Vector3(3000, 0, 0), "ortam": false, "sinir": Vector2(160, 90)})
	DirAccess.remove_absolute(ProjectSettings.globalize_path(yol))
	await get_tree().physics_frame
	await get_tree().physics_frame
	var yok: Array = Denetim.eksikler(s)      # yazılan her şey geldi mi (gelmeyen parça yalancı PASS vermesin)
	_bak(yok.is_empty(), "gomulu_hepsi_geldi %s" % " | ".join(yok))
	_bak(s.find_children("*", "WorldEnvironment", true, false).is_empty(), "gomulu_ortam_yok")
	_bak(s.find_children("*", "DirectionalLight3D", true, false).is_empty(), "gomulu_gunes_yok")
	var sinirsiz := 0
	for cs in s.find_children("*", "CollisionShape3D", true, false):
		if (cs as CollisionShape3D).shape is WorldBoundaryShape3D:
			sinirsiz += 1
	_bak(sinirsiz == 0, "gomulu_sinirsiz_duzlem_yok")
	_bak(_palet() == yore0, "gomulu_palet_ayni")
	_yer_dene(s, Vector3(3000, 0, 0), 60.0, "gomulu")
	_bak(_isin(Vector3(3000 + 120, 50, 0)) == INF, "gomulu_disari_bos")
	var ev := s.varlik_adli("a_ev_sira")
	_bak(ev != null and absf(ev.global_position.x - 2960.0) < 0.01 and absf(ev.global_position.y - s.zemin_y(2960, -10)) < 0.05, "gomulu_ev_yerde y=%.2f" % (ev.global_position.y if ev else -1.0))
	_bak(s.kisi("a_kisi") != null and s.kisi("a_kisi").look_target != null, "gomulu_kisi_bakis")
	s.free()
	var o := _ornek("ova")
	o.varliklar = o.varliklar.filter(func(v: Dictionary) -> bool: return v["kayit"] != "hendek")
	var s2 := KumSahne.new()
	add_child(s2)
	s2.position = Vector3(3000, 0, 0)
	s2.kur(o)
	s2.cevre_kur({"ortam": false, "sinir": Vector2(160, 60)})
	await get_tree().physics_frame
	await get_tree().physics_frame
	_bak(absf(_isin(Vector3(3010, 30, 20), true)) < 0.02 and _isin(Vector3(3000, 30, 45)) == INF, "duz_sinirli_kutu")
	s2.free()


func _araziler() -> void:
	for t: String in KumArazi.TURLER:
		var b := _ornek("ova")
		b.zemin = {"tur": t, "yukseklik": 8.0}
		b.hava = {"saat": 18.5 if t != "vadi" else 23.0, "hava": "acik" if t != "sirt" else "yagmurlu"}
		var s := KumSahne.new()
		add_child(s)
		s.kur(b)
		var t0 := Time.get_ticks_msec()
		s.cevre_kur()
		s.bagla()
		var ms := Time.get_ticks_msec() - t0
		await get_tree().physics_frame
		await get_tree().physics_frame
		_yer_dene(s, Vector3.ZERO, 120.0, "arazi_%s ms=%d" % [t, ms])
		if t != "duz":
			_bak(_isin(Vector3(400, 200, 300)) != INF, "uzak_halka_%s" % t)
		s.free()


## Işınla okunan zemin, hesaplanan yükseklikle aynı mı (engellerin dışındaki noktalar)
func _yer_dene(s: KumSahne, m: Vector3, yari: float, ad: String) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 3
	var en := 0.0
	var ip := 0
	for i in 60:
		var p := m + Vector3(r.randf_range(-yari, yari), 90.0, r.randf_range(-35, 35))
		var y := _isin(p, true)
		if y == INF:
			ip += 1
			continue
		en = maxf(en, absf(y - s.zemin_y(p.x, p.z)))
	_bak(en < 0.45 and ip < 3, "%s zemin_fark=%.2f iskalama=%d" % [ad, en, ip])


func _isin(p: Vector3, yalniz_zemin := false) -> float:
	var q := PhysicsRayQueryParameters3D.create(p, p + Vector3.DOWN * 300.0, 1)
	for i in 12:
		var h := get_world_3d().direct_space_state.intersect_ray(q)
		if h.is_empty():
			return INF
		var c: Node = h["collider"]
		if not yalniz_zemin or String(c.name) in ["Arazi", "Zemin"] or String(c.get_parent().name) in ["Arazi", "ZeminKap"]:
			return (h["position"] as Vector3).y
		q.exclude = q.exclude + [h["rid"]]
	return INF
