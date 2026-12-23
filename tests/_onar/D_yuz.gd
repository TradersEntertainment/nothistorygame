extends Node3D
## Yüz sürücüsü davranış sınaması (başsız, < 30 sn): g_deri_yuz.gd gerçek yamalı GLB'de, sahte kişi ve gerçek Hud ile kare
## kare (1/60 sn) sürülür. Uzaklık payı, konuşma kartı kapısı, boşuna yazım, modele özel çene payı, kapalı dudakla kıpırtı.
##   godot --headless --path . res://tests/_onar/D_yuz.tscn
const Yuz := preload("res://scripts/npc/g_deri_yuz.gd")
const Yama := preload("res://scripts/npc/g_deri_yuz_yama.gd")
const DT := 1.0 / 60.0


class Kisi:
	extends Node3D
	var talking := false
	var chatting := false
	var look_target = null
	var rig = null


class SahteG:
	var skel: Skeleton3D
	var kisi: Node3D
	var rig = null
	var ad := ""
	var model: Node3D


var hata := 0
var hud: Hud
var kam: Camera3D
var ortam := Environment.new()


func _d(ad: String, iyi: bool, deger: String) -> void:
	print("DYUZ %-34s %s  %s" % [ad, "PASS" if iyi else "FAIL", deger])
	hata += int(not iyi)


func _kisi(ad: String) -> Array:
	var k := Kisi.new()
	add_child(k)
	var m := (load("res://assets/models/g/kadro/%s.glb" % ad) as PackedScene).instantiate() as Node3D
	m.scale = Vector3.ONE * 1.78
	m.rotation.y = -PI * 0.5
	k.add_child(m)
	var b := Node3D.new()
	b.position = Vector3(0, 1.55, 0)
	k.add_child(b)
	k.rig = Rig.new(k, {"head": b})
	var g := SahteG.new()
	g.skel = m.find_children("*", "Skeleton3D", true, false)[0]
	g.kisi = k
	g.rig = k.rig
	g.ad = ad
	g.model = m
	var y = Yuz.new()
	if not y.kur(g):
		print("DYUZ kurulamadi ", ad)
		hata += 1
	return [k, y]


func _satir(k: Node3D, an: String) -> void:
	hud.simdiki = {"kisi": k, "spk": "SPK_X", "anahtar": an, "t0": 0, "sure": 5.0, "ses": false}
	hud.line_open = true
	k.set("talking", true)


func _adim(y, ms: float) -> void:
	hud.simdiki["t0"] = Time.get_ticks_msec() - int(ms)
	y._guncelle(DT)


func _uzakta(d: float) -> void:
	kam.position = Vector3(0, 1.55, d)
	kam.rotation = Vector3.ZERO


func _ready() -> void:
	TranslationServer.set_locale("tr")
	var we := WorldEnvironment.new()
	ortam.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ortam.ambient_light_color = Color.WHITE
	ortam.ambient_light_energy = 0.2
	we.environment = ortam
	add_child(we)
	kam = Camera3D.new()
	add_child(kam)
	kam.current = true
	hud = Hud.new()
	add_child(hud)
	await get_tree().process_frame
	var L := preload("res://scripts/npc/lip_sync.gd")
	L.cizelge("x")
	var an := "D0_G_ARROWS"
	var r := _kisi("tolga2")
	var k: Node3D = r[0]
	var y = r[1]
	# --- uzaklık payı: kesme ve yaklaşma
	_satir(k, an)
	_uzakta(3.0)
	for i in 14:
		_adim(y, i * 16.67)
	_uzakta(1.0)
	_adim(y, 14 * 16.67)
	_d("kesme_3m_1m_ilk_kare_pay", y._yama_uz() < 0.01, "%.2f" % y._yama_uz())
	var en := 0.0
	var on := 0.0
	for i in 60:
		var d := 3.0 - 4.0 * DT * i
		if d < 0.8:
			break
		_uzakta(d)
		if i == 0:
			y._kapi_t = 0.0
		_adim(y, (15 + i) * 16.67)
		if i > 0:
			en = maxf(en, absf(y._yama_uz() - on))
		on = y._yama_uz()
	_d("yaklasma_4m_sn_en_buyuk_pay_adimi", en < 0.06, "%.3f" % en)
	# --- kamera başka yerdeyken konuşana kesince ağız ilk karede açık
	kam.rotation.y = PI
	for i in 20:
		_adim(y, 300 + i * 16.67)
	_d("gorulmeyende_kapi_kapanir", not y._kapi, str(y._kapi))
	y._kapi_t = 0.15
	_uzakta(1.0)
	_adim(y, 660)
	_d("konusana_kesince_kapi_ilk_kare", y._kapi, str(y._kapi))
	# --- konuşma kartı: ana kamera arkada, kart çekiyor
	kam.rotation.y = PI
	for i in 20:
		_adim(y, 700 + i * 16.67)
	hud._live.target = k
	var ag_en := 0.0
	for i in 120:
		_adim(y, 700 + i * 16.67)
		ag_en = maxf(ag_en, y._yama_acik)
	_d("kartta_agiz_oynar", y._kapi and ag_en > 0.2, "kapi=%s cene=%.2f uzaklik=%.2f" % [y._kapi, ag_en, y._kam_uzak])
	hud._live.target = null
	for i in 20:
		_adim(y, 700 + i * 16.67)
	_d("kart_kapaninca_kapi_kapanir", not y._kapi, str(y._kapi))
	# --- modele özel çene payı
	_uzakta(1.0)
	_adim(y, 700)
	y._vizem = true
	y._yama_gir = 1.0
	y._yama_h.fill(0.0)
	y._yama_h[Yama.I_] = 1.0
	y._yama_adim(DT)
	_d("tolga2_I_cene_payi", absf(y._yama_acik - 0.38) < 0.001, "%.3f" % y._yama_acik)
	k.queue_free()
	hud.line_open = false
	hud.simdiki = {}
	# --- susan kişide boşuna yazım yok; ortam ışığı değişince yazılır
	r = _kisi("hikmet")
	k = r[0]
	y = r[1]
	_uzakta(3.0)
	for i in 60:
		y._guncelle(DT)
	var yaz := 0
	var kem := 0
	for i in 600:
		var a: float = y._yama_im
		var b: float = y._son_imza
		y._guncelle(DT * (1.0 if i % 3 else 1.31))
		yaz += int(y._yama_im != a)
		kem += int(y._son_imza != b)
	_d("susan_3m_yazilan_kare", yaz < 60 and kem < 60, "yama=%d kemik=%d / 600" % [yaz, kem])
	_d("uzaklik_payi_sekilde", absf(y._yama.get_blend_shape_value(Yama.DUD_) - 1.0) < 0.01, "%.2f" % y._yama.get_blend_shape_value(Yama.DUD_))
	var once: float = y._yama_im
	ortam.ambient_light_energy = 0.55
	y._guncelle(DT)
	_d("isik_degisince_yazilir", y._yama_im != once, "%.4f -> %.4f" % [once, y._yama_im])
	# --- kapalı dudakla kıpırtı
	_uzakta(1.0)
	hud.line_open = true
	k.set("look_target", self)
	for tur: int in [1, 2]:
		y._kip_tur = tur
		y._kip_t = 0.0
		y._kip_ara = 99.0
		var t := {}
		for i in 60:
			y._guncelle(DT)
			for s in Yama.Veri.SIRA.size():
				t[s] = maxf(float(t.get(s, 0.0)), y._yama_w[s])
		var ac: float = maxf(maxf(t[Yama.T_], t[Yama.O_]), maxf(t[Yama.E_], t[Yama.I_]))
		var bic: float = t[Yama.YK_] if tur == 1 else minf(t[Yama.GUL_], t[Yama.UZ_])
		_d("dinleyen_" + ("buzme" if tur == 1 else "germe"), bic > 0.2 and ac < 0.03, "bicim=%.2f aralayan=%.3f" % [bic, ac])
	print("DYUZ %s hata=%d" % ["PASS" if hata == 0 else "FAIL", hata])
	get_tree().quit(0 if hata == 0 else 1)
