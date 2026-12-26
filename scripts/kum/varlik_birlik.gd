extends RefCounted
## KUM VARLIKLARI — TABUR: yüzlerce kişilik birlik (KumBirlik) tek kayıt olarak konur. Editörde talimde durur; senaryonun "savas" adımı çarpıştırır.
## Kurulum: KumKatalog.kur(host, "tabur", {"tur": "hat_piyade", "taraf": "fransa", "sayi": 120, "duzen": "saf"})
## Ayarlar: birliğin kendi ayar_tanimi()'ı + taraf. Taraf renkleri ve kime düşman olduğu dönem paketinden (donem/<ad>.json "taraflar") okunur.

const YOL := "res://scripts/kum/birlik.gd"
const HAZIRLANAN := "kum_hazirlanan"
const Donem := preload("res://scripts/kum/donem.gd")
## Kaydın kendi verdikleri: palette görünmez
const GIZLI := ["taraf", "taraf_veri", "ad", "tohum", "durgun", "yakin", "rol", "renk"]


static func _birlik() -> GDScript:
	return load(YOL) as GDScript if ResourceLoader.exists(YOL) else null


static func tanim() -> Array:
	var b := _birlik()
	if b == null:
		return []
	var K := KumKatalog
	var ay := {}
	var t: Dictionary = b.call("ayar_tanimi")
	var ilk := {}
	for k: String in t:
		if not GIZLI.has(k):
			ay[k] = t[k]
			ilk[k] = (t[k] as Dictionary).get("varsayilan")
	var tur: Array = (t["tur"] as Dictionary)["secenek"]
	ay["tur"] = K._liste(tur, ilk["tur"], "birlikler")
	var adlar := {}
	for x: String in tur:
		adlar[x] = b.call("tur_adi", x)
	(ay["tur"] as Dictionary)["adlar"] = adlar
	ay["en"] = K._sayi(0.0, 120.0, 2.0, 0.0)
	var tl: Array = Donem.hepsi("taraflar").keys()
	ay["taraf"] = K._liste(tl, tl[0] if not tl.is_empty() else "", "taraflar")
	var iz: Vector2 = b.call("ayak_izi", ilk)
	return [K._r("tabur", "Tabur / birlik", "Battalion / unit", "asker", "", iz, "yok (askerler birbirini iter)",
		{"modul": "varlik_birlik", "lod": [0], "olcek_kilit": true, "canli": true, "zemin_bagli": true, "yerlesme": {"zemine_otur": false}, "ayarlar": ay,
		"not": "Önü yaw yönü. Senaryoda \"savas\" adımı bütün taburları çarpıştırır; taraflar dönem paketinden."})]


static func arazi(_kimlik: String, _a: Dictionary, _boy: float) -> Dictionary:
	return {}


static func kur(g: Node3D, _kimlik: String, a: Dictionary, tohum: int, _lod: int) -> void:
	var b := _birlik()
	if b == null:
		return
	var ay := a.duplicate()
	for k: String in ay.keys():
		if k.begins_with("_"):
			ay.erase(k)
	var tv: Dictionary = Donem.hepsi("taraflar").get(String(a.get("taraf", "")), {})
	ay["taraf_veri"] = {"ad": Donem.ad_sec(tv.get("ad"), String(a.get("taraf", ""))), "renkler": tv.get("renkler", []), "dusman": tv.get("dusman", [])}
	ay["tohum"] = tohum
	ay["durgun"] = true
	ay["kademeli"] = true             # figürler önbellekte yoksa kare kare hazırlanır (editör donmaz)
	var n: Node3D = b.call("kur", g, ay)
	if n != null and n.has_signal("hazir") and not bool(b.call("hazir_mi", ay)):
		n.add_to_group(HAZIRLANAN)            # bölüm, görünüş yerine oturana dek açılmaz
		n.connect("hazir", n.remove_from_group.bind(HAZIRLANAN), CONNECT_ONE_SHOT)
	if n != null and n.has_method("yerel_kutu"):
		g.set_meta("kum_kutu", n.call("yerel_kutu"))
